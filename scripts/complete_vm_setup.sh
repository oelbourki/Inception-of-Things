#!/bin/bash

# =============================================================================
# Complete VM Setup Script for Inception-of-Things Project
# =============================================================================
# This script:
# 1. Starts/creates a GCP VM with nested virtualization
# 2. Copies SSH keys from host to VM
# 3. Copies the entire Inception-of-Things project to VM
# 4. Sets up the environment and runs all parts
# =============================================================================

set -euo pipefail

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
PURPLE='\033[0;35m'
NC='\033[0m' # No Color

# Configuration variables
PROJECT_ID=""
ZONE="us-central1-a"
MACHINE_TYPE="n2-standard-4"  # 4 vCPUs, 16GB RAM - good for nested virtualization
DISK_SIZE="50GB"
DISK_TYPE="pd-ssd"
VM_NAME="inception-of-things-vm"
IMAGE_FAMILY="ubuntu-2404-lts-amd64"
IMAGE_PROJECT="ubuntu-os-cloud"
NETWORK="default"
SUBNET="default"
FIREWALL_RULE_NAME="inception-of-things-ports"

# Logging functions
log_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

log_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

log_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

log_step() {
    echo -e "${PURPLE}[STEP]${NC} $1"
}

# Check if gcloud is installed and authenticated
check_gcloud() {
    log_step "Checking Google Cloud SDK..."
    
    if ! command -v gcloud &> /dev/null; then
        log_error "Google Cloud SDK is not installed"
        log_info "Please install it from: https://cloud.google.com/sdk/docs/install"
        exit 1
    fi
    
    if ! gcloud auth list --filter=status:ACTIVE --format="value(account)" | grep -q .; then
        log_error "Not authenticated with Google Cloud"
        log_info "Please run: gcloud auth login"
        exit 1
    fi
    
    log_success "Google Cloud SDK is installed and authenticated"
}

# Get current project
setup_project() {
    log_step "Setting up Google Cloud project..."
    
    if [[ -z "$PROJECT_ID" ]]; then
        CURRENT_PROJECT=$(gcloud config get-value project 2>/dev/null || echo "")
        if [[ -n "$CURRENT_PROJECT" ]]; then
            log_info "Current project: $CURRENT_PROJECT"
            log_info "Using current project automatically"
            PROJECT_ID="$CURRENT_PROJECT"
        else
            log_info "No current project set. Available projects:"
            gcloud projects list --format="table(projectId,name)"
            log_error "Please set a project first: gcloud config set project YOUR_PROJECT_ID"
            exit 1
        fi
    fi
    
    gcloud config set project "$PROJECT_ID"
    log_success "Using project: $PROJECT_ID"
}

# Enable required APIs
enable_apis() {
    log_step "Enabling required Google Cloud APIs..."
    
    gcloud services enable compute.googleapis.com
    gcloud services enable oslogin.googleapis.com
    
    log_success "Required APIs enabled"
}

# Create firewall rule
create_firewall_rule() {
    log_step "Creating firewall rule for required ports..."
    
    # Check if rule already exists
    if gcloud compute firewall-rules describe "$FIREWALL_RULE_NAME" &>/dev/null; then
        log_info "Firewall rule already exists"
        return
    fi
    
    gcloud compute firewall-rules create "$FIREWALL_RULE_NAME" \
        --allow tcp:22,tcp:80,tcp:443,tcp:8080,tcp:8888,tcp:30000-32767 \
        --source-ranges 0.0.0.0/0 \
        --description "Firewall rule for Inception-of-Things project ports"
    
    log_success "Firewall rule created"
}

# Create or start VM
create_or_start_vm() {
    log_step "Creating or starting GCP VM with nested virtualization..."
    
    # Check if VM exists
    if gcloud compute instances describe "$VM_NAME" --zone="$ZONE" &>/dev/null; then
        log_info "VM $VM_NAME already exists"
        
        # Check if VM is running
        VM_STATUS=$(gcloud compute instances describe "$VM_NAME" --zone="$ZONE" --format="get(status)")
        if [[ "$VM_STATUS" == "RUNNING" ]]; then
            log_info "VM is already running"
        else
            log_info "Starting existing VM..."
            gcloud compute instances start "$VM_NAME" --zone="$ZONE"
        fi
    else
        log_info "Creating new VM with nested virtualization..."
        
        # Create VM with nested virtualization
        gcloud compute instances create "$VM_NAME" \
            --zone="$ZONE" \
            --machine-type="$MACHINE_TYPE" \
            --network-interface=network-tier=PREMIUM,subnet="$SUBNET" \
            --maintenance-policy=MIGRATE \
            --provisioning-model=STANDARD \
            --service-account="$(gcloud iam service-accounts list --format='value(email)' --filter='displayName:Compute Engine default service account')" \
            --scopes=https://www.googleapis.com/auth/cloud-platform \
            --create-disk=auto-delete=yes,boot=yes,device-name="$VM_NAME",image=projects/$IMAGE_PROJECT/global/images/family/$IMAGE_FAMILY,mode=rw,size=$DISK_SIZE,type=projects/$PROJECT_ID/zones/$ZONE/diskTypes/$DISK_TYPE \
            --metadata=enable-oslogin=TRUE \
            --min-cpu-platform="Intel Cascade Lake" \
            --enable-nested-virtualization \
            --tags=inception-of-things
    fi
    
    log_success "VM is ready"
}

# Wait for SSH to be ready
wait_for_ssh() {
    log_step "Waiting for SSH to be ready..."
    
    for i in {1..30}; do
        if timeout 30 gcloud compute ssh "$VM_NAME" --zone="$ZONE" --command="echo 'SSH ready'" --quiet 2>/dev/null; then
            log_success "SSH is ready"
            return 0
        fi
        log_info "SSH attempt $i/30..."
        sleep 15
    done
    
    log_error "SSH not ready after 7.5 minutes"
    return 1
}

# Copy SSH keys to VM
copy_ssh_keys() {
    log_step "Copying SSH keys to VM..."
    
    # Check if .ssh directory exists on host
    if [[ ! -d "$HOME/.ssh" ]]; then
        log_error "SSH directory not found at $HOME/.ssh"
        log_info "Please ensure you have SSH keys set up on your host machine"
        exit 1
    fi
    
    # Create .ssh directory on VM
    gcloud compute ssh "$VM_NAME" --zone="$ZONE" --command="mkdir -p ~/.ssh" --quiet
    
    # Copy SSH keys
    log_info "Copying SSH keys..."
    gcloud compute scp --recurse "$HOME/.ssh"/* "$VM_NAME:~/.ssh/" --zone="$ZONE" --quiet
    
    # Set proper permissions
    gcloud compute ssh "$VM_NAME" --zone="$ZONE" --command="chmod 700 ~/.ssh && chmod 600 ~/.ssh/*" --quiet
    
    log_success "SSH keys copied successfully"
}

# Copy project to VM
copy_project() {
    log_step "Copying Inception-of-Things project to VM..."
    
    # Create project directory on VM
    gcloud compute ssh "$VM_NAME" --zone="$ZONE" --command="mkdir -p ~/Inception-of-Things" --quiet
    
    # Create tar archive of project (excluding .git and other unnecessary files)
    log_info "Creating project archive..."
    cd /home/agi/42-me-iot
    tar --exclude='.git' \
        --exclude='*.log' \
        --exclude='__pycache__' \
        --exclude='node_modules' \
        --exclude='.vagrant' \
        --exclude='*.tmp' \
        -czf /tmp/inception-project.tar.gz .
    
    # Copy project to VM
    log_info "Copying project to VM..."
    gcloud compute scp /tmp/inception-project.tar.gz "$VM_NAME:~/inception-project.tar.gz" --zone="$ZONE" --quiet
    
    # Extract project on VM
    log_info "Extracting project on VM..."
    gcloud compute ssh "$VM_NAME" --zone="$ZONE" --command="
        cd ~/Inception-of-Things && 
        tar -xzf ~/inception-project.tar.gz && 
        rm ~/inception-project.tar.gz && 
        chmod +x scripts/*.sh 2>/dev/null || true &&
        chmod +x */scripts/*.sh 2>/dev/null || true
    " --quiet
    
    # Clean up local tar
    rm -f /tmp/inception-project.tar.gz
    
    log_success "Project copied successfully"
}

# Install dependencies on VM
install_dependencies() {
    log_step "Installing dependencies on VM..."
    
    gcloud compute ssh "$VM_NAME" --zone="$ZONE" --command="
        cd ~/Inception-of-Things && 
        bash scripts/install_project_dependencies.sh
    " --quiet
    
    log_success "Dependencies installed"
}

# Create comprehensive deployment script on VM
create_vm_deployment_script() {
    log_step "Creating comprehensive deployment script on VM..."
    
    cat > /tmp/vm_deployment_script.sh << 'EOF'
#!/bin/bash

# =============================================================================
# VM Deployment Script - Run everything on VM
# =============================================================================

set -e

echo "🚀 VM DEPLOYMENT STARTING..."

# Colors
GREEN='\033[0;32m'
RED='\033[0;31m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
PURPLE='\033[0;35m'
NC='\033[0m'

log_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

log_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

log_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

# Complete cleanup
complete_cleanup() {
    log_info "Performing complete cleanup..."
    
    # Stop all processes
    sudo pkill -f vagrant || true
    sudo pkill -f kubectl || true
    sudo pkill -f k3d || true
    sudo pkill -f VirtualBox || true
    
    # Clean VirtualBox (handle locked VMs gracefully)
    echo "🧹 Cleaning VirtualBox VMs..."
    VBoxManage list vms | awk '{print $2}' | while read vm; do
        if [ -n "$vm" ]; then
            echo "Stopping VM: $vm"
            VBoxManage controlvm "$vm" poweroff 2>/dev/null || true
            sleep 2
            echo "Unregistering VM: $vm"
            VBoxManage unregistervm "$vm" --delete 2>/dev/null || true
        fi
    done
    rm -rf ~/.vagrant.d/boxes/* || true
    rm -rf ~/.vagrant.d/tmp/* || true
    
    # Clean K3d
    k3d cluster delete iot-cluster || true
    k3d cluster delete --all || true
    
    # Clean Docker
    docker system prune -f || true
    docker volume prune -f || true
    
    # Clean temporary files
    rm -rf /tmp/agi-iot-config || true
    rm -rf /tmp/gitlab-* || true
    rm -rf /tmp/argocd-* || true
    
    log_success "Cleanup completed"
}

# Run Part 1 - K3s and Vagrant
run_part1() {
    log_info "=== RUNNING PART 1 - K3s and Vagrant ==="
    
    cd ~/Inception-of-Things/p1
    
    # Try Vagrant approach first
    if virtualization-setup vagrant && vagrant up; then
        log_success "Vagrant VMs started successfully"
        
        # Check if cluster needs fixing
        if ! vagrant ssh agiS -c "export KUBECONFIG=/etc/rancher/k3s/k3s.yaml && kubectl get nodes | grep -q agiSW"; then
            log_warning "Worker node not in cluster, fixing..."
            bash scripts/fix_cluster.sh
        fi
        
        # Verify cluster
        log_info "Verifying cluster..."
        vagrant ssh agiS -c "cd /vagrant && bash scripts/verify_cluster.sh"
        
        log_success "Part 1 completed with Vagrant"
    else
        log_warning "Vagrant failed, trying direct K3s approach..."
        
        # Fallback: Install K3s directly
        curl -sfL https://get.k3s.io | sh -s - server --write-kubeconfig-mode 644
        export KUBECONFIG=/etc/rancher/k3s/k3s.yaml
        
        # Wait for K3s API to be ready
        echo "⏳ Waiting for K3s API to be ready..."
        for i in {1..30}; do
            if kubectl get nodes >/dev/null 2>&1; then
                echo "✅ K3s API is ready"
                break
            fi
            echo "Attempt $i/30: Waiting for K3s API..."
            sleep 10
        done
        
        # Wait for K3s to be ready
        kubectl wait --for=condition=Ready nodes --all --timeout=300s
        
        log_success "Part 1 completed with direct K3s installation"
    fi
}

# Run Part 2 - Three Applications
run_part2() {
    log_info "=== RUNNING PART 2 - Three Applications ==="
    
    cd ~/Inception-of-Things/p2
    
    # Ensure K3s is running
    if ! kubectl get nodes >/dev/null 2>&1; then
        log_info "Installing K3s for Part 2..."
        curl -sfL https://get.k3s.io | sh -s - server --write-kubeconfig-mode 644
        export KUBECONFIG=/etc/rancher/k3s/k3s.yaml
        
        # Wait for K3s API to be ready
        echo "⏳ Waiting for K3s API to be ready..."
        for i in {1..30}; do
            if kubectl get nodes >/dev/null 2>&1; then
                echo "✅ K3s API is ready"
                break
            fi
            echo "Attempt $i/30: Waiting for K3s API..."
            sleep 10
        done
    fi
    
    # Create namespace and deploy applications
    kubectl create namespace iot-apps --dry-run=client -o yaml | kubectl apply -f -
    kubectl apply -f k8s/deployments/
    kubectl apply -f k8s/ingress/
    
    # Wait for deployments
    kubectl wait --for=condition=available --timeout=300s deployment/app1 -n iot-apps
    kubectl wait --for=condition=available --timeout=300s deployment/app2 -n iot-apps
    kubectl wait --for=condition=available --timeout=300s deployment/app3 -n iot-apps
    
    log_success "Part 2 completed successfully"
}

# Run Part 3 - K3d and ArgoCD
run_part3() {
    log_info "=== RUNNING PART 3 - K3d and ArgoCD ==="
    
    cd ~/Inception-of-Things/p3
    virtualization-setup k3d
    bash scripts/main_setup.sh
    
    log_success "Part 3 completed successfully"
}

# Run Bonus - GitLab Integration
run_bonus() {
    log_info "=== RUNNING BONUS - GitLab Integration ==="
    
    cd ~/Inception-of-Things/bonus
    bash scripts/complete_bonus_setup.sh
    
    log_success "Bonus completed successfully"
}

# Run evaluation
run_evaluation() {
    log_info "=== RUNNING EVALUATION ==="
    
    cd ~/Inception-of-Things
    ./quick_test.sh
    
    log_success "Evaluation completed"
}

# Show final status
show_final_status() {
    log_info "=== FINAL STATUS ==="
    
    echo ""
    echo "=== PART 2 STATUS ==="
    kubectl get deployments -n iot-apps 2>/dev/null || echo "Part 2 not available"
    
    echo ""
    echo "=== PART 3 STATUS ==="
    kubectl get pods -n argocd 2>/dev/null | grep Running | wc -l | xargs -I {} echo "ArgoCD pods running: {}"
    
    echo ""
    echo "=== BONUS STATUS ==="
    kubectl get pods -n gitlab 2>/dev/null | grep Running | wc -l | xargs -I {} echo "GitLab pods running: {}"
    
    echo ""
    echo "=== ACCESS INFORMATION ==="
    echo "VM Access: gcloud compute ssh inception-of-things-vm --zone=us-central1-a"
    echo "Project Location: ~/Inception-of-Things"
    echo "Run Tests: cd ~/Inception-of-Things && ./quick_test.sh"
}

# Main execution
main() {
    echo "Starting VM deployment at $(date)"
    
    complete_cleanup
    run_part1
    run_part2
    run_part3
    run_bonus
    run_evaluation
    show_final_status
    
    log_success "🎉 VM DEPLOYMENT COMPLETED!"
    echo "Deployment completed at $(date)"
}

# Run main function
main "$@"
EOF

    # Copy script to VM
    gcloud compute scp /tmp/vm_deployment_script.sh "$VM_NAME:~/vm_deployment_script.sh" --zone="$ZONE" --quiet
    gcloud compute ssh "$VM_NAME" --zone="$ZONE" --command="chmod +x ~/vm_deployment_script.sh" --quiet
    
    # Clean up local script
    rm -f /tmp/vm_deployment_script.sh
    
    log_success "Deployment script created on VM"
}

# Run deployment on VM
run_deployment() {
    log_step "Running deployment on VM..."
    
    log_info "This will take 15-20 minutes..."
    
    # Copy the robust deployment script and evaluation script
    gcloud compute scp /home/agi/42-me-iot/scripts/robust_deployment.sh "$VM_NAME:~/robust_deployment.sh" --zone="$ZONE" --quiet
    gcloud compute scp /home/agi/42-me-iot/scripts/vm_evaluation.sh "$VM_NAME:~/vm_evaluation.sh" --zone="$ZONE" --quiet
    gcloud compute ssh "$VM_NAME" --zone="$ZONE" --command="chmod +x ~/robust_deployment.sh ~/vm_evaluation.sh"
    
    # Run the robust deployment script
    gcloud compute ssh "$VM_NAME" --zone="$ZONE" --command="~/robust_deployment.sh"
    
    log_success "Deployment completed on VM"
}

# Get VM information
get_vm_info() {
    log_step "Getting VM information..."
    
    # Get external IP
    EXTERNAL_IP=$(gcloud compute instances describe "$VM_NAME" --zone="$ZONE" --format="get(networkInterfaces[0].accessConfigs[0].natIP)" 2>/dev/null || echo "Not available")
    
    # Get internal IP
    INTERNAL_IP=$(gcloud compute instances describe "$VM_NAME" --zone="$ZONE" --format="get(networkInterfaces[0].networkIP)" 2>/dev/null || echo "Not available")
    
    log_success "VM Information:"
    echo "  Name: $VM_NAME"
    echo "  Zone: $ZONE"
    echo "  External IP: $EXTERNAL_IP"
    echo "  Internal IP: $INTERNAL_IP"
    echo "  Machine Type: $MACHINE_TYPE"
    echo ""
    echo "SSH Command:"
    echo "  gcloud compute ssh $VM_NAME --zone=$ZONE"
    if [[ "$EXTERNAL_IP" != "Not available" ]]; then
        echo ""
        echo "Or with regular SSH:"
        echo "  ssh ubuntu@$EXTERNAL_IP"
    fi
}

# Main function
main() {
    echo -e "${BLUE}"
    echo "╔══════════════════════════════════════════════════════════════╗"
    echo "║     Complete VM Setup for Inception-of-Things Project       ║"
    echo "║                                                              ║"
    echo "║  This script:                                                ║"
    echo "║  1. Starts/creates a GCP VM with nested virtualization      ║"
    echo "║  2. Copies SSH keys from host to VM                         ║"
    echo "║  3. Copies the entire Inception-of-Things project to VM     ║"
    echo "║  4. Sets up environment and runs all parts                  ║"
    echo "╚══════════════════════════════════════════════════════════════╝"
    echo -e "${NC}"
    
    log_info "Starting complete VM setup..."
    
    # Run all setup steps
    check_gcloud
    setup_project
    enable_apis
    create_firewall_rule
    create_or_start_vm
    wait_for_ssh
    copy_ssh_keys
    copy_project
    install_dependencies
    create_vm_deployment_script
    run_deployment
    get_vm_info
    
    echo -e "\n${GREEN}🎉 Complete VM setup finished successfully!${NC}"
    echo -e "\n${YELLOW}📋 What was done:${NC}"
    echo "✅ VM created/started with nested virtualization"
    echo "✅ SSH keys copied from host to VM"
    echo "✅ Inception-of-Things project copied to VM"
    echo "✅ Dependencies installed on VM"
    echo "✅ All parts (1, 2, 3, Bonus) deployed and running"
    echo "✅ Evaluation tests completed"
    echo ""
    echo "${BLUE}📚 Access your VM:${NC}"
    echo "• gcloud compute ssh $VM_NAME --zone=$ZONE"
    echo "• Project location: ~/Inception-of-Things"
    echo "• Run tests: cd ~/Inception-of-Things && ./quick_test.sh"
    echo ""
    echo "${GREEN}🚀 Your complete Inception-of-Things environment is ready!${NC}"
}

# Run main function
main "$@"

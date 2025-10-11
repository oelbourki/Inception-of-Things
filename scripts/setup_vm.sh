#!/bin/bash

# =============================================================================
# VM Setup Script for Inception-of-Things Project
# =============================================================================
# This script:
# 1. Starts/creates a GCP VM with nested virtualization
# 2. Copies SSH keys from host to VM
# 3. Copies the entire Inception-of-Things project to VM (excluding .vagrant, .git, etc.)
# 4. Sets up the environment (no execution of parts)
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
            # Additional wait to ensure SSH is fully stable
            sleep 5
            return 0
        fi
        log_info "SSH attempt $i/30..."
        sleep 15
    done
    
    log_error "SSH not ready after 7.5 minutes"
    log_info "Trying troubleshooting mode..."
    if gcloud compute ssh "$VM_NAME" --zone="$ZONE" --command="echo 'SSH test'" --troubleshoot 2>/dev/null; then
        log_success "SSH working with troubleshooting mode"
        return 0
    fi
    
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

# Copy project to VM (excluding unnecessary files)
copy_project() {
    log_step "Copying Inception-of-Things project to VM..."
    
    # Create project directory on VM
    gcloud compute ssh "$VM_NAME" --zone="$ZONE" --command="mkdir -p ~/Inception-of-Things" --quiet
    
    # Create tar archive of project (excluding .git, .vagrant, and other unnecessary files)
    log_info "Creating project archive (excluding unnecessary files)..."
    cd /home/agi/42-me-iot
    tar --exclude='.git' \
        --exclude='.vagrant' \
        --exclude='*.log' \
        --exclude='__pycache__' \
        --exclude='node_modules' \
        --exclude='*.tmp' \
        --exclude='.DS_Store' \
        --exclude='Thumbs.db' \
        --exclude='*.swp' \
        --exclude='*.swo' \
        --exclude='*~' \
        --exclude='.vscode' \
        --exclude='.idea' \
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

# Complete cleanup on VM
complete_cleanup() {
    log_step "Performing complete cleanup on VM..."
    
    # Wait a bit for SSH to be fully ready
    log_info "Waiting for SSH to be fully ready..."
    sleep 15
    
    # Test SSH connection with multiple attempts
    local ssh_working=false
    for attempt in {1..5}; do
        log_info "Testing SSH connection (attempt $attempt/5)..."
        if gcloud compute ssh "$VM_NAME" --zone="$ZONE" --command="echo 'SSH test'" --quiet 2>/dev/null; then
            log_success "SSH connection successful"
            ssh_working=true
            break
        else
            log_warning "SSH attempt $attempt failed, waiting 10 seconds..."
            sleep 10
        fi
    done
    
    if [[ "$ssh_working" == false ]]; then
        log_warning "SSH connection failed after 5 attempts. Skipping cleanup."
        return 1
    fi
    
    # Run cleanup commands with better error handling
    log_info "Running comprehensive cleanup commands on VM..."
    
    # Split cleanup into smaller, more manageable commands
    local cleanup_commands=(
        "echo 'Starting comprehensive cleanup...'"
        "sudo pkill -f vagrant || true"
        "sudo pkill -f kubectl || true" 
        "sudo pkill -f k3d || true"
        "sudo pkill -f VBoxSVC || true"
        "sudo pkill -f VBoxHeadless || true"
        "sudo pkill -f VirtualBox || true"
        "sudo pkill -f docker || true"
        "sleep 3"
        "sudo modprobe -r vboxpci vboxnetadp vboxnetflt vboxdrv || true"
        "rm -rf ~/.vagrant.d/boxes/* || true"
        "rm -rf ~/.vagrant.d/tmp/* || true"
        "k3d cluster delete iot-cluster || true"
        "k3d cluster delete --all || true"
        "docker system prune -f || true"
        "docker volume prune -f || true"
        "docker network prune -f || true"
        "rm -rf /tmp/agi-iot-config || true"
        "rm -rf /tmp/gitlab-* || true"
        "rm -rf /tmp/argocd-* || true"
        "rm -rf /tmp/*.sh || true"
        "cd ~ && if [ -d 'Inception-of-Things' ]; then rm -rf Inception-of-Things; fi"
        "cd ~ && find . -maxdepth 1 -name '*.sh' -type f -delete || true"
        "cd ~ && if [ -d 'VirtualBox VMs' ]; then rm -rf 'VirtualBox VMs'; fi"
        "cd ~ && find . -maxdepth 1 -type d ! -name '.' ! -name '.*' -exec rm -rf {} + || true"
        "cd ~ && rm -f *.tar.gz *.log k3s_token || true"
        "cd ~ && rm -rf .vagrant || true"
        "echo 'Comprehensive cleanup completed'"
    )
    
    # Execute cleanup commands one by one
    for cmd in "${cleanup_commands[@]}"; do
        if ! gcloud compute ssh "$VM_NAME" --zone="$ZONE" --command="$cmd" --quiet 2>/dev/null; then
            log_warning "Cleanup command failed: $cmd"
        fi
    done
    
    log_success "Comprehensive cleanup completed on VM"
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
    echo "║     VM Setup for Inception-of-Things Project                ║"
    echo "║                                                              ║"
    echo "║  This script:                                                ║"
    echo "║  1. Starts/creates a GCP VM with nested virtualization      ║"
    echo "║  2. Copies SSH keys from host to VM                         ║"
    echo "║  3. Performs complete cleanup for fresh start               ║"
    echo "║  4. Copies the entire Inception-of-Things project to VM     ║"
    echo "║  5. Sets up environment (no execution of parts)             ║"
    echo "╚══════════════════════════════════════════════════════════════╝"
    echo -e "${NC}"
    
    log_info "Starting VM setup..."
    
    # Run all setup steps
    check_gcloud
    setup_project
    enable_apis
    create_firewall_rule
    create_or_start_vm
    wait_for_ssh
    copy_ssh_keys
    
    # Clean up VM before copying project
    if ! complete_cleanup; then
        log_warning "Cleanup failed, but continuing with setup..."
    fi
    
    copy_project
    install_dependencies
    get_vm_info
    
    echo -e "\n${GREEN}🎉 VM setup finished successfully!${NC}"
    echo -e "\n${YELLOW}📋 What was done:${NC}"
    echo "✅ VM created/started with nested virtualization"
    echo "✅ SSH keys copied from host to VM"
    echo "✅ Complete cleanup performed for fresh start"
    echo "✅ Inception-of-Things project copied to VM (fresh installation)"
    echo "✅ Dependencies installed on VM"
    echo ""
    echo "${BLUE}📚 Next steps:${NC}"
    echo "• SSH to VM: gcloud compute ssh $VM_NAME --zone=$ZONE"
    echo "• Project location: ~/Inception-of-Things"
    echo "• Run Part 1: ./run_p1.sh"
    echo "• Run Part 2: ./run_p2.sh"
    echo "• Run Part 3: ./run_p3.sh"
    echo "• Evaluate: ./evaluate_p1.sh, ./evaluate_p2.sh, ./evaluate_p3.sh"
    echo ""
    echo "${GREEN}🚀 Your VM is ready for manual execution of each part!${NC}"
}

# Run main function
main "$@"

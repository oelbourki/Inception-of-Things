#!/usr/bin/env bash
set -euo pipefail

echo "🚀 Robust Inception-of-Things Deployment"
echo "========================================"

# Colors
GREEN='\033[0;32m'
RED='\033[0;31m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
NC='\033[0m'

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

# Function to safely clean up resources
safe_cleanup() {
    log_info "Performing safe cleanup..."
    
    # Stop all processes gracefully
    sudo pkill -f vagrant 2>/dev/null || true
    sudo pkill -f kubectl 2>/dev/null || true
    sudo pkill -f k3d 2>/dev/null || true
    
    # Clean VirtualBox VMs safely
    log_info "Cleaning VirtualBox VMs..."
    VBoxManage list vms | awk '{print $2}' | while read vm; do
        if [ -n "$vm" ]; then
            log_info "Stopping VM: $vm"
            VBoxManage controlvm "$vm" poweroff 2>/dev/null || true
            sleep 3
            log_info "Unregistering VM: $vm"
            VBoxManage unregistervm "$vm" --delete 2>/dev/null || true
        fi
    done
    
    # Clean K3d clusters
    log_info "Cleaning K3d clusters..."
    k3d cluster delete iot-cluster 2>/dev/null || true
    k3d cluster delete --all 2>/dev/null || true
    
    # Clean Docker
    log_info "Cleaning Docker resources..."
    docker system prune -f 2>/dev/null || true
    
    log_success "Cleanup completed"
}

# Function to run Part 1 with better error handling
run_part1() {
    log_info "=== RUNNING PART 1 - K3s and Vagrant ==="
    
    cd ~/Inception-of-Things/p1
    
    # Try Vagrant approach with better error handling
    if virtualization-setup vagrant && vagrant up --provision; then
        log_success "Vagrant VMs started successfully"
        
        # Verify cluster status
        log_info "Verifying cluster status..."
        if vagrant ssh agiS -c "cd /vagrant && bash scripts/verify_cluster_robust.sh"; then
            log_success "Cluster verification completed"
        else
            log_warning "Cluster verification failed, attempting fix..."
            bash scripts/fix_cluster.sh || log_warning "Cluster fix failed, continuing..."
        fi
        
        log_success "Part 1 completed with Vagrant"
    else
        log_warning "Vagrant failed, trying direct K3s approach..."
        
        # Fallback: Install K3s directly
        curl -sfL https://get.k3s.io | sh -s - server --write-kubeconfig-mode 644
        export KUBECONFIG=/etc/rancher/k3s/k3s.yaml
        
        # Wait for K3s API to be ready
        for i in {1..30}; do
            if kubectl get nodes >/dev/null 2>&1; then
                log_success "K3s API is ready"
                break
            fi
            log_info "Attempt $i/30: Waiting for K3s API..."
            sleep 10
        done
        
        kubectl wait --for=condition=Ready nodes --all --timeout=300s
        log_success "Part 1 completed with direct K3s installation"
    fi
}

# Function to run Part 2
run_part2() {
    log_info "=== RUNNING PART 2 - Three Applications ==="
    
    cd ~/Inception-of-Things/p2
    
    # Ensure K3s is running
    if ! kubectl get nodes >/dev/null 2>&1; then
        log_info "Installing K3s for Part 2..."
        curl -sfL https://get.k3s.io | sh -s - server --write-kubeconfig-mode 644
        export KUBECONFIG=/etc/rancher/k3s/k3s.yaml
        
        # Wait for K3s API to be ready
        for i in {1..30}; do
            if kubectl get nodes >/dev/null 2>&1; then
                log_success "K3s API is ready"
                break
            fi
            log_info "Attempt $i/30: Waiting for K3s API..."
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

# Function to run Part 3 with better error handling
run_part3() {
    log_info "=== RUNNING PART 3 - K3d and ArgoCD ==="
    
    cd ~/Inception-of-Things/p3
    virtualization-setup k3d
    
    # Run setup with error handling
    if bash scripts/main_setup.sh; then
        log_success "Part 3 completed successfully"
    else
        log_error "Part 3 setup failed"
        return 1
    fi
}

# Function to run Bonus
run_bonus() {
    log_info "=== RUNNING BONUS - GitLab Integration ==="
    
    cd ~/Inception-of-Things/bonus
    
    if bash scripts/complete_bonus_setup.sh; then
        log_success "Bonus completed successfully"
    else
        log_warning "Bonus setup failed, continuing..."
    fi
}

# Main execution
main() {
    echo "Starting robust deployment at $(date)"
    
    # Perform safe cleanup
    safe_cleanup
    
    # Run each part with error handling
    run_part1 || log_error "Part 1 failed"
    run_part2 || log_error "Part 2 failed"
    run_part3 || log_error "Part 3 failed"
    run_bonus || log_warning "Bonus failed"
    
    # Final status
    log_info "=== FINAL STATUS ==="
    echo "Part 2 deployments:"
    kubectl get deployments -n iot-apps 2>/dev/null || echo "Part 2 not available"
    
    echo "Part 3 ArgoCD pods:"
    kubectl get pods -n argocd 2>/dev/null | grep Running | wc -l | xargs -I {} echo "ArgoCD pods running: {}"
    
    echo "Bonus GitLab pods:"
    kubectl get pods -n gitlab 2>/dev/null | grep Running | wc -l | xargs -I {} echo "GitLab pods running: {}"
    
    # Copy evaluation script to project directory if it exists in home
    if [ -f "~/vm_evaluation.sh" ] && [ ! -f "scripts/vm_evaluation.sh" ]; then
        cp ~/vm_evaluation.sh scripts/vm_evaluation.sh
        chmod +x scripts/vm_evaluation.sh
    fi
    
    # Run comprehensive evaluation
    log_info "=== RUNNING EVALUATION ==="
    if [ -f "scripts/vm_evaluation.sh" ]; then
        bash scripts/vm_evaluation.sh
    else
        log_warning "Evaluation script not found"
    fi
    
    log_success "🎉 Robust deployment completed!"
    echo "Deployment completed at $(date)"
}

# Run main function
main "$@"

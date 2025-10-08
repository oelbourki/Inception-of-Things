#!/bin/bash

# =============================================================================
# Part 1 - K3s and Vagrant Setup Script
# =============================================================================
# This script runs Part 1 of the Inception-of-Things project:
# - Sets up Vagrant with two VMs (oel-bourS and oel-bourSW)
# - Installs and configures K3s cluster
# - Verifies cluster connectivity
# =============================================================================

set -euo pipefail

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
PURPLE='\033[0;35m'
NC='\033[0m' # No Color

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

# Check if we're in the right directory
check_environment() {
    log_step "Checking environment..."
    
    if [[ ! -d "p1" ]]; then
        log_error "p1 directory not found. Please run this script from the project root."
        exit 1
    fi
    
    if [[ ! -f "p1/Vagrantfile" ]]; then
        log_error "Vagrantfile not found in p1 directory"
        exit 1
    fi
    
    log_success "Environment check passed"
}

# Clean up any existing VMs
cleanup_vms() {
    log_step "Cleaning up existing VMs..."
    
    cd p1
    
    # Destroy existing VMs if they exist
    if vagrant status | grep -q "running"; then
        log_info "Destroying existing VMs..."
        vagrant destroy -f
    fi
    
    # Clean up any leftover files
    rm -f k3s_token
    
    log_success "Cleanup completed"
}

# Start Vagrant VMs
start_vagrant_vms() {
    log_step "Starting Vagrant VMs..."
    
    # Start VMs
    log_info "Starting Vagrant VMs (this may take several minutes)..."
    vagrant up
    
    log_success "Vagrant VMs started successfully"
}

# Verify VM configuration
verify_vm_configuration() {
    log_step "Verifying VM configuration..."
    
    # Check eth1 interface on both VMs
    log_info "Checking eth1 interface on oel-bourS (Server)..."
    vagrant ssh oel-bourS -c "ifconfig eth1" || {
        log_error "eth1 interface not found on oel-bourS"
        exit 1
    }
    
    log_info "Checking eth1 interface on oel-bourSW (ServerWorker)..."
    vagrant ssh oel-bourSW -c "ifconfig eth1" || {
        log_error "eth1 interface not found on oel-bourSW"
        exit 1
    }
    
    # Check hostnames
    log_info "Checking hostnames..."
    SERVER_HOSTNAME=$(vagrant ssh oel-bourS -c "hostname" | tr -d '\r\n')
    WORKER_HOSTNAME=$(vagrant ssh oel-bourSW -c "hostname" | tr -d '\r\n')
    
    log_info "Server hostname: $SERVER_HOSTNAME"
    log_info "Worker hostname: $WORKER_HOSTNAME"
    
    log_success "VM configuration verified"
}

# Verify cluster connectivity
verify_cluster() {
    log_step "Verifying cluster connectivity..."
    
    # Wait for cluster to be ready
    log_info "Waiting for cluster to be ready..."
    for i in {1..30}; do
        if vagrant ssh oel-bourS -c "export KUBECONFIG=/etc/rancher/k3s/k3s.yaml && kubectl get nodes" >/dev/null 2>&1; then
            log_success "Cluster is ready"
            break
        fi
        log_info "Waiting for cluster... (attempt $i/30)"
        sleep 10
    done
    
    # Check nodes
    log_info "Checking cluster nodes..."
    vagrant ssh oel-bourS -c "export KUBECONFIG=/etc/rancher/k3s/k3s.yaml && kubectl get nodes -o wide"
    
    # Verify both nodes are in the cluster
    NODE_COUNT=$(vagrant ssh oel-bourS -c "export KUBECONFIG=/etc/rancher/k3s/k3s.yaml && kubectl get nodes --no-headers | wc -l" | tr -d '\r\n')
    if [[ "$NODE_COUNT" -ne 2 ]]; then
        log_error "Expected 2 nodes in cluster, found $NODE_COUNT"
        exit 1
    fi
    
    # Check if both nodes are ready
    READY_NODES=$(vagrant ssh oel-bourS -c "export KUBECONFIG=/etc/rancher/k3s/k3s.yaml && kubectl get nodes --no-headers | grep Ready | wc -l" | tr -d '\r\n')
    if [[ "$READY_NODES" -ne 2 ]]; then
        log_warning "Not all nodes are ready, waiting..."
        vagrant ssh oel-bourS -c "export KUBECONFIG=/etc/rancher/k3s/k3s.yaml && kubectl wait --for=condition=Ready nodes --all --timeout=300s"
    fi
    
    log_success "Cluster connectivity verified"
}

# Show cluster status
show_cluster_status() {
    log_step "Showing cluster status..."
    
    echo ""
    echo "=== K3s CLUSTER STATUS ==="
    vagrant ssh oel-bourS -c "export KUBECONFIG=/etc/rancher/k3s/k3s.yaml && kubectl get nodes -o wide"
    
    echo ""
    echo "=== SYSTEM PODS ==="
    vagrant ssh oel-bourS -c "export KUBECONFIG=/etc/rancher/k3s/k3s.yaml && kubectl get pods -n kube-system"
    
    echo ""
    echo "=== CLUSTER INFO ==="
    vagrant ssh oel-bourS -c "export KUBECONFIG=/etc/rancher/k3s/k3s.yaml && kubectl cluster-info"
    
    echo ""
    echo "=== VM STATUS ==="
    vagrant status
}

# Main function
main() {
    echo -e "${BLUE}"
    echo "╔══════════════════════════════════════════════════════════════╗"
    echo "║     Part 1 - K3s and Vagrant Setup                         ║"
    echo "║                                                              ║"
    echo "║  This script:                                                ║"
    echo "║  1. Sets up Vagrant with two VMs (oel-bourS and oel-bourSW)          ║"
    echo "║  2. Installs and configures K3s cluster                    ║"
    echo "║  3. Verifies cluster connectivity                          ║"
    echo "╚══════════════════════════════════════════════════════════════╝"
    echo -e "${NC}"
    
    log_info "Starting Part 1 setup..."
    
    # Run all setup steps
    check_environment
    cleanup_vms
    start_vagrant_vms
    verify_vm_configuration
    verify_cluster
    show_cluster_status
    
    echo -e "\n${GREEN}🎉 Part 1 setup completed successfully!${NC}"
    echo -e "\n${YELLOW}📋 What was done:${NC}"
    echo "✅ Vagrant VMs created and started (oel-bourS and oel-bourSW)"
    echo "✅ K3s cluster installed and configured"
    echo "✅ Both VMs connected to the same cluster"
    echo "✅ Cluster connectivity verified"
    echo ""
    echo "${BLUE}📚 Next steps:${NC}"
    echo "• SSH to server: vagrant ssh oel-bourS"
    echo "• SSH to worker: vagrant ssh oel-bourSW"
    echo "• Check cluster: vagrant ssh oel-bourS -c 'export KUBECONFIG=/etc/rancher/k3s/k3s.yaml && kubectl get nodes'"
    echo "• Run evaluation: ./evaluate_p1.sh"
    echo ""
    echo "${GREEN}🚀 Part 1 is ready for evaluation!${NC}"
}

# Run main function
main "$@"
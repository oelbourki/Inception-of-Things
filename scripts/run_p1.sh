#!/bin/bash

# =============================================================================
# Part 1 - K3s and Vagrant Setup Script
# =============================================================================
# This script runs Part 1 of the Inception-of-Things project:
# - Sets up Vagrant with two VMs (Server and ServerWorker)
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


# Setup virtualization environment
setup_virtualization() {
    log_step "Setting up virtualization environment..."
    
    # Install VirtualBox if not present
    if ! command -v VBoxManage &> /dev/null; then
        log_info "Installing VirtualBox..."
        sudo apt-get update
        sudo apt-get install -y virtualbox virtualbox-ext-pack
    fi
    
    # Install Vagrant if not present
    if ! command -v vagrant &> /dev/null; then
        log_info "Installing Vagrant..."
        wget -O- https://apt.releases.hashicorp.com/gpg | gpg --dearmor | sudo tee /usr/share/keyrings/hashicorp-archive-keyring.gpg
        echo "deb [signed-by=/usr/share/keyrings/hashicorp-archive-keyring.gpg] https://apt.releases.hashicorp.com $(lsb_release -cs) main" | sudo tee /etc/apt/sources.list.d/hashicorp.list
        sudo apt-get update
        sudo apt-get install -y vagrant
    fi
    
    # Install kubectl if not present
    if ! command -v kubectl &> /dev/null; then
        log_info "Installing kubectl..."
        curl -LO "https://dl.k8s.io/release/$(curl -L -s https://dl.k8s.io/release/stable.txt)/bin/linux/amd64/kubectl"
        sudo install -o root -g root -m 0755 kubectl /usr/local/bin/kubectl
        rm kubectl
    fi
    
    log_success "Virtualization environment ready"
}

# Start Vagrant VMs
start_vagrant_vms() {
    log_step "Starting Vagrant VMs..."
    
    cd p1
    
    # Check Vagrantfile content
    log_info "Checking Vagrantfile configuration..."
    if ! grep -q "agiS" Vagrantfile; then
        log_error "Vagrantfile must contain a VM named 'agiS' (Server)"
        exit 1
    fi
    
    if ! grep -q "agiSW" Vagrantfile; then
        log_error "Vagrantfile must contain a VM named 'agiSW' (ServerWorker)"
        exit 1
    fi
    
    # Start VMs
    log_info "Starting Vagrant VMs (this may take several minutes)..."
    vagrant up
    
    log_success "Vagrant VMs started successfully"
}

# Verify VM configuration
verify_vm_configuration() {
    log_step "Verifying VM configuration..."
    
    # Check eth1 interface on both VMs
    log_info "Checking eth1 interface on agiS (Server)..."
    vagrant ssh agiS -c "ifconfig eth1" || {
        log_error "eth1 interface not found on agiS"
        exit 1
    }
    
    log_info "Checking eth1 interface on agiSW (ServerWorker)..."
    vagrant ssh agiSW -c "ifconfig eth1" || {
        log_error "eth1 interface not found on agiSW"
        exit 1
    }
    
    # Check hostnames
    log_info "Checking hostnames..."
    SERVER_HOSTNAME=$(vagrant ssh agiS -c "hostname" | tr -d '\r\n')
    WORKER_HOSTNAME=$(vagrant ssh agiSW -c "hostname" | tr -d '\r\n')
    
    log_info "Server hostname: $SERVER_HOSTNAME"
    log_info "Worker hostname: $WORKER_HOSTNAME"
    
    log_success "VM configuration verified"
}

# Setup K3s cluster
setup_k3s_cluster() {
    log_step "Setting up K3s cluster..."
    
    # Install K3s on server
    log_info "Installing K3s on server (agiS)..."
    vagrant ssh agiS -c "
        curl -sfL https://get.k3s.io | sh -s - server --write-kubeconfig-mode 644 --disable traefik
        sudo systemctl enable k3s
        sudo systemctl start k3s
    "
    
    # Get server token
    log_info "Getting server token..."
    SERVER_TOKEN=$(vagrant ssh agiS -c "sudo cat /var/lib/rancher/k3s/server/node-token" | tr -d '\r\n')
    SERVER_IP=$(vagrant ssh agiS -c "ip route get 1 | awk '{print \$7; exit}'" | tr -d '\r\n')
    
    log_info "Server IP: $SERVER_IP"
    log_info "Server Token: ${SERVER_TOKEN:0:20}..."
    
    # Install K3s on worker
    log_info "Installing K3s on worker (agiSW)..."
    vagrant ssh agiSW -c "
        curl -sfL https://get.k3s.io | sh -s - agent --server https://$SERVER_IP:6443 --token $SERVER_TOKEN
        sudo systemctl enable k3s-agent
        sudo systemctl start k3s-agent
    "
    
    log_success "K3s cluster setup completed"
}

# Verify cluster connectivity
verify_cluster() {
    log_step "Verifying cluster connectivity..."
    
    # Wait for cluster to be ready
    log_info "Waiting for cluster to be ready..."
    for i in {1..30}; do
        if vagrant ssh agiS -c "export KUBECONFIG=/etc/rancher/k3s/k3s.yaml && kubectl get nodes" >/dev/null 2>&1; then
            log_success "Cluster is ready"
            break
        fi
        log_info "Waiting for cluster... (attempt $i/30)"
        sleep 10
    done
    
    # Check nodes
    log_info "Checking cluster nodes..."
    vagrant ssh agiS -c "export KUBECONFIG=/etc/rancher/k3s/k3s.yaml && kubectl get nodes -o wide"
    
    # Verify both nodes are in the cluster
    NODE_COUNT=$(vagrant ssh agiS -c "export KUBECONFIG=/etc/rancher/k3s/k3s.yaml && kubectl get nodes --no-headers | wc -l" | tr -d '\r\n')
    if [[ "$NODE_COUNT" -ne 2 ]]; then
        log_error "Expected 2 nodes in cluster, found $NODE_COUNT"
        exit 1
    fi
    
    # Check if worker node is ready
    WORKER_READY=$(vagrant ssh agiS -c "export KUBECONFIG=/etc/rancher/k3s/k3s.yaml && kubectl get nodes | grep agiSW | grep Ready" | wc -l | tr -d '\r\n')
    if [[ "$WORKER_READY" -eq 0 ]]; then
        log_warning "Worker node not ready, waiting..."
        vagrant ssh agiS -c "export KUBECONFIG=/etc/rancher/k3s/k3s.yaml && kubectl wait --for=condition=Ready nodes --all --timeout=300s"
    fi
    
    log_success "Cluster connectivity verified"
}

# Show cluster status
show_cluster_status() {
    log_step "Showing cluster status..."
    
    echo ""
    echo "=== K3s CLUSTER STATUS ==="
    vagrant ssh agiS -c "export KUBECONFIG=/etc/rancher/k3s/k3s.yaml && kubectl get nodes -o wide"
    
    echo ""
    echo "=== SYSTEM PODS ==="
    vagrant ssh agiS -c "export KUBECONFIG=/etc/rancher/k3s/k3s.yaml && kubectl get pods -n kube-system"
    
    echo ""
    echo "=== CLUSTER INFO ==="
    vagrant ssh agiS -c "export KUBECONFIG=/etc/rancher/k3s/k3s.yaml && kubectl cluster-info"
    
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
    echo "║  1. Sets up Vagrant with two VMs (agiS and agiSW)          ║"
    echo "║  2. Installs and configures K3s cluster                    ║"
    echo "║  3. Verifies cluster connectivity                          ║"
    echo "╚══════════════════════════════════════════════════════════════╝"
    echo -e "${NC}"
    
    log_info "Starting Part 1 setup..."
    
    # Run all setup steps
    check_environment
    setup_virtualization
    start_vagrant_vms
    verify_vm_configuration
    setup_k3s_cluster
    verify_cluster
    show_cluster_status
    
    echo -e "\n${GREEN}🎉 Part 1 setup completed successfully!${NC}"
    echo -e "\n${YELLOW}📋 What was done:${NC}"
    echo "✅ Vagrant VMs created and started (agiS and agiSW)"
    echo "✅ K3s cluster installed and configured"
    echo "✅ Both VMs connected to the same cluster"
    echo "✅ Cluster connectivity verified"
    echo ""
    echo "${BLUE}📚 Next steps:${NC}"
    echo "• SSH to server: vagrant ssh agiS"
    echo "• SSH to worker: vagrant ssh agiSW"
    echo "• Check cluster: vagrant ssh agiS -c 'export KUBECONFIG=/etc/rancher/k3s/k3s.yaml && kubectl get nodes'"
    echo "• Run evaluation: ./evaluate_p1.sh"
    echo ""
    echo "${GREEN}🚀 Part 1 is ready for evaluation!${NC}"
}

# Run main function
main "$@"

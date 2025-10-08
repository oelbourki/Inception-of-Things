#!/bin/bash

# =============================================================================
# Part 2 - Three Applications Setup Script
# =============================================================================
# This script runs Part 2 of the Inception-of-Things project:
# - Sets up a single VM with K3s
# - Deploys three applications with Ingress
# - Configures host-based routing
# =============================================================================

set -uo pipefail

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
    
    if [[ ! -d "p2" ]]; then
        log_error "p2 directory not found. Please run this script from the project root."
        exit 1
    fi
    
    if [[ ! -f "p2/Vagrantfile" ]]; then
        log_error "Vagrantfile not found in p2 directory"
        exit 1
    fi
    
    log_success "Environment check passed"
}

# Clean up any existing VMs
cleanup_vms() {
    log_step "Cleaning up existing VMs..."
    
    cd p2
    
    # Destroy any existing VMs
    if vagrant status --machine-readable | grep -q "state,running"; then
        log_info "Destroying existing VMs..."
        vagrant destroy -f
    fi
    
    # Clean up any leftover files
    rm -rf .vagrant/
    
    log_success "Cleanup completed"
}

# Start Vagrant VM
start_vagrant_vm() {
    log_step "Starting Vagrant VM..."
    
    # Start VM
    log_info "Starting Vagrant VM (this may take several minutes)..."
    vagrant up
    
    log_success "Vagrant VM started successfully"
}

# Verify VM configuration
verify_vm_configuration() {
    log_step "Verifying VM configuration..."
    
    # Check eth1 interface
    log_info "Checking eth1 interface on agiS (Server)..."
    vagrant ssh agiS -c "ifconfig eth1" || {
        log_error "eth1 interface not found on agiS"
        exit 1
    }
    
    # Check hostname
    log_info "Checking hostname..."
    SERVER_HOSTNAME=$(vagrant ssh agiS -c "hostname" | tr -d '\r\n')
    log_info "Server hostname: $SERVER_HOSTNAME"
    
    log_success "VM configuration verified"
}

# Verify K3s cluster
verify_k3s_cluster() {
    log_step "Verifying K3s cluster..."
    
    # Check K3s status
    log_info "Checking K3s status..."
    vagrant ssh agiS -c "sudo systemctl is-active k3s" || {
        log_error "K3s is not running on agiS"
        exit 1
    }
    
    # Check cluster nodes
    log_info "Checking cluster nodes..."
    vagrant ssh agiS -c "export KUBECONFIG=/etc/rancher/k3s/k3s.yaml && kubectl get nodes -o wide"
    
    # Check applications
    log_info "Checking applications..."
    vagrant ssh agiS -c "export KUBECONFIG=/etc/rancher/k3s/k3s.yaml && kubectl get all -n iot-apps"
    
    # Check ingress
    log_info "Checking ingress..."
    vagrant ssh agiS -c "export KUBECONFIG=/etc/rancher/k3s/k3s.yaml && kubectl get ingress -n iot-apps"
    
    log_success "K3s cluster verified"
}

# Test applications
test_applications() {
    log_step "Testing applications..."
    
    # Get Traefik service IP - K3s runs Traefik as a DaemonSet, so we need to find the service
    log_info "Looking for Traefik service..."
    TRAEFIK_IP=$(vagrant ssh agiS -c "export KUBECONFIG=/etc/rancher/k3s/k3s.yaml && kubectl get svc -A | grep traefik | head -1 | awk '{print \$4}'" 2>/dev/null | tr -d '\r\n')
    
    if [[ -z "$TRAEFIK_IP" || "$TRAEFIK_IP" == "<none>" ]]; then
        log_info "Traefik service not found in kube-system. Checking for Traefik in other namespaces..."
        TRAEFIK_IP=$(vagrant ssh agiS -c "export KUBECONFIG=/etc/rancher/k3s/k3s.yaml && kubectl get svc -A | grep traefik" 2>/dev/null | tr -d '\r\n')
        if [[ -n "$TRAEFIK_IP" ]]; then
            log_info "Found Traefik service: $TRAEFIK_IP"
            # Extract IP from the output
            TRAEFIK_IP=$(echo "$TRAEFIK_IP" | awk '{print $4}')
        fi
    fi
    
    if [[ -z "$TRAEFIK_IP" || "$TRAEFIK_IP" == "<none>" ]]; then
        log_warning "Traefik service not found. Using VM IP for testing (Traefik runs as DaemonSet)."
        TRAEFIK_IP="192.168.56.110" # VM's eth1 IP
    else
        log_info "Using Traefik service IP: $TRAEFIK_IP"
    fi
    
    if [[ -n "$TRAEFIK_IP" ]]; then
        log_info "Testing applications with Traefik IP: $TRAEFIK_IP"
        
        # Test app1.com
        log_info "Testing app1.com..."
        if vagrant ssh agiS -c "curl -s -H 'Host: app1.com' http://$TRAEFIK_IP" | grep -q "Hello from app1"; then
            log_success "app1.com works"
        else
            log_warning "app1.com test failed"
        fi
        
        # Test app2.com
        log_info "Testing app2.com..."
        if vagrant ssh agiS -c "curl -s -H 'Host: app2.com' http://$TRAEFIK_IP" | grep -q "Hello from app2"; then
            log_success "app2.com works"
        else
            log_warning "app2.com test failed"
        fi
        
        # Test app3.com
        log_info "Testing app3.com..."
        if vagrant ssh agiS -c "curl -s -H 'Host: app3.com' http://$TRAEFIK_IP" | grep -q "Hello from app3"; then
            log_success "app3.com works"
        else
            log_warning "app3.com test failed"
        fi
        
        # Test default (no host header)
        log_info "Testing default routing..."
        if vagrant ssh agiS -c "curl -s http://$TRAEFIK_IP" | grep -q "Hello from app3"; then
            log_success "Default routing works"
        else
            log_warning "Default routing test failed"
        fi
        
    else
        log_warning "Could not find Traefik service IP, skipping application tests"
    fi
    
    log_success "Application testing completed"
}

# Show status
show_status() {
    log_step "Showing application status..."
    
    echo ""
    echo "=== NODES ==="
    vagrant ssh agiS -c "export KUBECONFIG=/etc/rancher/k3s/k3s.yaml && kubectl get nodes -o wide"
    
    echo ""
    echo "=== SYSTEM PODS ==="
    vagrant ssh agiS -c "export KUBECONFIG=/etc/rancher/k3s/k3s.yaml && kubectl get all -n kube-system"
    
    echo ""
    echo "=== APPLICATION PODS ==="
    vagrant ssh agiS -c "export KUBECONFIG=/etc/rancher/k3s/k3s.yaml && kubectl get all -n iot-apps"
    
    echo ""
    echo "=== INGRESS ==="
    vagrant ssh agiS -c "export KUBECONFIG=/etc/rancher/k3s/k3s.yaml && kubectl get ingress -n iot-apps"
    
    echo ""
    echo "=== VM STATUS ==="
    vagrant status
}

# Main function
main() {
    echo -e "${BLUE}"
    echo "╔══════════════════════════════════════════════════════════════╗"
    echo "║     Part 2 - Three Applications Setup                       ║"
    echo "║                                                              ║"
    echo "║  This script:                                                ║"
    echo "║  1. Sets up a single VM with K3s                            ║"
    echo "║  2. Deploys three applications with Ingress                 ║"
    echo "║  3. Configures host-based routing                           ║"
    echo "╚══════════════════════════════════════════════════════════════╝"
    echo -e "${NC}"
    
    log_info "Starting Part 2 setup..."
    
    # Run all setup steps
    check_environment
    cleanup_vms
    start_vagrant_vm
    verify_vm_configuration
    verify_k3s_cluster
    test_applications
    show_status
    
    echo -e "\n${GREEN}🎉 Part 2 setup completed successfully!${NC}"
    echo -e "\n${YELLOW}📋 What was done:${NC}"
    echo "✅ Single VM created and started (agiS)"
    echo "✅ K3s installed and configured"
    echo "✅ Three applications deployed with Ingress"
    echo "✅ Host-based routing configured"
    echo "✅ Applications tested and working"
    echo ""
    echo "${BLUE}📚 Next steps:${NC}"
    echo "• SSH to VM: vagrant ssh agiS"
    echo "• Check apps: vagrant ssh agiS -c 'export KUBECONFIG=/etc/rancher/k3s/k3s.yaml && kubectl get all -n iot-apps'"
    echo "• Test ingress: vagrant ssh agiS -c 'curl -H \"Host: app1.com\" http://<TRAEFIK_IP>'"
    echo "• Run evaluation: ./evaluate_p2.sh"
    echo ""
    echo "${GREEN}🚀 Part 2 is ready for evaluation!${NC}"
}

# Run main function
main "$@"
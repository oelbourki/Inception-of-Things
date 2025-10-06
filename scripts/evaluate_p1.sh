#!/bin/bash

# =============================================================================
# Part 1 Evaluation Script
# =============================================================================
# This script evaluates Part 1 based on the correction requirements:
# - Vagrantfile configuration
# - VM setup and connectivity
# - K3s cluster functionality
# =============================================================================

set -euo pipefail

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
PURPLE='\033[0;35m'
NC='\033[0m' # No Color

# Evaluation counters
PASSED=0
FAILED=0
TOTAL=0

# Logging functions
log_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

log_success() {
    echo -e "${GREEN}[PASS]${NC} $1"
    ((PASSED++))
}

log_fail() {
    echo -e "${RED}[FAIL]${NC} $1"
    ((FAILED++))
}

log_warning() {
    echo -e "${YELLOW}[WARN]${NC} $1"
}

log_step() {
    echo -e "${PURPLE}[STEP]${NC} $1"
    ((TOTAL++))
}

# Test functions
test_vagrantfile_exists() {
    log_step "Testing Vagrantfile exists in p1 folder"
    
    if [[ -f "p1/Vagrantfile" ]]; then
        log_success "Vagrantfile found in p1 folder"
    else
        log_fail "Vagrantfile not found in p1 folder"
    fi
}

test_vagrantfile_content() {
    log_step "Testing Vagrantfile content"
    
    if [[ ! -f "p1/Vagrantfile" ]]; then
        log_fail "Vagrantfile not found, skipping content test"
        return
    fi
    
    # Check for two VMs
    VM_COUNT=$(grep -c "config.vm.define" p1/Vagrantfile || echo "0")
    if [[ "$VM_COUNT" -eq 2 ]]; then
        log_success "Vagrantfile contains 2 VMs"
    else
        log_fail "Vagrantfile should contain 2 VMs, found $VM_COUNT"
    fi
    
    # Check for agiS VM
    if grep -q "agiS" p1/Vagrantfile; then
        log_success "Vagrantfile contains agiS (Server) VM"
    else
        log_fail "Vagrantfile missing agiS (Server) VM"
    fi
    
    # Check for agiSW VM
    if grep -q "agiSW" p1/Vagrantfile; then
        log_success "Vagrantfile contains agiSW (ServerWorker) VM"
    else
        log_fail "Vagrantfile missing agiSW (ServerWorker) VM"
    fi
    
    # Check for eth1 interface
    if grep -q "eth1" p1/Vagrantfile; then
        log_success "Vagrantfile contains eth1 interface configuration"
    else
        log_fail "Vagrantfile missing eth1 interface configuration"
    fi
}

test_vm_connectivity() {
    log_step "Testing VM connectivity"
    
    # Check if VMs are running
    if vagrant status --machine-readable | grep -q "state,running"; then
        log_success "VMs are running"
    else
        log_fail "VMs are not running"
        return
    fi
    
    # Test SSH to agiS
    if vagrant ssh agiS -c "echo 'SSH test successful'" >/dev/null 2>&1; then
        log_success "SSH to agiS (Server) works"
    else
        log_fail "SSH to agiS (Server) failed"
    fi
    
    # Test SSH to agiSW
    if vagrant ssh agiSW -c "echo 'SSH test successful'" >/dev/null 2>&1; then
        log_success "SSH to agiSW (ServerWorker) works"
    else
        log_fail "SSH to agiSW (ServerWorker) failed"
    fi
}

test_eth1_interfaces() {
    log_step "Testing eth1 interfaces"
    
    # Check eth1 on agiS
    if vagrant ssh agiS -c "ifconfig eth1" >/dev/null 2>&1; then
        log_success "eth1 interface exists on agiS"
        
        # Get IP address
        ETH1_IP=$(vagrant ssh agiS -c "ifconfig eth1 | grep 'inet ' | awk '{print \$2}'" | tr -d '\r\n')
        if [[ -n "$ETH1_IP" ]]; then
            log_success "eth1 IP on agiS: $ETH1_IP"
        else
            log_fail "eth1 has no IP address on agiS"
        fi
    else
        log_fail "eth1 interface not found on agiS"
    fi
    
    # Check eth1 on agiSW
    if vagrant ssh agiSW -c "ifconfig eth1" >/dev/null 2>&1; then
        log_success "eth1 interface exists on agiSW"
        
        # Get IP address
        ETH1_IP=$(vagrant ssh agiSW -c "ifconfig eth1 | grep 'inet ' | awk '{print \$2}'" | tr -d '\r\n')
        if [[ -n "$ETH1_IP" ]]; then
            log_success "eth1 IP on agiSW: $ETH1_IP"
        else
            log_fail "eth1 has no IP address on agiSW"
        fi
    else
        log_fail "eth1 interface not found on agiSW"
    fi
}

test_hostnames() {
    log_step "Testing hostnames"
    
    # Check agiS hostname
    AGIS_HOSTNAME=$(vagrant ssh agiS -c "hostname" | tr -d '\r\n')
    if [[ -n "$AGIS_HOSTNAME" ]]; then
        log_success "agiS hostname: $AGIS_HOSTNAME"
    else
        log_fail "Could not get agiS hostname"
    fi
    
    # Check agiSW hostname
    AGISW_HOSTNAME=$(vagrant ssh agiSW -c "hostname" | tr -d '\r\n')
    if [[ -n "$AGISW_HOSTNAME" ]]; then
        log_success "agiSW hostname: $AGISW_HOSTNAME"
    else
        log_fail "Could not get agiSW hostname"
    fi
}

test_k3s_installation() {
    log_step "Testing K3s installation"
    
    # Check K3s on agiS
    if vagrant ssh agiS -c "systemctl is-active k3s" >/dev/null 2>&1; then
        log_success "K3s is running on agiS"
    else
        log_fail "K3s is not running on agiS"
    fi
    
    # Check K3s on agiSW
    if vagrant ssh agiSW -c "systemctl is-active k3s-agent" >/dev/null 2>&1; then
        log_success "K3s agent is running on agiSW"
    else
        log_fail "K3s agent is not running on agiSW"
    fi
}

test_cluster_connectivity() {
    log_step "Testing cluster connectivity"
    
    # Check kubectl access
    if vagrant ssh agiS -c "export KUBECONFIG=/etc/rancher/k3s/k3s.yaml && kubectl get nodes" >/dev/null 2>&1; then
        log_success "kubectl access works on agiS"
    else
        log_fail "kubectl access failed on agiS"
        return
    fi
    
    # Check node count
    NODE_COUNT=$(vagrant ssh agiS -c "export KUBECONFIG=/etc/rancher/k3s/k3s.yaml && kubectl get nodes --no-headers | wc -l" | tr -d '\r\n')
    if [[ "$NODE_COUNT" -eq 2 ]]; then
        log_success "Cluster has 2 nodes as expected"
    else
        log_fail "Cluster should have 2 nodes, found $NODE_COUNT"
    fi
    
    # Check if both nodes are in the cluster
    if vagrant ssh agiS -c "export KUBECONFIG=/etc/rancher/k3s/k3s.yaml && kubectl get nodes | grep -q agiS" >/dev/null 2>&1; then
        log_success "agiS node is in the cluster"
    else
        log_fail "agiS node not found in cluster"
    fi
    
    if vagrant ssh agiS -c "export KUBECONFIG=/etc/rancher/k3s/k3s.yaml && kubectl get nodes | grep -q agiSW" >/dev/null 2>&1; then
        log_success "agiSW node is in the cluster"
    else
        log_fail "agiSW node not found in cluster"
    fi
}

test_cluster_status() {
    log_step "Testing cluster status"
    
    # Get detailed node information
    log_info "Cluster nodes:"
    vagrant ssh agiS -c "export KUBECONFIG=/etc/rancher/k3s/k3s.yaml && kubectl get nodes -o wide"
    
    # Check node status
    READY_NODES=$(vagrant ssh agiS -c "export KUBECONFIG=/etc/rancher/k3s/k3s.yaml && kubectl get nodes | grep Ready | wc -l" | tr -d '\r\n')
    if [[ "$READY_NODES" -eq 2 ]]; then
        log_success "Both nodes are in Ready state"
    else
        log_fail "Expected 2 Ready nodes, found $READY_NODES"
    fi
}

# Main evaluation function
main() {
    echo -e "${BLUE}"
    echo "╔══════════════════════════════════════════════════════════════╗"
    echo "║     Part 1 Evaluation - K3s and Vagrant                    ║"
    echo "║                                                              ║"
    echo "║  This script evaluates:                                      ║"
    echo "║  - Vagrantfile configuration                                 ║"
    echo "║  - VM setup and connectivity                                 ║"
    echo "║  - K3s cluster functionality                                 ║"
    echo "╚══════════════════════════════════════════════════════════════╝"
    echo -e "${NC}"
    
    log_info "Starting Part 1 evaluation..."
    
    # Change to p1 directory
    cd p1
    
    # Run all tests
    test_vagrantfile_exists
    test_vagrantfile_content
    test_vm_connectivity
    test_eth1_interfaces
    test_hostnames
    test_k3s_installation
    test_cluster_connectivity
    test_cluster_status
    
    # Show results
    echo ""
    echo "╔══════════════════════════════════════════════════════════════╗"
    echo "║                    EVALUATION RESULTS                       ║"
    echo "╚══════════════════════════════════════════════════════════════╝"
    echo -e "${GREEN}Passed: $PASSED${NC}"
    echo -e "${RED}Failed: $FAILED${NC}"
    echo -e "${BLUE}Total:  $TOTAL${NC}"
    
    if [[ $FAILED -eq 0 ]]; then
        echo -e "\n${GREEN}🎉 All tests passed! Part 1 is ready for evaluation.${NC}"
        exit 0
    else
        echo -e "\n${RED}❌ Some tests failed. Please fix the issues before evaluation.${NC}"
        exit 1
    fi
}

# Run main function
main "$@"

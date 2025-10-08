#!/bin/bash

# =============================================================================
# Part 1 Evaluation - K3s and Vagrant
# =============================================================================
# This script evaluates Part 1 according to the correction requirements:
# - Vagrantfile configuration and content
# - VM setup and connectivity
# - K3s cluster functionality
# =============================================================================

set -uo pipefail

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
PURPLE='\033[0;35m'
NC='\033[0m' # No Color

# Counters
PASSED=0
FAILED=0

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
}

# Check if we're in the right directory
check_environment() {
    log_step "Checking environment..."
    
    if [[ ! -d "p1" ]]; then
        log_fail "p1 directory not found. Please run this script from the project root."
        exit 1
    fi
    
    log_success "Environment check passed"
}

# Part 1 - Configuration Tests
test_vagrantfile_exists() {
    log_step "Testing Vagrantfile exists in p1 folder"
    
    if [[ -f "p1/Vagrantfile" ]]; then
        log_success "Vagrantfile present in p1 folder"
    else
        log_fail "Vagrantfile not found in p1 folder"
        return 1
    fi
}

test_vagrantfile_content() {
    log_step "Checking Vagrantfile content"
    
    local vagrantfile="p1/Vagrantfile"
    
    # Check for basic Vagrant structure
    if grep -q "Vagrant.configure" "$vagrantfile"; then
        log_success "Vagrantfile has proper structure"
    else
        log_fail "Vagrantfile missing proper Vagrant.configure structure"
        return 1
    fi
    
    # Check for Ubuntu box
    if grep -q "ubuntu/jammy64" "$vagrantfile"; then
        log_success "Using latest stable Ubuntu (jammy64)"
    else
        log_fail "Not using latest stable Ubuntu distribution"
        return 1
    fi
}

test_two_vms() {
    log_step "Checking for two virtual machines"
    
    local vagrantfile="p1/Vagrantfile"
    local vm_count=$(grep -c "config.vm.define" "$vagrantfile" || echo "0")
    
    if [[ "$vm_count" -eq 2 ]]; then
        log_success "Found 2 virtual machines in Vagrantfile"
    else
        log_fail "Expected 2 VMs, found $vm_count"
        return 1
    fi
}

test_vm_names() {
    log_step "Checking VM naming convention"
    
    local vagrantfile="p1/Vagrantfile"
    
    # Check for oel-bourS (Server)
    if grep -q "oel-bourS" "$vagrantfile"; then
        log_success "Found oel-bourS (Server) VM"
    else
        log_fail "Missing oel-bourS (Server) VM"
        return 1
    fi
    
    # Check for oel-bourSW (ServerWorker)
    if grep -q "oel-bourSW" "$vagrantfile"; then
        log_success "Found oel-bourSW (ServerWorker) VM"
    else
        log_fail "Missing oel-bourSW (ServerWorker) VM"
        return 1
    fi
}

test_network_configuration() {
    log_step "Checking network configuration"
    
    local vagrantfile="p1/Vagrantfile"
    
    # Check for private network configuration
    if grep -q "private_network" "$vagrantfile"; then
        log_success "Private network configured"
    else
        log_fail "Private network not configured"
        return 1
    fi
    
    # Check for correct IP addresses
    if grep -q "192.168.56.110" "$vagrantfile"; then
        log_success "Server IP 192.168.56.110 configured"
    else
        log_fail "Server IP 192.168.56.110 not found"
        return 1
    fi
    
    if grep -q "192.168.56.111" "$vagrantfile"; then
        log_success "Worker IP 192.168.56.111 configured"
    else
        log_fail "Worker IP 192.168.56.111 not found"
        return 1
    fi
}

# Part 1 - Usage Tests
test_vm_status() {
    log_step "Checking VM status"
    
    cd p1
    
    # Check if VMs are running
    if vagrant status | grep -q "running"; then
        log_success "VMs are running"
    else
        log_fail "VMs are not running. Please run: ./scripts/run_p1.sh"
        cd ..
        return 1
    fi
    
    cd ..
}

test_ssh_access() {
    log_step "Testing SSH access to both VMs"
    
    cd p1
    
    # Test SSH to oel-bourS
    if vagrant ssh oel-bourS -c "echo 'SSH test successful'" >/dev/null 2>&1; then
        log_success "SSH access to oel-bourS working"
    else
        log_fail "SSH access to oel-bourS failed"
        cd ..
        return 1
    fi
    
    # Test SSH to oel-bourSW
    if vagrant ssh oel-bourSW -c "echo 'SSH test successful'" >/dev/null 2>&1; then
        log_success "SSH access to oel-bourSW working"
    else
        log_fail "SSH access to oel-bourSW failed"
        cd ..
        return 1
    fi
    
    cd ..
}

test_eth1_interfaces() {
    log_step "Testing eth1 interfaces"
    
    cd p1
    
    # Check eth1 on oel-bourS
    if vagrant ssh oel-bourS -c "ifconfig eth1" >/dev/null 2>&1; then
        log_success "eth1 interface exists on oel-bourS"
        
        # Get IP address
        ETH1_IP=$(vagrant ssh oel-bourS -c "ifconfig eth1 | grep 'inet ' | awk '{print \$2}'" | tr -d '\r\n')
        if [[ "$ETH1_IP" == "192.168.56.110" ]]; then
            log_success "eth1 IP on oel-bourS: $ETH1_IP (correct)"
        else
            log_fail "eth1 IP on oel-bourS: $ETH1_IP (expected: 192.168.56.110)"
        fi
    else
        log_fail "eth1 interface not found on oel-bourS"
        cd ..
        return 1
    fi
    
    # Check eth1 on oel-bourSW
    if vagrant ssh oel-bourSW -c "ifconfig eth1" >/dev/null 2>&1; then
        log_success "eth1 interface exists on oel-bourSW"
        
        # Get IP address
        ETH1_IP=$(vagrant ssh oel-bourSW -c "ifconfig eth1 | grep 'inet ' | awk '{print \$2}'" | tr -d '\r\n')
        if [[ "$ETH1_IP" == "192.168.56.111" ]]; then
            log_success "eth1 IP on oel-bourSW: $ETH1_IP (correct)"
        else
            log_fail "eth1 IP on oel-bourSW: $ETH1_IP (expected: 192.168.56.111)"
        fi
    else
        log_fail "eth1 interface not found on oel-bourSW"
        cd ..
        return 1
    fi
    
    cd ..
}

test_hostnames() {
    log_step "Testing hostnames"
    
    cd p1
    
    # Check oel-bourS hostname
    HOSTNAME_S=$(vagrant ssh oel-bourS -c "hostname" | tr -d '\r\n')
    if [[ "$HOSTNAME_S" == "oel-bourS" ]]; then
        log_success "oel-bourS hostname: $HOSTNAME_S (correct)"
    else
        log_fail "oel-bourS hostname: $HOSTNAME_S (expected: oel-bourS)"
    fi
    
    # Check oel-bourSW hostname
    HOSTNAME_SW=$(vagrant ssh oel-bourSW -c "hostname" | tr -d '\r\n')
    if [[ "$HOSTNAME_SW" == "oel-bourSW" ]]; then
        log_success "oel-bourSW hostname: $HOSTNAME_SW (correct)"
    else
        log_fail "oel-bourSW hostname: $HOSTNAME_SW (expected: oel-bourSW)"
    fi
    
    cd ..
}

test_k3s_installation() {
    log_step "Testing K3s installation"
    
    cd p1
    
    # Check K3s on oel-bourS (server)
    if vagrant ssh oel-bourS -c "systemctl is-active k3s" >/dev/null 2>&1; then
        log_success "K3s server running on oel-bourS"
    else
        log_fail "K3s server not running on oel-bourS"
        cd ..
        return 1
    fi
    
    # Check K3s on oel-bourSW (agent)
    if vagrant ssh oel-bourSW -c "systemctl is-active k3s-agent" >/dev/null 2>&1; then
        log_success "K3s agent running on oel-bourSW"
    else
        log_fail "K3s agent not running on oel-bourSW"
        cd ..
        return 1
    fi
    
    cd ..
}

test_k3s_cluster() {
    log_step "Testing K3s cluster connectivity"
    
    cd p1
    
    # Test kubectl access
    if vagrant ssh oel-bourS -c "export KUBECONFIG=/etc/rancher/k3s/k3s.yaml && kubectl get nodes" >/dev/null 2>&1; then
        log_success "kubectl access working on oel-bourS"
    else
        log_fail "kubectl access failed on oel-bourS"
        cd ..
        return 1
    fi
    
    # Get cluster nodes
    log_info "Getting cluster nodes..."
    vagrant ssh oel-bourS -c "export KUBECONFIG=/etc/rancher/k3s/k3s.yaml && kubectl get nodes -o wide"
    
    # Check node count
    NODE_COUNT=$(vagrant ssh oel-bourS -c "export KUBECONFIG=/etc/rancher/k3s/k3s.yaml && kubectl get nodes --no-headers | wc -l" | tr -d '\r\n')
    if [[ "$NODE_COUNT" -eq 2 ]]; then
        log_success "Cluster has 2 nodes (expected)"
    else
        log_fail "Cluster has $NODE_COUNT nodes (expected: 2)"
    fi
    
    # Check if both nodes are Ready
    READY_NODES=$(vagrant ssh oel-bourS -c "export KUBECONFIG=/etc/rancher/k3s/k3s.yaml && kubectl get nodes --no-headers | grep Ready | wc -l" | tr -d '\r\n')
    if [[ "$READY_NODES" -eq 2 ]]; then
        log_success "Both nodes are in Ready state"
    else
        log_fail "Only $READY_NODES nodes are Ready (expected: 2)"
    fi
    
    # Check node names
    if vagrant ssh oel-bourS -c "export KUBECONFIG=/etc/rancher/k3s/k3s.yaml && kubectl get nodes --no-headers" | grep -q "oel-bours"; then
        log_success "oel-bourS node found in cluster"
    else
        log_fail "oel-bourS node not found in cluster"
    fi
    
    if vagrant ssh oel-bourS -c "export KUBECONFIG=/etc/rancher/k3s/k3s.yaml && kubectl get nodes --no-headers" | grep -q "oel-boursw"; then
        log_success "oel-bourSW node found in cluster"
    else
        log_fail "oel-bourSW node not found in cluster"
    fi
    
    cd ..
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
    echo ""
    
    # Part 1 - Configuration Tests
    echo -e "${PURPLE}=== PART 1 - CONFIGURATION ===${NC}"
    check_environment
    test_vagrantfile_exists
    test_vagrantfile_content
    test_two_vms
    test_vm_names
    test_network_configuration
    echo ""
    
    # Part 1 - Usage Tests
    echo -e "${PURPLE}=== PART 1 - USAGE ===${NC}"
    test_vm_status
    test_ssh_access
    test_eth1_interfaces
    test_hostnames
    test_k3s_installation
    test_k3s_cluster
    echo ""
    
    # Summary
    echo -e "${PURPLE}=== EVALUATION SUMMARY ===${NC}"
    echo -e "Tests passed: ${GREEN}$PASSED${NC}"
    echo -e "Tests failed: ${RED}$FAILED${NC}"
    echo ""
    
    if [[ $FAILED -eq 0 ]]; then
        echo -e "${GREEN}🎉 ALL TESTS PASSED! Part 1 is ready for evaluation!${NC}"
        echo ""
        echo -e "${BLUE}📋 What was verified:${NC}"
        echo "✅ Vagrantfile present and properly configured"
        echo "✅ Two VMs (oel-bourS and oel-bourSW) with correct naming"
        echo "✅ Latest stable Ubuntu distribution"
        echo "✅ eth1 interfaces with correct IP addresses"
        echo "✅ SSH access to both VMs"
        echo "✅ Correct hostnames (oel-bourS and oel-bourSW)"
        echo "✅ K3s server and agent running"
        echo "✅ K3s cluster with both nodes connected and Ready"
        echo ""
        echo -e "${GREEN}🚀 Part 1 meets all correction requirements!${NC}"
        exit 0
    else
        echo -e "${RED}❌ Some tests failed. Please fix the issues above.${NC}"
        exit 1
    fi
}

# Run main function
main "$@"
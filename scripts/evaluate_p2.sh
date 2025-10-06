#!/bin/bash

# =============================================================================
# Part 2 Evaluation Script
# =============================================================================
# This script evaluates Part 2 based on the correction requirements:
# - Single VM with K3s
# - Three applications deployed
# - Ingress configuration
# - Host-based routing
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
    log_step "Testing Vagrantfile exists in p2 folder"
    
    if [[ -f "p2/Vagrantfile" ]]; then
        log_success "Vagrantfile found in p2 folder"
    else
        log_fail "Vagrantfile not found in p2 folder"
    fi
}

test_vagrantfile_content() {
    log_step "Testing Vagrantfile content"
    
    if [[ ! -f "p2/Vagrantfile" ]]; then
        log_fail "Vagrantfile not found, skipping content test"
        return
    fi
    
    # Check for single VM
    VM_COUNT=$(grep -c "config.vm.define" p2/Vagrantfile || echo "0")
    if [[ "$VM_COUNT" -eq 1 ]]; then
        log_success "Vagrantfile contains 1 VM as expected"
    else
        log_fail "Vagrantfile should contain 1 VM, found $VM_COUNT"
    fi
    
    # Check for agiS VM
    if grep -q "agiS" p2/Vagrantfile; then
        log_success "Vagrantfile contains agiS (Server) VM"
    else
        log_fail "Vagrantfile missing agiS (Server) VM"
    fi
    
    # Check for eth1 interface
    if grep -q "eth1" p2/Vagrantfile; then
        log_success "Vagrantfile contains eth1 interface configuration"
    else
        log_fail "Vagrantfile missing eth1 interface configuration"
    fi
}

test_vm_connectivity() {
    log_step "Testing VM connectivity"
    
    # Check if VM is running
    if vagrant status --machine-readable | grep -q "state,running"; then
        log_success "VM is running"
    else
        log_fail "VM is not running"
        return
    fi
    
    # Test SSH to agiS
    if vagrant ssh agiS -c "echo 'SSH test successful'" >/dev/null 2>&1; then
        log_success "SSH to agiS (Server) works"
    else
        log_fail "SSH to agiS (Server) failed"
    fi
}

test_eth1_interface() {
    log_step "Testing eth1 interface"
    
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
}

test_hostname() {
    log_step "Testing hostname"
    
    # Check agiS hostname
    AGIS_HOSTNAME=$(vagrant ssh agiS -c "hostname" | tr -d '\r\n')
    if [[ -n "$AGIS_HOSTNAME" ]]; then
        log_success "agiS hostname: $AGIS_HOSTNAME"
    else
        log_fail "Could not get agiS hostname"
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
}

test_cluster_status() {
    log_step "Testing cluster status"
    
    # Check kubectl access
    if vagrant ssh agiS -c "export KUBECONFIG=/etc/rancher/k3s/k3s.yaml && kubectl get nodes" >/dev/null 2>&1; then
        log_success "kubectl access works on agiS"
    else
        log_fail "kubectl access failed on agiS"
        return
    fi
    
    # Get node information
    log_info "Cluster nodes:"
    vagrant ssh agiS -c "export KUBECONFIG=/etc/rancher/k3s/k3s.yaml && kubectl get nodes -o wide"
    
    # Check node count (should be 1 for Part 2)
    NODE_COUNT=$(vagrant ssh agiS -c "export KUBECONFIG=/etc/rancher/k3s/k3s.yaml && kubectl get nodes --no-headers | wc -l" | tr -d '\r\n')
    if [[ "$NODE_COUNT" -eq 1 ]]; then
        log_success "Cluster has 1 node as expected for Part 2"
    else
        log_fail "Cluster should have 1 node for Part 2, found $NODE_COUNT"
    fi
}

test_system_pods() {
    log_step "Testing system pods"
    
    # Check kube-system pods
    log_info "System pods:"
    vagrant ssh agiS -c "export KUBECONFIG=/etc/rancher/k3s/k3s.yaml && kubectl get all -n kube-system"
    
    # Count running pods in kube-system
    RUNNING_PODS=$(vagrant ssh agiS -c "export KUBECONFIG=/etc/rancher/k3s/k3s.yaml && kubectl get pods -n kube-system | grep Running | wc -l" | tr -d '\r\n')
    if [[ "$RUNNING_PODS" -ge 3 ]]; then
        log_success "At least 3 system pods are running"
    else
        log_fail "Expected at least 3 system pods running, found $RUNNING_PODS"
    fi
}

test_applications_deployment() {
    log_step "Testing applications deployment"
    
    # Check if applications namespace exists
    if vagrant ssh agiS -c "export KUBECONFIG=/etc/rancher/k3s/k3s.yaml && kubectl get namespace iot-apps" >/dev/null 2>&1; then
        log_success "iot-apps namespace exists"
    else
        log_fail "iot-apps namespace not found"
        return
    fi
    
    # Check applications
    log_info "Application pods:"
    vagrant ssh agiS -c "export KUBECONFIG=/etc/rancher/k3s/k3s.yaml && kubectl get pods -n iot-apps"
    
    # Check for 3 applications
    APP_COUNT=$(vagrant ssh agiS -c "export KUBECONFIG=/etc/rancher/k3s/k3s.yaml && kubectl get deployments -n iot-apps --no-headers | wc -l" | tr -d '\r\n')
    if [[ "$APP_COUNT" -eq 3 ]]; then
        log_success "3 applications deployed"
    else
        log_fail "Expected 3 applications, found $APP_COUNT"
    fi
    
    # Check app2 has 3 replicas
    APP2_REPLICAS=$(vagrant ssh agiS -c "export KUBECONFIG=/etc/rancher/k3s/k3s.yaml && kubectl get deployment app2 -n iot-apps -o jsonpath='{.spec.replicas}'" | tr -d '\r\n')
    if [[ "$APP2_REPLICAS" -eq 3 ]]; then
        log_success "app2 has 3 replicas as required"
    else
        log_fail "app2 should have 3 replicas, found $APP2_REPLICAS"
    fi
}

test_ingress_configuration() {
    log_step "Testing Ingress configuration"
    
    # Check if ingress exists
    if vagrant ssh agiS -c "export KUBECONFIG=/etc/rancher/k3s/k3s.yaml && kubectl get ingress -n iot-apps" >/dev/null 2>&1; then
        log_success "Ingress resource exists"
    else
        log_fail "Ingress resource not found"
        return
    fi
    
    # Show ingress details
    log_info "Ingress configuration:"
    vagrant ssh agiS -c "export KUBECONFIG=/etc/rancher/k3s/k3s.yaml && kubectl get ingress -n iot-apps -o yaml"
    
    # Check for Traefik (K3s default ingress controller)
    if vagrant ssh agiS -c "export KUBECONFIG=/etc/rancher/k3s/k3s.yaml && kubectl get pods -n kube-system | grep -q traefik" >/dev/null 2>&1; then
        log_success "Traefik ingress controller is running"
    else
        log_warning "Traefik ingress controller not found (may be disabled in K3s)"
    fi
}

test_host_based_routing() {
    log_step "Testing host-based routing"
    
    # Get Traefik service IP
    TRAEFIK_IP=$(vagrant ssh agiS -c "export KUBECONFIG=/etc/rancher/k3s/k3s.yaml && kubectl get svc -n kube-system traefik -o jsonpath='{.spec.clusterIP}' 2>/dev/null" | tr -d '\r\n')
    
    if [[ -z "$TRAEFIK_IP" ]]; then
        # Try alternative ingress controller
        TRAEFIK_IP=$(vagrant ssh agiS -c "export KUBECONFIG=/etc/rancher/k3s/k3s.yaml && kubectl get svc -n kube-system | grep -E '(traefik|ingress)' | head -1 | awk '{print \$3}'" | tr -d '\r\n')
    fi
    
    if [[ -n "$TRAEFIK_IP" ]]; then
        log_success "Found ingress controller IP: $TRAEFIK_IP"
        
        # Test app1.local
        log_info "Testing app1.local routing..."
        if vagrant ssh agiS -c "curl -H 'Host: app1.local' http://$TRAEFIK_IP 2>/dev/null | grep -q 'App 1'" >/dev/null 2>&1; then
            log_success "app1.local routing works"
        else
            log_fail "app1.local routing failed"
        fi
        
        # Test app2.local
        log_info "Testing app2.local routing..."
        if vagrant ssh agiS -c "curl -H 'Host: app2.local' http://$TRAEFIK_IP 2>/dev/null | grep -q 'App 2'" >/dev/null 2>&1; then
            log_success "app2.local routing works"
        else
            log_fail "app2.local routing failed"
        fi
        
        # Test app3.local
        log_info "Testing app3.local routing..."
        if vagrant ssh agiS -c "curl -H 'Host: app3.local' http://$TRAEFIK_IP 2>/dev/null | grep -q 'App 3'" >/dev/null 2>&1; then
            log_success "app3.local routing works"
        else
            log_fail "app3.local routing failed"
        fi
    else
        log_fail "Could not find ingress controller IP"
    fi
}

test_services() {
    log_step "Testing services"
    
    # Check services
    log_info "Application services:"
    vagrant ssh agiS -c "export KUBECONFIG=/etc/rancher/k3s/k3s.yaml && kubectl get svc -n iot-apps"
    
    # Count services
    SERVICE_COUNT=$(vagrant ssh agiS -c "export KUBECONFIG=/etc/rancher/k3s/k3s.yaml && kubectl get svc -n iot-apps --no-headers | wc -l" | tr -d '\r\n')
    if [[ "$SERVICE_COUNT" -eq 3 ]]; then
        log_success "3 services created for applications"
    else
        log_fail "Expected 3 services, found $SERVICE_COUNT"
    fi
}

# Main evaluation function
main() {
    echo -e "${BLUE}"
    echo "╔══════════════════════════════════════════════════════════════╗"
    echo "║     Part 2 Evaluation - Three Applications                  ║"
    echo "║                                                              ║"
    echo "║  This script evaluates:                                      ║"
    echo "║  - Single VM with K3s                                       ║"
    echo "║  - Three applications deployed                              ║"
    echo "║  - Ingress configuration                                    ║"
    echo "║  - Host-based routing                                       ║"
    echo "╚══════════════════════════════════════════════════════════════╝"
    echo -e "${NC}"
    
    log_info "Starting Part 2 evaluation..."
    
    # Change to p2 directory
    cd p2
    
    # Run all tests
    test_vagrantfile_exists
    test_vagrantfile_content
    test_vm_connectivity
    test_eth1_interface
    test_hostname
    test_k3s_installation
    test_cluster_status
    test_system_pods
    test_applications_deployment
    test_ingress_configuration
    test_host_based_routing
    test_services
    
    # Show results
    echo ""
    echo "╔══════════════════════════════════════════════════════════════╗"
    echo "║                    EVALUATION RESULTS                       ║"
    echo "╚══════════════════════════════════════════════════════════════╝"
    echo -e "${GREEN}Passed: $PASSED${NC}"
    echo -e "${RED}Failed: $FAILED${NC}"
    echo -e "${BLUE}Total:  $TOTAL${NC}"
    
    if [[ $FAILED -eq 0 ]]; then
        echo -e "\n${GREEN}🎉 All tests passed! Part 2 is ready for evaluation.${NC}"
        exit 0
    else
        echo -e "\n${RED}❌ Some tests failed. Please fix the issues before evaluation.${NC}"
        exit 1
    fi
}

# Run main function
main "$@"

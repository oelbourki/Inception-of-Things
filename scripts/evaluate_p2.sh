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

set -uo pipefail

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
PURPLE='\033[0;35m'
NC='\033[0m' # No Color

# Global variables for evaluation summary
TOTAL_TESTS=0
PASSED_TESTS=0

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

log_fail() {
    echo -e "${RED}[FAIL]${NC} $1"
    exit 1
}

# Function to run a test
run_test() {
    TOTAL_TESTS=$((TOTAL_TESTS + 1))
    local test_name="$1"
    local command="$2"
    local expected_output="$3"
    local success_message="$4"
    local failure_message="$5"

    log_info "Running test: $test_name"
    if eval "$command" >/dev/null 2>&1; then
        log_success "$success_message"
        PASSED_TESTS=$((PASSED_TESTS + 1))
    else
        log_fail "$failure_message"
    fi
}

# Function to run a remote SSH test
run_ssh_test() {
    TOTAL_TESTS=$((TOTAL_TESTS + 1))
    local vm_name="$1"
    local test_name="$2"
    local command="$3"
    local expected_output_regex="$4"
    local success_message="$5"
    local failure_message="$6"

    log_info "Running SSH test on $vm_name: $test_name"
    local output
    output=$(vagrant ssh "$vm_name" -c "$command" 2>&1 || true) # Capture output and prevent script exit on remote error

    if echo "$output" | grep -Eq "$expected_output_regex"; then
        log_success "$success_message"
        PASSED_TESTS=$((PASSED_TESTS + 1))
    else
        log_fail "$failure_message. Output: $output"
    fi
}

# --- Part 2 - Configuration Tests ---

test_vagrantfile_exists() {
    log_step "Testing Vagrantfile exists in p2 folder"
    if [[ -f "Vagrantfile" ]]; then
        log_success "Vagrantfile found in p2 folder"
    else
        log_fail "Vagrantfile not found in p2 folder"
    fi
}

test_vagrantfile_content() {
    log_step "Testing Vagrantfile content"
    local vagrantfile_content
    vagrantfile_content=$(cat Vagrantfile)

    # Check for single VM
    local vm_count
    vm_count=$(echo "$vagrantfile_content" | grep -c "config\.vm\.define" || echo "0")
    if [[ "$vm_count" -eq 1 ]]; then
        log_success "Vagrantfile contains 1 VM as expected"
    else
        log_fail "Vagrantfile should contain 1 VM, found $vm_count"
    fi

    # Check for agiS VM
    if echo "$vagrantfile_content" | grep -q "config\.vm\.define.*agiS"; then
        log_success "Vagrantfile contains agiS (Server) VM"
    else
        log_fail "Vagrantfile does not define agiS VM"
    fi

    # Check for latest stable Ubuntu distribution
    if echo "$vagrantfile_content" | grep -q "config\.vm\.box\s*=\s*\"ubuntu/jammy64\""; then
        log_success "Using 'ubuntu/jammy64' box"
    else
        log_fail "Vagrantfile is not using 'ubuntu/jammy64' box"
    fi

    # Check for eth1 interface with required IP
    if echo "$vagrantfile_content" | grep -q "192\.168\.56\.110"; then
        log_success "Private network configured with correct IP (192.168.56.110)"
    else
        log_fail "Private network not configured with correct IP"
    fi

    # Check for network configuration script
    if [[ -f "scripts/fix_network.sh" ]]; then
        local network_script_content
        network_script_content=$(cat scripts/fix_network.sh)
        if echo "$network_script_content" | grep -q "ip link set.*eth1" && \
           echo "$network_script_content" | grep -q "192\.168\.56\.110/24" && \
           echo "$network_script_content" | grep -q "auto eth1"; then
            log_success "eth1 interface renaming and static IP configuration found in fix_network.sh"
        else
            log_fail "eth1 interface renaming or static IP configuration not found in fix_network.sh"
        fi
    else
        log_fail "fix_network.sh script not found"
    fi
}

# --- Part 2 - Usage Tests ---

test_vm_status() {
    log_step "Testing VM status"
    local status_output
    status_output=$(vagrant status)

    if echo "$status_output" | grep -Eq 'agiS\s+running\s+\(virtualbox\)'; then
        log_success "agiS VM is running"
    else
        log_fail "agiS VM is not running. Status: $status_output"
    fi
}

test_ssh_access() {
    log_step "Testing SSH access to VM"
    if vagrant ssh agiS -c "echo 'SSH to agiS successful'" >/dev/null 2>&1; then
        log_success "SSH access to agiS successful"
    else
        log_fail "Failed to SSH to agiS"
    fi
}

test_eth1_interface() {
    log_step "Testing eth1 interface"
    
    # Check eth1 on agiS
    local agis_eth1_output
    agis_eth1_output=$(vagrant ssh agiS -c "ifconfig eth1" 2>/dev/null || true)
    if echo "$agis_eth1_output" | grep -q '192\.168\.56\.110'; then
        log_success "eth1 interface on agiS has IP 192.168.56.110"
    else
        log_fail "eth1 interface on agiS not found or has incorrect IP. Output: $agis_eth1_output"
    fi
}

test_hostname() {
    log_step "Testing hostname"
    run_ssh_test "agiS" "Hostname of agiS" "hostname" "^agiS$" \
                 "Hostname of agiS is 'agiS'" "Hostname of agiS is incorrect"
}

test_k3s_installation() {
    log_step "Testing K3s installation"
    run_ssh_test "agiS" "K3s server status on agiS" "sudo systemctl is-active k3s" "^active$" \
                 "K3s server is active on agiS" "K3s server is not active on agiS"
}

test_cluster_status() {
    log_step "Testing cluster status"
    
    # Check kubectl access
    local nodes_output
    nodes_output=$(vagrant ssh agiS -c "export KUBECONFIG=/etc/rancher/k3s/k3s.yaml && kubectl get nodes -o wide" 2>&1 || true)

    if echo "$nodes_output" | grep -Eq 'agis.*Ready'; then
        log_success "agiS node is Ready in the cluster"
        log_info "kubectl get nodes -o wide output:\n$nodes_output"
    else
        log_fail "K3s cluster not ready or node not connected. Output: $nodes_output"
    fi
}

test_system_pods() {
    log_step "Testing system pods"
    
    # Check kube-system pods
    local system_pods_output
    system_pods_output=$(vagrant ssh agiS -c "export KUBECONFIG=/etc/rancher/k3s/k3s.yaml && kubectl get all -n kube-system" 2>&1 || true)
    
    log_info "System pods output:\n$system_pods_output"
    
    # Count running pods in kube-system
    local running_pods
    running_pods=$(echo "$system_pods_output" | grep -c "Running" || echo "0")
    if [[ "$running_pods" -ge 3 ]]; then
        log_success "At least 3 system pods are running"
    else
        log_fail "Expected at least 3 system pods running, found $running_pods"
    fi
}

test_applications_deployment() {
    log_step "Testing applications deployment"
    
    # Check if applications namespace exists
    if vagrant ssh agiS -c "export KUBECONFIG=/etc/rancher/k3s/k3s.yaml && kubectl get namespace iot-apps" >/dev/null 2>&1; then
        log_success "iot-apps namespace exists"
    else
        log_fail "iot-apps namespace not found"
    fi
    
    # Check applications
    local app_pods_output
    app_pods_output=$(vagrant ssh agiS -c "export KUBECONFIG=/etc/rancher/k3s/k3s.yaml && kubectl get all -n iot-apps" 2>&1 || true)
    
    log_info "Application pods output:\n$app_pods_output"
    
    # Check for 3 applications
    local app_count
    app_count=$(echo "$app_pods_output" | grep -c "deployment.apps" || echo "0")
    if [[ "$app_count" -eq 3 ]]; then
        log_success "3 applications deployed"
    else
        log_fail "Expected 3 applications, found $app_count"
    fi
    
    # Check app2 has 3 replicas
    local app2_replicas
    app2_replicas=$(vagrant ssh agiS -c "export KUBECONFIG=/etc/rancher/k3s/k3s.yaml && kubectl get deployment app2 -n iot-apps -o jsonpath='{.spec.replicas}'" 2>/dev/null || echo "0")
    if [[ "$app2_replicas" -eq 3 ]]; then
        log_success "app2 has 3 replicas as required"
    else
        log_fail "app2 should have 3 replicas, found $app2_replicas"
    fi
}

test_ingress_configuration() {
    log_step "Testing Ingress configuration"
    
    # Check if ingress exists
    local ingress_output
    ingress_output=$(vagrant ssh agiS -c "export KUBECONFIG=/etc/rancher/k3s/k3s.yaml && kubectl get ingress -n iot-apps" 2>&1 || true)
    
    if echo "$ingress_output" | grep -q "iot-apps-ingress"; then
        log_success "Ingress resource exists"
        log_info "Ingress configuration:\n$ingress_output"
    else
        log_fail "Ingress resource not found. Output: $ingress_output"
    fi
    
    # Check for Traefik (K3s default ingress controller)
    local traefik_pods
    traefik_pods=$(vagrant ssh agiS -c "export KUBECONFIG=/etc/rancher/k3s/k3s.yaml && kubectl get pods -n kube-system | grep traefik" 2>/dev/null || true)
    if [[ -n "$traefik_pods" ]]; then
        log_success "Traefik ingress controller is running"
    else
        log_warning "Traefik ingress controller not found (may be disabled in K3s)"
    fi
}

test_host_based_routing() {
    log_step "Testing host-based routing"
    
    # Get Traefik service IP
    local traefik_ip
    traefik_ip=$(vagrant ssh agiS -c "export KUBECONFIG=/etc/rancher/k3s/k3s.yaml && kubectl get svc -n kube-system traefik -o jsonpath='{.spec.clusterIP}'" 2>/dev/null || true)
    
    if [[ -z "$traefik_ip" ]]; then
        # Try alternative ingress controller
        traefik_ip=$(vagrant ssh agiS -c "export KUBECONFIG=/etc/rancher/k3s/k3s.yaml && kubectl get svc -n kube-system | grep -E '(traefik|ingress)' | head -1 | awk '{print \$3}'" 2>/dev/null || true)
    fi
    
    if [[ -n "$traefik_ip" ]]; then
        log_success "Found ingress controller IP: $traefik_ip"
        
        # Test app1.com
        log_info "Testing app1.com routing..."
        local app1_test
        app1_test=$(vagrant ssh agiS -c "curl -H 'Host: app1.com' http://$traefik_ip 2>/dev/null" || true)
        if echo "$app1_test" | grep -q "Hello from app1"; then
            log_success "app1.com routing works"
        else
            log_fail "app1.com routing failed. Output: $app1_test"
        fi
        
        # Test app2.com
        log_info "Testing app2.com routing..."
        local app2_test
        app2_test=$(vagrant ssh agiS -c "curl -H 'Host: app2.com' http://$traefik_ip 2>/dev/null" || true)
        if echo "$app2_test" | grep -q "Hello from app2"; then
            log_success "app2.com routing works"
        else
            log_fail "app2.com routing failed. Output: $app2_test"
        fi
        
        # Test app3.com
        log_info "Testing app3.com routing..."
        local app3_test
        app3_test=$(vagrant ssh agiS -c "curl -H 'Host: app3.com' http://$traefik_ip 2>/dev/null" || true)
        if echo "$app3_test" | grep -q "Hello from app3"; then
            log_success "app3.com routing works"
        else
            log_fail "app3.com routing failed. Output: $app3_test"
        fi
        
        # Test default routing (no host header)
        log_info "Testing default routing..."
        local default_test
        default_test=$(vagrant ssh agiS -c "curl http://$traefik_ip 2>/dev/null" || true)
        if echo "$default_test" | grep -q "Hello from app3"; then
            log_success "Default routing works (app3 as default)"
        else
            log_fail "Default routing failed. Output: $default_test"
        fi
        
    else
        log_fail "Could not find ingress controller IP"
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
    
    # Change to p2 directory for all vagrant commands
    cd p2 || { log_fail "Failed to change to p2 directory"; exit 1; }
    
    # Configuration Tests
    test_vagrantfile_exists
    test_vagrantfile_content

    # Usage Tests (requires VM to be up)
    log_info "Ensuring VM is up for usage tests..."
    test_vm_status # This will exit if VM is not running

    test_ssh_access
    test_eth1_interface
    test_hostname
    test_k3s_installation
    test_cluster_status
    test_system_pods
    test_applications_deployment
    test_ingress_configuration
    test_host_based_routing
    
    echo -e "\n${BLUE}=== EVALUATION SUMMARY ===${NC}"
    if [[ "$PASSED_TESTS" -eq "$TOTAL_TESTS" ]]; then
        log_success "All $TOTAL_TESTS tests passed! Part 2 is fully compliant. 🎉"
    else
        log_warning "$PASSED_TESTS out of $TOTAL_TESTS tests passed. Please review the failures above. ⚠️"
    fi
    echo -e "${NC}"
}

# Run main function
main "$@"
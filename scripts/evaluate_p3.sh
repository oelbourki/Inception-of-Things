#!/bin/bash

# =============================================================================
# Part 3 Evaluation Script
# =============================================================================
# This script evaluates Part 3 based on the correction requirements:
# - K3d cluster setup
# - ArgoCD installation and configuration
# - Namespaces and applications
# - GitOps functionality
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
test_k3d_cluster() {
    log_step "Testing K3d cluster"
    
    # Check if k3d is installed
    if ! command -v k3d &> /dev/null; then
        log_fail "k3d is not installed"
        return
    fi
    
    # Check if cluster exists
    if k3d cluster list | grep -q "iot-cluster"; then
        log_success "K3d cluster 'iot-cluster' exists"
    else
        log_fail "K3d cluster 'iot-cluster' not found"
        return
    fi
    
    # Check if cluster is running
    if k3d cluster list | grep "iot-cluster" | grep -q "running"; then
        log_success "K3d cluster is running"
    else
        log_fail "K3d cluster is not running"
        return
    fi
}

test_kubectl_access() {
    log_step "Testing kubectl access"
    
    # Check if kubectl can access the cluster
    if kubectl get nodes >/dev/null 2>&1; then
        log_success "kubectl can access the cluster"
    else
        log_fail "kubectl cannot access the cluster"
        return
    fi
    
    # Show cluster info
    log_info "Cluster nodes:"
    kubectl get nodes -o wide
}

test_namespaces() {
    log_step "Testing namespaces"
    
    # Check for argocd namespace
    if kubectl get namespace argocd >/dev/null 2>&1; then
        log_success "argocd namespace exists"
    else
        log_fail "argocd namespace not found"
    fi
    
    # Check for dev namespace
    if kubectl get namespace dev >/dev/null 2>&1; then
        log_success "dev namespace exists"
    else
        log_fail "dev namespace not found"
    fi
    
    # Show all namespaces
    log_info "All namespaces:"
    kubectl get namespaces
}

test_argocd_installation() {
    log_step "Testing ArgoCD installation"
    
    # Check if ArgoCD pods are running
    ARGOCD_PODS=$(kubectl get pods -n argocd --no-headers | grep Running | wc -l | tr -d '\r\n')
    if [[ "$ARGOCD_PODS" -ge 3 ]]; then
        log_success "ArgoCD pods are running ($ARGOCD_PODS pods)"
    else
        log_fail "ArgoCD pods not running properly (found $ARGOCD_PODS pods)"
    fi
    
    # Show ArgoCD pods
    log_info "ArgoCD pods:"
    kubectl get pods -n argocd
    
    # Check ArgoCD services
    log_info "ArgoCD services:"
    kubectl get svc -n argocd
}

test_argocd_access() {
    log_step "Testing ArgoCD access"
    
    # Check if ArgoCD server is accessible
    ARGOCD_SERVICE=$(kubectl get svc -n argocd argocd-server -o jsonpath='{.spec.type}' 2>/dev/null || echo "")
    if [[ "$ARGOCD_SERVICE" == "LoadBalancer" ]]; then
        log_success "ArgoCD server is configured as LoadBalancer"
        
        # Get external IP
        ARGOCD_IP=$(kubectl get svc -n argocd argocd-server -o jsonpath='{.status.loadBalancer.ingress[0].ip}' 2>/dev/null || echo "")
        if [[ -n "$ARGOCD_IP" ]]; then
            log_success "ArgoCD external IP: $ARGOCD_IP"
        else
            log_warning "ArgoCD external IP not available yet"
        fi
    else
        log_warning "ArgoCD server is not configured as LoadBalancer"
    fi
    
    # Check if ArgoCD CLI is available
    if command -v argocd &> /dev/null; then
        log_success "ArgoCD CLI is available"
    else
        log_warning "ArgoCD CLI not found"
    fi
}

test_argocd_credentials() {
    log_step "Testing ArgoCD credentials"
    
    # Get admin password
    ARGOCD_PASSWORD=$(kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath="{.data.password}" 2>/dev/null | base64 -d || echo "")
    if [[ -n "$ARGOCD_PASSWORD" ]]; then
        log_success "ArgoCD admin password retrieved"
        log_info "ArgoCD credentials:"
        echo "  Username: admin"
        echo "  Password: $ARGOCD_PASSWORD"
    else
        log_fail "Could not retrieve ArgoCD admin password"
    fi
}

test_dev_namespace_pods() {
    log_step "Testing dev namespace pods"
    
    # Check if there are pods in dev namespace
    DEV_PODS=$(kubectl get pods -n dev --no-headers | wc -l | tr -d '\r\n')
    if [[ "$DEV_PODS" -ge 1 ]]; then
        log_success "At least 1 pod found in dev namespace"
    else
        log_fail "No pods found in dev namespace"
    fi
    
    # Show dev namespace pods
    log_info "Dev namespace pods:"
    kubectl get pods -n dev
    
    # Check if pods are running
    RUNNING_PODS=$(kubectl get pods -n dev --no-headers | grep Running | wc -l | tr -d '\r\n')
    if [[ "$RUNNING_PODS" -ge 1 ]]; then
        log_success "At least 1 pod is running in dev namespace"
    else
        log_fail "No running pods in dev namespace"
    fi
}

test_github_repository() {
    log_step "Testing GitHub repository configuration"
    
    # Check if there are ArgoCD applications
    if kubectl get applications -n argocd >/dev/null 2>&1; then
        log_success "ArgoCD applications found"
        
        # Show applications
        log_info "ArgoCD applications:"
        kubectl get applications -n argocd
        
        # Check if application references GitHub repository
        APP_REPO=$(kubectl get applications -n argocd -o jsonpath='{.items[0].spec.source.repoURL}' 2>/dev/null || echo "")
        if [[ "$APP_REPO" == *"github.com"* ]]; then
            log_success "Application references GitHub repository: $APP_REPO"
        else
            log_warning "Application does not reference GitHub repository: $APP_REPO"
        fi
    else
        log_warning "No ArgoCD applications found"
    fi
}

test_docker_image_usage() {
    log_step "Testing Docker image usage"
    
    # Check if any pods are using Docker images
    DOCKER_IMAGES=$(kubectl get pods -n dev -o jsonpath='{.items[*].spec.containers[*].image}' 2>/dev/null || echo "")
    if [[ -n "$DOCKER_IMAGES" ]]; then
        log_success "Pods are using Docker images: $DOCKER_IMAGES"
    else
        log_warning "No Docker images found in dev namespace pods"
    fi
}

test_application_access() {
    log_step "Testing application access"
    
    # Get service information
    log_info "Dev namespace services:"
    kubectl get svc -n dev
    
    # Check if there are services
    SERVICE_COUNT=$(kubectl get svc -n dev --no-headers | wc -l | tr -d '\r\n')
    if [[ "$SERVICE_COUNT" -ge 1 ]]; then
        log_success "Services found in dev namespace"
        
        # Try to access the application
        SERVICE_IP=$(kubectl get svc -n dev -o jsonpath='{.items[0].spec.clusterIP}' 2>/dev/null || echo "")
        if [[ -n "$SERVICE_IP" ]]; then
            log_info "Testing application access on $SERVICE_IP:80"
            if kubectl run test-pod --image=curlimages/curl --rm -i --restart=Never -- curl -s http://$SERVICE_IP:80 >/dev/null 2>&1; then
                log_success "Application is accessible"
            else
                log_warning "Application access test failed"
            fi
        fi
    else
        log_warning "No services found in dev namespace"
    fi
}

test_gitops_functionality() {
    log_step "Testing GitOps functionality"
    
    # Check if ArgoCD can sync applications
    if command -v argocd &> /dev/null; then
        # Try to get application status
        if argocd app list >/dev/null 2>&1; then
            log_success "ArgoCD CLI can list applications"
            
            # Show application status
            log_info "Application status:"
            argocd app list
        else
            log_warning "ArgoCD CLI cannot list applications"
        fi
    else
        log_warning "ArgoCD CLI not available for GitOps testing"
    fi
}

# Main evaluation function
main() {
    echo -e "${BLUE}"
    echo "╔══════════════════════════════════════════════════════════════╗"
    echo "║     Part 3 Evaluation - K3d and ArgoCD                     ║"
    echo "║                                                              ║"
    echo "║  This script evaluates:                                      ║"
    echo "║  - K3d cluster setup                                        ║"
    echo "║  - ArgoCD installation and configuration                    ║"
    echo "║  - Namespaces and applications                              ║"
    echo "║  - GitOps functionality                                     ║"
    echo "╚══════════════════════════════════════════════════════════════╝"
    echo -e "${NC}"
    
    log_info "Starting Part 3 evaluation..."
    
    # Run all tests
    test_k3d_cluster
    test_kubectl_access
    test_namespaces
    test_argocd_installation
    test_argocd_access
    test_argocd_credentials
    test_dev_namespace_pods
    test_github_repository
    test_docker_image_usage
    test_application_access
    test_gitops_functionality
    
    # Show results
    echo ""
    echo "╔══════════════════════════════════════════════════════════════╗"
    echo "║                    EVALUATION RESULTS                       ║"
    echo "╚══════════════════════════════════════════════════════════════╝"
    echo -e "${GREEN}Passed: $PASSED${NC}"
    echo -e "${RED}Failed: $FAILED${NC}"
    echo -e "${BLUE}Total:  $TOTAL${NC}"
    
    if [[ $FAILED -eq 0 ]]; then
        echo -e "\n${GREEN}🎉 All tests passed! Part 3 is ready for evaluation.${NC}"
        exit 0
    else
        echo -e "\n${RED}❌ Some tests failed. Please fix the issues before evaluation.${NC}"
        exit 1
    fi
}

# Run main function
main "$@"

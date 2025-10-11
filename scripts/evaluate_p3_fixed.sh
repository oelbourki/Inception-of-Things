#!/bin/bash

# =============================================================================
# Part 3 Evaluation Script - Fixed Version
# =============================================================================
# This script evaluates Part 3 based on the correction requirements:
# - K3d cluster setup
# - ArgoCD installation and configuration
# - Namespaces and applications
# - GitOps functionality
# =============================================================================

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
    log_step "Testing K3d cluster setup"
    
    # Check if k3d is installed
    if ! command -v k3d &> /dev/null; then
        log_fail "k3d is not installed"
        return
    fi
    
    # Check if cluster exists and is running
    CLUSTER_LIST=$(k3d cluster list 2>/dev/null || echo "")
    if [[ -z "$CLUSTER_LIST" ]]; then
        log_fail "Failed to get cluster list"
        return
    fi
    
    if echo "$CLUSTER_LIST" | grep -q "iot-cluster"; then
        log_success "K3d cluster 'iot-cluster' exists"
    else
        log_fail "K3d cluster 'iot-cluster' not found"
        return
    fi
    
    # Check if cluster is running (look for the cluster name in the list)
    if echo "$CLUSTER_LIST" | grep "iot-cluster" | grep -q "true"; then
        log_success "K3d cluster is running"
    else
        # Alternative check - if cluster exists and has servers/agents, it's running
        if echo "$CLUSTER_LIST" | grep "iot-cluster" | grep -q "1/1.*2/2"; then
            log_success "K3d cluster is running"
        else
            log_fail "K3d cluster is not running"
            return
        fi
    fi
    
    # Check port mappings (as specified in requirements)
    log_info "Checking K3d port mappings..."
    if k3d cluster list iot-cluster | grep -q "8080:80"; then
        log_success "Port mapping 8080:80 configured (for ArgoCD)"
    else
        log_warning "Port mapping 8080:80 not found"
    fi
    
    if k3d cluster list iot-cluster | grep -q "8888:8888"; then
        log_success "Port mapping 8888:8888 configured (for application)"
    else
        log_warning "Port mapping 8888:8888 not found"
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
    if [[ "$ARGOCD_SERVICE" == "NodePort" ]]; then
        log_success "ArgoCD server is configured as NodePort"
        
        # Get NodePort
        ARGOCD_NODEPORT=$(kubectl get svc -n argocd argocd-server -o jsonpath='{.spec.ports[0].nodePort}' 2>/dev/null || echo "")
        if [[ -n "$ARGOCD_NODEPORT" ]]; then
            log_success "ArgoCD NodePort: $ARGOCD_NODEPORT"
        else
            log_warning "ArgoCD NodePort not available"
        fi
    elif [[ "$ARGOCD_SERVICE" == "LoadBalancer" ]]; then
        log_success "ArgoCD server is configured as LoadBalancer"
        
        # Get external IP
        ARGOCD_IP=$(kubectl get svc -n argocd argocd-server -o jsonpath='{.status.loadBalancer.ingress[0].ip}' 2>/dev/null || echo "")
        if [[ -n "$ARGOCD_IP" ]]; then
            log_success "ArgoCD external IP: $ARGOCD_IP"
        else
            log_warning "ArgoCD external IP not available yet"
        fi
    else
        log_warning "ArgoCD server type: $ARGOCD_SERVICE"
    fi
    
    # Test ArgoCD web UI access via port-forward
    log_info "Testing ArgoCD web UI access..."
    if kubectl port-forward svc/argocd-server -n argocd 9090:80 --address=0.0.0.0 >/dev/null 2>&1 &
    then
        PORT_FORWARD_PID=$!
        sleep 3
        
        if curl -s http://localhost:9090 | grep -q "Argo CD"; then
            log_success "ArgoCD web UI is accessible via port-forward"
            log_info "ArgoCD URL: http://localhost:9090"
        else
            log_warning "ArgoCD web UI not accessible via port-forward"
        fi
        
        kill $PORT_FORWARD_PID 2>/dev/null || true
    else
        log_warning "Failed to start ArgoCD port-forward"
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
            
            # Check if repository name contains group member login (as required)
            REPO_NAME=$(echo "$APP_REPO" | sed 's|.*github.com/[^/]*/||' | sed 's|/.*||')
            if [[ "$REPO_NAME" == *"oelbourki"* ]] || [[ "$REPO_NAME" == *"agi"* ]] || [[ "$REPO_NAME" == *"wil"* ]]; then
                log_success "Repository name contains group member login: $REPO_NAME"
            else
                log_warning "Repository name may not contain group member login: $REPO_NAME"
            fi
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
        
        # Check if using Wil's playground image
        if [[ "$DOCKER_IMAGES" == *"wil42/playground"* ]]; then
            log_success "Using Wil's playground image as specified"
            
            # Check version
            if [[ "$DOCKER_IMAGES" == *"wil42/playground:v1"* ]]; then
                log_success "Using version v1 (as expected)"
            elif [[ "$DOCKER_IMAGES" == *"wil42/playground:v2"* ]]; then
                log_success "Using version v2 (updated version)"
            else
                log_warning "Using Wil's playground but version not v1 or v2"
            fi
        else
            log_warning "Not using Wil's playground image: $DOCKER_IMAGES"
        fi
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
        
        # Try to access the application on port 8888 (as specified in requirements)
        SERVICE_IP=$(kubectl get svc -n dev -o jsonpath='{.items[0].spec.clusterIP}' 2>/dev/null || echo "")
        if [[ -n "$SERVICE_IP" ]]; then
            log_info "Testing application access on $SERVICE_IP:8888"
            if kubectl run test-pod --image=curlimages/curl --rm -i --restart=Never -- curl -s http://$SERVICE_IP:8888 >/dev/null 2>&1; then
                log_success "Application is accessible on port 8888"
            else
                log_warning "Application access test failed on port 8888"
            fi
        fi
        
        # Test external access via localhost:8888
        log_info "Testing external access via localhost:8888"
        if curl -s http://localhost:8888 >/dev/null 2>&1; then
            log_success "Application is accessible via localhost:8888"
            # Show the response to verify it's Wil's playground
            RESPONSE=$(curl -s http://localhost:8888 2>/dev/null || echo "")
            if [[ "$RESPONSE" == *"v1"* ]] || [[ "$RESPONSE" == *"v2"* ]]; then
                log_success "Application response shows version: $RESPONSE"
            fi
        else
            log_warning "Application not accessible via localhost:8888"
        fi
    else
        log_warning "No services found in dev namespace"
    fi
}

test_gitops_functionality() {
    log_step "Testing GitOps functionality"
    
    # Check if ArgoCD can sync applications
    if command -v argocd &> /dev/null; then
        # Try to login first
        ARGOCD_PASSWORD=$(kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath="{.data.password}" 2>/dev/null | base64 -d || echo "")
        if [[ -n "$ARGOCD_PASSWORD" ]]; then
            log_info "Attempting ArgoCD login..."
            if argocd login localhost:8080 --username admin --password "$ARGOCD_PASSWORD" --insecure --grpc-web >/dev/null 2>&1; then
                log_success "ArgoCD login successful"
                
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
                log_warning "ArgoCD login failed - trying port-forward"
                # Try port-forward approach
                kubectl port-forward svc/argocd-server -n argocd 8080:80 >/dev/null 2>&1 &
                PORT_FORWARD_PID=$!
                sleep 5
                
                if argocd login localhost:8080 --username admin --password "$ARGOCD_PASSWORD" --insecure --grpc-web >/dev/null 2>&1; then
                    log_success "ArgoCD login successful via port-forward"
                    argocd app list || log_warning "Failed to list applications"
                else
                    log_warning "ArgoCD login failed even with port-forward"
                fi
                
                kill $PORT_FORWARD_PID 2>/dev/null || true
            fi
        else
            log_warning "Could not retrieve ArgoCD password"
        fi
    else
        log_warning "ArgoCD CLI not available for GitOps testing"
    fi
}

# Test version switching capability
test_version_switching() {
    log_step "Testing version switching capability"
    
    # Check if the application is using Wil's playground image
    CURRENT_IMAGE=$(kubectl get pods -n dev -o jsonpath='{.items[0].spec.containers[0].image}' 2>/dev/null || echo "")
    if [[ "$CURRENT_IMAGE" == *"wil42/playground"* ]]; then
        log_success "Using Wil's playground image: $CURRENT_IMAGE"
        
        # Check current version
        if [[ "$CURRENT_IMAGE" == *"wil42/playground:v1"* ]]; then
            log_info "Current version: v1"
            log_info "To test version switching:"
            echo "  1. Update the image in your GitHub repository from v1 to v2"
            echo "  2. ArgoCD should automatically sync the changes"
            echo "  3. Check that the application updates to v2"
            log_success "Version switching setup is ready"
        elif [[ "$CURRENT_IMAGE" == *"wil42/playground:v2"* ]]; then
            log_info "Current version: v2"
            log_success "Version switching is working (currently on v2)"
        else
            log_warning "Using Wil's playground but version not v1 or v2: $CURRENT_IMAGE"
        fi
    else
        log_warning "Not using Wil's playground image: $CURRENT_IMAGE"
    fi
}

# Test port 8888 access specifically
test_port_8888_access() {
    log_step "Testing port 8888 access (as specified in requirements)"
    
    # Test localhost:8888 access
    if curl -s http://localhost:8888 >/dev/null 2>&1; then
        log_success "Application accessible on port 8888"
        
        # Get the response to check version
        RESPONSE=$(curl -s http://localhost:8888 2>/dev/null || echo "")
        log_info "Application response: $RESPONSE"
        
        if [[ "$RESPONSE" == *"v1"* ]]; then
            log_success "Application shows version v1"
        elif [[ "$RESPONSE" == *"v2"* ]]; then
            log_success "Application shows version v2"
        else
            log_warning "Application response doesn't show version: $RESPONSE"
        fi
    else
        log_warning "Direct port 8888 access failed, trying alternative methods..."
        
        # Try via ingress on port 8080
        if curl -s -H 'Host: playground.local' http://localhost:8080 >/dev/null 2>&1; then
            log_success "Application accessible via ingress on port 8080"
            RESPONSE=$(curl -s -H 'Host: playground.local' http://localhost:8080 2>/dev/null || echo "")
            log_info "Application response via ingress: $RESPONSE"
            
            if [[ "$RESPONSE" == *"v1"* ]]; then
                log_success "Application shows version v1 via ingress"
            elif [[ "$RESPONSE" == *"v2"* ]]; then
                log_success "Application shows version v2 via ingress"
            fi
        else
            # Try via service directly
            log_info "Trying direct service access..."
            if kubectl run test-curl --image=curlimages/curl --rm -i --restart=Never -- curl -s http://playground.dev.svc.cluster.local:8888 >/dev/null 2>&1; then
                log_success "Application accessible via internal service"
                RESPONSE=$(kubectl run test-curl --image=curlimages/curl --rm -i --restart=Never -- curl -s http://playground.dev.svc.cluster.local:8888 2>/dev/null || echo "")
                log_info "Application response via service: $RESPONSE"
                
                if [[ "$RESPONSE" == *"v1"* ]]; then
                    log_success "Application shows version v1 via service"
                elif [[ "$RESPONSE" == *"v2"* ]]; then
                    log_success "Application shows version v2 via service"
                fi
            else
                log_fail "Application not accessible via any method"
            fi
        fi
    fi
}

# Main evaluation function
main() {
    echo -e "${BLUE}"
    echo "╔══════════════════════════════════════════════════════════════╗"
    echo "║     Part 3 Evaluation - K3d and ArgoCD                     ║"
    echo "║                                                              ║"
    echo "║  This script evaluates based on Part 3 requirements:        ║"
    echo "║  - K3d cluster setup with port mappings                     ║"
    echo "║  - ArgoCD installation and configuration                    ║"
    echo "║  - Two namespaces: argocd and dev                          ║"
    echo "║  - GitHub repository with group member login                ║"
    echo "║  - Docker image with v1/v2 versions                        ║"
    echo "║  - Application access on port 8888                         ║"
    echo "║  - GitOps functionality and version switching              ║"
    echo "╚══════════════════════════════════════════════════════════════╝"
    echo -e "${NC}"
    
    log_info "Starting Part 3 evaluation based on marking criteria..."
    
    # Run all tests in the order specified in requirements
    test_k3d_cluster
    test_kubectl_access
    test_namespaces
    test_argocd_installation
    test_argocd_access
    test_argocd_credentials
    test_dev_namespace_pods
    test_github_repository
    test_docker_image_usage
    test_port_8888_access
    test_version_switching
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

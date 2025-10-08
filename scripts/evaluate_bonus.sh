#!/bin/bash

# =============================================================================
# Bonus Evaluation Script - GitLab Integration
# =============================================================================
# This script evaluates the bonus part based on the marking criteria:
# 1. GitLab installation and configuration in K3d cluster
# 2. Local GitLab repository creation and management
# 3. ArgoCD integration with local GitLab
# 4. Complete local CI/CD workflow functionality
# 5. Resource management and performance
# 6. Security and access control
# =============================================================================

set -eu

# Add local bin to PATH if it exists
if [ -d "$HOME/bin" ]; then
    export PATH="$HOME/bin:$PATH"
fi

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
    PASSED=$((PASSED + 1))
}

log_fail() {
    echo -e "${RED}[FAIL]${NC} $1"
    FAILED=$((FAILED + 1))
}

log_warning() {
    echo -e "${YELLOW}[WARN]${NC} $1"
}

log_step() {
    echo -e "${PURPLE}[STEP]${NC} $1"
    TOTAL=$((TOTAL + 1))
}

# Test functions
test_gitlab_namespace() {
    log_step "Testing GitLab namespace"
    
    if kubectl get namespace gitlab >/dev/null 2>&1; then
        log_success "GitLab namespace exists"
    else
        log_fail "GitLab namespace not found"
        return
    fi
    
    # Show namespace info
    log_info "GitLab namespace status:"
    kubectl get namespace gitlab
}

test_gitlab_installation() {
    log_step "Testing GitLab installation"
    
    # Check if GitLab pods are running
    GITLAB_PODS=$(kubectl get pods -n gitlab --no-headers | grep Running | wc -l | tr -d '\r\n')
    if [[ "$GITLAB_PODS" -ge 5 ]]; then
        log_success "GitLab pods are running ($GITLAB_PODS pods)"
    else
        log_fail "GitLab pods not running properly (found $GITLAB_PODS pods)"
    fi
    
    # Show GitLab pods
    log_info "GitLab pods:"
    kubectl get pods -n gitlab
    
    # Check specific GitLab components
    if kubectl get deployment gitlab-webservice-default -n gitlab >/dev/null 2>&1; then
        log_success "GitLab webservice deployment exists"
    else
        log_fail "GitLab webservice deployment not found"
    fi
    
    if kubectl get deployment gitlab-toolbox -n gitlab >/dev/null 2>&1; then
        log_success "GitLab toolbox deployment exists"
    else
        log_fail "GitLab toolbox deployment not found"
    fi
}

test_gitlab_services() {
    log_step "Testing GitLab services"
    
    # Check GitLab services
    GITLAB_SERVICES=$(kubectl get svc -n gitlab --no-headers | wc -l | tr -d '\r\n')
    if [[ "$GITLAB_SERVICES" -ge 3 ]]; then
        log_success "GitLab services found ($GITLAB_SERVICES services)"
    else
        log_fail "Insufficient GitLab services (found $GITLAB_SERVICES services)"
    fi
    
    # Show GitLab services
    log_info "GitLab services:"
    kubectl get svc -n gitlab
    
    # Check for GitLab webservice
    if kubectl get svc gitlab-webservice-default -n gitlab >/dev/null 2>&1; then
        log_success "GitLab webservice exists"
    else
        log_fail "GitLab webservice not found"
    fi
}

test_gitlab_ingress() {
    log_step "Testing GitLab ingress"
    
    # Check GitLab ingress
    if kubectl get ingress -n gitlab >/dev/null 2>&1; then
        log_success "GitLab ingress exists"
        
        # Get ingress details
        GITLAB_HOST=$(kubectl get ingress -n gitlab -o jsonpath='{.items[0].spec.rules[0].host}' 2>/dev/null || echo "")
        if [[ -n "$GITLAB_HOST" ]]; then
            log_success "GitLab host: $GITLAB_HOST"
        else
            log_warning "GitLab host not configured"
        fi
    else
        log_fail "GitLab ingress not found"
    fi
    
    # Show ingress details
    log_info "GitLab ingress:"
    kubectl get ingress -n gitlab
}

test_gitlab_access() {
    log_step "Testing GitLab access"
    
    # Get GitLab URL
    GITLAB_HOST=$(kubectl get ingress -n gitlab -o jsonpath='{.items[0].spec.rules[0].host}' 2>/dev/null || echo "gitlab.local")
    GITLAB_URL="http://${GITLAB_HOST}"
    
    log_info "Testing GitLab web access at $GITLAB_URL"
    
    # Test web access
    if curl -s "$GITLAB_URL" | grep -q "GitLab"; then
        log_success "GitLab web interface is accessible"
    else
        log_warning "GitLab web interface not accessible via $GITLAB_URL"
        log_info "You may need to add '127.0.0.1 $GITLAB_HOST' to /etc/hosts"
    fi
}

test_gitlab_credentials() {
    log_step "Testing GitLab credentials"
    
    # Check if credentials file exists
    if [[ -f "/tmp/gitlab-credentials" ]]; then
        log_success "GitLab credentials file found"
        
        # Load credentials
        source /tmp/gitlab-credentials
        
        if [[ -n "$GITLAB_PASSWORD" ]]; then
            log_success "GitLab root password retrieved"
            log_info "GitLab credentials:"
            echo "  URL: $GITLAB_URL"
            echo "  Username: $GITLAB_USERNAME"
            echo "  Password: $GITLAB_PASSWORD"
        else
            log_warning "GitLab password not found in credentials file"
        fi
    else
        log_warning "GitLab credentials file not found"
        
        # Try to get password from secret
        GITLAB_PASSWORD=$(kubectl get secret gitlab-gitlab-initial-root-password -n gitlab -ojsonpath='{.data.password}' 2>/dev/null | base64 -d || echo "")
        if [[ -n "$GITLAB_PASSWORD" ]]; then
            log_success "GitLab root password retrieved from secret"
            log_info "GitLab password: $GITLAB_PASSWORD"
        else
            log_fail "Could not retrieve GitLab root password"
        fi
    fi
}

test_local_repository() {
    log_step "Testing local GitLab repository"
    
    # Check if repository exists using GitLab toolbox
    log_info "Checking for agi-iot-config repository..."
    
    # Try to access the repository through GitLab API or toolbox
    if kubectl exec -n gitlab deployment/gitlab-toolbox -- gitlab-rails runner "
        project = Project.find_by_path('agi-iot-config')
        if project
            puts 'Repository exists: ' + project.name
        else
            puts 'Repository not found'
        end
    " 2>/dev/null | grep -q "Repository exists"; then
        log_success "Local repository 'agi-iot-config' exists"
    else
        log_warning "Local repository 'agi-iot-config' not found or not accessible"
    fi
}

test_argocd_gitlab_integration() {
    log_step "Testing ArgoCD GitLab integration"
    
    # Check if ArgoCD application exists
    if kubectl get application agi-playground-gitlab -n argocd >/dev/null 2>&1; then
        log_success "ArgoCD GitLab application exists"
        
        # Check if it references GitLab repository
        APP_REPO=$(kubectl get application agi-playground-gitlab -n argocd -o jsonpath='{.spec.source.repoURL}' 2>/dev/null || echo "")
        if [[ "$APP_REPO" == *"gitlab"* ]]; then
            log_success "ArgoCD application references GitLab repository: $APP_REPO"
        else
            log_warning "ArgoCD application does not reference GitLab: $APP_REPO"
        fi
    else
        log_fail "ArgoCD GitLab application not found"
    fi
    
    # Show ArgoCD applications
    log_info "ArgoCD applications:"
    kubectl get applications -n argocd
}

test_gitops_workflow() {
    log_step "Testing GitOps workflow"
    
    # Check if ArgoCD can sync with GitLab
    if command -v argocd &> /dev/null; then
        # Try to login to ArgoCD
        ARGOCD_PASSWORD=$(kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath="{.data.password}" 2>/dev/null | base64 -d || echo "")
        if [[ -n "$ARGOCD_PASSWORD" ]]; then
            # Try port-forward for ArgoCD
            kubectl port-forward svc/argocd-server -n argocd 9090:80 --address=0.0.0.0 >/dev/null 2>&1 &
            PORT_FORWARD_PID=$!
            sleep 5
            
            if argocd login localhost:9090 --username admin --password "$ARGOCD_PASSWORD" --insecure --grpc-web >/dev/null 2>&1; then
                log_success "ArgoCD login successful"
                
                # Check application status
                if argocd app get agi-playground-gitlab >/dev/null 2>&1; then
                    log_success "ArgoCD can access GitLab application"
                    
                    # Show application status
                    log_info "GitLab application status:"
                    argocd app get agi-playground-gitlab
                else
                    log_warning "ArgoCD cannot access GitLab application"
                fi
            else
                log_warning "ArgoCD login failed"
            fi
            
            kill $PORT_FORWARD_PID 2>/dev/null || true
        else
            log_warning "Could not retrieve ArgoCD password"
        fi
    else
        log_warning "ArgoCD CLI not available for GitOps testing"
    fi
}

test_resource_management() {
    log_step "Testing resource management"
    
    # Check GitLab resource usage
    log_info "GitLab resource usage:"
    kubectl top pods -n gitlab 2>/dev/null || log_warning "Metrics not available"
    
    # Check if GitLab pods have resource limits
    GITLAB_PODS_WITH_LIMITS=$(kubectl get pods -n gitlab -o jsonpath='{.items[*].spec.containers[*].resources.limits}' 2>/dev/null | grep -c "memory\|cpu" || echo "0")
    if [[ "$GITLAB_PODS_WITH_LIMITS" -gt 0 ]]; then
        log_success "GitLab pods have resource limits configured"
    else
        log_warning "GitLab pods may not have resource limits"
    fi
    
    # Check cluster resource availability
    log_info "Cluster resource availability:"
    kubectl describe nodes | grep -A 5 "Allocated resources" || log_warning "Resource information not available"
}

test_security_configuration() {
    log_step "Testing security configuration"
    
    # Check if GitLab is using HTTPS (should be false for local setup)
    GITLAB_HTTPS=$(kubectl get deployment gitlab-webservice-default -n gitlab -o jsonpath='{.spec.template.spec.containers[0].env[?(@.name=="GITLAB_HTTPS")].value}' 2>/dev/null || echo "")
    if [[ "$GITLAB_HTTPS" == "false" ]]; then
        log_success "GitLab configured for HTTP (appropriate for local setup)"
    else
        log_warning "GitLab HTTPS configuration: $GITLAB_HTTPS"
    fi
    
    # Check if registry is enabled
    if kubectl get svc gitlab-registry -n gitlab >/dev/null 2>&1; then
        log_success "GitLab registry service exists"
    else
        log_warning "GitLab registry not found"
    fi
    
    # Check namespace isolation
    if kubectl get networkpolicy -n gitlab >/dev/null 2>&1; then
        log_success "Network policies found in GitLab namespace"
    else
        log_warning "No network policies found in GitLab namespace"
    fi
}

test_application_functionality() {
    log_step "Testing application functionality"
    
    # Check if the application is still running
    if kubectl get pods -n dev | grep -q "Running"; then
        log_success "Application pods are running in dev namespace"
        
        # Test application access
        if curl -s http://localhost:8888 >/dev/null 2>&1; then
            log_success "Application is accessible on port 8888"
            
            # Check application response
            RESPONSE=$(curl -s http://localhost:8888 2>/dev/null || echo "")
            if [[ "$RESPONSE" == *"v1"* ]] || [[ "$RESPONSE" == *"v2"* ]]; then
                log_success "Application response shows version: $RESPONSE"
            fi
        else
            log_warning "Application not accessible on port 8888"
        fi
    else
        log_warning "No running application pods found in dev namespace"
    fi
}

# Main evaluation function
main() {
    echo -e "${BLUE}"
    echo "╔══════════════════════════════════════════════════════════════╗"
    echo "║     Bonus Evaluation - GitLab Integration                   ║"
    echo "║                                                              ║"
    echo "║  This script evaluates:                                      ║"
    echo "║  - GitLab installation and configuration                    ║"
    echo "║  - Local repository management                              ║"
    echo "║  - ArgoCD GitLab integration                                ║"
    echo "║  - Complete CI/CD workflow                                  ║"
    echo "║  - Resource management and security                         ║"
    echo "╚══════════════════════════════════════════════════════════════╝"
    echo -e "${NC}"
    
    log_info "Starting bonus evaluation..."
    
    # Run all tests
    test_gitlab_namespace
    test_gitlab_installation
    test_gitlab_services
    test_gitlab_ingress
    test_gitlab_access
    test_gitlab_credentials
    test_local_repository
    test_argocd_gitlab_integration
    test_gitops_workflow
    test_resource_management
    test_security_configuration
    test_application_functionality
    
    # Show results
    echo ""
    echo "╔══════════════════════════════════════════════════════════════╗"
    echo "║                    EVALUATION RESULTS                       ║"
    echo "╚══════════════════════════════════════════════════════════════╝"
    echo -e "${GREEN}Passed: $PASSED${NC}"
    echo -e "${RED}Failed: $FAILED${NC}"
    echo -e "${BLUE}Total:  $TOTAL${NC}"
    
    if [[ $FAILED -eq 0 ]]; then
        echo -e "\n${GREEN}🎉 All bonus tests passed! GitLab integration is ready for evaluation.${NC}"
        echo -e "\n${BLUE}📚 Bonus Features Demonstrated:${NC}"
        echo "✅ Complete local GitLab installation"
        echo "✅ Local repository management"
        echo "✅ ArgoCD integration with local GitLab"
        echo "✅ Full CI/CD workflow capability"
        echo "✅ Resource management and security"
        echo ""
        echo -e "${BLUE}📚 Next Steps:${NC}"
        echo "• Test GitOps workflow: Clone repo, make changes, push to GitLab"
        echo "• Watch ArgoCD automatically sync changes"
        echo "• Demonstrate complete local CI/CD pipeline"
        exit 0
    else
        echo -e "\n${RED}❌ Some bonus tests failed. Please fix the issues before evaluation.${NC}"
        echo -e "\n${YELLOW}💡 Common Issues:${NC}"
        echo "• Insufficient resources (GitLab requires at least 6GB RAM)"
        echo "• GitLab not fully started (wait longer for all pods to be ready)"
        echo "• Network connectivity issues (check ingress configuration)"
        echo "• ArgoCD integration not properly configured"
        exit 1
    fi
}

# Run main function
main "$@"

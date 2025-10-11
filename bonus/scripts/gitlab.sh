#!/bin/bash

# 42 IOT - GitLab Installation Script
# ====================================

set -euo pipefail

# Load environment variables
if [ -f .env ]; then
    source .env
fi

# Default values
GITLAB_NAMESPACE=${GITLAB_NAMESPACE:-gitlab}

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
NC='\033[0m'

# Logging functions
log_info() {
    echo -e "${BLUE}[GITLAB]${NC} $1"
}

log_success() {
    echo -e "${GREEN}[GITLAB]${NC} $1"
}

log_warning() {
    echo -e "${YELLOW}[GITLAB]${NC} $1"
}

log_error() {
    echo -e "${RED}[GITLAB]${NC} $1"
}

log_progress() {
    echo -e "${CYAN}[GITLAB]${NC} $1"
}

# Error handling
handle_error() {
    log_error "Script failed at line $1"
    exit 1
}

trap 'handle_error $LINENO' ERR

log_info "Installing and configuring GitLab..."

# Create GitLab namespace
log_info "Creating GitLab namespace..."
kubectl apply -f ./manifests/gitlab/namespace.yaml
log_success "Namespace created"

# Install GitLab resources
log_info "Installing GitLab resources..."
kubectl apply -n "$GITLAB_NAMESPACE" -f ./manifests/gitlab/volume.yaml > /dev/null
kubectl apply -n "$GITLAB_NAMESPACE" -f ./manifests/gitlab/deployment.yaml > /dev/null
kubectl apply -n "$GITLAB_NAMESPACE" -f ./manifests/gitlab/service.yaml > /dev/null
log_success "GitLab resources installed"

# Wait for GitLab pod to be running
log_info "Waiting for GitLab pod to be ready..."
expected_pods=1
running_pods=0
timeout=600
elapsed=0

while [ $elapsed -lt $timeout ]; do
    running_pods=$(kubectl get pods -n "$GITLAB_NAMESPACE" --field-selector=status.phase=Running 2>/dev/null | grep -c "gitlab" || echo "0")
    running_pods=$(echo "$running_pods" | tr -d '\n\r' | xargs)
    
    if [ "$running_pods" -eq "$expected_pods" ]; then
        log_success "GitLab pod is running ($running_pods/$expected_pods)"
        break
    else
        log_progress "Waiting for GitLab pod... ($running_pods/$expected_pods) - ${elapsed}s"
        sleep 10
        elapsed=$((elapsed + 10))
    fi
done

if [ $elapsed -ge $timeout ]; then
    log_error "Timeout waiting for GitLab pod to be ready"
    log_info "Current pod status:"
    kubectl get pods -n "$GITLAB_NAMESPACE"
    exit 1
fi

# Apply ingress configuration
log_info "Configuring GitLab ingress..."
kubectl apply -n "$GITLAB_NAMESPACE" -f ./manifests/gitlab/ingress.yaml
log_success "Ingress configured"

# Wait for GitLab service to be ready
log_info "Waiting for GitLab service to be ready..."
timeout=300
elapsed=0
response="000"

while [ $elapsed -lt $timeout ]; do
    response=$(curl -s -o /dev/null -w "%{http_code}" http://localhost/gitlab/ 2>/dev/null || echo "000")
    
    if [ "$response" = "302" ] || [ "$response" = "200" ]; then
        log_success "GitLab service is ready (HTTP $response)"
        break
    else
        log_progress "Waiting for GitLab service... (HTTP $response) - ${elapsed}s"
        sleep 5
        elapsed=$((elapsed + 5))
    fi
done

if [ $elapsed -ge $timeout ]; then
    log_warning "Timeout waiting for GitLab service to be ready"
    log_info "GitLab may still be initializing. Check manually at http://localhost/gitlab"
fi

# Retrieve admin password
log_info "Retrieving GitLab admin password..."
gitlab_pod=$(kubectl get pods -n "$GITLAB_NAMESPACE" -l app=gitlab -o jsonpath='{.items[0].metadata.name}' 2>/dev/null || echo "")

if [ -n "$gitlab_pod" ]; then
    password=$(kubectl exec -n "$GITLAB_NAMESPACE" "$gitlab_pod" -- cat /etc/gitlab/initial_root_password 2>/dev/null | awk '/Password:/ {print $2}' || echo "")
    
    if [ -n "$password" ]; then
        echo "$password" > .gitlab_password
        log_success "GitLab admin password retrieved and saved"
        echo ""
        echo "=========================================="
        echo "GitLab Access Information:"
        echo "URL: http://localhost/gitlab"
        echo "Username: root"
        echo "Password: $password"
        echo "=========================================="
        echo ""
    else
        log_warning "Could not retrieve GitLab password"
        log_info "You can get it manually with:"
        log_info "kubectl exec -n $GITLAB_NAMESPACE $gitlab_pod -- cat /etc/gitlab/initial_root_password"
    fi
else
    log_error "Could not find GitLab pod"
fi

log_success "GitLab installation complete!"
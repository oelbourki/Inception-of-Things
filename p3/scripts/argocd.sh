#!/bin/bash

# 42 IOT - ArgoCD Installation Script
# ====================================

set -euo pipefail

# Load environment variables
if [ -f .env ]; then
    source .env
fi

# Default values
ARGOCD_NAMESPACE=${ARGOCD_NAMESPACE:-argocd}

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
NC='\033[0m'

# Logging functions
log_info() {
    echo -e "${BLUE}[ARGOCD]${NC} $1"
}

log_success() {
    echo -e "${GREEN}[ARGOCD]${NC} $1"
}

log_warning() {
    echo -e "${YELLOW}[ARGOCD]${NC} $1"
}

log_error() {
    echo -e "${RED}[ARGOCD]${NC} $1"
}

log_progress() {
    echo -e "${CYAN}[ARGOCD]${NC} $1"
}

# Error handling
handle_error() {
    log_error "Script failed at line $1"
    exit 1
}

trap 'handle_error $LINENO' ERR

log_info "Installing and configuring ArgoCD..."

# Create ArgoCD namespace
log_info "Creating ArgoCD namespace..."
kubectl apply -f ./manifests/argocd/namespace.yaml
log_success "Namespace created"

# Install ArgoCD
log_info "Installing ArgoCD resources..."
kubectl apply -n "$ARGOCD_NAMESPACE" -f ./manifests/argocd/resource.yaml > /dev/null
log_success "ArgoCD resources installed"

# Wait for ArgoCD pods to be running
log_info "Waiting for ArgoCD pods to be ready..."
expected_pods=7
running_pods=0
timeout=300
elapsed=0

while [ $elapsed -lt $timeout ]; do
    running_pods=$(kubectl get pods -n "$ARGOCD_NAMESPACE" --field-selector=status.phase=Running 2>/dev/null | grep -c "argocd" || echo "0")
    # Remove any whitespace/newlines
    running_pods=$(echo "$running_pods" | tr -d '\n\r' | xargs)
    
    if [ "$running_pods" -eq "$expected_pods" ]; then
        log_success "All ArgoCD pods are running ($running_pods/$expected_pods)"
        break
    else
        log_progress "Waiting for pods... ($running_pods/$expected_pods) - ${elapsed}s"
        sleep 5
        elapsed=$((elapsed + 5))
    fi
done

if [ $elapsed -ge $timeout ]; then
    log_error "Timeout waiting for ArgoCD pods to be ready"
    log_info "Current pod status:"
    kubectl get pods -n "$ARGOCD_NAMESPACE"
    exit 1
fi

# Apply ingress configuration
log_info "Configuring ArgoCD ingress..."
kubectl apply -n "$ARGOCD_NAMESPACE" -f ./manifests/argocd/ingress.yaml
log_success "Ingress configured"

# Retrieve admin password
log_info "Retrieving ArgoCD admin credentials..."
password=$(kubectl -n "$ARGOCD_NAMESPACE" get secret argocd-initial-admin-secret -o jsonpath="{.data.password}" 2>/dev/null | base64 -d 2>/dev/null || echo "")

if [ -n "$password" ]; then
    log_success "ArgoCD credentials retrieved"
    echo ""
    echo "=========================================="
    echo "ArgoCD Access Information:"
    echo "URL: http://localhost/argocd"
    echo "Username: admin"
    echo "Password: $password"
    echo "=========================================="
    echo ""
else
    log_warning "Could not retrieve ArgoCD password"
    log_info "You can get it manually with:"
    log_info "kubectl -n $ARGOCD_NAMESPACE get secret argocd-initial-admin-secret -o jsonpath='{.data.password}' | base64 -d"
fi

log_success "ArgoCD installation complete!"
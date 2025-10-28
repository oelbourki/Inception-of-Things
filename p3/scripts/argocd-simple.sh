#!/bin/bash

# 42 IOT - Simple ArgoCD Installation Script
# ==========================================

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

log_info "Installing ArgoCD using Helm (simpler approach)..."

# Install Helm if not present
if ! command -v helm &> /dev/null; then
    log_info "Installing Helm..."
    curl https://raw.githubusercontent.com/helm/helm/main/scripts/get-helm-3 | bash
    log_success "Helm installed"
fi

# Create ArgoCD namespace
log_info "Creating ArgoCD namespace..."
kubectl create namespace "$ARGOCD_NAMESPACE" --dry-run=client -o yaml | kubectl apply -f -
log_success "Namespace created"

# Add ArgoCD Helm repository
log_info "Adding ArgoCD Helm repository..."
helm repo add argo https://argoproj.github.io/argo-helm
helm repo update

# Install ArgoCD with minimal configuration
log_info "Installing ArgoCD with Helm..."
helm upgrade --install argocd argo/argo-cd \
  --namespace "$ARGOCD_NAMESPACE" \
  --set server.service.type=ClusterIP \
  --set server.ingress.enabled=false \
  --timeout=1m

log_success "ArgoCD installed with Helm"

# Wait for pods to be ready
log_info "Waiting for ArgoCD pods to be ready..."
log_info "Waiting up to 120 seconds for pods..."
kubectl wait --for=condition=ready pod -l app.kubernetes.io/name=argocd-server -n "$ARGOCD_NAMESPACE" --timeout=120s || log_warning "ArgoCD server pod not ready yet, continuing..."
kubectl wait --for=condition=ready pod -l app.kubernetes.io/name=argocd-application-controller -n "$ARGOCD_NAMESPACE" --timeout=120s || log_warning "ArgoCD controller pod not ready yet, continuing..."

log_success "ArgoCD installation completed"

# Get admin password
log_info "Retrieving ArgoCD admin password..."
password=$(kubectl -n "$ARGOCD_NAMESPACE" get secret argocd-initial-admin-secret -o jsonpath="{.data.password}" 2>/dev/null | base64 -d 2>/dev/null || echo "")

if [ -n "$password" ]; then
    log_success "ArgoCD credentials retrieved"
    echo ""
    echo "=========================================="
    echo "ArgoCD Access Information:"
    echo ""
    echo "To access ArgoCD UI, run in a separate terminal:"
    echo "  kubectl port-forward service/argocd-server -n $ARGOCD_NAMESPACE 8080:443"
    echo ""
    echo "Then open in browser:"
    echo "  https://localhost:8080"
    echo ""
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

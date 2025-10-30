#!/bin/bash

# 42 IOT - ArgoCD Installation Script
# ====================================

set -euo pipefail

# Load environment variables from parent directory
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"

if [ -f "$PROJECT_ROOT/.env" ]; then
    source "$PROJECT_ROOT/.env"
fi

# Default values
USERNAME=${USERNAME:-$(whoami)}
CLUSTER_NAME=${CLUSTER_NAME:-$USERNAME}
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

# Set kubeconfig to use the k3d cluster
if command -v k3d &> /dev/null; then
    if k3d cluster list --no-headers 2>/dev/null | grep -q "$CLUSTER_NAME"; then
        export KUBECONFIG="$(k3d kubeconfig write "$CLUSTER_NAME")"
        log_info "Using kubeconfig for cluster: $CLUSTER_NAME"
    fi
fi

log_info "Installing ArgoCD..."

# Verify cluster connectivity
log_info "Verifying cluster connectivity..."
if ! kubectl cluster-info &>/dev/null; then
    log_error "Cannot connect to cluster. Make sure k3d cluster '$CLUSTER_NAME' is running."
    exit 1
fi

# Install Helm if not present
if ! command -v helm &> /dev/null; then
    log_info "Installing Helm..."
    curl -s https://raw.githubusercontent.com/helm/helm/main/scripts/get-helm-3 | bash
    log_success "Helm installed"
fi

# Create ArgoCD namespace
log_info "Creating ArgoCD namespace..."
kubectl create namespace "$ARGOCD_NAMESPACE" --dry-run=client -o yaml | kubectl apply -f -
log_success "Namespace created"

# Apply namespace manifest if exists
if [ -f "$PROJECT_ROOT/manifests/argocd/namespace.yaml" ]; then
    log_info "Applying namespace manifest..."
    kubectl apply -f "$PROJECT_ROOT/manifests/argocd/namespace.yaml"
fi

# Install ArgoCD using official manifests (more standard approach)
log_info "Installing ArgoCD using official manifests..."
kubectl apply -n "$ARGOCD_NAMESPACE" -f https://raw.githubusercontent.com/argoproj/argo-cd/stable/manifests/install.yaml

log_success "ArgoCD installation started"

# Wait for pods to be ready
log_info "Waiting for ArgoCD pods to be ready..."
log_info "Waiting up to 300 seconds for pods..."
kubectl wait --for=condition=ready pod -l app.kubernetes.io/name=argocd-server -n "$ARGOCD_NAMESPACE" --timeout=300s || log_warning "ArgoCD server pod not ready yet, continuing..."
kubectl wait --for=condition=ready pod -l app.kubernetes.io/name=argocd-application-controller -n "$ARGOCD_NAMESPACE" --timeout=300s || log_warning "ArgoCD controller pod not ready yet, continuing..."

# Configure ArgoCD server to allow insecure mode (for local access)
log_info "Configuring ArgoCD server for insecure mode..."
kubectl patch configmap argocd-cmd-params-cm -n "$ARGOCD_NAMESPACE" --type merge -p '{"data":{"server.insecure":"true","server.basehref":"/"}}' 2>/dev/null || {
    log_info "Creating argocd-cmd-params-cm configmap..."
    kubectl create configmap argocd-cmd-params-cm -n "$ARGOCD_NAMESPACE" --from-literal=server.insecure=true --from-literal=server.basehref=/ 2>/dev/null || log_warning "Could not create configmap"
}
log_success "ArgoCD insecure mode configured"

# Restart ArgoCD server to apply configuration
log_info "Restarting ArgoCD server to apply configuration..."
kubectl rollout restart deployment argocd-server -n "$ARGOCD_NAMESPACE" >/dev/null 2>&1 || true
log_info "Waiting for ArgoCD server to restart..."
kubectl wait --for=condition=available --timeout=120s deployment/argocd-server -n "$ARGOCD_NAMESPACE" 2>/dev/null || log_warning "ArgoCD server restart timeout, continuing..."

# Create Ingress for ArgoCD (accessible via k3d port mapping 8081:80)
log_info "Creating Ingress for ArgoCD direct access on port 8081..."
if [ -f "$PROJECT_ROOT/manifests/argocd/ingress.yaml" ]; then
    log_info "Applying Ingress manifest..."
    kubectl apply -f "$PROJECT_ROOT/manifests/argocd/ingress.yaml"
    log_success "ArgoCD Ingress created"
else
    log_warning "Ingress manifest not found, ArgoCD will only be accessible via port-forward"
fi

log_success "ArgoCD installation completed"

# Get admin password
log_info "Retrieving ArgoCD admin password..."
sleep 5
password=$(kubectl -n "$ARGOCD_NAMESPACE" get secret argocd-initial-admin-secret -o jsonpath="{.data.password}" 2>/dev/null | base64 -d 2>/dev/null || echo "")

if [ -n "$password" ]; then
    log_success "ArgoCD credentials retrieved"
    echo ""
    echo "=========================================="
    echo "ArgoCD Access Information:"
    echo ""
    echo "To access ArgoCD UI:"
    echo ""
    echo "ArgoCD is exposed directly via Ingress on port 8081:"
    echo "  URL: http://localhost:8081/ (HTTP - insecure mode enabled)"
    echo ""
    echo "No port-forward needed! (or use 'make argocd-port-forward' if direct access doesn't work)"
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


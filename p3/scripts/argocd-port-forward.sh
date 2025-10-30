#!/bin/bash

# 42 IOT - ArgoCD Port Forward Helper Script
# ===========================================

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
ARGOCD_PORT=${ARGOCD_PORT:-8081}

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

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

# Check if cluster exists
if ! k3d cluster list --no-headers 2>/dev/null | grep -q "^${CLUSTER_NAME} "; then
    log_error "Cluster '$CLUSTER_NAME' not found"
    exit 1
fi

# Set kubeconfig
export KUBECONFIG="$(k3d kubeconfig write "$CLUSTER_NAME" 2>/dev/null)"

# Check if ArgoCD is running
if ! kubectl get pods -n "$ARGOCD_NAMESPACE" -l app.kubernetes.io/name=argocd-server 2>/dev/null | grep -q Running; then
    log_error "ArgoCD server is not running"
    log_info "Run 'make up' first to start ArgoCD"
    exit 1
fi

# Check if port-forward is already running
if pgrep -f "kubectl.*port-forward.*argocd-server.*${ARGOCD_PORT}" > /dev/null; then
    log_warning "Port-forward is already running on port ${ARGOCD_PORT}"
    log_info "Killing existing port-forward..."
    pkill -f "kubectl.*port-forward.*argocd-server.*${ARGOCD_PORT}" || true
    sleep 2
fi

log_info "Starting port-forward for ArgoCD..."
log_info "Cluster: $CLUSTER_NAME"
log_info "Namespace: $ARGOCD_NAMESPACE"
log_info "Port: $ARGOCD_PORT -> 80 (HTTP)"
echo ""

# Get password
password=$(kubectl -n "$ARGOCD_NAMESPACE" get secret argocd-initial-admin-secret -o jsonpath="{.data.password}" 2>/dev/null | base64 -d 2>/dev/null || echo "")

log_success "Port-forward started!"
echo ""
echo "=========================================="
echo "ArgoCD Access Information:"
echo "=========================================="
echo ""
echo "Port-forward is running..."
echo ""
echo "Access ArgoCD UI:"
echo "  URL: http://localhost:${ARGOCD_PORT} (HTTP - insecure mode)"
echo ""
echo "Credentials:"
echo "  Username: admin"
if [ -n "$password" ]; then
    echo "  Password: $password"
else
    echo "  Password: (run 'make argocd-info' to get password)"
fi
echo ""
echo "Press Ctrl+C to stop port-forward"
echo "=========================================="
echo ""

# Start port-forward (use port 80 for HTTP since we enabled insecure mode)
kubectl port-forward service/argocd-server -n "$ARGOCD_NAMESPACE" "${ARGOCD_PORT}:80"


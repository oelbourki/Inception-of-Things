#!/bin/bash

# 42 IOT - Kubectl Setup Script
# ==============================
# This script sets up kubectl to use the k3d cluster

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
    log_info "Available clusters:"
    k3d cluster list 2>/dev/null || log_info "No clusters found"
    exit 1
fi

log_info "Setting up kubectl for cluster: $CLUSTER_NAME"

# Get k3d kubeconfig
K3D_KUBECONFIG=$(k3d kubeconfig write "$CLUSTER_NAME" 2>/dev/null)

if [ ! -f "$K3D_KUBECONFIG" ]; then
    log_error "Failed to get kubeconfig for cluster '$CLUSTER_NAME'"
    exit 1
fi

# Setup kubeconfig directory
KUBECONFIG_DIR="$HOME/.kube"
mkdir -p "$KUBECONFIG_DIR"

# Backup existing config if it exists
if [ -f "$KUBECONFIG_DIR/config" ]; then
    BACKUP_FILE="$KUBECONFIG_DIR/config.backup.$(date +%Y%m%d_%H%M%S)"
    cp "$KUBECONFIG_DIR/config" "$BACKUP_FILE" 2>/dev/null || true
    log_info "Backed up existing config to: $BACKUP_FILE"
fi

# Merge kubeconfig
log_info "Merging kubeconfig into default location..."
if [ -f "$KUBECONFIG_DIR/config" ]; then
    # Merge existing config with k3d config
    KUBECONFIG="$K3D_KUBECONFIG:$KUBECONFIG_DIR/config" kubectl config view --flatten > "$KUBECONFIG_DIR/config.tmp" 2>/dev/null && \
    mv "$KUBECONFIG_DIR/config.tmp" "$KUBECONFIG_DIR/config" 2>/dev/null || \
    cp "$K3D_KUBECONFIG" "$KUBECONFIG_DIR/config"
else
    cp "$K3D_KUBECONFIG" "$KUBECONFIG_DIR/config"
fi

# Set k3d context as default
CONTEXT_NAME="k3d-$CLUSTER_NAME"
if kubectl config get-contexts "$CONTEXT_NAME" &>/dev/null; then
    kubectl config use-context "$CONTEXT_NAME" 2>/dev/null || true
    log_success "Set default context to: $CONTEXT_NAME"
else
    log_warning "Context '$CONTEXT_NAME' not found, but config was merged"
fi

# Verify it works
if kubectl cluster-info &>/dev/null; then
    log_success "Kubectl is now configured and can connect to the cluster"
    echo ""
    echo "You can now use kubectl without setting KUBECONFIG:"
    echo "  kubectl get nodes"
    echo "  kubectl get pods -A"
    echo ""
    echo "Current context:"
    kubectl config current-context 2>/dev/null || echo "  (none)"
else
    log_warning "Kubectl config updated, but cannot verify connection"
    log_info "You may need to run: export KUBECONFIG=\"$K3D_KUBECONFIG\""
fi


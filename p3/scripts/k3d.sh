#!/bin/bash

# 42 IOT - K3D Cluster Setup Script
# ==================================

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
K3D_PORT=${K3D_PORT:-"80:80@loadbalancer 8081:80@loadbalancer 8080:80@loadbalancer 8888:8888@loadbalancer"}
K3D_SERVERS=${K3D_SERVERS:-1}
K3D_AGENTS=${K3D_AGENTS:-3}

# activating kubeconfig
export KUBECONFIG=$(k3d kubeconfig write $CLUSTER_NAME 2>/dev/null || echo "")

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

# Logging functions
log_info() {
    echo -e "${BLUE}[K3D]${NC} $1"
}

log_success() {
    echo -e "${GREEN}[K3D]${NC} $1"
}

log_warning() {
    echo -e "${YELLOW}[K3D]${NC} $1"
}

log_error() {
    echo -e "${RED}[K3D]${NC} $1"
}

# Error handling
handle_error() {
    log_error "Script failed at line $1"
    exit 1
}

trap 'handle_error $LINENO' ERR

log_info "Setting up K3D cluster..."

# Check if cluster already exists
if k3d cluster list 2>/dev/null | grep -q "$CLUSTER_NAME"; then
    log_warning "Cluster '$CLUSTER_NAME' already exists"
    log_info "Deleting existing cluster..."
    k3d cluster delete "$CLUSTER_NAME"
fi

# Create K3D cluster
log_info "Creating K3D cluster '$CLUSTER_NAME'..."
log_info "Configuration:"
log_info "  - Port mapping: $K3D_PORT"
log_info "  - Servers: $K3D_SERVERS"
log_info "  - Agents: $K3D_AGENTS"

# Build the k3d command with proper port mappings
K3D_CMD="k3d cluster create $CLUSTER_NAME --servers $K3D_SERVERS --agents $K3D_AGENTS"

# Add each port mapping as separate --port flags
IFS=' ' read -ra PORTS <<< "$K3D_PORT"
for port in "${PORTS[@]}"; do
    K3D_CMD="$K3D_CMD --port $port"
done

if eval "$K3D_CMD"; then
    log_success "K3D cluster created successfully"
else
    log_error "Cluster creation failed! Check if Docker is running and k3d is installed"
    exit 1
fi

# Export kubeconfig and merge into default location
log_info "Configuring kubectl..."
K3D_KUBECONFIG=$(k3d kubeconfig write "$CLUSTER_NAME")
export KUBECONFIG="$K3D_KUBECONFIG"

# Merge k3d kubeconfig into default kubectl config
log_info "Merging kubeconfig into default location..."
KUBECONFIG_DIR="$HOME/.kube"
mkdir -p "$KUBECONFIG_DIR"

# Backup existing config if it exists
if [ -f "$KUBECONFIG_DIR/config" ]; then
    cp "$KUBECONFIG_DIR/config" "$KUBECONFIG_DIR/config.backup.$(date +%Y%m%d_%H%M%S)" 2>/dev/null || true
fi

# Merge or replace config
if [ -f "$KUBECONFIG_DIR/config" ]; then
    KUBECONFIG="$K3D_KUBECONFIG:$KUBECONFIG_DIR/config" kubectl config view --flatten > "$KUBECONFIG_DIR/config.tmp" 2>/dev/null && \
    mv "$KUBECONFIG_DIR/config.tmp" "$KUBECONFIG_DIR/config" 2>/dev/null || \
    cp "$K3D_KUBECONFIG" "$KUBECONFIG_DIR/config"
else
    cp "$K3D_KUBECONFIG" "$KUBECONFIG_DIR/config"
fi

# Set k3d context as default
kubectl config use-context "k3d-$CLUSTER_NAME" 2>/dev/null || true

# Save kubeconfig to shared directory
mkdir -p "$PROJECT_ROOT/shared"
cp "$K3D_KUBECONFIG" "$PROJECT_ROOT/shared/kubeconfig"
log_success "Kubeconfig merged and saved to shared/kubeconfig"

# Verify cluster is running
log_info "Verifying cluster status..."
if kubectl get nodes >/dev/null 2>&1; then
    log_success "Cluster is running and accessible"
    kubectl get nodes
else
    log_error "Cluster is not accessible"
    exit 1
fi

log_success "K3D setup complete!"


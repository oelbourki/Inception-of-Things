#!/bin/bash

# =============================================================================
# K3s Installation Script for Part 2
# =============================================================================
# This script installs and configures K3s server
# =============================================================================

set -euo pipefail

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

log_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

log_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

log_step() {
    echo -e "${YELLOW}[STEP]${NC} $1"
}

log_step "Installing K3s server..."

# Install K3s server
log_info "Installing K3s server..."
        curl -sfL https://get.k3s.io | sh -s - server \
            --write-kubeconfig-mode 644 \
            --advertise-address 192.168.56.110 \
            --node-ip 192.168.56.110 \
            --flannel-iface eth1 \
            --node-name agiS

# Wait for K3s to be ready
log_info "Waiting for K3s to be ready..."
sleep 30

# Install kubectl
log_info "Installing kubectl..."
curl -LO "https://dl.k8s.io/release/$(curl -L -s https://dl.k8s.io/release/stable.txt)/bin/linux/amd64/kubectl"
chmod +x kubectl
mv kubectl /usr/local/bin/

# Set KUBECONFIG
log_info "Setting up KUBECONFIG..."
export KUBECONFIG=/etc/rancher/k3s/k3s.yaml
echo 'export KUBECONFIG=/etc/rancher/k3s/k3s.yaml' >> ~/.bashrc

# Wait for K3s to be fully ready
log_info "Waiting for K3s to be fully ready..."
while ! kubectl get nodes >/dev/null 2>&1; do
    echo "Waiting for K3s to be ready..."
    sleep 5
done

log_success "K3s server installed and configured successfully"

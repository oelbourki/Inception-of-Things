#!/bin/bash

# 42 IOT - K3s Server Setup Script
# =================================

set -euo pipefail

# Configuration
SERVER_IP="${1:-192.168.56.110}"
LOG_PREFIX="[K3S-SERVER]"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Logging functions
log_info() {
    echo -e "${BLUE}${LOG_PREFIX}${NC} $1"
}

log_success() {
    echo -e "${GREEN}${LOG_PREFIX}${NC} $1"
}

log_warning() {
    echo -e "${YELLOW}${LOG_PREFIX}${NC} $1"
}

log_error() {
    echo -e "${RED}${LOG_PREFIX}${NC} $1"
}

# Error handling
handle_error() {
    log_error "Script failed at line $1"
    exit 1
}

trap 'handle_error $LINENO' ERR

# Main execution
log_info "Starting K3s server setup..."

# Update system packages
log_info "Updating system packages..."
apt update -y

# Install K3s server
log_info "Installing K3s server..."
export K3S_KUBECONFIG_MODE="644"
export INSTALL_K3S_EXEC="server --node-external-ip=${SERVER_IP} --bind-address=${SERVER_IP} --flannel-iface=eth1"

if ! curl -sfL https://get.k3s.io | sh -; then
    log_error "Failed to install K3s"
    exit 1
fi

log_success "K3s server installed successfully"

# Wait for and share token
log_info "Waiting for token generation..."
TIMEOUT=60
while [ ! -f /var/lib/rancher/k3s/server/node-token ]; do
    sleep 2
    TIMEOUT=$((TIMEOUT - 2))
    if [ "$TIMEOUT" -le 0 ]; then
        log_error "Timeout waiting for token generation"
        exit 1
    fi
done

log_info "Sharing cluster token..."
if cp /var/lib/rancher/k3s/server/node-token /vagrant_shared/token; then
    log_success "Token shared successfully"
else
    log_error "Failed to share token"
    exit 1
fi

# Setup aliases and environment
log_info "Setting up environment..."
echo 'export PATH="/sbin:$PATH"' >> "$HOME/.bashrc"
echo "alias k='kubectl'" | sudo tee /etc/profile.d/00-aliases.sh > /dev/null

# Display cluster info
log_success "K3s server setup complete!"
log_info "Server IP: ${SERVER_IP}"
log_info "Use 'kubectl get nodes' to check cluster status"
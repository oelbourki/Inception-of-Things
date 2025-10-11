#!/bin/bash

# 42 IOT - K3s Agent Setup Script
# ================================

set -euo pipefail

# Configuration
MASTER_IP="${1:-192.168.56.110}"
LOG_PREFIX="[K3S-AGENT]"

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
log_info "Starting K3s agent setup..."

# Update system packages
log_info "Updating system packages..."
apt update -y
apt-get install -y curl

# Wait for master token
log_info "Waiting for master node token..."
TIMEOUT=60
while [ ! -f "/vagrant_shared/token" ]; do
    sleep 2
    TIMEOUT=$((TIMEOUT - 2))
    if [ "$TIMEOUT" -le 0 ]; then
        log_error "Timeout waiting for master token"
        exit 1
    fi
done

log_success "Master token found"

# Install K3s agent
log_info "Installing K3s agent..."
log_info "Master node: ${MASTER_IP}"

export K3S_TOKEN_FILE=/vagrant_shared/token
export K3S_URL="https://${MASTER_IP}:6443"
export INSTALL_K3S_EXEC="--flannel-iface=eth1"

if ! curl -sfL https://get.k3s.io | sh -; then
    log_error "Failed to install K3s agent"
    exit 1
fi

log_success "K3s agent installed successfully"

# Setup aliases and environment
log_info "Setting up environment..."
echo 'export PATH="/sbin:$PATH"' >> "$HOME/.bashrc"
echo "alias k='kubectl'" | sudo tee /etc/profile.d/00-aliases.sh > /dev/null

log_success "K3s agent setup complete!"
log_info "Connected to master: ${MASTER_IP}"
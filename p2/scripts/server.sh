#!/bin/bash

# 42 IOT - K3s Server Setup with Applications Script
# ==================================================

set -euo pipefail

# Configuration
SERVER_IP="${1:-192.168.56.110}"
LOG_PREFIX="[K3S-SERVER]"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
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

log_app() {
    echo -e "${CYAN}${LOG_PREFIX}${NC} $1"
}

# Error handling
handle_error() {
    log_error "Script failed at line $1"
    exit 1
}

trap 'handle_error $LINENO' ERR

# Main execution
log_info "Starting K3s server setup with applications..."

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

# Setup aliases and environment
log_info "Setting up environment..."
echo 'export PATH="/sbin:$PATH"' >> "$HOME/.bashrc"
echo "alias k='kubectl'" | sudo tee /etc/profile.d/00-aliases.sh > /dev/null

# Wait for K3s to be ready
log_info "Waiting for K3s to be ready..."
sleep 10

# Deploy applications
log_app "Deploying Application 1..."
kubectl create configmap app-one-html --from-file /vagrant_shared/app1/index.html
kubectl apply -f /vagrant_shared/app1/deployment.yaml
kubectl apply -f /vagrant_shared/app1/service.yaml
log_success "Application 1 deployed"

log_app "Deploying Application 2..."
kubectl create configmap app-two-html --from-file /vagrant_shared/app2/index.html
kubectl apply -f /vagrant_shared/app2/deployment.yaml
kubectl apply -f /vagrant_shared/app2/service.yaml
log_success "Application 2 deployed"

log_app "Deploying Application 3..."
kubectl create configmap app-three-html --from-file /vagrant_shared/app3/index.html
kubectl apply -f /vagrant_shared/app3/deployment.yaml
kubectl apply -f /vagrant_shared/app3/service.yaml
log_success "Application 3 deployed"

log_app "Deploying Ingress..."
kubectl apply -f /vagrant_shared/ingress.yaml
log_success "Ingress deployed"

# Wait for deployments to be ready
log_info "Waiting for applications to be ready..."
kubectl wait --for=condition=available --timeout=300s deployment/app-one-deployment
kubectl wait --for=condition=available --timeout=300s deployment/app-two-deployment
kubectl wait --for=condition=available --timeout=300s deployment/app-three-deployment

# Display cluster info
log_success "K3s server and applications setup complete!"
log_info "Server IP: ${SERVER_IP}"
log_info "Applications available at:"
log_info "  - App1: http://app1.com or http://${SERVER_IP}"
log_info "  - App2: http://app2.com or http://${SERVER_IP}"
log_info "  - App3: http://app3.com or http://${SERVER_IP}"
log_info ""
log_info "Use 'kubectl get pods,svc,ingress' to check status"
#!/bin/bash

# =============================================================================
# Ingress Setup Script for Part 2
# =============================================================================
# This script installs Traefik and configures Ingress for host-based routing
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

log_step "Setting up Ingress..."

# Set KUBECONFIG
export KUBECONFIG=/etc/rancher/k3s/k3s.yaml

# Wait for Traefik to be ready (K3s comes with Traefik by default)
log_info "Waiting for Traefik to be ready..."
sleep 30

# Create Ingress resource
log_info "Creating Ingress resource..."
kubectl apply -f /vagrant/k8s/ingress/iot-apps-ingress.yaml

log_success "Ingress setup completed successfully"

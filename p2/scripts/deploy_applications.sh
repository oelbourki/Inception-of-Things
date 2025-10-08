#!/bin/bash

# =============================================================================
# Applications Deployment Script for Part 2
# =============================================================================
# This script deploys the three applications with their configurations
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

log_step "Deploying applications..."

# Set KUBECONFIG
export KUBECONFIG=/etc/rancher/k3s/k3s.yaml

# Create namespace
log_info "Creating namespace for applications..."
kubectl create namespace iot-apps --dry-run=client -o yaml | kubectl apply -f -

# Deploy App 1
log_info "Deploying App 1..."
kubectl apply -f /vagrant/k8s/deployments/app1.yaml
kubectl apply -f /vagrant/k8s/services/app1-service.yaml
kubectl apply -f /vagrant/k8s/configmaps/app1-html.yaml

# Deploy App 2 (with 3 replicas)
log_info "Deploying App 2 (3 replicas)..."
kubectl apply -f /vagrant/k8s/deployments/app2.yaml
kubectl apply -f /vagrant/k8s/services/app2-service.yaml
kubectl apply -f /vagrant/k8s/configmaps/app2-html.yaml

# Deploy App 3 (default)
log_info "Deploying App 3 (default)..."
kubectl apply -f /vagrant/k8s/deployments/app3.yaml
kubectl apply -f /vagrant/k8s/services/app3-service.yaml
kubectl apply -f /vagrant/k8s/configmaps/app3-html.yaml

# Wait for deployments to be ready
log_info "Waiting for deployments to be ready..."
kubectl wait --for=condition=available --timeout=300s deployment/app1 -n iot-apps
kubectl wait --for=condition=available --timeout=300s deployment/app2 -n iot-apps
kubectl wait --for=condition=available --timeout=300s deployment/app3 -n iot-apps

log_success "Applications deployed successfully"







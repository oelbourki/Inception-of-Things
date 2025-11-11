#!/bin/bash

# 42 IOT - Simplified GitLab Installation Script
# ==============================================
# Installs GitLab with minimal components for faster local development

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
GITLAB_NAMESPACE=${GITLAB_NAMESPACE:-gitlab}
GITLAB_DOMAIN=${GITLAB_DOMAIN:-gitlab.k3d.gitlab.com}

# Set kubeconfig
export KUBECONFIG=$(k3d kubeconfig write "$CLUSTER_NAME" 2>/dev/null || echo "")

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

# Logging functions
log_info() {
    echo -e "${BLUE}[GITLAB-SIMPLIFIED]${NC} $1"
}

log_success() {
    echo -e "${GREEN}[GITLAB-SIMPLIFIED]${NC} $1"
}

log_warning() {
    echo -e "${YELLOW}[GITLAB-SIMPLIFIED]${NC} $1"
}

log_error() {
    echo -e "${RED}[GITLAB-SIMPLIFIED]${NC} $1"
}

# Error handling
handle_error() {
    log_error "Script failed at line $1"
    exit 1
}

trap 'handle_error $LINENO' ERR

log_info "Setting up Simplified GitLab in K3D cluster..."
log_info "This deployment disables non-essential components for faster installation"

# Check if cluster exists
if ! k3d cluster list 2>/dev/null | grep -q "$CLUSTER_NAME"; then
    log_error "Cluster '$CLUSTER_NAME' not found. Please run Part 3 setup first."
    exit 1
fi

# Create GitLab namespace
log_info "Creating GitLab namespace..."
if kubectl get namespace "$GITLAB_NAMESPACE" >/dev/null 2>&1; then
    log_warning "Namespace '$GITLAB_NAMESPACE' already exists"
else
    if [ -f "$PROJECT_ROOT/manifests/gitlab/namespace.yaml" ]; then
        kubectl apply -f "$PROJECT_ROOT/manifests/gitlab/namespace.yaml"
    else
        kubectl create namespace "$GITLAB_NAMESPACE"
    fi
    log_success "Namespace '$GITLAB_NAMESPACE' created"
fi

# Add /etc/hosts entry for GitLab domain
log_info "Configuring GitLab domain..."
HOST_ENTRY="127.0.0.1 $GITLAB_DOMAIN"
HOSTS_FILE="/etc/hosts"

if grep -q "$GITLAB_DOMAIN" "$HOSTS_FILE" 2>/dev/null; then
    log_success "Host entry already exists in $HOSTS_FILE"
else
    log_info "Adding host entry to $HOSTS_FILE automatically..."
    if [[ "$OSTYPE" == "linux-gnu"* ]]; then
        echo "$HOST_ENTRY" | sudo tee -a "$HOSTS_FILE" > /dev/null
        log_success "Host entry added automatically"
    elif [[ "$OSTYPE" == "darwin"* ]]; then
        if echo "$HOST_ENTRY" | sudo tee -a "$HOSTS_FILE" > /dev/null 2>&1; then
            log_success "Host entry added automatically"
        else
            log_warning "Could not add host entry automatically (sudo may require password)"
            echo "Please add this line to $HOSTS_FILE manually:"
            echo "  $HOST_ENTRY"
        fi
    else
        log_warning "Unknown OS type, cannot automatically add host entry"
        echo "Please add this line to $HOSTS_FILE manually:"
        echo "  $HOST_ENTRY"
    fi
fi

# Check if GitLab is already installed
if helm list -n "$GITLAB_NAMESPACE" 2>/dev/null | grep -q "gitlab"; then
    log_warning "GitLab is already installed"
    log_info "Skipping GitLab installation (already installed)"
    log_info "If you need to reinstall, run: helm uninstall gitlab -n $GITLAB_NAMESPACE"
    INSTALLED=true
else
    INSTALLED=false
fi

# Install GitLab if not already installed
if [ "$INSTALLED" = false ]; then
    # Add GitLab Helm repository
    log_info "Adding GitLab Helm repository..."
    helm repo add gitlab https://charts.gitlab.io/ 2>/dev/null || log_warning "Repository may already exist"
    helm repo update
    log_success "Helm repository configured"

    # Check if simplified values file exists
    VALUES_FILE="$PROJECT_ROOT/manifests/gitlab/values-simplified.yaml"
    if [ -f "$VALUES_FILE" ]; then
        log_info "Using simplified configuration from $VALUES_FILE"
        VALUES_ARG="-f $VALUES_FILE"
    else
        log_warning "Simplified values file not found, using minimal defaults"
        VALUES_ARG=""
    fi

    # Install GitLab with simplified configuration
    log_info "Installing Simplified GitLab (this will take 10-12 minutes)..."
    log_info "Disabled components: Registry, KAS, MinIO, GitLab Exporter"
    log_info "This reduces installation time and resource usage"

    helm upgrade --install gitlab gitlab/gitlab \
      -n "$GITLAB_NAMESPACE" \
      $VALUES_ARG \
      --set certmanager-issuer.email=gitlab@k3d.local \
      --set global.hosts.domain=k3d.gitlab.com \
      --set global.hosts.externalIP=0.0.0.0 \
      --set global.hosts.https=false \
      --set global.registry.enabled=false \
      --set global.kas.enabled=false \
      --set global.minio.enabled=false \
      --set global.gitlab-exporter.enabled=false \
      --timeout 1800s

    log_success "GitLab installation started"

    # Wait for GitLab web service to be ready
    log_info "Waiting for GitLab to be ready (this may take 10-12 minutes)..."
    log_info "You can monitor progress with: kubectl get pods -n $GITLAB_NAMESPACE"

    kubectl wait --for=condition=ready --timeout=1200s pod -l app=webservice -n "$GITLAB_NAMESPACE" || {
        log_warning "GitLab may still be initializing. Check pods with: kubectl get pods -n $GITLAB_NAMESPACE"
    }
    log_success "GitLab is ready!"
fi

# Create Ingress for GitLab
log_info "Creating Ingress for GitLab..."
if [ -f "$PROJECT_ROOT/manifests/gitlab/ingress.yaml" ]; then
    kubectl apply -f "$PROJECT_ROOT/manifests/gitlab/ingress.yaml"
    log_success "GitLab Ingress created"
    log_info "GitLab access via Ingress: http://$GITLAB_DOMAIN:8181 (requires k3d port mapping 8181:80@loadbalancer)"
else
    log_warning "Ingress manifest not found, GitLab will only be accessible via configured Services"
fi

# Get and display GitLab credentials
log_info "Retrieving GitLab credentials..."
sleep 5
password=$(kubectl get secret gitlab-gitlab-initial-root-password -n "$GITLAB_NAMESPACE" -o jsonpath="{.data.password}" 2>/dev/null | base64 -d 2>/dev/null || echo "")

if [ -n "$password" ]; then
    log_success "GitLab credentials retrieved"
    echo ""
    echo "=========================================="
    echo "Simplified GitLab Access Information:"
    echo ""
    echo "Login: root"
    echo "Password: $password"
    echo ""
    echo "Access:"
    echo "  http://$GITLAB_DOMAIN:8181"
    echo ""
    echo "Note: This is a simplified deployment with:"
    echo "  - Registry: Disabled"
    echo "  - KAS: Disabled"
    echo "  - MinIO: Disabled"
    echo "  - GitLab Exporter: Disabled"
    echo "  - Full Git functionality: Enabled"
    echo "=========================================="
    echo ""
else
    log_warning "Could not retrieve GitLab password"
    log_info "You can get it manually with:"
    log_info "kubectl get secret gitlab-gitlab-initial-root-password -n $GITLAB_NAMESPACE -o jsonpath='{.data.password}' | base64 -d"
fi

log_success "Simplified GitLab installation complete!"


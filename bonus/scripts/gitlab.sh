#!/bin/bash

# 42 IOT - GitLab Installation Script
# ====================================
# Installs GitLab in K3D cluster using Helm charts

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
    echo -e "${BLUE}[GITLAB]${NC} $1"
}

log_success() {
    echo -e "${GREEN}[GITLAB]${NC} $1"
}

log_warning() {
    echo -e "${YELLOW}[GITLAB]${NC} $1"
}

log_error() {
    echo -e "${RED}[GITLAB]${NC} $1"
}

# Error handling
handle_error() {
    log_error "Script failed at line $1"
    exit 1
}

trap 'handle_error $LINENO' ERR

log_info "Setting up GitLab in K3D cluster..."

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
        # macOS - try to add automatically with sudo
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

# Verify the entry was added
if grep -q "$GITLAB_DOMAIN" "$HOSTS_FILE" 2>/dev/null; then
    log_success "GitLab domain configured: $GITLAB_DOMAIN → 127.0.0.1"
else
    log_warning "Host entry verification failed. GitLab may not be accessible via $GITLAB_DOMAIN"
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

    # Install GitLab
    log_info "Installing GitLab (this will take 15-20 minutes)..."
    log_info "Using minimal configuration for local development..."

    helm upgrade --install gitlab gitlab/gitlab \
      -n "$GITLAB_NAMESPACE" \
      -f https://gitlab.com/gitlab-org/charts/gitlab/raw/master/examples/values-minikube-minimum.yaml \
      --set global.hosts.domain=k3d.gitlab.com \
      --set global.hosts.externalIP=0.0.0.0 \
      --set global.hosts.https=false \
      --timeout 600s

    log_success "GitLab installation started"

    # Wait for GitLab web service to be ready
    log_info "Waiting for GitLab to be ready (this may take 15-20 minutes)..."
    log_info "You can monitor progress with: kubectl get pods -n $GITLAB_NAMESPACE"

    kubectl wait --for=condition=ready --timeout=1200s pod -l app=webservice -n "$GITLAB_NAMESPACE" || {
        log_warning "GitLab may still be initializing. Check pods with: kubectl get pods -n $GITLAB_NAMESPACE"
    }
    log_success "GitLab is ready!"
fi

# Create Ingress for GitLab (optional - for direct access via k3d port mapping)
log_info "Creating Ingress for GitLab..."
if [ -f "$PROJECT_ROOT/manifests/gitlab/ingress.yaml" ]; then
    kubectl apply -f "$PROJECT_ROOT/manifests/gitlab/ingress.yaml"
    log_success "GitLab Ingress created"
    log_info "GitLab access via port-forward: http://localhost (port 80, started automatically)"
    log_info "GitLab access via Ingress: http://$GITLAB_DOMAIN:8080 (requires k3d port mapping 8080:80@loadbalancer)"
else
    log_warning "Ingress manifest not found, GitLab will only be accessible via port-forward"
fi

# Get and display GitLab credentials
log_info "Retrieving GitLab credentials..."
sleep 5
password=$(kubectl get secret gitlab-gitlab-initial-root-password -n "$GITLAB_NAMESPACE" -o jsonpath="{.data.password}" 2>/dev/null | base64 -d 2>/dev/null || echo "")

if [ -n "$password" ]; then
    log_success "GitLab credentials retrieved"
    echo ""
    echo "=========================================="
    echo "GitLab Access Information:"
    echo ""
    echo "Login: root"
    echo "Password: $password"
    echo ""
    echo "Access options:"
    echo "  1. Via Port-Forward: http://localhost (automatically started)"
    echo "  2. Via Ingress: http://$GITLAB_DOMAIN:8080"
    echo "=========================================="
    echo ""
    
    # Save password to temp file for migrate script
    echo "GITLAB_PASSWORD=$password" > "$PROJECT_ROOT/.gitlab_password" 2>/dev/null || true
    
    # Start port-forward automatically (like the working script)
    log_info "Starting GitLab port-forward in background..."
    if pgrep -f "kubectl.*port-forward.*gitlab-webservice.*80:8181" > /dev/null; then
        log_success "Port-forward is already running"
    else
        nohup kubectl port-forward svc/gitlab-webservice-default -n "$GITLAB_NAMESPACE" 80:8181 > /dev/null 2>&1 &
        sleep 2
        if pgrep -f "kubectl.*port-forward.*gitlab-webservice.*80:8181" > /dev/null; then
            log_success "Port-forward started automatically ✓"
            log_info "GitLab is accessible at: http://localhost"
            log_info "To stop port-forward: pkill -f 'kubectl.*port-forward.*gitlab-webservice.*80:8181'"
        else
            log_warning "Failed to start port-forward automatically"
            log_info "Start manually with: make gitlab-port-forward"
        fi
    fi
else
    log_warning "Could not retrieve GitLab password"
    log_info "You can get it manually with:"
    log_info "kubectl get secret gitlab-gitlab-initial-root-password -n $GITLAB_NAMESPACE -o jsonpath='{.data.password}' | base64 -d"
fi

log_success "GitLab installation complete!"

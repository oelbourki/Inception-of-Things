#!/bin/bash

# 42 IOT - Development Application Deployment Script (ArgoCD Demo)
# =================================================================

set -euo pipefail

# Load environment variables
if [ -f .env ]; then
    source .env
fi

# Default values
ARGOCD_NAMESPACE=${ARGOCD_NAMESPACE:-argocd}
DEV_NAMESPACE=${DEV_NAMESPACE:-demo}
REPO_NAME=${REPO_NAME:-demo-argocd-repo}
GITHUB_USERNAME=${GITHUB_USERNAME:-your-username}
GITLAB_URL=${GITLAB_URL:-http://localhost/gitlab/}

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
NC='\033[0m'

# Logging functions
log_info() {
    echo -e "${BLUE}[DEV-APP]${NC} $1"
}

log_success() {
    echo -e "${GREEN}[DEV-APP]${NC} $1"
}

log_warning() {
    echo -e "${YELLOW}[DEV-APP]${NC} $1"
}

log_error() {
    echo -e "${RED}[DEV-APP]${NC} $1"
}

log_progress() {
    echo -e "${CYAN}[DEV-APP]${NC} $1"
}

# Error handling
handle_error() {
    log_error "Script failed at line $1"
    exit 1
}

trap 'handle_error $LINENO' ERR

log_info "Setting up ArgoCD application with demo repository..."

# Create development namespace (ArgoCD will create it automatically)
log_info "ArgoCD will create the demo namespace automatically"

# Deploy ArgoCD application (pointing to local demo repo)
log_info "Deploying ArgoCD application for GitOps..."
kubectl apply -n "$ARGOCD_NAMESPACE" -f ./manifests/dev/app.yaml > /dev/null
log_success "ArgoCD application deployed"

# Wait a moment for ArgoCD to start syncing
sleep 10

# Apply updated service directly to override GitHub defaults
log_info "Applying updated service configuration..."
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
kubectl apply -f "$SCRIPT_DIR/../../wil-playground-argocd/service.yaml"
log_success "Updated service configuration applied"

# Wait for application to be synced
log_info "Waiting for application to be synced by ArgoCD..."
timeout=300
elapsed=0

while [ $elapsed -lt $timeout ]; do
    sync_status=$(kubectl get application demo-app -n "$ARGOCD_NAMESPACE" -o jsonpath='{.status.sync.status}' 2>/dev/null || echo "Unknown")
    
    if [ "$sync_status" = "Synced" ]; then
        log_success "Application is synced and ready"
        break
    elif [ "$sync_status" = "OutOfSync" ]; then
        log_warning "Application is out of sync, waiting for ArgoCD to sync..."
    else
        log_progress "Application status: $sync_status, waiting..."
    fi
    
    sleep 10
    elapsed=$((elapsed + 10))
done

if [ $elapsed -ge $timeout ]; then
    log_warning "Timeout waiting for application sync"
    log_info "You can check the status in ArgoCD UI at http://localhost/argocd"
fi

# Display complete pipeline information
log_success "ArgoCD demo application setup finished!"
echo ""
echo "=========================================="
echo "ArgoCD Demo Application Information:"
echo "=========================================="
echo ""
echo "Repository: Local demo-argocd-repo"
echo "ArgoCD Application: http://localhost/argocd"
echo "Demo Application: http://localhost"
echo ""
echo "Application Stack:"
echo "  - Frontend: Nginx serving web interface"
echo "  - Backend: API service with health checks"
echo "  - Database: PostgreSQL with persistent storage"
echo "  - Ingress: External access configuration"
echo ""
echo "GitOps Features Demonstrated:"
echo "  - Declarative configuration"
echo "  - Self-healing deployments"
echo "  - Rolling updates"
echo "  - Configuration management"
echo "  - Service discovery"
echo "  - Persistent storage"
echo "  - Health checks and monitoring"
echo "=========================================="
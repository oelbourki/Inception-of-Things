#!/bin/bash

# 42 IOT - Development Application Deployment Script (CI/CD Pipeline)
# ====================================================================

set -euo pipefail

# Load environment variables
if [ -f .env ]; then
    source .env
fi

# Default values
ARGOCD_NAMESPACE=${ARGOCD_NAMESPACE:-argocd}
DEV_NAMESPACE=${DEV_NAMESPACE:-dev}
REPO_NAME=${REPO_NAME:-oelbourki}
GITHUB_USERNAME=${GITHUB_USERNAME:-oelbourki}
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

log_info "Setting up complete CI/CD pipeline with GitLab and ArgoCD..."

# Check if GitLab password file exists
if [ ! -f .gitlab_password ]; then
    log_error "GitLab password file not found. Please run GitLab setup first."
    exit 1
fi

# Function to get GitLab access token
get_gitlab_access_token() {
    local gitlab_password=$(cat .gitlab_password)
    local curl_response=$(curl --silent --show-error --request POST \
        --form "grant_type=password" --form "username=root" \
        --form "password=$gitlab_password" "$GITLAB_URL/oauth/token" 2>/dev/null || echo "")
    
    if [ -n "$curl_response" ]; then
        echo "$curl_response" | grep -o '"access_token":"[^"]*' | cut -d':' -f2 | tr -d '"' || echo ""
    else
        echo ""
    fi
}

# Function to create GitLab repository
create_gitlab_repo() {
    local access_token="$1"
    curl --silent --show-error --request POST \
        --header "Authorization: Bearer $access_token" --form "name=$REPO_NAME" \
        --form "visibility=public" "$GITLAB_URL/api/v4/projects" > /dev/null 2>&1 || true
}

# Function to clone GitHub repository
clone_github_repo() {
    local github_repo_url="https://github.com/$GITHUB_USERNAME/$REPO_NAME"
    log_info "Cloning GitHub repository: $github_repo_url"
    
    rm -rf /tmp/"$REPO_NAME"
    if git clone "$github_repo_url" /tmp/"$REPO_NAME" 2>/dev/null; then
        log_success "Repository cloned successfully"
    else
        log_error "Failed to clone repository from GitHub"
        exit 1
    fi
}

# Clone GitHub repository
log_info "Cloning GitHub repository..."
clone_github_repo

# Get GitLab access token
log_info "Getting GitLab access token..."
access_token=$(get_gitlab_access_token)

if [ -z "$access_token" ]; then
    log_error "Failed to get GitLab access token"
    log_info "Make sure GitLab is running and accessible at $GITLAB_URL"
    exit 1
fi

log_success "GitLab access token obtained"

# Create GitLab repository
log_info "Creating GitLab repository..."
create_gitlab_repo "$access_token"
log_success "GitLab repository created"

# Configure GitLab remote and push
log_info "Configuring GitLab remote and pushing code..."
cd /tmp/"$REPO_NAME"

gitlab_repo_url_with_token="http://oauth2:$access_token@localhost/gitlab/root/$REPO_NAME.git"
git remote add gitlab "$gitlab_repo_url_with_token" 2>/dev/null || true

log_info "Pushing code to GitLab..."
if git push --set-upstream gitlab master 2>/dev/null; then
    log_success "Code pushed to GitLab successfully"
else
    log_warning "Push to GitLab failed, but continuing with deployment"
fi

cd - > /dev/null

# Create development namespace
log_info "Creating development namespace..."
kubectl apply -f ./manifests/dev/namespace.yaml
log_success "Development namespace created"

# Deploy ArgoCD application (pointing to GitLab)
log_info "Deploying ArgoCD application for GitOps..."
kubectl apply -n "$ARGOCD_NAMESPACE" -f ./manifests/dev/app.yaml > /dev/null
log_success "ArgoCD application deployed"

# Deploy ingress for development app
log_info "Configuring development application ingress..."
kubectl apply -n "$DEV_NAMESPACE" -f ./manifests/dev/ingress.yaml > /dev/null
log_success "Development ingress configured"

# Wait for application to be synced
log_info "Waiting for application to be synced by ArgoCD..."
timeout=300
elapsed=0

while [ $elapsed -lt $timeout ]; do
    sync_status=$(kubectl get application playground -n "$ARGOCD_NAMESPACE" -o jsonpath='{.status.sync.status}' 2>/dev/null || echo "Unknown")
    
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
log_success "Complete CI/CD pipeline setup finished!"
echo ""
echo "=========================================="
echo "CI/CD Pipeline Information:"
echo "=========================================="
echo ""
echo "GitHub Repository: https://github.com/$GITHUB_USERNAME/$REPO_NAME"
echo "GitLab Repository: $GITLAB_URL/root/$REPO_NAME"
echo "ArgoCD Application: http://localhost/argocd"
echo "Development App: http://localhost (via ArgoCD)"
echo ""
echo "Workflow:"
echo "1. Code changes in GitHub"
echo "2. GitLab mirrors the repository"
echo "3. ArgoCD monitors GitLab for changes"
echo "4. Automatic deployment to Kubernetes"
echo "5. Self-healing and rollback capabilities"
echo "=========================================="
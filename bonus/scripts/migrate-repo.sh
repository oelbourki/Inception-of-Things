#!/bin/bash

# 42 IOT - Repository Migration Script (VM Installation)
# =======================================================
# Migrates oel-bour-playground-argocd repository from GitHub to GitLab in VM

set -euo pipefail

# Load environment variables from parent directory
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"

if [ -f "$PROJECT_ROOT/.env" ]; then
    source "$PROJECT_ROOT/.env"
fi

# Default values
GITLAB_VM_IP=${GITLAB_VM_IP:-192.168.57.10}
GITLAB_PORT=${GITLAB_PORT:-8885}
REPO_NAME=${REPO_NAME:-oel-bour-playground-argocd}
GITHUB_USER=${GITHUB_USER:-oelbourki}
CLUSTER_NAME=${CLUSTER_NAME:-$(whoami)}

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

# Logging functions
log_info() {
    echo -e "${BLUE}[MIGRATE]${NC} $1"
}

log_success() {
    echo -e "${GREEN}[MIGRATE]${NC} $1"
}

log_warning() {
    echo -e "${YELLOW}[MIGRATE]${NC} $1"
}

log_error() {
    echo -e "${RED}[MIGRATE]${NC} $1"
}

log_info "Migrating repository from GitHub to GitLab (VM)..."

# Default values
GITLAB_VM_IP=${GITLAB_VM_IP:-192.168.57.10}
GITLAB_PORT=${GITLAB_PORT:-8885}

# Check if GitLab is accessible
log_info "Checking GitLab accessibility..."
HTTP_CODE=$(curl -s -o /dev/null -w '%{http_code}' http://localhost:$GITLAB_PORT/users/sign_in)
if ! echo "$HTTP_CODE" | grep -qE "^(200|302)$"; then
    log_error "GitLab is not accessible (HTTP $HTTP_CODE). Please install it first: make up"
    exit 1
fi

# Get GitLab password
log_info "Retrieving GitLab credentials..."
GITLAB_PASSWORD=$(sudo cat /etc/gitlab/initial_root_password 2>/dev/null | grep 'Password:' | cut -d' ' -f2 2>/dev/null || echo "")

if [ -z "$GITLAB_PASSWORD" ]; then
    log_error "Could not retrieve GitLab password"
    exit 1
fi

log_success "GitLab credentials retrieved"

# Setup Git credentials
log_info "Setting up Git credentials..."
GITLAB_URL="http://$GITLAB_VM_IP:$GITLAB_PORT"
cat > ~/.netrc << EOF
machine $GITLAB_VM_IP
login root
password $GITLAB_PASSWORD
EOF
chmod 600 ~/.netrc || {
    log_error "Failed to setup Git credentials"
    exit 1
}
log_success "Git credentials configured"

# Clone from GitHub
log_info "Cloning repository from GitHub..."
TEMP_DIR=$(mktemp -d)
cd "$TEMP_DIR"
git clone "https://github.com/$GITHUB_USER/$REPO_NAME.git" github-repo || {
    log_error "Failed to clone from GitHub"
    exit 1
}
log_success "Repository cloned from GitHub"

# Create repository in GitLab if it doesn't exist using GitLab Rails console
log_info "Checking if repository exists in GitLab..."
REPO_EXISTS=$(sudo gitlab-rails runner "project = Project.find_by_full_path('root/$REPO_NAME'); puts project ? 'exists' : 'not_found'" 2>/dev/null | grep -q "exists" && echo "exists" || echo "not_found")

if [ "$REPO_EXISTS" != "exists" ]; then
    log_info "Repository does not exist. Creating it in GitLab..."
    CREATE_RESULT=$(sudo gitlab-rails runner "
        user = User.find_by_username('root')
        if user.nil?
          puts 'ERROR: root user not found'
          exit 1
        end
        
        project = Project.find_by_full_path('root/$REPO_NAME')
        if project.nil?
          project = Projects::CreateService.new(user, {
            name: '$REPO_NAME',
            namespace_id: user.namespace.id,
            visibility_level: Gitlab::VisibilityLevel::PUBLIC,
            skip_disk_validation: true
          }).execute
          
          if project.persisted?
            puts 'SUCCESS: Repository created'
          else
            puts \"ERROR: #{project.errors.full_messages.join(', ')}\"
            exit 1
          end
        else
          puts 'EXISTS: Repository already exists'
          project.update(visibility_level: Gitlab::VisibilityLevel::PUBLIC) if project.visibility_level != 'public'
        end
    " 2>/dev/null)
    
    if echo "$CREATE_RESULT" | grep -q "SUCCESS\|EXISTS"; then
        log_success "Repository created/verified in GitLab (Public)"
    else
        log_error "Failed to create repository via GitLab Rails"
        log_info "Output: $CREATE_RESULT"
        log_info ""
        log_info "You can create it manually:"
        log_info "1. Open: http://$GITLAB_VM_IP:$GITLAB_PORT"
        log_info "2. Login: root / [password from 'make gitlab-info']"
        log_info "3. Create project: $REPO_NAME (Public, no README)"
        exit 1
    fi
else
    log_success "Repository already exists in GitLab"
    # Ensure it's public
    log_info "Ensuring repository is public..."
    sudo gitlab-rails runner "
        project = Project.find_by_full_path('root/$REPO_NAME')
        if project && project.visibility_level != 'public'
          project.update(visibility_level: Gitlab::VisibilityLevel::PUBLIC)
          puts 'Visibility updated to public'
        end
    " >/dev/null 2>&1 && log_success "Repository visibility verified (public)" || log_warning "Could not verify visibility"
fi

# Clone from GitLab (empty)
log_info "Cloning repository from GitLab..."
cd "$TEMP_DIR"
git clone "$GITLAB_URL/root/$REPO_NAME.git" gitlab-repo || {
    log_error "Failed to clone from GitLab"
    log_info "Repository URL: $GITLAB_URL/root/$REPO_NAME.git"
    exit 1
}
log_success "Repository cloned from GitLab"

# Copy manifests directory
log_info "Copying manifests directory..."
cp -r github-repo/manifests gitlab-repo/ || {
    log_error "Failed to copy manifests directory"
    exit 1
}
log_success "Manifests copied"

# Commit and push to GitLab
log_info "Pushing to GitLab..."
cd gitlab-repo
git config user.name "root"
git config user.email "root@gitlab.local"
git add manifests/
git commit -m "Migrate from GitHub" || log_warning "Nothing to commit (may already be up to date)"
git push origin main || git push origin master || {
    log_error "Failed to push to GitLab"
    exit 1
}
log_success "Repository pushed to GitLab"

# Update ArgoCD Application
log_info "Updating ArgoCD Application..."
export KUBECONFIG=$(k3d kubeconfig write "$CLUSTER_NAME" 2>/dev/null || echo "")
kubectl patch application oel-bour-playground-app -n argocd --type merge -p "{\"spec\":{\"source\":{\"repoURL\":\"$GITLAB_URL/root/$REPO_NAME.git\"}}}" 2>/dev/null || {
    log_warning "Could not update ArgoCD Application automatically"
    log_info "Update manually: kubectl edit application oel-bour-playground-app -n argocd"
    log_info "Change repoURL to: $GITLAB_URL/root/$REPO_NAME.git"
}

# Cleanup
rm -rf "$TEMP_DIR"

log_success "Repository migration complete!"
log_info "ArgoCD should now sync from GitLab at: $GITLAB_URL/root/$REPO_NAME.git"

#!/bin/bash

# 42 IOT - Repository Migration Script
# =====================================
# Migrates wil-playground-argocd repository from GitHub to local GitLab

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
REPO_NAME=${REPO_NAME:-wil-playground-argocd}
GITHUB_USER=${GITHUB_USER:-oelbourki}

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

# Error handling
handle_error() {
    log_error "Script failed at line $1"
    exit 1
}

trap 'handle_error $LINENO' ERR

log_info "Migrating repository from GitHub to GitLab..."

# Check prerequisites
if ! kubectl get namespace "$GITLAB_NAMESPACE" >/dev/null 2>&1; then
    log_error "GitLab namespace not found. Please install GitLab first: make up"
    exit 1
fi

# Get GitLab password
log_info "Retrieving GitLab credentials..."
GITLAB_PASSWORD=$(kubectl get secret gitlab-gitlab-initial-root-password -n "$GITLAB_NAMESPACE" -o jsonpath="{.data.password}" 2>/dev/null | base64 -d 2>/dev/null || echo "")

if [ -z "$GITLAB_PASSWORD" ]; then
    log_error "Could not retrieve GitLab password"
    exit 1
fi

log_success "GitLab credentials retrieved"

# Check if GitLab is accessible
log_info "Checking GitLab accessibility..."
if ! kubectl get svc gitlab-webservice-default -n "$GITLAB_NAMESPACE" >/dev/null 2>&1; then
    log_error "GitLab web service not found. Is GitLab installed?"
    exit 1
fi

# Setup Git credentials
log_info "Setting up Git credentials..."
NETRC_FILE="$HOME/.netrc"
GITLAB_URL="http://$GITLAB_DOMAIN"

cat > "$NETRC_FILE" << EOF
machine $GITLAB_DOMAIN
login root
password $GITLAB_PASSWORD
EOF

chmod 600 "$NETRC_FILE"
log_success "Git credentials configured"

# Check if port-forward is needed
log_info "Checking GitLab connectivity..."
if ! curl -s -o /dev/null -w "%{http_code}" "http://$GITLAB_DOMAIN" | grep -q "200\|301\|302"; then
    log_warning "GitLab not accessible via $GITLAB_DOMAIN"
    log_info "Please ensure port-forward is running: make gitlab-port-forward"
    log_info "Or access GitLab at: http://localhost:8080 (if port-forward on 8080)"
    GITLAB_URL="http://localhost:8080"
fi

# Create repository in GitLab automatically via API
echo ""
log_info "Creating repository in GitLab automatically via API..."
GITLAB_API_URL="$GITLAB_URL/api/v4"

# First, try to create a personal access token (if needed) or use root password
# GitLab API v4 supports using root password as token in some cases
log_info "Attempting to create repository via GitLab API..."

# Try with root password as personal access token (GitLab allows this)
CREATE_RESPONSE=$(curl -s -w "\n%{http_code}" -X POST "$GITLAB_API_URL/projects" \
  -H "PRIVATE-TOKEN: $GITLAB_PASSWORD" \
  -H "Content-Type: application/json" \
  -d "{
    \"name\": \"$REPO_NAME\",
    \"namespace_id\": null,
    \"visibility\": \"public\",
    \"initialize_with_readme\": false
  }" 2>/dev/null || echo -e "\n000")

HTTP_CODE=$(echo "$CREATE_RESPONSE" | tail -1)
CREATE_BODY=$(echo "$CREATE_RESPONSE" | head -n -1)

# Check if repository already exists or was created successfully
if [ "$HTTP_CODE" = "201" ]; then
    log_success "Repository created successfully in GitLab as PUBLIC"
elif [ "$HTTP_CODE" = "400" ] && echo "$CREATE_BODY" | grep -qi "already exists\|has already been taken"; then
    log_success "Repository already exists in GitLab"
    log_info "Ensuring repository is PUBLIC..."
    # Try to update visibility to public
    UPDATE_RESPONSE=$(curl -s -w "\n%{http_code}" -X PUT "$GITLAB_API_URL/projects/root%2F$REPO_NAME" \
      -H "PRIVATE-TOKEN: $GITLAB_PASSWORD" \
      -H "Content-Type: application/json" \
      -d '{"visibility":"public"}' 2>/dev/null || echo -e "\n000")
    UPDATE_CODE=$(echo "$UPDATE_RESPONSE" | tail -1)
    if [ "$UPDATE_CODE" = "200" ]; then
        log_success "Repository is now PUBLIC"
    else
        # Try with basic auth
        curl -s -X PUT "$GITLAB_API_URL/projects/root%2F$REPO_NAME" \
          -u "root:$GITLAB_PASSWORD" \
          -H "Content-Type: application/json" \
          -d '{"visibility":"public"}' >/dev/null 2>&1 && log_success "Repository is now PUBLIC" || log_warning "Could not update visibility (may already be public)"
    fi
elif [ "$HTTP_CODE" = "401" ] || [ "$HTTP_CODE" = "403" ]; then
    # Try with HTTP basic auth (username:password)
    log_info "Trying HTTP basic authentication..."
    CREATE_RESPONSE=$(curl -s -w "\n%{http_code}" -X POST "$GITLAB_API_URL/projects" \
      -u "root:$GITLAB_PASSWORD" \
      -H "Content-Type: application/json" \
      -d "{
        \"name\": \"$REPO_NAME\",
        \"visibility\": \"public\",
        \"initialize_with_readme\": false
      }" 2>/dev/null || echo -e "\n000")
    
    HTTP_CODE=$(echo "$CREATE_RESPONSE" | tail -1)
    CREATE_BODY=$(echo "$CREATE_RESPONSE" | head -n -1)
    
    if [ "$HTTP_CODE" = "201" ]; then
        log_success "Repository created successfully in GitLab as PUBLIC"
    elif [ "$HTTP_CODE" = "400" ] && echo "$CREATE_BODY" | grep -qi "already exists\|has already been taken"; then
        log_success "Repository already exists in GitLab"
        log_info "Ensuring repository is PUBLIC..."
        # Try to update visibility to public
        curl -s -X PUT "$GITLAB_API_URL/projects/root%2F$REPO_NAME" \
          -u "root:$GITLAB_PASSWORD" \
          -H "Content-Type: application/json" \
          -d '{"visibility":"public"}' >/dev/null 2>&1 && log_success "Repository is now PUBLIC" || log_warning "Could not update visibility (may already be public)"
    else
        log_warning "Auto-creation via API failed (HTTP $HTTP_CODE), checking if repository exists..."
        # Check if repository already exists
        CHECK_RESPONSE=$(curl -s -w "\n%{http_code}" "$GITLAB_API_URL/projects/root%2F$REPO_NAME" \
          -u "root:$GITLAB_PASSWORD" 2>/dev/null || echo -e "\n000")
        CHECK_CODE=$(echo "$CHECK_RESPONSE" | tail -1)
        if [ "$CHECK_CODE" = "200" ]; then
            log_success "Repository exists in GitLab"
            log_info "Ensuring repository is PUBLIC..."
            # Try to make it public
            curl -s -X PUT "$GITLAB_API_URL/projects/root%2F$REPO_NAME" \
              -u "root:$GITLAB_PASSWORD" \
              -H "Content-Type: application/json" \
              -d '{"visibility":"public"}' >/dev/null 2>&1 && log_success "Repository is now PUBLIC" || log_warning "Could not update visibility"
        else
            log_error "Repository does not exist and could not be created automatically"
            log_info "Falling back to manual creation..."
            log_info "Please create it in GitLab UI:"
            log_info "  - Name: $REPO_NAME"
            log_info "  - Owner: root"
            log_info "  - Visibility: Public"
            log_info "  - Initialize with README: No"
            log_info ""
            read -p "Press Enter to continue once the repository is created in GitLab UI..."
        fi
    fi
else
    # Check if repository already exists
    log_info "Checking if repository already exists..."
    CHECK_RESPONSE=$(curl -s -w "\n%{http_code}" "$GITLAB_API_URL/projects/root%2F$REPO_NAME" \
      -H "PRIVATE-TOKEN: $GITLAB_PASSWORD" 2>/dev/null || echo -e "\n000")
    CHECK_CODE=$(echo "$CHECK_RESPONSE" | tail -1)
    if [ "$CHECK_CODE" = "200" ]; then
        log_success "Repository exists in GitLab"
        log_info "Ensuring repository is PUBLIC..."
        # Try to make it public
        curl -s -X PUT "$GITLAB_API_URL/projects/root%2F$REPO_NAME" \
          -H "PRIVATE-TOKEN: $GITLAB_PASSWORD" \
          -H "Content-Type: application/json" \
          -d '{"visibility":"public"}' >/dev/null 2>&1 || \
        curl -s -X PUT "$GITLAB_API_URL/projects/root%2F$REPO_NAME" \
          -u "root:$GITLAB_PASSWORD" \
          -H "Content-Type: application/json" \
          -d '{"visibility":"public"}' >/dev/null 2>&1 && log_success "Repository is now PUBLIC" || log_warning "Could not update visibility"
    elif [ "$HTTP_CODE" != "201" ]; then
        log_warning "Repository creation returned HTTP $HTTP_CODE"
        log_info "If repository doesn't exist, you may need to create it manually:"
        log_info "  - Name: $REPO_NAME"
        log_info "  - Owner: root"
        log_info "  - Visibility: Public"
    fi
fi

# Clone source repository from GitHub
log_info "Cloning source repository from GitHub..."
TEMP_DIR=$(mktemp -d)
cd "$TEMP_DIR"

if git clone "https://github.com/$GITHUB_USER/$REPO_NAME.git" "source_repo" 2>/dev/null; then
    log_success "Source repository cloned"
else
    log_error "Failed to clone from GitHub. Repository may not exist or is private."
    exit 1
fi

# Prepare GitLab repository (create if needed, or clone if exists)
log_info "Preparing GitLab repository..."
GITLAB_REPO_URL="http://$GITLAB_DOMAIN/root/$REPO_NAME.git"
if [ "$GITLAB_URL" != "http://$GITLAB_DOMAIN" ]; then
    # Use localhost if port-forward is on different port
    GITLAB_REPO_URL="http://localhost:8080/root/$REPO_NAME.git"
fi

# Try to clone first (if repository exists)
if git ls-remote "$GITLAB_REPO_URL" >/dev/null 2>&1; then
    log_info "Repository exists, cloning from GitLab..."
    if git clone "$GITLAB_REPO_URL" "target_repo" 2>/dev/null; then
        log_success "Target repository cloned"
    else
        log_error "Failed to clone from GitLab. Check:"
        log_error "  1. Port-forward is running: make gitlab-port-forward"
        log_error "  2. GitLab credentials are correct"
        exit 1
    fi
else
    # Repository doesn't exist - we'll create it by pushing
    log_info "Repository doesn't exist yet - will create by pushing"
    mkdir -p target_repo
    cd target_repo
    git init
    git config user.name "GitLab Migration"
    git config user.email "migration@localhost"
    cd ..
    log_success "Initialized local repository (will be created in GitLab on push)"
fi

# Copy manifests
log_info "Copying manifests from GitHub repo to GitLab repo..."
if [ -d "source_repo/manifests" ]; then
    cp -r source_repo/manifests target_repo/
    log_success "Manifests copied"
else
    log_error "Manifests directory not found in source repository"
    exit 1
fi

# Commit and push to GitLab
cd target_repo
log_info "Committing changes..."

# Ensure we're in the right directory and git is configured
if [ ! -d .git ]; then
    # If .git doesn't exist, we're in an existing repo that was cloned
    git config user.name "GitLab Migration" 2>/dev/null || true
    git config user.email "migration@localhost" 2>/dev/null || true
else
    # If .git exists, it's a new repo we initialized
    git config user.name "GitLab Migration"
    git config user.email "migration@localhost"
    # Add remote if not already added
    if ! git remote get-url origin >/dev/null 2>&1; then
        git remote add origin "$GITLAB_REPO_URL"
    fi
fi

git add manifests/ 2>/dev/null || git add . 2>/dev/null

# Only commit if there are changes
if git diff --cached --quiet 2>/dev/null; then
    log_warning "No changes to commit (manifests may already exist)"
else
    git commit -m "Initial migration from GitHub" 2>/dev/null || log_warning "Commit may have failed"
fi

# Push to GitLab
log_info "Pushing to GitLab..."
log_info "Note: Repository must exist in GitLab. If push fails, create it manually in GitLab UI first."

# Try to push - GitLab will reject if repo doesn't exist
PUSH_OUTPUT=$(git push -u origin main 2>&1) || PUSH_OUTPUT=$(git push -u origin master 2>&1) || PUSH_OUTPUT=$(git push -u origin HEAD 2>&1)

if [ $? -eq 0 ]; then
    log_success "Repository migrated to GitLab successfully"
else
    # Check if error is about repository not existing
    if echo "$PUSH_OUTPUT" | grep -qi "repository.*not.*found\|does not exist\|remote:.*not found"; then
        log_error "Repository does not exist in GitLab"
        log_info ""
        log_info "Please create the repository in GitLab UI:"
        log_info "  1. Open: $GITLAB_URL"
        log_info "  2. Click 'New project' or '+' → 'New project'"
        log_info "  3. Project name: $REPO_NAME"
        log_info "  4. Owner: root"
        log_info "  5. Visibility: Public (important!)"
        log_info "  6. DO NOT initialize with README"
        log_info "  7. Click 'Create project'"
        log_info ""
        log_info "Then run this command again: make migrate-repo"
        exit 1
    else
        log_error "Failed to push to GitLab"
        log_info "Error details:"
        echo "$PUSH_OUTPUT" | head -5
        log_info ""
        log_info "Make sure:"
        log_info "  1. Port-forward is running: make gitlab-port-forward"
        log_info "  2. Repository exists in GitLab UI"
        log_info "  3. GitLab credentials are correct"
        exit 1
    fi
fi

# Cleanup
cd "$PROJECT_ROOT"
rm -rf "$TEMP_DIR"

# Configure ArgoCD repository credentials for GitLab
log_info "Configuring ArgoCD repository credentials for GitLab..."
GITLAB_BASE_URL="http://gitlab-webservice-default.gitlab.svc:8181"

# Create or update ArgoCD repository secret
kubectl create secret generic gitlab-repo-credentials \
  --from-literal=type=git \
  --from-literal=url="$GITLAB_BASE_URL" \
  --from-literal=username=root \
  --from-literal=password="$GITLAB_PASSWORD" \
  --dry-run=client -o yaml | \
  kubectl label --local -f - argocd.argoproj.io/secret-type=repository -o yaml | \
  kubectl apply -n argocd -f - 2>/dev/null || {
    # If secret exists, update it
    kubectl delete secret gitlab-repo-credentials -n argocd --ignore-not-found=true
    kubectl create secret generic gitlab-repo-credentials \
      --from-literal=type=git \
      --from-literal=url="$GITLAB_BASE_URL" \
      --from-literal=username=root \
      --from-literal=password="$GITLAB_PASSWORD" \
      -n argocd \
      --dry-run=client -o yaml | \
      kubectl label --local -f - argocd.argoproj.io/secret-type=repository -o yaml | \
      kubectl apply -n argocd -f -
}

log_success "ArgoCD repository credentials configured"

# Update ArgoCD Application
log_info "Updating ArgoCD Application to use GitLab..."
if [ -f "$PROJECT_ROOT/manifests/argocd/app-gitlab.yaml" ]; then
    kubectl apply -f "$PROJECT_ROOT/manifests/argocd/app-gitlab.yaml"
    log_success "ArgoCD Application updated to use GitLab"
    
    # Wait a moment for ArgoCD to process the changes
    sleep 10
    log_info "Checking ArgoCD Application status..."
    kubectl get application wil-playground-app -n argocd || log_warning "Application may have different name"
    
    # Force ArgoCD to refresh/reconnect
    log_info "Triggering ArgoCD refresh..."
    kubectl patch application wil-playground-app -n argocd --type merge -p '{"metadata":{"annotations":{"argocd.argoproj.io/refresh":"normal"}}}' 2>/dev/null || true
else
    log_warning "ArgoCD application manifest not found"
    log_info "You can update manually with the GitLab repository URL:"
    log_info "  $GITLAB_BASE_URL/root/$REPO_NAME.git"
fi

echo ""
log_success "Repository migration completed!"
echo ""
echo "=========================================="
echo "Migration Summary:"
echo "=========================================="
echo "Source: https://github.com/$GITHUB_USER/$REPO_NAME"
echo "Target: http://$GITLAB_DOMAIN/root/$REPO_NAME"
echo ""
echo "Next steps:"
echo "  1. Verify in GitLab UI: http://$GITLAB_DOMAIN/root/$REPO_NAME"
echo "  2. Check ArgoCD sync: kubectl get application -n argocd"
echo "  3. Test version changes in GitLab repo"
echo "=========================================="
echo ""


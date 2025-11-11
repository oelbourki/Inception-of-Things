#!/bin/bash

# 42 IOT - GitLab CE VM Installation Script
# ==========================================
# Installs GitLab CE directly in the VM (not in Kubernetes)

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
EXTERNAL_URL=${EXTERNAL_URL:-http://$GITLAB_VM_IP:$GITLAB_PORT}

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

# Logging functions
log_info() {
    echo -e "${BLUE}[GITLAB-VM]${NC} $1"
}

log_success() {
    echo -e "${GREEN}[GITLAB-VM]${NC} $1"
}

log_warning() {
    echo -e "${YELLOW}[GITLAB-VM]${NC} $1"
}

log_error() {
    echo -e "${RED}[GITLAB-VM]${NC} $1"
}

# Error handling
handle_error() {
    log_error "Script failed at line $1"
    exit 1
}

trap 'handle_error $LINENO' ERR

log_info "Setting up GitLab CE in VM..."

# Check if GitLab is already installed
log_info "Checking if GitLab CE is already installed..."
if command -v gitlab-ctl >/dev/null 2>&1; then
    log_warning "GitLab CE is already installed"
    log_info "Skipping installation (already installed)"
    log_info "If you need to reinstall, run: make down first"
    INSTALLED=true
else
    INSTALLED=false
fi

# Install GitLab CE if not already installed
if [ "$INSTALLED" = false ]; then
    log_info "Installing GitLab CE (this will take 5-10 minutes)..."
    
    # Add GitLab repository
    log_info "Adding GitLab repository..."
    curl -sS https://packages.gitlab.com/install/repositories/gitlab/gitlab-ce/script.deb.sh | sudo bash || {
        log_error "Failed to add GitLab repository"
        exit 1
    }
    log_success "GitLab repository added"
    
    # Install GitLab CE
    log_info "Installing GitLab CE package..."
    sudo EXTERNAL_URL="$EXTERNAL_URL" apt-get install -y gitlab-ce || {
        log_error "Failed to install GitLab CE"
        exit 1
    }
    log_success "GitLab CE installed"
    
    # Configure GitLab
    log_info "Configuring GitLab..."
    GITLAB_RB_FILE="$PROJECT_ROOT/manifests/gitlab.rb"
    if [ -f "$GITLAB_RB_FILE" ]; then
        log_info "Using custom configuration from manifests/gitlab.rb"
        sudo cp "$GITLAB_RB_FILE" /etc/gitlab/gitlab.rb
    else
        log_info "Using default configuration with custom external URL"
        # Create basic config if /etc/gitlab/gitlab.rb doesn't exist yet
        if [ ! -f /etc/gitlab/gitlab.rb ]; then
            echo "external_url '$EXTERNAL_URL'" | sudo tee /etc/gitlab/gitlab.rb > /dev/null
        else
            sudo sed -i "s|external_url.*|external_url '$EXTERNAL_URL'|" /etc/gitlab/gitlab.rb || true
        fi
    fi
    
    # Reconfigure GitLab
    log_info "Reconfiguring GitLab (this may take a few minutes)..."
    sudo gitlab-ctl reconfigure || {
        log_warning "Reconfiguration had warnings, but continuing..."
    }
    log_success "GitLab configured"
    
    # Wait for GitLab to be ready
    log_info "Waiting for GitLab to be ready..."
    sleep 10
    for i in {1..30}; do
        HTTP_CODE=$(curl -s -o /dev/null -w '%{http_code}' http://localhost:$GITLAB_PORT/users/sign_in)
        if echo "$HTTP_CODE" | grep -qE "^(200|302)$"; then
            log_success "GitLab is ready!"
            break
        fi
        if [ $i -eq 30 ]; then
            log_warning "GitLab may still be initializing. Check with: make gitlab-status"
        else
            sleep 10
        fi
    done
fi

# Get and display GitLab credentials
log_info "Retrieving GitLab credentials..."
sleep 5
password=$(sudo cat /etc/gitlab/initial_root_password 2>/dev/null | grep 'Password:' | cut -d' ' -f2 2>/dev/null || echo "")

if [ -n "$password" ]; then
    log_success "GitLab credentials retrieved"
    echo ""
    echo "=========================================="
    echo "GitLab CE Access Information:"
    echo ""
    echo "Login: root"
    echo "Password: $password"
    echo ""
    echo "Access:"
    echo "  From host: http://localhost:$GITLAB_PORT"
    echo "  From VM: http://localhost:$GITLAB_PORT"
    echo "  Via IP: http://$GITLAB_VM_IP:$GITLAB_PORT"
    echo ""
    echo "SSH Git Access:"
    echo "  ssh://git@$GITLAB_VM_IP:2222/root/repo.git"
    echo ""
    echo "Note: This is a VM installation (systemd service)"
    echo "=========================================="
    echo ""
else
    log_warning "Could not retrieve GitLab password"
    log_info "You can get it manually with:"
    log_info "sudo cat /etc/gitlab/initial_root_password"
fi

log_success "GitLab CE installation complete!"

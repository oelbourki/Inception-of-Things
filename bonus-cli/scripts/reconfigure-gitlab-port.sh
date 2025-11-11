#!/bin/bash

# 42 IOT - Reconfigure GitLab to use port 8885
# ============================================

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
EXTERNAL_URL="http://$GITLAB_VM_IP:$GITLAB_PORT"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

# Logging functions
log_info() {
    echo -e "${BLUE}[RECONFIGURE]${NC} $1"
}

log_success() {
    echo -e "${GREEN}[RECONFIGURE]${NC} $1"
}

log_warning() {
    echo -e "${YELLOW}[RECONFIGURE]${NC} $1"
}

log_error() {
    echo -e "${RED}[RECONFIGURE]${NC} $1"
}

log_info "Reconfiguring GitLab to use port $GITLAB_PORT..."

# Check if GitLab is installed
if ! command -v gitlab-ctl >/dev/null 2>&1; then
    log_error "GitLab is not installed. Please install it first: make up"
    exit 1
fi

# Update configuration
log_info "Updating GitLab configuration..."
GITLAB_RB_FILE="$PROJECT_ROOT/manifests/gitlab.rb"
if [ -f "$GITLAB_RB_FILE" ]; then
    log_info "Using configuration from manifests/gitlab.rb"
    sudo cp "$GITLAB_RB_FILE" /etc/gitlab/gitlab.rb
else
    log_info "Updating external_url and nginx port in existing config..."
    sudo sed -i "s|external_url.*|external_url '$EXTERNAL_URL'|" /etc/gitlab/gitlab.rb || true
    if ! grep -q "nginx\['listen_port'\]" /etc/gitlab/gitlab.rb; then
        echo "nginx['listen_port'] = $GITLAB_PORT" | sudo tee -a /etc/gitlab/gitlab.rb > /dev/null
    else
        sudo sed -i "s|nginx\['listen_port'\].*|nginx['listen_port'] = $GITLAB_PORT|" /etc/gitlab/gitlab.rb || true
    fi
fi

log_success "Configuration updated"

# Reconfigure GitLab
log_info "Reconfiguring GitLab (this may take a few minutes)..."
sudo gitlab-ctl reconfigure || {
    log_warning "Reconfiguration had warnings, but continuing..."
}

log_success "GitLab reconfigured"

# Restart GitLab
log_info "Restarting GitLab services..."
sudo gitlab-ctl restart

log_success "GitLab restarted"

# Wait for GitLab to be ready
log_info "Waiting for GitLab to be ready on port $GITLAB_PORT..."
sleep 10
for i in {1..30}; do
    HTTP_CODE=$(curl -s -o /dev/null -w '%{http_code}' http://localhost:$GITLAB_PORT/users/sign_in)
    if echo "$HTTP_CODE" | grep -qE "^(200|302)$"; then
        log_success "GitLab is ready on port $GITLAB_PORT!"
        break
    fi
    if [ $i -eq 30 ]; then
        log_warning "GitLab may still be initializing. Check with: sudo gitlab-ctl status"
    else
        sleep 5
    fi
done

# Verify
log_info "Verifying GitLab on port $GITLAB_PORT..."
HTTP_CODE=$(curl -s -o /dev/null -w '%{http_code}' http://localhost:$GITLAB_PORT/users/sign_in)
if echo "$HTTP_CODE" | grep -qE "^(200|302)$"; then
    log_success "GitLab is accessible on port $GITLAB_PORT!"
    echo ""
    echo "Access GitLab at:"
    echo "  From host: http://localhost:$GITLAB_PORT"
    echo "  From VM: http://localhost:$GITLAB_PORT"
    echo "  Via IP: http://$GITLAB_VM_IP:$GITLAB_PORT"
else
    log_warning "GitLab returned HTTP $HTTP_CODE. It may still be starting."
    log_info "Check status: sudo gitlab-ctl status"
    log_info "Check logs: sudo gitlab-ctl tail"
fi

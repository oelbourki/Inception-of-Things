#!/bin/bash

# 42 IOT - Prerequisites Installation Script
# ==========================================

set -euo pipefail

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

# Logging functions
log_info() {
    echo -e "${BLUE}[PREREQ]${NC} $1"
}

log_success() {
    echo -e "${GREEN}[PREREQ]${NC} $1"
}

log_warning() {
    echo -e "${YELLOW}[PREREQ]${NC} $1"
}

log_error() {
    echo -e "${RED}[PREREQ]${NC} $1"
}

# Error handling
handle_error() {
    log_error "Script failed at line $1"
    exit 1
}

trap 'handle_error $LINENO' ERR

# Check permissions
if [ "$(id -u)" -ne 0 ] && [ -z "$SUDO_UID" ] && [ -z "$SUDO_USER" ]; then
    log_error "Permission denied. Please run with sudo privileges."
    exit 1
fi

log_info "Starting prerequisites installation..."

# Function to check if a command exists and install if not
check_install() {
    local name=$1
    local command=$2
    local install_command=$3

    if $command &> /dev/null; then
        log_success "$name is already installed"
    else
        log_warning "$name is not installed. Installing..."
        if eval $install_command; then
            log_success "$name has been successfully installed"
        else
            log_error "Failed to install $name"
            exit 1
        fi
    fi
}

# Update system packages
log_info "Updating system packages..."
apt-get update > /dev/null
log_success "System packages updated"

# Install Docker
log_info "Installing Docker..."
check_install "Docker" "docker -v" "
    apt-get install -y ca-certificates curl gnupg lsb-release &&
    mkdir -m 0755 -p /etc/apt/keyrings &&
    curl -fsSL https://download.docker.com/linux/ubuntu/gpg | gpg --dearmor -o /etc/apt/keyrings/docker.gpg &&
    echo \"deb [arch=\$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] https://download.docker.com/linux/ubuntu \$(lsb_release -cs) stable\" | tee /etc/apt/sources.list.d/docker.list > /dev/null &&
    apt-get update &&
    apt-get install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin &&
    usermod -aG docker \$USER
"

# Install curl
check_install "curl" "curl --version" "apt-get install -y curl"

# Install kubectl
log_info "Installing kubectl..."
check_install "kubectl" "kubectl version --client" "
    curl -LO \"https://dl.k8s.io/release/\$(curl -s https://storage.googleapis.com/kubernetes-release/release/stable.txt)/bin/linux/amd64/kubectl\" &&
    chmod +x kubectl &&
    mv kubectl /usr/local/bin/
"

# Create kubectl alias
log_info "Setting up kubectl alias..."
echo "alias k=kubectl" >> /etc/bash.bashrc
# Don't source bash.bashrc as it can cause issues in non-interactive shells
log_success "kubectl alias created"

# Install k3d
log_info "Installing k3d..."
if command -v k3d &> /dev/null; then
    log_success "k3d is already installed"
else
    log_warning "Installing k3d..."
    if wget -q -O - https://raw.githubusercontent.com/k3d-io/k3d/main/install.sh | bash; then
        log_success "k3d has been successfully installed"
    else
        log_error "Failed to install k3d"
        exit 1
    fi
fi

log_success "All prerequisites installed successfully!"


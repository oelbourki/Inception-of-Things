#!/bin/bash

# 42 IOT - Bonus Prerequisites Script
# ====================================
# Installs required tools: Git, Helm

set -euo pipefail

# Load environment variables from parent directory
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"

if [ -f "$PROJECT_ROOT/.env" ]; then
    source "$PROJECT_ROOT/.env"
fi

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

# Logging functions
log_info() {
    echo -e "${BLUE}[PREREQS]${NC} $1"
}

log_success() {
    echo -e "${GREEN}[PREREQS]${NC} $1"
}

log_warning() {
    echo -e "${YELLOW}[PREREQS]${NC} $1"
}

log_error() {
    echo -e "${RED}[PREREQS]${NC} $1"
}

# Error handling
handle_error() {
    log_error "Script failed at line $1"
    exit 1
}

trap 'handle_error $LINENO' ERR

log_info "Installing prerequisites..."

# Check OS
if [[ "$OSTYPE" == "linux-gnu"* ]]; then
    # Install Git
    if command -v git &> /dev/null; then
        log_success "Git is already installed"
    else
        log_info "Installing Git..."
        sudo apt-get update
        sudo apt-get install -y git
        log_success "Git installed"
    fi

    # Install Helm
    if command -v helm &> /dev/null; then
        log_success "Helm is already installed ($(helm version --short))"
    else
        log_info "Installing Helm..."
        if command -v snap &> /dev/null; then
            sudo snap install helm --classic
        else
            log_warning "snap not found, installing Helm via script..."
            curl https://raw.githubusercontent.com/helm/helm/main/scripts/get-helm-3 | bash
        fi
        log_success "Helm installed"
    fi

elif [[ "$OSTYPE" == "darwin"* ]]; then
    # macOS
    if command -v git &> /dev/null; then
        log_success "Git is already installed"
    else
        log_info "Installing Git (requires Homebrew)..."
        brew install git
        log_success "Git installed"
    fi

    if command -v helm &> /dev/null; then
        log_success "Helm is already installed ($(helm version --short))"
    else
        log_info "Installing Helm (requires Homebrew)..."
        brew install helm
        log_success "Helm installed"
    fi

else
    log_error "Unsupported OS: $OSTYPE"
    exit 1
fi

log_success "All prerequisites installed!"


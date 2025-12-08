#!/bin/bash

# 42 IOT - Prerequisites Installation Script
# ===========================================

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

log_info "Installing prerequisites..."

# Update package list
log_info "Updating package list..."
sudo apt-get update -y >/dev/null 2>&1 || {
    log_error "Failed to update package list"
    exit 1
}

# Install Git if not present
if ! command -v git >/dev/null 2>&1; then
    log_info "Installing Git..."
    sudo apt-get install -y git >/dev/null 2>&1 || {
        log_error "Failed to install Git"
        exit 1
    }
    log_success "Git installed"
else
    log_success "Git already installed"
fi

# Install curl if not present
if ! command -v curl >/dev/null 2>&1; then
    log_info "Installing curl..."
    sudo apt-get install -y curl >/dev/null 2>&1 || {
        log_error "Failed to install curl"
        exit 1
    }
    log_success "curl installed"
else
    log_success "curl already installed"
fi

log_success "All prerequisites installed"

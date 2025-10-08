#!/bin/bash

# =============================================================================
# Common Installation Script for Part 2
# =============================================================================
# This script installs common tools and configures the system
# =============================================================================

set -euo pipefail

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

log_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

log_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

log_step() {
    echo -e "${YELLOW}[STEP]${NC} $1"
}

log_step "Installing common tools and configuring system..."

# Update system
log_info "Updating system packages..."
apt-get update -y

# Install basic tools including networking
log_info "Installing basic tools..."
apt-get install -y curl wget net-tools

log_success "Common tools installed successfully"







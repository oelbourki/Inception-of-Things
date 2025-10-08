#!/bin/bash

# =============================================================================
# Network Configuration Script for Part 2
# =============================================================================
# This script configures the eth1 interface with static IP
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

log_step "Configuring network interface..."

# Configure network interface as eth1
# Find the second network interface (usually enp0s8)
INTERFACE=$(ip link show | grep -E '^[0-9]+: enp0s' | head -1 | cut -d: -f2 | tr -d ' ')

if [ -n "$INTERFACE" ]; then
    log_info "Found interface: $INTERFACE"
    
    # Rename interface to eth1
    log_info "Renaming interface to eth1..."
    ip link set $INTERFACE down
    ip link set $INTERFACE name eth1
    ip link set eth1 up
    
    # Configure eth1 with static IP
    log_info "Configuring eth1 with static IP 192.168.56.110..."
    ip addr add 192.168.56.110/24 dev eth1
    ip link set eth1 up
    
    # Make it persistent
    log_info "Making network configuration persistent..."
    echo "auto eth1" >> /etc/network/interfaces
    echo "iface eth1 inet static" >> /etc/network/interfaces
    echo "    address 192.168.56.110" >> /etc/network/interfaces
    echo "    netmask 255.255.255.0" >> /etc/network/interfaces
    echo "    network 192.168.56.0" >> /etc/network/interfaces
    echo "    broadcast 192.168.56.255" >> /etc/network/interfaces
    
    log_success "Network interface configured successfully"
else
    log_error "Could not find network interface to rename"
    exit 1
fi

# Wait a bit for network to stabilize
log_info "Waiting for network to stabilize..."
sleep 5

log_success "Network configuration completed"







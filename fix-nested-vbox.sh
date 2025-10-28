#!/bin/bash

# Fix nested VirtualBox issue
# This script disables KVM modules to allow VirtualBox to run inside a VM

set -euo pipefail

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

echo -e "${YELLOW}Disabling KVM modules for nested VirtualBox support...${NC}"

# Check if running as root
if [ "$EUID" -ne 0 ]; then 
    echo -e "${RED}Please run as root (use sudo)${NC}"
    exit 1
fi

# Unload KVM modules
modprobe -r kvm-intel 2>/dev/null || echo "kvm-intel module not loaded"
modprobe -r kvm-amd 2>/dev/null || echo "kvm-amd module not loaded"  
modprobe -r kvm 2>/dev/null || echo "kvm module not loaded"

echo -e "${GREEN}✓ KVM modules disabled${NC}"
echo -e "${YELLOW}You can now try running 'vagrant up' again${NC}"
echo ""
echo -e "${YELLOW}To make this permanent across reboots, add to /etc/modprobe.d/blacklist-kvm.conf:${NC}"
echo "blacklist kvm-intel"
echo "blacklist kvm-amd"
echo "blacklist kvm"


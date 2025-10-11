#!/bin/bash

# 42 IOT - Project 2 Setup Script
# ===============================

set -euo pipefail

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

echo -e "${BLUE}42 IOT - Project 2 Setup${NC}"
echo "============================="
echo ""

# Check if .env exists, if not create it
if [ ! -f .env ]; then
    echo -e "${YELLOW}Creating .env file...${NC}"
    cat > .env << 'EOF'
# 42 IOT Project 2 Configuration
USERNAME=oel-bour
SERVER_IP=192.168.56.110
NETWORK_CIDR=192.168.56.0/24
VM_MEMORY=1024
VM_CPUS=2
EOF
    echo -e "${GREEN}✓ .env file created${NC}"
else
    echo -e "${GREEN}✓ .env file already exists${NC}"
fi

# Create shared directory
mkdir -p shared
echo -e "${GREEN}✓ shared directory ready${NC}"

# Make scripts executable
chmod +x scripts/*.sh
echo -e "${GREEN}✓ Scripts made executable${NC}"

# Verify manifests directory structure
if [ -d "manifests" ]; then
    echo -e "${GREEN}✓ Manifests directory structure ready${NC}"
else
    echo -e "${YELLOW}Creating manifests directory structure...${NC}"
    mkdir -p manifests/apps/{app1,app2,app3}
    echo -e "${GREEN}✓ Manifests directory created${NC}"
fi

echo ""
echo -e "${GREEN}Setup complete!${NC}"
echo ""
echo "Next steps:"
echo "1. Edit .env file if needed"
echo "2. Run 'make help' to see available commands"
echo "3. Run 'make up' to start the cluster and deploy applications"
echo ""
echo "Applications will be available at:"
echo "  - App1: http://app1.com"
echo "  - App2: http://app2.com"
echo "  - App3: http://app3.com"

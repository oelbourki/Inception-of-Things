#!/bin/bash

# 42 IOT - Bonus CLI Setup Script
# ================================

set -euo pipefail

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

echo -e "${BLUE}42 IOT - Bonus CLI Setup${NC}"
echo "============================="
echo ""

# Check if .env exists, if not create it
if [ ! -f .env ]; then
    echo -e "${YELLOW}Creating .env file...${NC}"
    cat > .env << EOF
# 42 IOT Bonus CLI Configuration
GITLAB_VM_IP=192.168.57.10
GITLAB_PORT=8885
CLUSTER_NAME=$(whoami)
ARGOCD_NAMESPACE=argocd
EOF
    echo -e "${GREEN}✓ .env file created${NC}"
else
    echo -e "${GREEN}✓ .env file already exists${NC}"
fi

# Make scripts executable
chmod +x scripts/*.sh 2>/dev/null || true
echo -e "${GREEN}✓ Scripts made executable${NC}"

# Create manifests directory if needed
mkdir -p manifests/argocd
echo -e "${GREEN}✓ Directory structure ready${NC}"

echo ""
echo -e "${GREEN}Setup complete!${NC}"
echo ""
echo "Next steps:"
echo "1. Run 'make up' to install GitLab CE in VM"
echo "2. Run 'make gitlab-info' to get access credentials"
echo "3. Run 'make migrate-repo' to migrate repository from GitHub"
echo ""
echo "GitLab will be available at: http://192.168.57.10:8885"

#!/bin/bash

# 42 IOT - Project 3 Setup Script
# ================================

set -euo pipefail

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

echo -e "${BLUE}42 IOT - Project 3 Setup${NC}"
echo "============================="
echo ""

# Check if .env exists, if not create it
if [ ! -f .env ]; then
    echo -e "${YELLOW}Creating .env file...${NC}"
    cat > .env << EOF
# 42 IOT Project 3 Configuration
USERNAME=$(whoami)
CLUSTER_NAME=$(whoami)
K3D_PORT="80:80@loadbalancer 8081:80@loadbalancer 8080:80@loadbalancer 8888:8888@loadbalancer"
K3D_SERVERS=1
K3D_AGENTS=3
ARGOCD_NAMESPACE=argocd
DEV_NAMESPACE=dev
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
    mkdir -p manifests/{argocd,dev}
    echo -e "${GREEN}✓ Manifests directory created${NC}"
fi

echo ""
echo -e "${GREEN}Setup complete!${NC}"
echo ""
echo "Next steps:"
echo "1. Edit .env file if needed"
echo "2. Run 'make help' to see available commands"
echo "3. Run 'make up' to start the GitOps environment"
echo ""
echo "This will set up:"
echo "  - K3D Kubernetes cluster"
echo "  - ArgoCD for GitOps"
echo "  - Development application"
echo "  - Ingress for access"
echo ""
echo "ArgoCD will be available at: http://localhost:8081 (via LoadBalancer, no port-forward needed)"
echo "Wil App will be available at: http://localhost:8888"
echo "GitLab (bonus) will be available at: http://localhost:8080 (via LoadBalancer, when installed)"


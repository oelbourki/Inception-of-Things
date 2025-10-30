#!/bin/bash

# 42 IOT - Bonus Setup Script (GitLab Integration)
# ==================================================

set -euo pipefail

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

echo -e "${BLUE}========================================${NC}"
echo -e "${BLUE}  Bonus - GitLab Integration Setup${NC}"
echo -e "${BLUE}========================================${NC}"
echo ""

# Get script directory
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Check if .env file exists, create if not
if [ ! -f .env ]; then
    echo -e "${YELLOW}Creating .env file...${NC}"
    cat > .env << EOF
# Bonus GitLab Integration Configuration
USERNAME=$(whoami)
CLUSTER_NAME=$(whoami)
GITLAB_NAMESPACE=gitlab
ARGOCD_NAMESPACE=argocd
DEV_NAMESPACE=dev
GITLAB_DOMAIN=gitlab.k3d.gitlab.com
GITLAB_PORT=8080
EOF
    echo -e "${GREEN}✓ .env file created${NC}"
else
    echo -e "${GREEN}✓ .env file already exists${NC}"
fi

echo ""
echo -e "${GREEN}Setup completed!${NC}"
echo ""
echo "Next steps:"
echo "  1. Make sure Part 3 is running: cd ../p3-restructure && make up"
echo "  2. Run bonus setup: make up"
echo "  3. Get GitLab access: make gitlab-info"
echo ""


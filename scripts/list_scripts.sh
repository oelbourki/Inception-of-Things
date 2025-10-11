#!/bin/bash

# =============================================================================
# Script List and Usage Guide
# =============================================================================

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
PURPLE='\033[0;35m'
NC='\033[0m' # No Color

echo -e "${BLUE}"
echo "╔══════════════════════════════════════════════════════════════╗"
echo "║              Available Scripts Guide                        ║"
echo "╚══════════════════════════════════════════════════════════════╝"
echo -e "${NC}"

echo -e "\n${PURPLE}📋 Part 3 Scripts:${NC}"
echo -e "${GREEN}  ./scripts/run_p3.sh${NC}        - Setup Part 3 (K3d + ArgoCD + Apps)"
echo -e "${GREEN}  ./scripts/evaluate_p3.sh${NC}   - Evaluate Part 3 setup"

echo -e "\n${PURPLE}📋 Bonus Scripts:${NC}"
echo -e "${GREEN}  ./scripts/run_bonus.sh${NC}     - Setup Bonus (GitLab Integration)"
echo -e "${GREEN}  ./scripts/evaluate_bonus.sh${NC} - Evaluate Bonus setup"

echo -e "\n${PURPLE}📋 Cleanup Scripts:${NC}"
echo -e "${RED}  ./scripts/cleanup_apps.sh${NC}    - Clean apps only (keep cluster)"
echo -e "${RED}  ./scripts/cleanup_all.sh${NC}     - Complete cleanup (remove everything)"

echo -e "\n${PURPLE}📋 Utility Scripts:${NC}"
echo -e "${YELLOW}  ./access_gitlab.sh${NC}        - GitLab access helper"
echo -e "${YELLOW}  ./scripts/list_scripts.sh${NC} - This help script"

echo -e "\n${PURPLE}📋 Quick Start Workflows:${NC}"

echo -e "\n${BLUE}1. Fresh Start (Complete Setup):${NC}"
echo "   ./scripts/cleanup_all.sh     # Clean everything"
echo "   ./scripts/run_p3.sh          # Setup Part 3"
echo "   ./scripts/run_bonus.sh       # Setup Bonus"
echo "   ./scripts/evaluate_p3.sh     # Test Part 3"
echo "   ./scripts/evaluate_bonus.sh  # Test Bonus"

echo -e "\n${BLUE}2. Reset Applications Only:${NC}"
echo "   ./scripts/cleanup_apps.sh    # Clean apps"
echo "   ./scripts/run_p3.sh          # Re-setup Part 3"
echo "   ./scripts/run_bonus.sh       # Re-setup Bonus"

echo -e "\n${BLUE}3. Testing Only:${NC}"
echo "   ./scripts/evaluate_p3.sh     # Test Part 3"
echo "   ./scripts/evaluate_bonus.sh  # Test Bonus"

echo -e "\n${PURPLE}📋 Access Information:${NC}"
echo -e "${GREEN}  ArgoCD:${NC}     http://localhost:9090 (port-forward)"
echo -e "${GREEN}  GitLab:${NC}     http://localhost:8081 (port-forward)"
echo -e "${GREEN}  App:${NC}        http://localhost:8888"
echo -e "${GREEN}  GitLab (proper):${NC} http://gitlab.gitlab.local (add to /etc/hosts)"

echo -e "\n${PURPLE}📋 Credentials:${NC}"
echo -e "${GREEN}  ArgoCD:${NC}     admin / (check /tmp/argocd-credentials)"
echo -e "${GREEN}  GitLab:${NC}     root / (check /tmp/gitlab-credentials)"

echo -e "\n${YELLOW}💡 Tips:${NC}"
echo "• Always run scripts from project root directory"
echo "• Use 'export PATH=\"\$HOME/bin:\$PATH\"' if tools not found"
echo "• Check logs if something fails"
echo "• Use cleanup scripts to reset environment"

echo -e "\n${GREEN}🚀 Ready to go! Choose your workflow above.${NC}"






#!/bin/bash

# Make GitLab repository public
# Uses GitLab API to change repository visibility

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"

if [ -f "$PROJECT_ROOT/.env" ]; then
    source "$PROJECT_ROOT/.env"
fi

GITLAB_NAMESPACE=${GITLAB_NAMESPACE:-gitlab}
GITLAB_DOMAIN=${GITLAB_DOMAIN:-gitlab.k3d.gitlab.com}
REPO_NAME=${REPO_NAME:-wil-playground-argocd}
CLUSTER_NAME=${CLUSTER_NAME:-$(whoami)}

export KUBECONFIG=$(k3d kubeconfig write "$CLUSTER_NAME" 2>/dev/null || echo "")

# Colors
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
RED='\033[0;31m'
NC='\033[0m'

echo -e "${BLUE}Making GitLab repository public...${NC}"

# Get GitLab password
GITLAB_PASSWORD=$(kubectl get secret gitlab-gitlab-initial-root-password -n "$GITLAB_NAMESPACE" -o jsonpath="{.data.password}" 2>/dev/null | base64 -d 2>/dev/null || echo "")

if [ -z "$GITLAB_PASSWORD" ]; then
    echo -e "${RED}ERROR: Could not retrieve GitLab password${NC}"
    exit 1
fi

# Determine GitLab URL
GITLAB_URL="http://localhost:8080"
if ! curl -s -o /dev/null -w "%{http_code}" "$GITLAB_URL" | grep -q "200\|301\|302"; then
    echo -e "${YELLOW}GitLab not accessible via $GITLAB_URL, trying $GITLAB_DOMAIN${NC}"
    GITLAB_URL="http://$GITLAB_DOMAIN"
fi

GITLAB_API_URL="$GITLAB_URL/api/v4"
PROJECT_PATH="root%2F$REPO_NAME"

echo -e "${BLUE}Repository: root/$REPO_NAME${NC}"
echo -e "${BLUE}API URL: $GITLAB_API_URL/projects/$PROJECT_PATH${NC}"

# Try to update visibility using API
echo -e "${BLUE}Attempting to make repository public via API...${NC}"

# Method 1: Try with PRIVATE-TOKEN header
RESPONSE=$(curl -s -w "\n%{http_code}" -X PUT "$GITLAB_API_URL/projects/$PROJECT_PATH" \
  -H "PRIVATE-TOKEN: $GITLAB_PASSWORD" \
  -H "Content-Type: application/json" \
  -d '{"visibility":"public"}' 2>/dev/null || echo -e "\n000")

HTTP_CODE=$(echo "$RESPONSE" | tail -1)
BODY=$(echo "$RESPONSE" | head -n -1)

if [ "$HTTP_CODE" = "200" ]; then
    echo -e "${GREEN}✓ Repository is now public!${NC}"
    exit 0
fi

# Method 2: Try with HTTP Basic Auth
echo -e "${YELLOW}Trying with HTTP Basic Authentication...${NC}"
RESPONSE=$(curl -s -w "\n%{http_code}" -X PUT "$GITLAB_API_URL/projects/$PROJECT_PATH" \
  -u "root:$GITLAB_PASSWORD" \
  -H "Content-Type: application/json" \
  -d '{"visibility":"public"}' 2>/dev/null || echo -e "\n000")

HTTP_CODE=$(echo "$RESPONSE" | tail -1)
BODY=$(echo "$RESPONSE" | head -n -1)

if [ "$HTTP_CODE" = "200" ]; then
    echo -e "${GREEN}✓ Repository is now public!${NC}"
    exit 0
else
    echo -e "${YELLOW}API method failed (HTTP $HTTP_CODE)${NC}"
    echo -e "${YELLOW}Please make the repository public manually via GitLab UI:${NC}"
    echo ""
    echo -e "${BLUE}Steps:${NC}"
    echo "  1. Open GitLab: $GITLAB_URL"
    echo "  2. Login with: root / (password from 'make gitlab-info')"
    echo "  3. Go to project: root/$REPO_NAME"
    echo "  4. Click Settings (gear icon) → General"
    echo "  5. Expand Visibility, project features, permissions"
    echo "  6. Change Project visibility to Public"
    echo "  7. Click Save changes"
    echo ""
    echo -e "${BLUE}Or use this direct link if port-forward is on 8080:${NC}"
    echo "  $GITLAB_URL/root/$REPO_NAME/edit"
    exit 1
fi


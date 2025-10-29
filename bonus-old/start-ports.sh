#!/bin/bash

# Start Port Forwarding Script for 42 IOT Bonus
# This script starts all necessary port forwarding for the CI/CD pipeline

set -e

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

echo -e "${BLUE}🚀 Starting Port Forwarding for 42 IOT Bonus${NC}"
echo "=============================================="

# Function to start port forwarding
start_port_forward() {
    local service=$1
    local namespace=$2
    local local_port=$3
    local target_port=$4
    local name=$5
    
    echo -e "${YELLOW}[INFO] Starting ${name} port forwarding...${NC}"
    
    # Kill existing port forwarding for this service
    pkill -f "kubectl port-forward.*${service}" || true
    sleep 1
    
    # Start new port forwarding
    kubectl port-forward svc/${service} -n ${namespace} ${local_port}:${target_port} > /dev/null 2>&1 &
    
    # Wait a moment and check if it's working
    sleep 2
    if curl -s -I http://localhost:${local_port} > /dev/null 2>&1; then
        echo -e "${GREEN}✅ ${name} port forwarding started on port ${local_port}${NC}"
    else
        echo -e "${YELLOW}⚠️  ${name} port forwarding started (may need a moment to initialize)${NC}"
    fi
}

# Start all port forwarding
start_port_forward "gitlab-service" "gitlab" "8081" "80" "GitLab"
start_port_forward "argocd-server" "argocd" "8080" "443" "ArgoCD"
start_port_forward "playground" "dev" "8082" "80" "Playground App"
start_port_forward "simple-game-service" "simple-game" "8084" "80" "Simple Game"

echo ""
echo -e "${GREEN}🎉 All port forwarding started!${NC}"
echo ""
echo -e "${YELLOW}Access URLs:${NC}"
echo "  GitLab:      http://localhost:8081/gitlab"
echo "  ArgoCD:      https://localhost:8080"
echo "  Playground:  http://localhost:8082"
echo "  Simple Game: http://localhost:8084"
echo ""
echo -e "${BLUE}To stop all port forwarding, run: pkill -f 'kubectl port-forward'${NC}"



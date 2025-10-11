#!/bin/bash

# =============================================================================
# Application Cleanup Script - Part 3 and Bonus
# =============================================================================
# This script cleans up applications but keeps the K3d cluster running:
# - Removes ArgoCD applications
# - Removes GitLab resources
# - Removes application deployments
# - Keeps the K3d cluster and system resources
# =============================================================================

set -euo pipefail

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
PURPLE='\033[0;35m'
NC='\033[0m' # No Color

# Logging functions
log_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

log_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

log_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

log_step() {
    echo -e "${PURPLE}[STEP]${NC} $1"
}

# Add local bin to PATH
setup_path() {
    if [[ -d "$HOME/bin" ]]; then
        export PATH="$HOME/bin:$PATH"
    fi
}

# Stop port-forwards
stop_port_forwards() {
    log_step "Stopping port-forwards..."
    
    pkill -f "kubectl port-forward" 2>/dev/null || true
    
    log_success "Port-forwards stopped"
}

# Clean ArgoCD applications
clean_argocd_applications() {
    log_step "Cleaning ArgoCD applications..."
    
    if kubectl get namespace argocd >/dev/null 2>&1; then
        # Delete all ArgoCD applications
        kubectl delete applications --all -n argocd 2>/dev/null || true
        sleep 3
        log_success "ArgoCD applications deleted"
    else
        log_info "ArgoCD namespace not found"
    fi
}

# Clean GitLab resources
clean_gitlab_resources() {
    log_step "Cleaning GitLab resources..."
    
    if kubectl get namespace gitlab >/dev/null 2>&1; then
        # Uninstall GitLab Helm release
        if helm list -n gitlab | grep -q gitlab; then
            helm uninstall gitlab -n gitlab 2>/dev/null || true
        fi
        
        # Delete GitLab namespace
        kubectl delete namespace gitlab 2>/dev/null || true
        sleep 5
        log_success "GitLab resources deleted"
    else
        log_info "GitLab namespace not found"
    fi
}

# Clean dev namespace
clean_dev_namespace() {
    log_step "Cleaning dev namespace..."
    
    if kubectl get namespace dev >/dev/null 2>&1; then
        # Delete all resources in dev namespace
        kubectl delete all --all -n dev 2>/dev/null || true
        kubectl delete configmap --all -n dev 2>/dev/null || true
        kubectl delete secret --all -n dev 2>/dev/null || true
        kubectl delete pvc --all -n dev 2>/dev/null || true
        sleep 3
        log_success "Dev namespace cleaned"
    else
        log_info "Dev namespace not found"
    fi
}

# Clean temporary files
clean_temp_files() {
    log_step "Cleaning temporary files..."
    
    rm -f /tmp/argocd-credentials 2>/dev/null || true
    rm -f /tmp/gitlab-credentials 2>/dev/null || true
    rm -f /tmp/gitlab-password.txt 2>/dev/null || true
    rm -f /tmp/gitlab-values.yaml 2>/dev/null || true
    rm -f /tmp/hosts_entry 2>/dev/null || true
    
    log_success "Temporary files cleaned"
}

# Show status
show_status() {
    log_step "Current cluster status..."
    
    echo ""
    echo "=== NAMESPACES ==="
    kubectl get namespaces
    
    echo ""
    echo "=== HELM RELEASES ==="
    helm list -A 2>/dev/null || echo "No Helm releases found"
    
    echo ""
    echo "=== RUNNING PODS ==="
    kubectl get pods --all-namespaces | grep -v "kube-system\|local-path-storage" || echo "No application pods found"
}

# Main function
main() {
    echo -e "${BLUE}"
    echo "╔══════════════════════════════════════════════════════════════╗"
    echo "║     Application Cleanup - Part 3 and Bonus                 ║"
    echo "║                                                              ║"
    echo "║  This script will remove:                                   ║"
    echo "║  • ArgoCD applications                                       ║"
    echo "║  • GitLab resources                                          ║"
    echo "║  • Application deployments                                   ║"
    echo "║  • Keeps K3d cluster running                                 ║"
    echo "╚══════════════════════════════════════════════════════════════╝"
    echo -e "${NC}"
    
    log_info "Starting application cleanup..."
    
    setup_path
    stop_port_forwards
    clean_argocd_applications
    clean_gitlab_resources
    clean_dev_namespace
    clean_temp_files
    show_status
    
    echo -e "\n${GREEN}🎉 Application cleanup completed!${NC}"
    echo -e "\n${BLUE}📚 Next steps:${NC}"
    echo "• Run Part 3 setup: ./scripts/run_p3.sh"
    echo "• Run bonus setup: ./scripts/run_bonus.sh"
    echo "• Or run complete cleanup: ./scripts/cleanup_all.sh"
}

# Run main function
main "$@"






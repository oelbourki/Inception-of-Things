#!/bin/bash

# =============================================================================
# Complete Cleanup Script - Part 3 and Bonus
# =============================================================================
# This script completely cleans up the K3d cluster, removing:
# - All ArgoCD applications and resources
# - All GitLab resources and data
# - All application deployments
# - All namespaces (except system namespaces)
# - The entire K3d cluster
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

# Confirm cleanup
confirm_cleanup() {
    echo -e "${RED}"
    echo "╔══════════════════════════════════════════════════════════════╗"
    echo "║                    ⚠️  WARNING ⚠️                           ║"
    echo "║                                                              ║"
    echo "║  This script will COMPLETELY REMOVE:                        ║"
    echo "║  • All ArgoCD applications and data                         ║"
    echo "║  • All GitLab data and configurations                       ║"
    echo "║  • All application deployments                              ║"
    echo "║  • All custom namespaces                                    ║"
    echo "║  • The entire K3d cluster                                   ║"
    echo "║                                                              ║"
    echo "║  This action is IRREVERSIBLE!                               ║"
    echo "╚══════════════════════════════════════════════════════════════╝"
    echo -e "${NC}"
    
    read -p "Are you sure you want to proceed? Type 'yes' to continue: " confirmation
    if [[ "$confirmation" != "yes" ]]; then
        log_info "Cleanup cancelled by user"
        exit 0
    fi
}

# Stop all port-forwards
stop_port_forwards() {
    log_step "Stopping all port-forwards..."
    
    # Kill all kubectl port-forward processes
    pkill -f "kubectl port-forward" 2>/dev/null || true
    
    log_success "Port-forwards stopped"
}

# Clean ArgoCD applications
clean_argocd_applications() {
    log_step "Cleaning ArgoCD applications..."
    
    if kubectl get namespace argocd >/dev/null 2>&1; then
        # Delete all ArgoCD applications
        log_info "Deleting ArgoCD applications..."
        kubectl delete applications --all -n argocd 2>/dev/null || true
        
        # Wait for applications to be deleted
        sleep 5
        
        log_success "ArgoCD applications deleted"
    else
        log_info "ArgoCD namespace not found, skipping"
    fi
}

# Clean GitLab resources
clean_gitlab_resources() {
    log_step "Cleaning GitLab resources..."
    
    if kubectl get namespace gitlab >/dev/null 2>&1; then
        # Delete GitLab Helm release if it exists
        if helm list -n gitlab | grep -q gitlab; then
            log_info "Uninstalling GitLab Helm release..."
            helm uninstall gitlab -n gitlab 2>/dev/null || true
        fi
        
        # Delete GitLab namespace (this will delete all resources)
        log_info "Deleting GitLab namespace..."
        kubectl delete namespace gitlab 2>/dev/null || true
        
        # Wait for namespace to be deleted
        log_info "Waiting for GitLab namespace to be deleted..."
        kubectl wait --for=delete namespace/gitlab --timeout=300s 2>/dev/null || true
        
        log_success "GitLab resources deleted"
    else
        log_info "GitLab namespace not found, skipping"
    fi
}

# Clean ArgoCD installation
clean_argocd_installation() {
    log_step "Cleaning ArgoCD installation..."
    
    if kubectl get namespace argocd >/dev/null 2>&1; then
        # Delete all ArgoCD resources
        log_info "Deleting ArgoCD resources..."
        kubectl delete all --all -n argocd 2>/dev/null || true
        kubectl delete configmap --all -n argocd 2>/dev/null || true
        kubectl delete secret --all -n argocd 2>/dev/null || true
        kubectl delete pvc --all -n argocd 2>/dev/null || true
        
        # Delete ArgoCD namespace
        log_info "Deleting ArgoCD namespace..."
        kubectl delete namespace argocd 2>/dev/null || true
        
        # Wait for namespace to be deleted
        log_info "Waiting for ArgoCD namespace to be deleted..."
        kubectl wait --for=delete namespace/argocd --timeout=300s 2>/dev/null || true
        
        log_success "ArgoCD installation deleted"
    else
        log_info "ArgoCD namespace not found, skipping"
    fi
}

# Clean dev namespace
clean_dev_namespace() {
    log_step "Cleaning dev namespace..."
    
    if kubectl get namespace dev >/dev/null 2>&1; then
        # Delete all resources in dev namespace
        log_info "Deleting dev namespace resources..."
        kubectl delete all --all -n dev 2>/dev/null || true
        kubectl delete configmap --all -n dev 2>/dev/null || true
        kubectl delete secret --all -n dev 2>/dev/null || true
        kubectl delete pvc --all -n dev 2>/dev/null || true
        
        # Delete dev namespace
        log_info "Deleting dev namespace..."
        kubectl delete namespace dev 2>/dev/null || true
        
        # Wait for namespace to be deleted
        log_info "Waiting for dev namespace to be deleted..."
        kubectl wait --for=delete namespace/dev --timeout=300s 2>/dev/null || true
        
        log_success "Dev namespace deleted"
    else
        log_info "Dev namespace not found, skipping"
    fi
}

# Clean any remaining custom namespaces
clean_custom_namespaces() {
    log_step "Cleaning custom namespaces..."
    
    # Get all namespaces except system ones
    CUSTOM_NAMESPACES=$(kubectl get namespaces -o name | grep -v -E "(default|kube-system|kube-public|kube-node-lease|local-path-storage)" || true)
    
    if [[ -n "$CUSTOM_NAMESPACES" ]]; then
        log_info "Found custom namespaces:"
        echo "$CUSTOM_NAMESPACES"
        
        # Delete each custom namespace
        for ns in $CUSTOM_NAMESPACES; do
            namespace=$(echo "$ns" | cut -d'/' -f2)
            log_info "Deleting namespace: $namespace"
            kubectl delete namespace "$namespace" 2>/dev/null || true
        done
        
        log_success "Custom namespaces deleted"
    else
        log_info "No custom namespaces found"
    fi
}

# Clean Helm releases
clean_helm_releases() {
    log_step "Cleaning Helm releases..."
    
    # List all Helm releases
    HELM_RELEASES=$(helm list -A -o name 2>/dev/null || true)
    
    if [[ -n "$HELM_RELEASES" ]]; then
        log_info "Found Helm releases:"
        helm list -A
        
        # Uninstall each release
        for release in $HELM_RELEASES; do
            namespace=$(helm list -A | grep "$release" | awk '{print $2}')
            log_info "Uninstalling Helm release: $release in namespace $namespace"
            helm uninstall "$release" -n "$namespace" 2>/dev/null || true
        done
        
        log_success "Helm releases cleaned"
    else
        log_info "No Helm releases found"
    fi
}

# Clean K3d cluster
clean_k3d_cluster() {
    log_step "Cleaning K3d cluster..."
    
    # Check if cluster exists
    if k3d cluster list | grep -q "iot-cluster"; then
        log_info "Deleting K3d cluster 'iot-cluster'..."
        k3d cluster delete iot-cluster
        
        log_success "K3d cluster deleted"
    else
        log_info "K3d cluster 'iot-cluster' not found"
    fi
}

# Clean Docker resources
clean_docker_resources() {
    log_step "Cleaning Docker resources..."
    
    # Remove unused Docker images
    log_info "Removing unused Docker images..."
    docker image prune -f 2>/dev/null || true
    
    # Remove unused Docker volumes
    log_info "Removing unused Docker volumes..."
    docker volume prune -f 2>/dev/null || true
    
    # Remove unused Docker networks
    log_info "Removing unused Docker networks..."
    docker network prune -f 2>/dev/null || true
    
    log_success "Docker resources cleaned"
}

# Clean temporary files
clean_temp_files() {
    log_step "Cleaning temporary files..."
    
    # Remove credential files
    rm -f /tmp/argocd-credentials 2>/dev/null || true
    rm -f /tmp/gitlab-credentials 2>/dev/null || true
    rm -f /tmp/gitlab-password.txt 2>/dev/null || true
    rm -f /tmp/gitlab-values.yaml 2>/dev/null || true
    rm -f /tmp/hosts_entry 2>/dev/null || true
    
    # Remove any other temporary files
    rm -f /tmp/k3d-* 2>/dev/null || true
    
    log_success "Temporary files cleaned"
}

# Show cleanup summary
show_cleanup_summary() {
    log_step "Cleanup Summary"
    
    echo ""
    echo "╔══════════════════════════════════════════════════════════════╗"
    echo "║                    CLEANUP COMPLETED                        ║"
    echo "╚══════════════════════════════════════════════════════════════╝"
    echo ""
    echo -e "${GREEN}✅ Cleaned up:${NC}"
    echo "  • All ArgoCD applications and data"
    echo "  • All GitLab resources and configurations"
    echo "  • All application deployments"
    echo "  • All custom namespaces"
    echo "  • The entire K3d cluster"
    echo "  • Docker resources and temporary files"
    echo ""
    echo -e "${BLUE}📚 Next steps:${NC}"
    echo "  • Run Part 3 setup: ./scripts/run_p3.sh"
    echo "  • Run bonus setup: ./scripts/run_bonus.sh"
    echo "  • Or start fresh with a new cluster"
    echo ""
    echo -e "${GREEN}🚀 Environment is now clean and ready for fresh installation!${NC}"
}

# Main cleanup function
main() {
    echo -e "${BLUE}"
    echo "╔══════════════════════════════════════════════════════════════╗"
    echo "║     Complete Cleanup - Part 3 and Bonus                    ║"
    echo "║                                                              ║"
    echo "║  This script will remove:                                   ║"
    echo "║  • All ArgoCD applications and data                         ║"
    echo "║  • All GitLab resources and configurations                   ║"
    echo "║  • All application deployments                              ║"
    echo "║  • All custom namespaces                                    ║"
    echo "║  • The entire K3d cluster                                   ║"
    echo "╚══════════════════════════════════════════════════════════════╝"
    echo -e "${NC}"
    
    # Confirm cleanup
    confirm_cleanup
    
    log_info "Starting complete cleanup..."
    
    # Run all cleanup steps
    setup_path
    stop_port_forwards
    clean_argocd_applications
    clean_gitlab_resources
    clean_argocd_installation
    clean_dev_namespace
    clean_custom_namespaces
    clean_helm_releases
    clean_k3d_cluster
    clean_docker_resources
    clean_temp_files
    show_cleanup_summary
    
    echo -e "\n${GREEN}🎉 Complete cleanup finished successfully!${NC}"
}

# Run main function
main "$@"




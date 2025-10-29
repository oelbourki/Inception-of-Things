#!/bin/bash

# =============================================================================
# Complete Cleanup Script
# =============================================================================
# This script completely cleans up:
# - All namespaces (except system namespaces)
# - All nodes (drain and delete)
# - All k3d clusters
# - Docker containers, images, volumes, and networks
# - All kubectl contexts, clusters, and users (makes kubectl like new)
# =============================================================================

set -euo pipefail

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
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
    echo -e "${GREEN}[STEP]${NC} $1"
}

# Confirm cleanup
confirm_cleanup() {
    echo -e "${RED}"
    echo "╔══════════════════════════════════════════════════════════════╗"
    echo "║                    ⚠️  WARNING ⚠️                           ║"
    echo "║                                                              ║"
    echo "║  This script will COMPLETELY REMOVE:                        ║"
    echo "║  • All custom namespaces                                    ║"
    echo "║  • All nodes (drain and delete)                             ║"
    echo "║  • All k3d clusters                                         ║"
    echo "║  • All Docker containers, images, volumes, and networks     ║"
    echo "║  • ALL kubectl contexts, clusters, and users                ║"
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

# Stop kubectl port-forwards
stop_port_forwards() {
    log_step "Stopping kubectl port-forwards..."
    
    if pgrep -f "kubectl port-forward" > /dev/null; then
        pkill -f "kubectl port-forward" 2>/dev/null || true
        log_success "Port-forwards stopped"
    else
        log_info "No port-forwards running"
    fi
}

# Clean all custom namespaces
clean_all_namespaces() {
    log_step "Cleaning all custom namespaces..."
    
    if command -v kubectl &> /dev/null; then
        # Check if we have access to a cluster
        if ! kubectl cluster-info &>/dev/null; then
            log_info "No accessible cluster found, skipping namespace cleanup"
            return 0
        fi
        
        # Get all namespaces except system ones
        SYSTEM_NAMESPACES="default|kube-system|kube-public|kube-node-lease|local-path-storage"
        CUSTOM_NAMESPACES=$(kubectl get namespaces -o name 2>/dev/null | grep -vE "namespace/(${SYSTEM_NAMESPACES})" || true)
        
        if [[ -n "$CUSTOM_NAMESPACES" ]]; then
            log_info "Found custom namespaces:"
            echo "$CUSTOM_NAMESPACES" | sed 's|namespace/|  - |'
            
            # Delete each custom namespace
            for ns in $CUSTOM_NAMESPACES; do
                namespace=$(echo "$ns" | cut -d'/' -f2)
                log_info "Deleting namespace: $namespace"
                
                # Delete all resources in namespace first (force delete if stuck)
                kubectl delete all --all -n "$namespace" --grace-period=0 --force 2>/dev/null || true
                kubectl delete configmap --all -n "$namespace" --grace-period=0 --force 2>/dev/null || true
                kubectl delete secret --all -n "$namespace" --grace-period=0 --force 2>/dev/null || true
                kubectl delete pvc --all -n "$namespace" --grace-period=0 --force 2>/dev/null || true
                
                # Delete the namespace itself
                kubectl delete namespace "$namespace" --grace-period=0 --force 2>/dev/null || true
            done
            
            # Wait for namespaces to be deleted (with timeout)
            log_info "Waiting for namespaces to be deleted..."
            for ns in $CUSTOM_NAMESPACES; do
                namespace=$(echo "$ns" | cut -d'/' -f2)
                kubectl wait --for=delete "namespace/$namespace" --timeout=60s 2>/dev/null || true
            done
            
            log_success "All custom namespaces deleted"
        else
            log_info "No custom namespaces found"
        fi
    else
        log_warning "kubectl command not found, skipping namespace cleanup"
    fi
}

# Clean nodes (drain and delete)
clean_nodes() {
    log_step "Cleaning nodes..."
    
    if command -v kubectl &> /dev/null; then
        # Check if we have access to a cluster
        if ! kubectl cluster-info &>/dev/null; then
            log_info "No accessible cluster found, skipping node cleanup"
            return 0
        fi
        
        # Get all nodes except control plane
        NODES=$(kubectl get nodes -o name 2>/dev/null | grep -vE "node/(k3d-.*-server-0|.*-control-plane)" || true)
        
        if [[ -n "$NODES" ]]; then
            log_info "Found worker nodes:"
            echo "$NODES" | sed 's|node/|  - |'
            
            # Drain and delete each node
            for node in $NODES; do
                node_name=$(echo "$node" | cut -d'/' -f2)
                log_info "Draining and deleting node: $node_name"
                
                # Drain the node (ignore errors if cluster is being torn down)
                kubectl drain "$node_name" --ignore-daemonsets --delete-emptydir-data --force --grace-period=0 2>/dev/null || true
                
                # Delete the node
                kubectl delete node "$node_name" --grace-period=0 --force 2>/dev/null || true
            done
            
            log_success "All worker nodes deleted"
        else
            log_info "No worker nodes found (control plane nodes are deleted with cluster)"
        fi
    else
        log_warning "kubectl command not found, skipping node cleanup"
    fi
}

# Delete all k3d clusters
delete_k3d_clusters() {
    log_step "Deleting all k3d clusters..."
    
    if command -v k3d &> /dev/null; then
        # List all clusters
        clusters=$(sudo k3d cluster list --no-headers 2>/dev/null | awk '{print $1}' || echo "")
        
        if [[ -n "$clusters" ]]; then
            log_info "Found clusters:"
            sudo k3d cluster list
            
            # Delete all clusters
            log_info "Deleting all clusters..."
            sudo k3d cluster delete --all 2>/dev/null || true
            
            log_success "All k3d clusters deleted"
        else
            log_info "No k3d clusters found"
        fi
    else
        log_warning "k3d command not found, skipping cluster deletion"
    fi
}

# Clean kubectl contexts, clusters, and users (make kubectl like new)
clean_kubectl_config() {
    log_step "Cleaning kubectl configuration (making it like new)..."
    
    if command -v kubectl &> /dev/null; then
        # Clean ALL contexts (not just k3d-related)
        log_info "Removing all contexts..."
        contexts=$(kubectl config get-contexts --output=name 2>/dev/null || true)
        
        if [[ -n "$contexts" ]]; then
            for ctx in $contexts; do
                log_info "  Removing context: $ctx"
                kubectl config delete-context "$ctx" 2>/dev/null || true
            done
            log_success "All contexts removed"
        else
            log_info "No contexts found"
        fi
        
        # Clean ALL clusters (not just k3d-related)
        log_info "Removing all clusters from config..."
        clusters=$(kubectl config get-clusters --output=name 2>/dev/null || true)
        
        if [[ -n "$clusters" ]]; then
            for cluster in $clusters; do
                log_info "  Removing cluster: $cluster"
                kubectl config delete-cluster "$cluster" 2>/dev/null || true
            done
            log_success "All clusters removed from config"
        else
            log_info "No clusters in config"
        fi
        
        # Clean ALL users (not just k3d-related)
        log_info "Removing all users from config..."
        users=$(kubectl config get-users --output=name 2>/dev/null || true)
        
        if [[ -n "$users" ]]; then
            for user in $users; do
                log_info "  Removing user: $user"
                kubectl config delete-user "$user" 2>/dev/null || true
            done
            log_success "All users removed from config"
        else
            log_info "No users in config"
        fi
    else
        log_warning "kubectl command not found, skipping config cleanup"
    fi
}

# Clean Docker resources
clean_docker() {
    log_step "Cleaning Docker resources..."
    
    if command -v docker &> /dev/null; then
        # Stop all running containers
        log_info "Stopping all running containers..."
        if [[ $(docker ps -q | wc -l) -gt 0 ]]; then
            docker stop $(docker ps -q) 2>/dev/null || true
            log_success "All containers stopped"
        else
            log_info "No running containers"
        fi
        
        # Remove all containers
        log_info "Removing all containers..."
        if [[ $(docker ps -aq | wc -l) -gt 0 ]]; then
            docker rm $(docker ps -aq) 2>/dev/null || true
            log_success "All containers removed"
        else
            log_info "No containers to remove"
        fi
        
        # Remove all images
        log_info "Removing all Docker images..."
        if [[ $(docker images -q | wc -l) -gt 0 ]]; then
            docker rmi -f $(docker images -q) 2>/dev/null || true
            log_success "All images removed"
        else
            log_info "No images to remove"
        fi
        
        # Remove all volumes
        log_info "Removing all unused volumes..."
        docker volume prune -af 2>/dev/null || true
        log_success "Volumes cleaned"
        
        # Remove all networks (except default ones)
        log_info "Removing unused networks..."
        docker network prune -f 2>/dev/null || true
        log_success "Networks cleaned"
        
        # System prune to clean up everything else
        log_info "Performing Docker system prune..."
        docker system prune -af --volumes 2>/dev/null || true
        log_success "Docker system cleaned"
    else
        log_warning "Docker command not found, skipping Docker cleanup"
    fi
}

# Clean kubeconfig files from user's home
clean_kubeconfig_files() {
    log_step "Cleaning kubeconfig files..."
    
    # Remove k3d kubeconfig files from .kube directory
    if [[ -d "$HOME/.kube" ]]; then
        log_info "Checking for k3d kubeconfig files..."
        k3d_configs=$(find "$HOME/.kube" -name "config-*" -o -name "kubeconfig-*" 2>/dev/null || true)
        
        if [[ -n "$k3d_configs" ]]; then
            for config in $k3d_configs; do
                log_info "  Removing: $config"
                rm -f "$config" 2>/dev/null || true
            done
            log_success "k3d kubeconfig files removed"
        else
            log_info "No k3d kubeconfig files found"
        fi
    fi
    
    # Remove k3d config directories
    if [[ -d "$HOME/.config/k3d" ]]; then
        log_info "Removing k3d config directory..."
        rm -rf "$HOME/.config/k3d" 2>/dev/null || true
        log_success "k3d config directory removed"
    fi
    
    if [[ -d "$HOME/.k3d" ]]; then
        log_info "Removing .k3d directory..."
        rm -rf "$HOME/.k3d" 2>/dev/null || true
        log_success ".k3d directory removed"
    fi
}

# Clean temporary files
clean_temp_files() {
    log_step "Cleaning temporary files..."
    
    # Remove k3d-related temp files
    rm -f /tmp/k3d-* 2>/dev/null || true
    rm -f /tmp/docker-* 2>/dev/null || true
    
    log_success "Temporary files cleaned"
}

# Show cleanup summary
show_summary() {
    echo ""
    log_step "Cleanup Summary"
    echo ""
    echo "╔══════════════════════════════════════════════════════════════╗"
    echo "║                    CLEANUP COMPLETED                        ║"
    echo "╚══════════════════════════════════════════════════════════════╝"
    echo ""
    echo -e "${GREEN}✅ Cleaned up:${NC}"
    echo "  • All custom namespaces"
    echo "  • All nodes (drained and deleted)"
    echo "  • All k3d clusters"
    echo "  • All Docker containers, images, volumes, and networks"
    echo "  • ALL kubectl contexts, clusters, and users (kubectl is now like new)"
    echo "  • All kubeconfig files"
    echo "  • Temporary files"
    echo ""
    echo -e "${GREEN}🚀 System is now clean and ready!${NC}"
    echo ""
}

# Main function
main() {
    echo -e "${BLUE}"
    echo "╔══════════════════════════════════════════════════════════════╗"
    echo "║              Complete System Cleanup Script                 ║"
    echo "║                                                              ║"
    echo "║  This will clean:                                           ║"
    echo "║  • All custom namespaces                                    ║"
    echo "║  • All nodes                                                ║"
    echo "║  • All k3d clusters                                         ║"
    echo "║  • All Docker resources                                     ║"
    echo "║  • ALL kubectl configurations (makes it like new)           ║"
    echo "╚══════════════════════════════════════════════════════════════╝"
    echo -e "${NC}"
    
    # Confirm before proceeding
    confirm_cleanup
    
    log_info "Starting cleanup..."
    echo ""
    
    # Run all cleanup steps
    stop_port_forwards
    clean_all_namespaces
    clean_nodes
    delete_k3d_clusters
    clean_kubectl_config
    clean_docker
    clean_kubeconfig_files
    clean_temp_files
    
    show_summary
    
    echo -e "${GREEN}🎉 Cleanup completed successfully!${NC}"
}

# Run main function
main "$@"


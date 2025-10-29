#!/bin/bash

# =============================================================================
# Cleanup Namespaces and Nodes Script
# =============================================================================
# This script deletes:
# - All custom namespaces (excluding system namespaces)
# - All worker nodes (excluding control plane nodes)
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

# Check if kubectl is available
check_kubectl() {
    if ! command -v kubectl &> /dev/null; then
        log_error "kubectl command not found"
        exit 1
    fi
    
    if ! sudo kubectl cluster-info &>/dev/null; then
        log_error "Cannot connect to cluster"
        exit 1
    fi
}

# Delete all custom namespaces
delete_custom_namespaces() {
    log_step "Deleting all custom namespaces..."
    
    # Get all custom namespaces (excluding system ones)
    CUSTOM_NS=$(sudo kubectl get ns 2>/dev/null | grep -vE "default|kube-system|kube-public|kube-node-lease|local-path-storage|NAME" | awk '{print $1}' || true)
    
    if [[ -n "$CUSTOM_NS" ]]; then
        log_info "Found custom namespaces:"
        echo "$CUSTOM_NS" | sed 's/^/  - /'
        
        # Delete each namespace
        for ns in $CUSTOM_NS; do
            log_info "Deleting namespace: $ns"
            sudo kubectl delete namespace "$ns" --grace-period=0 --force 2>/dev/null || true
        done
        
        # Wait for namespaces to be deleted
        log_info "Waiting for namespaces to be deleted..."
        for ns in $CUSTOM_NS; do
            sudo kubectl wait --for=delete "namespace/$ns" --timeout=60s 2>/dev/null || true
        done
        
        log_success "All custom namespaces deleted"
    else
        log_info "No custom namespaces found"
    fi
}

# Delete all worker nodes
delete_worker_nodes() {
    log_step "Deleting all worker nodes..."
    
    # Get all nodes excluding control plane
    WORKER_NODES=$(sudo kubectl get nodes 2>/dev/null | grep -vE "NAME|master|control-plane|server-0" | awk '{print $1}' || true)
    
    if [[ -n "$WORKER_NODES" ]]; then
        log_info "Found worker nodes:"
        echo "$WORKER_NODES" | sed 's/^/  - /'
        
        # Drain and delete each node
        for node in $WORKER_NODES; do
            log_info "Draining node: $node"
            sudo kubectl drain "$node" --ignore-daemonsets --delete-emptydir-data --force --grace-period=0 2>/dev/null || true
            
            log_info "Deleting node: $node"
            sudo kubectl delete node "$node" --grace-period=0 --force 2>/dev/null || true
        done
        
        log_success "All worker nodes deleted"
    else
        log_info "No worker nodes found"
    fi
}

# Optional: Delete all namespaces (including system - DANGEROUS)
delete_all_namespaces() {
    log_warning "Deleting ALL namespaces (including system namespaces)..."
    
    if [[ "${FORCE:-}" != "yes" ]]; then
        log_error "This will delete system namespaces! Set FORCE=yes to proceed"
        return 1
    fi
    
    sudo kubectl delete --all namespaces --grace-period=0 --force 2>/dev/null || true
    log_success "All namespaces deleted"
}

# Optional: Delete all nodes (including control plane - DANGEROUS)
delete_all_nodes() {
    log_warning "Deleting ALL nodes (including control plane)..."
    
    if [[ "${FORCE:-}" != "yes" ]]; then
        log_error "This will delete control plane nodes! Set FORCE=yes to proceed"
        return 1
    fi
    
    ALL_NODES=$(sudo kubectl get nodes -o name 2>/dev/null || true)
    
    if [[ -n "$ALL_NODES" ]]; then
        for node in $ALL_NODES; do
            node_name=$(echo "$node" | cut -d'/' -f2)
            log_info "Draining node: $node_name"
            sudo kubectl drain "$node_name" --ignore-daemonsets --delete-emptydir-data --force --grace-period=0 2>/dev/null || true
            
            log_info "Deleting node: $node_name"
            sudo kubectl delete "$node" --grace-period=0 --force 2>/dev/null || true
        done
        
        log_success "All nodes deleted"
    else
        log_info "No nodes found"
    fi
}

# Show current status
show_status() {
    log_step "Current cluster status:"
    echo ""
    echo "=== NAMESPACES ==="
    sudo kubectl get namespaces 2>/dev/null || true
    echo ""
    echo "=== NODES ==="
    sudo kubectl get nodes 2>/dev/null || true
}

# Main function
main() {
    echo -e "${BLUE}"
    echo "╔══════════════════════════════════════════════════════════════╗"
    echo "║         Cleanup Namespaces and Nodes Script                 ║"
    echo "║                                                              ║"
    echo "║  This will:                                                  ║"
    echo "║  • Delete all custom namespaces                             ║"
    echo "║  • Delete all worker nodes                                  ║"
    echo "╚══════════════════════════════════════════════════════════════╝"
    echo -e "${NC}"
    
    # Check kubectl
    check_kubectl
    
    # Show current status
    show_status
    echo ""
    
    # Confirm before proceeding
    read -p "Continue with cleanup? (yes/no): " confirmation
    if [[ "$confirmation" != "yes" ]]; then
        log_info "Cleanup cancelled by user"
        exit 0
    fi
    
    echo ""
    log_info "Starting cleanup..."
    echo ""
    
    # Run cleanup
    delete_custom_namespaces
    echo ""
    delete_worker_nodes
    echo ""
    
    # Show final status
    show_status
    
    echo ""
    log_success "Cleanup completed!"
    echo ""
    log_info "To delete ALL namespaces (including system), run: FORCE=yes $0 --all-namespaces"
    log_info "To delete ALL nodes (including control plane), run: FORCE=yes $0 --all-nodes"
}

# Handle command line arguments
if [[ "${1:-}" == "--all-namespaces" ]]; then
    check_kubectl
    delete_all_namespaces
elif [[ "${1:-}" == "--all-nodes" ]]; then
    check_kubectl
    delete_all_nodes
else
    main "$@"
fi


#!/bin/bash

# 42 IOT - Development Application Deployment Script (ArgoCD Demo)
# =================================================================

set -euo pipefail

# Load environment variables from parent directory
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"

if [ -f "$PROJECT_ROOT/.env" ]; then
    source "$PROJECT_ROOT/.env"
fi

# Default values
USERNAME=${USERNAME:-$(whoami)}
CLUSTER_NAME=${CLUSTER_NAME:-$USERNAME}
ARGOCD_NAMESPACE=${ARGOCD_NAMESPACE:-argocd}
DEV_NAMESPACE=${DEV_NAMESPACE:-dev}

# Set kubeconfig to use the k3d cluster
if command -v k3d &> /dev/null; then
    if k3d cluster list --no-headers 2>/dev/null | grep -q "$CLUSTER_NAME"; then
        export KUBECONFIG="$(k3d kubeconfig write "$CLUSTER_NAME")"
    fi
fi

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
NC='\033[0m'

# Logging functions
log_info() {
    echo -e "${BLUE}[DEV-APP]${NC} $1"
}

log_success() {
    echo -e "${GREEN}[DEV-APP]${NC} $1"
}

log_warning() {
    echo -e "${YELLOW}[DEV-APP]${NC} $1"
}

log_error() {
    echo -e "${RED}[DEV-APP]${NC} $1"
}

log_progress() {
    echo -e "${CYAN}[DEV-APP]${NC} $1"
}

# Error handling
handle_error() {
    log_error "Script failed at line $1"
    exit 1
}

trap 'handle_error $LINENO' ERR

log_info "Setting up ArgoCD application..."

# Deploy ArgoCD application
log_info "Deploying ArgoCD application for GitOps..."
if [ -f "$PROJECT_ROOT/manifests/dev/app.yaml" ]; then
    kubectl apply -n "$ARGOCD_NAMESPACE" -f "$PROJECT_ROOT/manifests/dev/app.yaml"
    log_success "ArgoCD application deployed"
else
    log_error "Application manifest not found at $PROJECT_ROOT/manifests/dev/app.yaml"
    exit 1
fi

# Wait a moment for ArgoCD to start syncing
log_info "Waiting for ArgoCD to initialize..."
sleep 15

# Wait for application to be synced
log_info "Waiting for application to be synced by ArgoCD..."
timeout=300
elapsed=0
APP_NAME=$(kubectl get application -n "$ARGOCD_NAMESPACE" -o jsonpath='{.items[0].metadata.name}' 2>/dev/null || echo "")

if [ -z "$APP_NAME" ]; then
    log_warning "Could not detect application name, skipping sync check"
else
    while [ $elapsed -lt $timeout ]; do
        sync_status=$(kubectl get application "$APP_NAME" -n "$ARGOCD_NAMESPACE" -o jsonpath='{.status.sync.status}' 2>/dev/null || echo "Unknown")
        
        if [ "$sync_status" = "Synced" ]; then
            log_success "Application is synced and ready"
            break
        elif [ "$sync_status" = "OutOfSync" ]; then
            log_progress "Application is out of sync, waiting for ArgoCD to sync..."
        else
            log_progress "Application status: $sync_status, waiting..."
        fi
        
        sleep 10
        elapsed=$((elapsed + 10))
    done

    if [ $elapsed -ge $timeout ]; then
        log_warning "Timeout waiting for application sync"
        log_info "You can check the status in ArgoCD UI"
    fi
fi

# Configure service for direct access on port 8888
log_info "Configuring Wil app service for direct access on port 8888..."
MAX_RETRIES=30
RETRY_COUNT=0
SVC_PATCHED=false

while [ $RETRY_COUNT -lt $MAX_RETRIES ]; do
    if kubectl get svc svc-wil -n "$DEV_NAMESPACE" &>/dev/null; then
        # Get current targetPort from service (might be 8888 or 8080)
        TARGET_PORT=$(kubectl get svc svc-wil -n "$DEV_NAMESPACE" -o jsonpath='{.spec.ports[0].targetPort}' 2>/dev/null || echo "8888")
        # Patch service to LoadBalancer type with port 8888
        kubectl patch svc svc-wil -n "$DEV_NAMESPACE" --type='json' -p="[{\"op\":\"replace\",\"path\":\"/spec/type\",\"value\":\"LoadBalancer\"},{\"op\":\"replace\",\"path\":\"/spec/ports\",\"value\":[{\"name\":\"http\",\"port\":8888,\"targetPort\":${TARGET_PORT},\"protocol\":\"TCP\"}]}]" 2>/dev/null && {
            log_success "Wil app service configured as LoadBalancer on port 8888"
            SVC_PATCHED=true
            break
        }
    elif kubectl get svc -n "$DEV_NAMESPACE" 2>/dev/null | grep -q "wil\|playground"; then
        SVC_NAME=$(kubectl get svc -n "$DEV_NAMESPACE" -o jsonpath='{.items[*].metadata.name}' 2>/dev/null | grep -oE "svc-wil|wil|playground" | head -1)
        if [ -n "$SVC_NAME" ]; then
            TARGET_PORT=$(kubectl get svc "$SVC_NAME" -n "$DEV_NAMESPACE" -o jsonpath='{.spec.ports[0].targetPort}' 2>/dev/null || echo "8888")
            kubectl patch svc "$SVC_NAME" -n "$DEV_NAMESPACE" --type='json' -p="[{\"op\":\"replace\",\"path\":\"/spec/type\",\"value\":\"LoadBalancer\"},{\"op\":\"replace\",\"path\":\"/spec/ports\",\"value\":[{\"name\":\"http\",\"port\":8888,\"targetPort\":${TARGET_PORT},\"protocol\":\"TCP\"}]}]" 2>/dev/null && {
                log_success "Wil app service configured as LoadBalancer on port 8888"
                SVC_PATCHED=true
                break
            }
        fi
    fi
    
    if [ $RETRY_COUNT -lt $MAX_RETRIES ]; then
        log_progress "Waiting for Wil app service to be created by ArgoCD... ($((RETRY_COUNT + 1))/$MAX_RETRIES)"
        sleep 5
        RETRY_COUNT=$((RETRY_COUNT + 1))
    fi
done

if [ "$SVC_PATCHED" = "false" ]; then
    log_warning "Could not patch Wil app service (service may not exist yet)"
    log_info "You can manually patch it later with:"
    log_info "  kubectl patch svc svc-wil -n dev --type=merge -p '{\"spec\":{\"type\":\"LoadBalancer\",\"ports\":[{\"port\":8888,\"targetPort\":8888,\"protocol\":\"TCP\"}]}}'"
fi

# Display complete information
log_success "ArgoCD demo application setup finished!"
echo ""
echo "=========================================="
echo "ArgoCD Demo Application Information:"
echo "=========================================="
echo ""
echo "Repository: https://github.com/oelbourki/wil-playground-argocd"
echo "ArgoCD Application: http://localhost:8081/"
echo "Wil App: http://localhost:8888 (via LoadBalancer, no port-forward needed)"
echo ""
echo "GitOps Features Demonstrated:"
echo "  - Declarative configuration"
echo "  - Self-healing deployments"
echo "  - Rolling updates"
echo "  - Configuration management"
echo "=========================================="


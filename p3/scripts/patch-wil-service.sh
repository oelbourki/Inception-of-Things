#!/bin/bash

# Helper script to patch Wil app service to LoadBalancer for direct access on port 8888

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"

if [ -f "$PROJECT_ROOT/.env" ]; then
    source "$PROJECT_ROOT/.env"
fi

DEV_NAMESPACE=${DEV_NAMESPACE:-dev}
CLUSTER_NAME=${CLUSTER_NAME:-$(whoami)}

# Set kubeconfig
export KUBECONFIG=$(k3d kubeconfig write "$CLUSTER_NAME" 2>/dev/null || echo "")

echo "Patching Wil app service to LoadBalancer on port 8888..."

if kubectl get svc svc-wil -n "$DEV_NAMESPACE" &>/dev/null; then
    TARGET_PORT=$(kubectl get svc svc-wil -n "$DEV_NAMESPACE" -o jsonpath='{.spec.ports[0].targetPort}' 2>/dev/null || echo "8888")
    # Use JSON patch to replace type and ports array (avoids duplicates)
    kubectl patch svc svc-wil -n "$DEV_NAMESPACE" --type='json' -p="[{\"op\":\"replace\",\"path\":\"/spec/type\",\"value\":\"LoadBalancer\"},{\"op\":\"replace\",\"path\":\"/spec/ports\",\"value\":[{\"name\":\"http\",\"port\":8888,\"targetPort\":${TARGET_PORT},\"protocol\":\"TCP\"}]}]"
    echo "✓ Service patched successfully!"
    echo "Access at: http://localhost:8888"
    echo ""
    echo "⚠️  Note: If ArgoCD has self-healing enabled, push the updated manifest to GitHub"
    echo "   to prevent ArgoCD from reverting the changes."
else
    echo "✗ Service svc-wil not found in namespace $DEV_NAMESPACE"
    echo "Make sure the app is deployed via ArgoCD first"
    exit 1
fi


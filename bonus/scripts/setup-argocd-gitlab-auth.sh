#!/bin/bash

# Setup ArgoCD credentials for GitLab access
# This can be run independently if needed

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"

if [ -f "$PROJECT_ROOT/.env" ]; then
    source "$PROJECT_ROOT/.env"
fi

GITLAB_NAMESPACE=${GITLAB_NAMESPACE:-gitlab}
CLUSTER_NAME=${CLUSTER_NAME:-$(whoami)}

export KUBECONFIG=$(k3d kubeconfig write "$CLUSTER_NAME" 2>/dev/null || echo "")

# Get GitLab password
GITLAB_PASSWORD=$(kubectl get secret gitlab-gitlab-initial-root-password -n "$GITLAB_NAMESPACE" -o jsonpath="{.data.password}" 2>/dev/null | base64 -d 2>/dev/null || echo "")

if [ -z "$GITLAB_PASSWORD" ]; then
    echo "ERROR: Could not retrieve GitLab password"
    exit 1
fi

GITLAB_BASE_URL="http://gitlab-webservice-default.gitlab.svc:8181"

echo "Setting up ArgoCD repository credentials for GitLab..."

# Delete existing secret if it exists
kubectl delete secret gitlab-repo-credentials -n argocd --ignore-not-found=true

# Create new secret with proper labels
kubectl create secret generic gitlab-repo-credentials \
  --from-literal=type=git \
  --from-literal=url="$GITLAB_BASE_URL" \
  --from-literal=username=root \
  --from-literal=password="$GITLAB_PASSWORD" \
  -n argocd

# Add ArgoCD label
kubectl label secret gitlab-repo-credentials -n argocd argocd.argoproj.io/secret-type=repository --overwrite

echo "✓ ArgoCD repository credentials configured"
echo ""
echo "ArgoCD should now be able to access GitLab repositories."
echo "To verify: kubectl get application wil-playground-app -n argocd"


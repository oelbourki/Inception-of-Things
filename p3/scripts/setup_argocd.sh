#!/usr/bin/env bash
set -euxo pipefail

echo "🚀 Setting up Argo CD..."

# Install Argo CD
echo "📦 Installing Argo CD..."
kubectl apply -n argocd -f https://raw.githubusercontent.com/argoproj/argo-cd/stable/manifests/install.yaml

# Wait for Argo CD to be ready
echo "⏳ Waiting for Argo CD to be ready..."
kubectl wait --for=condition=available deployment/argocd-server -n argocd --timeout=300s

# Get initial admin password
echo "🔑 Getting initial admin password..."
ARGOCD_PASSWORD=$(kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath="{.data.password}" | base64 -d)
echo "Initial password: ${ARGOCD_PASSWORD}"

# Save password to file for reference
echo "${ARGOCD_PASSWORD}" > /tmp/argocd-password.txt
echo "Password saved to /tmp/argocd-password.txt"

# Apply Argo CD application
echo "📋 Applying Argo CD application..."
kubectl apply -f ~/Inception-of-Things/p3/confs/argocd-app.yaml

# Wait for application to be synced
echo "⏳ Waiting for application to be synced..."
sleep 30

# Verify application deployment
echo "🔍 Verifying application deployment..."
kubectl get pods -n dev
kubectl get svc -n dev

echo "✅ Argo CD setup completed!"
echo ""
echo "📖 Next steps:"
echo "1. Access Argo CD UI at http://localhost:8080"
echo "2. Login with admin / ${ARGOCD_PASSWORD}"
echo "3. Your application should appear in the Applications tab"
echo "4. Test version switching by updating your GitHub repository"
echo "5. Access your application at http://localhost:8888"

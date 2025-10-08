#!/usr/bin/env bash
set -euxo pipefail

echo "🚀 Setting up complete bonus infrastructure..."

# Ensure we're in the right context
echo "🔍 Checking cluster context..."
kubectl cluster-info

# Install Helm if not present
if ! command -v helm &> /dev/null; then
    echo "📦 Installing Helm..."
    curl https://raw.githubusercontent.com/helm/helm/main/scripts/get-helm-3 | bash
fi

# Setup GitLab
echo "🔧 Setting up GitLab..."
./scripts/setup_gitlab.sh

# Wait for GitLab to be fully ready
echo "⏳ Waiting for GitLab to be fully ready..."
sleep 60

# Get GitLab information
GITLAB_PASSWORD=$(cat /tmp/gitlab-password.txt)
GITLAB_URL=$(kubectl get ingress -n gitlab -o jsonpath='{.items[0].spec.rules[0].host}')

# Update Argo CD application to use local GitLab
echo "📋 Updating Argo CD application to use local GitLab..."
kubectl apply -f /vagrant/confs/argocd-gitlab-app.yaml

# Wait for application sync
echo "⏳ Waiting for application sync..."
sleep 30

# Verify everything is working
echo "🔍 Verifying bonus setup..."
echo "GitLab pods:"
kubectl get pods -n gitlab

echo "Dev namespace pods:"
kubectl get pods -n dev

echo "Argo CD applications:"
kubectl get applications -n argocd

echo "✅ Bonus setup completed!"
echo ""
echo "📖 Access Information:"
echo "GitLab: http://${GITLAB_URL} (root / ${GITLAB_PASSWORD})"
echo "Argo CD: http://localhost:8080"
echo "Your App: http://localhost:8888"
echo ""
echo "📖 Test Instructions:"
echo "1. Access GitLab and clone the agi-iot-config repository"
echo "2. Make changes to deployment.yaml (change v1 to v2)"
echo "3. Commit and push changes"
echo "4. Watch Argo CD automatically sync the changes"
echo "5. Verify the application version changed"

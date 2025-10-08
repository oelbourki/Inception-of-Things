#!/usr/bin/env bash
set -euxo pipefail

echo "🚀 Inception of Things - Part 3 Complete Setup"
echo "================================================"

# Check if running as root
if [[ $EUID -eq 0 ]]; then
   echo "❌ This script should not be run as root"
   exit 1
fi

# Check if Docker is running
if ! docker info &> /dev/null; then
    echo "❌ Docker is not running. Please start Docker first."
    exit 1
fi

# Check if K3d is installed
if ! command -v k3d &> /dev/null; then
    echo "❌ K3d is not installed. Please run install_k3d_and_tools.sh first."
    exit 1
fi

echo "✅ Prerequisites check passed"
echo ""

# Step 1: Create K3d cluster
echo "🔧 Step 1: Creating K3d cluster..."
./scripts/create_k3d_cluster.sh

echo ""
echo "⏳ Waiting for cluster to stabilize..."
sleep 30

# Step 2: Setup Argo CD
echo "🚀 Step 2: Setting up Argo CD..."
./scripts/setup_argocd.sh

echo ""
echo "⏳ Waiting for Argo CD to be fully ready..."
sleep 60

# Step 3: Verify setup
echo "🔍 Step 3: Verifying complete setup..."

echo "Cluster nodes:"
kubectl get nodes -o wide

echo ""
echo "Namespaces:"
kubectl get ns

echo ""
echo "Argo CD pods:"
kubectl get pods -n argocd

echo ""
echo "Dev namespace pods:"
kubectl get pods -n dev

echo ""
echo "Argo CD applications:"
kubectl get applications -n argocd

echo ""
echo "✅ Part 3 setup completed successfully!"
echo ""
echo "📖 Access Information:"
echo "Argo CD UI: http://localhost:8080"
echo "Your Application: http://localhost:8888"
echo ""
echo "📖 Next Steps:"
echo "1. Access Argo CD at http://localhost:8080"
echo "2. Login with admin / (password shown above)"
echo "3. Your application should be visible in the Applications tab"
echo "4. Test version switching by updating your GitHub repository"
echo ""
echo "🔧 To test the setup:"
echo "1. Change the image version in your GitHub repository (v1 -> v2)"
echo "2. Watch Argo CD automatically sync the changes"
echo "3. Verify the application version changed at http://localhost:8888"

#!/usr/bin/env bash
set -euxo pipefail

echo "🚀 Creating K3d cluster..."

# Create K3d cluster with proper configuration
echo "🔧 Creating K3d cluster 'iot-cluster'..."
k3d cluster create iot-cluster \
  --servers 1 \
  --agents 2 \
  --port "8080:80@loadbalancer" \
  --port "8888:8888@loadbalancer" \
  --k3s-arg "--disable=traefik@server:0" \
  --k3s-arg "--disable=servicelb@server:0" \
  --wait

# Wait for cluster to be ready
echo "⏳ Waiting for cluster to be ready..."
kubectl wait --for=condition=Ready nodes --all --timeout=300s

# Fix kubeconfig permissions
echo "🔧 Fixing kubeconfig permissions..."
K3D_KUBECONFIG=$(k3d kubeconfig write iot-cluster)
if [ -f "$K3D_KUBECONFIG" ]; then
    chmod 644 "$K3D_KUBECONFIG" 2>/dev/null || true
    echo "✅ Kubeconfig permissions fixed"
else
    echo "⚠️  Kubeconfig not found at $K3D_KUBECONFIG"
fi

# Create required namespaces
echo "📁 Creating required namespaces..."
kubectl create namespace argocd --dry-run=client -o yaml | kubectl apply -f -
kubectl create namespace dev --dry-run=client -o yaml | kubectl apply -f -

# Install Traefik Ingress Controller using Helm
echo "🌐 Installing Traefik Ingress Controller using Helm..."

# Add Traefik Helm repository
helm repo add traefik https://traefik.github.io/charts
helm repo update

# Check if Traefik is already installed and uninstall if needed
if helm list -n kube-system | grep -q traefik; then
    echo "🔄 Traefik already installed, upgrading..."
    helm upgrade traefik traefik/traefik \
      --namespace kube-system \
      --set service.type=LoadBalancer \
      --set ports.web.port=80 \
      --set ports.websecure.port=443 \
      --wait
else
    echo "📦 Installing Traefik..."
    helm install traefik traefik/traefik \
      --namespace kube-system \
      --create-namespace \
      --set service.type=LoadBalancer \
      --set ports.web.port=80 \
      --set ports.websecure.port=443 \
      --wait
fi

# Wait for Traefik to be ready
echo "⏳ Waiting for Traefik to be ready..."
kubectl wait --for=condition=available deployment/traefik -n kube-system --timeout=300s

# Verify cluster setup
echo "🔍 Verifying cluster setup..."
echo "Nodes:"
kubectl get nodes -o wide

echo "Namespaces:"
kubectl get ns

echo "Pods in kube-system:"
kubectl get pods -n kube-system

echo "✅ K3d cluster created successfully!"
echo ""
echo "📖 Next steps:"
echo "1. Run: ./scripts/setup_argocd.sh"
echo "2. Access Argo CD at http://localhost:8080"
echo "3. Your applications will be accessible at http://localhost:8888"

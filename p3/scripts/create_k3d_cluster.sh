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

# Create required namespaces
echo "📁 Creating required namespaces..."
kubectl create namespace argocd --dry-run=client -o yaml | kubectl apply -f -
kubectl create namespace dev --dry-run=client -o yaml | kubectl apply -f -

# Install Traefik Ingress Controller
echo "🌐 Installing Traefik Ingress Controller..."
kubectl apply -f https://raw.githubusercontent.com/traefik/traefik/v2.10/docs/content/reference/dynamic-configuration/kubernetes-crd-definition-v1.yml
kubectl apply -f https://raw.githubusercontent.com/traefik/traefik/v2.10/docs/content/reference/dynamic-configuration/kubernetes-crd-definition-v1beta1.yml

# Wait for CRDs to be ready
sleep 10

# Install Traefik
kubectl apply -f https://raw.githubusercontent.com/traefik/traefik/v2.10/docs/content/user-guides/crd-acme/static/kubernetes-crd.yml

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

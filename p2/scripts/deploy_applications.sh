#!/usr/bin/env bash
set -euxo pipefail

echo "🚀 Deploying applications and Ingress..."

# Set kubeconfig
export KUBECONFIG=/etc/rancher/k3s/k3s.yaml

# Wait for K3s to be ready
echo "⏳ Waiting for K3s to be ready..."
sleep 60

# Create namespace for our apps
kubectl create namespace iot-apps --dry-run=client -o yaml | kubectl apply -f -

# Apply application deployments
kubectl apply -f /vagrant/k8s/deployments/ -n iot-apps

# Wait for deployments to be ready
echo "⏳ Waiting for deployments to be ready..."
kubectl wait --for=condition=available deployment --all -n iot-apps --timeout=300s

# Apply Ingress
kubectl apply -f /vagrant/k8s/ingress/ -n iot-apps

# Wait for Ingress to be ready
echo "⏳ Waiting for Ingress to be ready..."
sleep 30

# Verify everything is running
echo "🔍 Application status:"
kubectl get all -n iot-apps
kubectl get ingress -n iot-apps

echo "✅ Applications deployed successfully!"

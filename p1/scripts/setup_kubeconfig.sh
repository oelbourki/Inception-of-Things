#!/usr/bin/env bash
set -euxo pipefail

echo "🔧 Setting up kubeconfig for vagrant user..."

# Create .kube directory
mkdir -p /home/vagrant/.kube

# Copy kubeconfig
cp /etc/rancher/k3s/k3s.yaml /home/vagrant/.kube/config

# Fix permissions
chown -R vagrant:vagrant /home/vagrant/.kube
chmod 600 /home/vagrant/.kube/config

# Replace localhost with actual IP for external access
sed -i 's/127.0.0.1/192.168.56.110/g' /home/vagrant/.kube/config

echo "✅ Kubeconfig setup completed"

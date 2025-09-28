#!/usr/bin/env bash
set -euxo pipefail

echo "🔧 Installing K3s SERVER on $(hostname)..."

# Install K3s in server mode with cluster-init
curl -sfL https://get.k3s.io | sh -s - server \
  --cluster-init \
  --write-kubeconfig-mode 644 \
  --advertise-address 192.168.56.110 \
  --node-ip 192.168.56.110 \
  --flannel-iface enp0s8

# Wait for K3s to be ready
echo "⏳ Waiting for K3s server to be ready..."
sleep 30

# Verify K3s is running
systemctl status k3s --no-pager

# Get the node token for worker nodes
NODE_TOKEN=$(sudo cat /var/lib/rancher/k3s/server/node-token)
echo "🔑 Node token: ${NODE_TOKEN}"

# Save token to shared location for worker provisioning
echo "${NODE_TOKEN}" > /vagrant/k3s_token
chmod 644 /vagrant/k3s_token

# Install kubectl
curl -LO "https://dl.k8s.io/release/$(curl -L -s https://dl.k8s.io/release/stable.txt)/bin/linux/amd64/kubectl"
chmod +x kubectl
mv kubectl /usr/local/bin/

# Verify kubectl works
kubectl version --client

# Wait for cluster to be ready
echo "⏳ Waiting for cluster to be ready..."
kubectl wait --for=condition=Ready nodes --all --timeout=300s

echo "✅ K3s SERVER installation completed on $(hostname)"

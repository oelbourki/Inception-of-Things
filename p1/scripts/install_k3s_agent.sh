#!/usr/bin/env bash
set -euxo pipefail

echo "🔧 Installing K3s AGENT on $(hostname)..."

# Wait for server token to be available
echo "⏳ Waiting for server token..."
while [ ! -f /vagrant/k3s_token ]; do
  echo "Token not available yet, waiting..."
  sleep 10
done

# Read token
K3S_TOKEN=$(cat /vagrant/k3s_token)
echo "🔑 Using token: ${K3S_TOKEN}"

# Install K3s agent
curl -sfL https://get.k3s.io | K3S_URL=https://192.168.56.110:6443 \
  K3S_TOKEN=${K3S_TOKEN} \
  sh -s - agent \
  --node-ip 192.168.56.111 \
  --flannel-iface enp0s8

# Wait for agent to be ready
echo "⏳ Waiting for K3s agent to be ready..."
sleep 30

# Verify agent is running
systemctl status k3s-agent --no-pager

echo "✅ K3s AGENT installation completed on $(hostname)"

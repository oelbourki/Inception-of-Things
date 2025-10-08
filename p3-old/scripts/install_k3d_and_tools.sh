#!/usr/bin/env bash
set -euxo pipefail

echo "🚀 Installing Docker, K3d and necessary tools..."

# Update system
echo "📦 Updating system packages..."
apt-get update
apt-get install -y apt-transport-https ca-certificates curl gnupg lsb-release

# Install Docker
echo "🐳 Installing Docker..."
curl -fsSL https://download.docker.com/linux/ubuntu/gpg | gpg --dearmor -o /usr/share/keyrings/docker-archive-keyring.gpg
echo "deb [arch=$(dpkg --print-architecture) signed-by=/usr/share/keyrings/docker-archive-keyring.gpg] https://download.docker.com/linux/ubuntu $(lsb_release -cs) stable" | tee /etc/apt/sources.list.d/docker.list > /dev/null

apt-get update
apt-get install -y docker-ce docker-ce-cli containerd.io docker-compose-plugin

# Start and enable Docker
systemctl start docker
systemctl enable docker

# Add vagrant user to docker group
usermod -aG docker vagrant

# Install K3d
echo "🔧 Installing K3d..."
curl -s https://raw.githubusercontent.com/k3d-io/k3d/main/install.sh | bash

# Install kubectl
echo "📋 Installing kubectl..."
curl -LO "https://dl.k8s.io/release/$(curl -L -s https://dl.k8s.io/release/stable.txt)/bin/linux/amd64/kubectl"
chmod +x kubectl
mv kubectl /usr/local/bin/

# Install Argo CD CLI
echo "🚀 Installing Argo CD CLI..."
curl -sSL -o argocd-linux-amd64 https://github.com/argoproj/argo-cd/releases/latest/download/argocd-linux-amd64
install -m 555 argocd-linux-amd64 /usr/local/bin/argocd
rm argocd-linux-amd64

# Verify installations
echo "✅ Verifying installations..."
docker --version
k3d --version
kubectl version --client
argocd version --client

echo "✅ All tools installed successfully!"
echo ""
echo "📖 Next steps:"
echo "1. Run: ./scripts/create_k3d_cluster.sh"
echo "2. Run: ./scripts/setup_argocd.sh"
echo "3. Access Argo CD at http://localhost:8080"

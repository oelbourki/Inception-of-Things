#!/usr/bin/env bash
set -euxo pipefail

echo "🔧 Installing K3s SERVER on $(hostname)..."

# Function to wait for service to be ready
wait_for_service() {
    local service_name=$1
    local max_attempts=${2:-30}
    local wait_time=${3:-10}
    
    echo "⏳ Waiting for $service_name to be ready..."
    for i in $(seq 1 $max_attempts); do
        if systemctl is-active --quiet $service_name; then
            echo "✅ $service_name is ready"
            return 0
        fi
        echo "Attempt $i/$max_attempts: Waiting for $service_name..."
        sleep $wait_time
    done
    echo "❌ $service_name failed to start after $((max_attempts * wait_time)) seconds"
    return 1
}

# Function to wait for API to be ready
wait_for_api() {
    local max_attempts=${1:-30}
    local wait_time=${2:-10}
    
    echo "⏳ Waiting for K3s API to be ready..."
    for i in $(seq 1 $max_attempts); do
        if kubectl get nodes >/dev/null 2>&1; then
            echo "✅ K3s API is ready"
            return 0
        fi
        echo "Attempt $i/$max_attempts: Waiting for K3s API..."
        sleep $wait_time
    done
    echo "❌ K3s API failed to be ready after $((max_attempts * wait_time)) seconds"
    return 1
}

# Install K3s in server mode with cluster-init
echo "📦 Installing K3s server..."
curl -sfL https://get.k3s.io | sh -s - server \
  --cluster-init \
  --write-kubeconfig-mode 644 \
  --advertise-address 192.168.56.110 \
  --node-ip 192.168.56.110 \
  --flannel-iface enp0s8 \
  --disable traefik \
  --disable servicelb \
  --node-name agiS

# Wait for K3s service to be ready
wait_for_service "k3s" 20 5

# Verify K3s is running
echo "🔍 Checking K3s service status..."
systemctl status k3s --no-pager

# Install kubectl
echo "📦 Installing kubectl..."
curl -LO "https://dl.k8s.io/release/$(curl -L -s https://dl.k8s.io/release/stable.txt)/bin/linux/amd64/kubectl"
chmod +x kubectl
mv kubectl /usr/local/bin/

# Set KUBECONFIG for kubectl
export KUBECONFIG=/etc/rancher/k3s/k3s.yaml

# Wait for K3s API to be ready
wait_for_api 20 5

# Verify kubectl works
echo "🔍 Testing kubectl..."
kubectl version --client

# Wait for cluster to be ready
echo "⏳ Waiting for cluster to be ready..."
kubectl wait --for=condition=Ready nodes --all --timeout=180s

# Get the node token for worker nodes (regenerate to ensure it's fresh)
echo "🔑 Generating fresh node token..."
NODE_TOKEN=$(sudo cat /var/lib/rancher/k3s/server/node-token)
echo "🔑 Node token: ${NODE_TOKEN}"

# Save token to shared location for worker provisioning
echo "${NODE_TOKEN}" > /vagrant/k3s_token
chmod 644 /vagrant/k3s_token

# Wait a bit for the token to be written and synced
sleep 5

# Verify the token was written correctly
if [ -f "/vagrant/k3s_token" ]; then
    echo "✅ Token file created successfully"
    echo "🔍 Token content: $(cat /vagrant/k3s_token)"
else
    echo "❌ Failed to create token file"
    exit 1
fi

# Verify cluster is working
echo "🔍 Verifying cluster status..."
kubectl get nodes -o wide

echo "✅ K3s SERVER installation completed on $(hostname)"

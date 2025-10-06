#!/usr/bin/env bash
set -euxo pipefail

echo "🔧 Installing K3s AGENT on $(hostname)..."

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

# Function to wait for file to exist
wait_for_file() {
    local file_path=$1
    local max_attempts=${2:-30}
    local wait_time=${3:-10}
    
    echo "⏳ Waiting for $file_path to be available..."
    for i in $(seq 1 $max_attempts); do
        if [ -f "$file_path" ]; then
            echo "✅ $file_path is available"
            return 0
        fi
        echo "Attempt $i/$max_attempts: Waiting for $file_path..."
        sleep $wait_time
    done
    echo "❌ $file_path not available after $((max_attempts * wait_time)) seconds"
    return 1
}

# Wait for server token to be available
wait_for_file "/vagrant/k3s_token" 20 5

# Read token
K3S_TOKEN=$(cat /vagrant/k3s_token)
echo "🔑 Using token: ${K3S_TOKEN}"

# Clean up any existing agent installation
echo "🧹 Cleaning up any existing K3s agent..."
sudo systemctl stop k3s-agent 2>/dev/null || true
sudo /usr/local/bin/k3s-agent-uninstall.sh 2>/dev/null || true

# Install K3s agent
echo "📦 Installing K3s agent..."
curl -sfL https://get.k3s.io | K3S_URL=https://192.168.56.110:6443 \
  K3S_TOKEN=${K3S_TOKEN} \
  sh -s - agent \
  --node-ip 192.168.56.111 \
  --flannel-iface enp0s8 \
  --kubelet-arg="--node-ip=192.168.56.111" \
  --node-name agiSW

# Wait for agent to be ready
wait_for_service "k3s-agent" 20 5

# Verify agent is running
echo "🔍 Checking K3s agent status..."
systemctl status k3s-agent --no-pager

# Wait a bit more for the agent to fully join the cluster
echo "⏳ Waiting for agent to join cluster..."
sleep 10

echo "✅ K3s AGENT installation completed on $(hostname)"

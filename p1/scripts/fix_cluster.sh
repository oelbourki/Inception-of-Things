#!/usr/bin/env bash
set -euxo pipefail

echo "🔧 Fixing K3s cluster token issue..."

# Function to wait for service to be ready
wait_for_service() {
    local service_name=$1
    local max_attempts=${2:-20}
    local wait_time=${3:-5}
    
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

# Regenerate token on server
echo "🔄 Regenerating token on server (agiS)..."
vagrant ssh agiS -c "sudo cat /var/lib/rancher/k3s/server/node-token > /vagrant/k3s_token"

# Wait a moment for token to be written
sleep 2

# Restart agent on worker
echo "🔄 Restarting agent on worker (agiSW)..."
vagrant ssh agiSW -c "sudo systemctl stop k3s-agent && sleep 5 && sudo systemctl start k3s-agent"

# Wait for agent to be ready
echo "⏳ Waiting for agent to be ready..."
wait_for_service "k3s-agent" 20 5

# Verify cluster
echo "🔍 Verifying cluster..."
vagrant ssh agiS -c "export KUBECONFIG=/etc/rancher/k3s/k3s.yaml && kubectl get nodes -o wide"

echo "✅ Cluster fix completed!"

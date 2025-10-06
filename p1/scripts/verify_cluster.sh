#!/usr/bin/env bash
set -euxo pipefail

echo "🔍 Verifying K3s cluster status..."

# Function to check if command exists
command_exists() {
    command -v "$1" >/dev/null 2>&1
}

# Function to wait for condition
wait_for_condition() {
    local condition=$1
    local max_attempts=${2:-30}
    local wait_time=${3:-10}
    
    echo "⏳ Waiting for condition: $condition"
    for i in $(seq 1 $max_attempts); do
        if eval "$condition"; then
            echo "✅ Condition met: $condition"
            return 0
        fi
        echo "Attempt $i/$max_attempts: Waiting for condition..."
        sleep $wait_time
    done
    echo "❌ Condition not met after $((max_attempts * wait_time)) seconds: $condition"
    return 1
}

# Check if kubectl is available
if ! command_exists kubectl; then
    echo "❌ kubectl not found"
    exit 1
fi

# Set KUBECONFIG
export KUBECONFIG=/etc/rancher/k3s/k3s.yaml

# Wait for API to be ready
wait_for_condition "kubectl get nodes >/dev/null 2>&1" 20 5

# Get cluster info
echo "📊 Cluster Information:"
echo "========================"

# Show nodes
echo "🖥️  Nodes:"
kubectl get nodes -o wide

# Show pods
echo ""
echo "📦 Pods:"
kubectl get pods --all-namespaces

# Show services
echo ""
echo "🌐 Services:"
kubectl get services --all-namespaces

# Check if both nodes are ready
NODE_COUNT=$(kubectl get nodes --no-headers | wc -l)
READY_NODES=$(kubectl get nodes --no-headers | grep -c "Ready" || true)

echo ""
echo "📈 Cluster Health:"
echo "=================="
echo "Total nodes: $NODE_COUNT"
echo "Ready nodes: $READY_NODES"

if [ "$NODE_COUNT" -eq 2 ] && [ "$READY_NODES" -eq 2 ]; then
    echo "✅ Cluster is healthy with 2 ready nodes"
    
    # Show node details
    echo ""
    echo "🖥️  Node Details:"
    kubectl get nodes -o custom-columns=NAME:.metadata.name,STATUS:.status.conditions[-1].type,INTERNAL-IP:.status.addresses[0].address,EXTERNAL-IP:.status.addresses[1].address
    
    # Test cluster connectivity
    echo ""
    echo "🔗 Testing cluster connectivity..."
    kubectl run test-pod --image=busybox --rm -i --restart=Never -- echo "Cluster connectivity test successful"
    
    echo ""
    echo "🎉 K3s cluster verification completed successfully!"
else
    echo "❌ Cluster is not healthy. Expected 2 nodes, got $NODE_COUNT total, $READY_NODES ready"
    exit 1
fi

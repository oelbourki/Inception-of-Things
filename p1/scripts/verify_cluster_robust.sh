#!/usr/bin/env bash
set -euo pipefail

echo "🔍 Robust K3s Cluster Verification"
echo "=================================="

# Set KUBECONFIG for kubectl
export KUBECONFIG=/etc/rancher/k3s/k3s.yaml

# Wait for K3s API to be ready
echo "⏳ Waiting for K3s API to be ready..."
for i in {1..30}; do
    if kubectl get nodes >/dev/null 2>&1; then
        echo "✅ K3s API is ready"
        break
    fi
    echo "Attempt $i/30: Waiting for K3s API..."
    sleep 5
done

# Check if API is accessible
if ! kubectl get nodes >/dev/null 2>&1; then
    echo "❌ K3s API is not accessible"
    exit 1
fi

# Wait for all nodes to be ready
echo "⏳ Waiting for all nodes to be Ready..."
kubectl wait --for=condition=Ready nodes --all --timeout=300s || {
    echo "⚠️  Some nodes are not ready, checking status..."
    kubectl get nodes
}

# Check node status
echo "📊 Cluster Information:"
echo "Nodes:"
kubectl get nodes -o wide

echo ""
echo "Pods in kube-system:"
kubectl get pods -n kube-system

# Check if both nodes are present and ready
NODE_COUNT=$(kubectl get nodes --no-headers | wc -l)
READY_NODES=$(kubectl get nodes --no-headers | grep -c "Ready" || echo "0")

echo ""
echo "📈 Cluster Summary:"
echo "Total nodes: $NODE_COUNT"
echo "Ready nodes: $READY_NODES"

if [ "$NODE_COUNT" -eq 2 ] && [ "$READY_NODES" -eq 2 ]; then
    echo "✅ Cluster is healthy with 2 ready nodes"
    
    # Check if both agiS and agiSW are present
    if kubectl get nodes -o wide | grep -q "agiS" && kubectl get nodes -o wide | grep -q "agiSW"; then
        echo "✅ Both agiS and agiSW nodes are present in the cluster"
    else
        echo "⚠️  One or both nodes (agiS, agiSW) are not present in the cluster"
        echo "Available nodes:"
        kubectl get nodes -o wide | grep -E "(NAME|agiS|agiSW)" || echo "No agiS/agiSW nodes found"
    fi
else
    echo "⚠️  Cluster has $NODE_COUNT total nodes, $READY_NODES ready"
    echo "This may indicate a problem with the cluster setup"
fi

# Check network connectivity
echo ""
echo "🔍 Network Connectivity Check:"
if ping -c 1 192.168.56.110 >/dev/null 2>&1; then
    echo "✅ Server (192.168.56.110) is reachable"
else
    echo "❌ Server (192.168.56.110) is not reachable"
fi

if ping -c 1 192.168.56.111 >/dev/null 2>&1; then
    echo "✅ Worker (192.168.56.111) is reachable"
else
    echo "❌ Worker (192.168.56.111) is not reachable"
fi

echo ""
echo "✅ Cluster verification completed!"

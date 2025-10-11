#!/bin/bash

# Simple test script
echo "Testing k3d cluster..."

# Check if k3d is installed
if ! command -v k3d &> /dev/null; then
    echo "k3d is not installed"
    exit 1
fi

# Check cluster
CLUSTER_LIST=$(k3d cluster list 2>/dev/null || echo "")
echo "Cluster list: $CLUSTER_LIST"

if echo "$CLUSTER_LIST" | grep -q "iot-cluster"; then
    echo "Cluster exists"
else
    echo "Cluster not found"
    exit 1
fi

echo "Test completed successfully"







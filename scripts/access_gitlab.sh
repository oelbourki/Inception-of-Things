#!/bin/bash

# GitLab Access Script
# This script provides multiple ways to access GitLab

echo "🚀 GitLab Access Options:"
echo ""

# Method 1: Port-forward with proper headers
echo "📋 Method 1: Port-forward (Recommended)"
echo "GitLab is running on: http://localhost:8081"
echo "Username: root"
echo "Password: kbC2ghq06w9XcEEh6kqYVKkfbD7vnkHvQaHKZnuENLSrSCu6zEQjNxXHwgw524lP"
echo ""

# Method 2: Hosts file method
echo "📋 Method 2: Add to hosts file (Best for CSS)"
echo "Add this line to your /etc/hosts file:"
echo "127.0.0.1 gitlab.gitlab.local"
echo ""
echo "Then access: http://gitlab.gitlab.local"
echo ""

# Method 3: Direct loadbalancer access
echo "📋 Method 3: Direct loadbalancer access"
echo "Access via: http://172.20.0.3 (with Host header)"
echo ""

# Check if port-forward is running
if pgrep -f "kubectl port-forward.*gitlab" > /dev/null; then
    echo "✅ Port-forward is running on localhost:8081"
    echo ""
    echo "🌐 Opening GitLab in browser..."
    # Try to open in browser (works on most systems)
    if command -v xdg-open > /dev/null; then
        xdg-open http://localhost:8081
    elif command -v open > /dev/null; then
        open http://localhost:8081
    else
        echo "Please open http://localhost:8081 in your browser"
    fi
else
    echo "❌ Port-forward not running. Starting it now..."
    kubectl port-forward svc/gitlab-webservice-default -n gitlab 8081:8080 --address=0.0.0.0 &
    sleep 3
    echo "✅ Port-forward started. Access: http://localhost:8081"
fi






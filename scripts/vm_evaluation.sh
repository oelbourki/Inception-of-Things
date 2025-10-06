#!/usr/bin/env bash

echo "🔍 Inception-of-Things VM Evaluation Check"
echo "=========================================="
echo "Running evaluation on VM against marking sheet requirements..."
echo ""

PASS=0
FAIL=0

check() {
    if [ $1 -eq 0 ]; then
        echo "✅ $2"
        ((PASS++))
    else
        echo "❌ $2"
        ((FAIL++))
    fi
}

echo "📋 PART 1 - K3s and Vagrant"
echo "============================"

# Check if we're in the right directory
if [ ! -f "p1/Vagrantfile" ]; then
    echo "❌ Not in correct directory. Please run from ~/Inception-of-Things/"
    exit 1
fi

# Check Vagrantfile exists
if [ -f "p1/Vagrantfile" ]; then
    check 0 "Vagrantfile present in p1 folder"
else
    check 1 "Vagrantfile present in p1 folder"
fi

# Check for two VMs in Vagrantfile
VM_COUNT=$(grep -c "config.vm.define" p1/Vagrantfile)
if [ "$VM_COUNT" -eq 2 ]; then
    check 0 "Two virtual machines in Vagrantfile"
else
    check 1 "Two virtual machines in Vagrantfile"
fi

# Check for correct VM names
if grep -q "agiS" p1/Vagrantfile && grep -q "agiSW" p1/Vagrantfile; then
    check 0 "Correct VM names (agiS and agiSW)"
else
    check 1 "Correct VM names (agiS and agiSW)"
fi

# Check for eth1 interface configuration
if grep -q "192.168.56.110" p1/Vagrantfile && grep -q "192.168.56.111" p1/Vagrantfile; then
    check 0 "Correct IP addresses for eth1 interfaces"
else
    check 1 "Correct IP addresses for eth1 interfaces"
fi

# Check if VMs are running and accessible
echo ""
echo "🔍 Runtime Checks for Part 1:"
if command -v vagrant >/dev/null 2>&1; then
    if vagrant status | grep -q "running"; then
        check 0 "Vagrant VMs are running"
        
        # Check if we can SSH into VMs
        if vagrant ssh agiS -c "hostname" >/dev/null 2>&1; then
            check 0 "Can SSH into agiS VM"
        else
            check 1 "Can SSH into agiS VM"
        fi
        
        if vagrant ssh agiSW -c "hostname" >/dev/null 2>&1; then
            check 0 "Can SSH into agiSW VM"
        else
            check 1 "Can SSH into agiSW VM"
        fi
        
        # Check eth1 interfaces
        if vagrant ssh agiS -c "ifconfig eth1" | grep -q "192.168.56.110"; then
            check 0 "agiS has correct eth1 IP (192.168.56.110)"
        else
            check 1 "agiS has correct eth1 IP (192.168.56.110)"
        fi
        
        if vagrant ssh agiSW -c "ifconfig eth1" | grep -q "192.168.56.111"; then
            check 0 "agiSW has correct eth1 IP (192.168.56.111)"
        else
            check 1 "agiSW has correct eth1 IP (192.168.56.111)"
        fi
        
        # Check hostnames
        if vagrant ssh agiS -c "hostname" | grep -q "agiS"; then
            check 0 "agiS has correct hostname"
        else
            check 1 "agiS has correct hostname"
        fi
        
        if vagrant ssh agiSW -c "hostname" | grep -q "agiSW"; then
            check 0 "agiSW has correct hostname"
        else
            check 1 "agiSW has correct hostname"
        fi
        
        # Check K3s cluster
        if vagrant ssh agiS -c "kubectl get nodes" >/dev/null 2>&1; then
            check 0 "K3s cluster is accessible from agiS"
            
            # Check if both nodes are in cluster
            NODE_COUNT=$(vagrant ssh agiS -c "kubectl get nodes --no-headers | wc -l")
            if [ "$NODE_COUNT" -eq 2 ]; then
                check 0 "Both nodes are in K3s cluster"
            else
                check 1 "Both nodes are in K3s cluster (found $NODE_COUNT nodes)"
            fi
            
            # Check node names
            if vagrant ssh agiS -c "kubectl get nodes" | grep -q "agiS\|agiSW"; then
                check 0 "Correct node names in cluster"
            else
                check 1 "Correct node names in cluster"
            fi
        else
            check 1 "K3s cluster is accessible from agiS"
        fi
    else
        check 1 "Vagrant VMs are running"
    fi
else
    check 1 "Vagrant command available"
fi

echo ""
echo "📋 PART 2 - Three Applications"
echo "=============================="

# Check Vagrantfile exists
if [ -f "p2/Vagrantfile" ]; then
    check 0 "Vagrantfile present in p2 folder"
else
    check 1 "Vagrantfile present in p2 folder"
fi

# Check for single VM in p2
VM_COUNT_P2=$(grep -c "config.vm.define" p2/Vagrantfile)
if [ "$VM_COUNT_P2" -eq 1 ]; then
    check 0 "Single virtual machine in p2 Vagrantfile"
else
    check 1 "Single virtual machine in p2 Vagrantfile"
fi

# Check for correct VM name in p2
if grep -q "agiS" p2/Vagrantfile; then
    check 0 "Correct VM name (agiS) in p2"
else
    check 1 "Correct VM name (agiS) in p2"
fi

# Check for correct IP in p2
if grep -q "192.168.56.110" p2/Vagrantfile; then
    check 0 "Correct IP address (192.168.56.110) in p2"
else
    check 1 "Correct IP address (192.168.56.110) in p2"
fi

# Check for deployment files
if [ -f "p2/k8s/deployments/app1.yaml" ] && [ -f "p2/k8s/deployments/app2.yaml" ] && [ -f "p2/k8s/deployments/app3.yaml" ]; then
    check 0 "Deployment files present for all three applications"
else
    check 1 "Deployment files present for all three applications"
fi

# Check for ingress configuration
if [ -f "p2/k8s/ingress/ingress.yaml" ] || [ -f "p2/k8s/ingress/iot-ingress.yaml" ]; then
    check 0 "Ingress configuration present"
else
    check 1 "Ingress configuration present"
fi

echo ""
echo "🔍 Runtime Checks for Part 2:"
# Check if K3s is running and has applications
if command -v kubectl >/dev/null 2>&1; then
    if kubectl get nodes >/dev/null 2>&1; then
        check 0 "K3s cluster is running"
        
        # Check for applications
        if kubectl get deployments -n iot-apps >/dev/null 2>&1; then
            check 0 "iot-apps namespace exists"
            
            APP_COUNT=$(kubectl get deployments -n iot-apps --no-headers | wc -l)
            if [ "$APP_COUNT" -eq 3 ]; then
                check 0 "Three applications deployed"
            else
                check 1 "Three applications deployed (found $APP_COUNT)"
            fi
            
            # Check app2 has 3 replicas
            APP2_REPLICAS=$(kubectl get deployment app2 -n iot-apps -o jsonpath='{.spec.replicas}' 2>/dev/null || echo "0")
            if [ "$APP2_REPLICAS" -eq 3 ]; then
                check 0 "app2 has 3 replicas"
            else
                check 1 "app2 has 3 replicas (found $APP2_REPLICAS)"
            fi
            
            # Check ingress
            if kubectl get ingress -n iot-apps >/dev/null 2>&1; then
                check 0 "Ingress is configured"
            else
                check 1 "Ingress is configured"
            fi
        else
            check 1 "iot-apps namespace exists"
        fi
    else
        check 1 "K3s cluster is running"
    fi
else
    check 1 "kubectl command available"
fi

echo ""
echo "📋 PART 3 - K3d and ArgoCD"
echo "==========================="

# Check for configuration files
if [ -f "p3/confs/argocd-app.yaml" ]; then
    check 0 "ArgoCD application configuration present"
else
    check 1 "ArgoCD application configuration present"
fi

echo ""
echo "🔍 Runtime Checks for Part 3:"
# Check K3d cluster
if command -v k3d >/dev/null 2>&1; then
    if k3d cluster list | grep -q "iot-cluster"; then
        check 0 "K3d cluster 'iot-cluster' exists"
        
        # Set kubeconfig for K3d
        export KUBECONFIG=$(k3d kubeconfig write iot-cluster)
        
        if kubectl get nodes >/dev/null 2>&1; then
            check 0 "K3d cluster is accessible"
            
            # Check namespaces
            if kubectl get ns | grep -q "argocd" && kubectl get ns | grep -q "dev"; then
                check 0 "Required namespaces (argocd, dev) exist"
            else
                check 1 "Required namespaces (argocd, dev) exist"
            fi
            
            # Check ArgoCD pods
            ARGOCD_PODS=$(kubectl get pods -n argocd --no-headers | wc -l)
            if [ "$ARGOCD_PODS" -gt 0 ]; then
                check 0 "ArgoCD pods are running ($ARGOCD_PODS pods)"
            else
                check 1 "ArgoCD pods are running"
            fi
            
            # Check dev namespace pods
            DEV_PODS=$(kubectl get pods -n dev --no-headers | wc -l)
            if [ "$DEV_PODS" -gt 0 ]; then
                check 0 "Pods in dev namespace ($DEV_PODS pods)"
            else
                check 1 "Pods in dev namespace"
            fi
        else
            check 1 "K3d cluster is accessible"
        fi
    else
        check 1 "K3d cluster 'iot-cluster' exists"
    fi
else
    check 1 "k3d command available"
fi

echo ""
echo "📋 BONUS - GitLab Integration"
echo "============================="

# Check for bonus configuration files
if [ -f "bonus/scripts/setup_gitlab.sh" ]; then
    check 0 "GitLab setup script present"
else
    check 1 "GitLab setup script present"
fi

echo ""
echo "🔍 Runtime Checks for Bonus:"
# Check GitLab namespace and pods
if command -v kubectl >/dev/null 2>&1; then
    if kubectl get ns | grep -q "gitlab"; then
        check 0 "GitLab namespace exists"
        
        GITLAB_PODS=$(kubectl get pods -n gitlab --no-headers | wc -l)
        if [ "$GITLAB_PODS" -gt 0 ]; then
            check 0 "GitLab pods are running ($GITLAB_PODS pods)"
        else
            check 1 "GitLab pods are running"
        fi
    else
        check 1 "GitLab namespace exists"
    fi
else
    check 1 "kubectl command available for bonus check"
fi

echo ""
echo "📊 EVALUATION SUMMARY"
echo "====================="
echo "✅ Passed: $PASS"
echo "❌ Failed: $FAIL"
echo ""

if [ $FAIL -eq 0 ]; then
    echo "🎉 All checks passed! Your project meets the marking sheet requirements!"
    echo ""
    echo "📋 Marking Sheet Compliance:"
    echo "✅ Part 1: K3s and Vagrant - COMPLETE"
    echo "✅ Part 2: Three Applications - COMPLETE" 
    echo "✅ Part 3: K3d and ArgoCD - COMPLETE"
    echo "✅ Bonus: GitLab Integration - COMPLETE"
    echo ""
    echo "🚀 Ready for evaluation!"
else
    echo "⚠️  Some checks failed ($FAIL failures)"
    echo "Please fix the failed items before evaluation"
    echo ""
    echo "Common fixes:"
    echo "- Run: vagrant up (for Part 1)"
    echo "- Run: cd p2 && vagrant up (for Part 2)"
    echo "- Run: cd p3 && ./scripts/main_setup.sh (for Part 3)"
    echo "- Run: cd bonus && ./scripts/complete_bonus_setup.sh (for Bonus)"
fi

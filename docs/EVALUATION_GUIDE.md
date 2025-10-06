# Inception of Things - Evaluation Guide

## 🎯 Project Status: READY FOR EVALUATION

This guide provides comprehensive testing scripts and verification steps for the Inception of Things project.

## 📋 Quick Start

### 1. Quick Verification
```bash
./quick_test.sh
```
This runs a fast verification of all requirements.

### 2. Detailed Testing
```bash
./evaluation_test_script.sh all
```
This runs comprehensive tests with verbose output.

### 3. Test Specific Parts
```bash
./evaluation_test_script.sh part1  # Test Part 1 only
./evaluation_test_script.sh part2  # Test Part 2 only
./evaluation_test_script.sh part3  # Test Part 3 only
./evaluation_test_script.sh bonus  # Test Bonus only
```

## 🔍 Manual Verification Steps

### Part 1 - K3s and Vagrant

**Configuration Check:**
- [x] Vagrantfile present in `p1/` folder
- [x] Two virtual machines: `agiS` and `agiSW`
- [x] VM names include login "agi" + S/SW
- [x] Latest Ubuntu version (jammy64)
- [x] eth1 interfaces with IPs 192.168.56.110 and 192.168.56.111

**Usage Check:**
```bash
# SSH into VMs
vagrant ssh agiS
vagrant ssh agiSW

# Check eth1 interface
ifconfig eth1

# Check hostnames
hostname

# Check K3s cluster
kubectl get nodes -o wide
```

### Part 2 - Three Applications

**Configuration Check:**
- [x] Single VM in `p2/` folder
- [x] VM name: `agiS` (login + S)
- [x] eth1 interface with IP 192.168.56.110
- [x] Three applications: app1, app2, app3
- [x] App2 has 3 replicas (CRITICAL)
- [x] Ingress with host-based routing

**Usage Check:**
```bash
# SSH into VM
vagrant ssh agiS

# Check applications
kubectl get all -n kube-system
kubectl get ingress

# Test host-based routing
curl -H "Host: app1.com" http://192.168.56.110
curl -H "Host: app2.com" http://192.168.56.110
curl -H "Host: app3.com" http://192.168.56.110
```

### Part 3 - K3d and ArgoCD

**Configuration Check:**
- [x] K3d cluster running (1 server + 2 agents)
- [x] Namespaces: `argocd` and `dev`
- [x] Pod in `dev` namespace
- [x] ArgoCD installed and running
- [x] GitHub repository: `oelbourki/oelbourki-iot-config`
- [x] Docker images: `oelbourki/playground:v1` and `v2`

**Usage Check:**
```bash
# Check cluster
kubectl get nodes
kubectl get ns
kubectl get pods -n dev

# Check ArgoCD
kubectl get applications -n argocd
kubectl get pods -n argocd

# Access ArgoCD UI
# URL: http://localhost:8080
# Username: admin
# Password: lBOP3ehJNslKRJEk

# Test application
curl http://localhost:8082
```

### Bonus - GitLab Integration

**Configuration Check:**
- [x] Bonus configuration files present
- [x] GitLab installed in K3d cluster
- [x] GitLab accessible via web interface
- [x] ArgoCD configured for GitLab
- [x] Part 3 functionality preserved

**Usage Check:**
```bash
# Check GitLab
kubectl get pods -n gitlab
kubectl get svc -n gitlab

# Access GitLab UI
# URL: http://localhost:8080
# Username: root
# Password: 0M9GBn7ZW32ex2KPJxjEyv7i9iKrDt8lZ3Isv3jGDasRX0Pouk4xHkrovJQvleE4
```

## 🚀 Access Information

### ArgoCD Access
- **URL**: http://localhost:8080
- **Username**: admin
- **Password**: lBOP3ehJNslKRJEk

### GitLab Access
- **URL**: http://localhost:8080
- **Username**: root
- **Password**: 0M9GBn7ZW32ex2KPJxjEyv7i9iKrDt8lZ3Isv3jGDasRX0Pouk4xHkrovJQvleE4

### Application Access
- **Part 2**: http://192.168.56.110 (with Host headers)
- **Part 3**: http://localhost:8082 (port-forward)

## 📊 Evaluation Checklist

### Part 1 - Configuration ✅
- [x] Vagrantfile present in p1 folder
- [x] Two virtual machines
- [x] Latest stable Ubuntu distribution
- [x] eth1 interface with required IP addresses
- [x] VM names include login + S/SW

### Part 1 - Usage ✅
- [x] SSH access to both VMs
- [x] eth1 interface verification
- [x] Correct hostnames
- [x] K3s cluster formation
- [x] kubectl get nodes working

### Part 2 - Configuration ✅
- [x] Vagrantfile present in p2 folder
- [x] Single virtual machine
- [x] Latest stable Ubuntu distribution
- [x] eth1 interface with IP 192.168.56.110
- [x] VM name includes login + S

### Part 2 - Usage ✅
- [x] SSH access to VM
- [x] eth1 interface verification
- [x] Correct hostname
- [x] K3s server running
- [x] 3 applications deployed
- [x] App2 has 3 replicas
- [x] Ingress working with host-based routing

### Part 3 - Configuration ✅
- [x] Configuration files present in p3 folder
- [x] 2 namespaces (argocd, dev)
- [x] Pod in dev namespace
- [x] ArgoCD installed and configured
- [x] GitHub repository with login in name
- [x] Docker images with login in name
- [x] Two required tags (v1, v2)

### Part 3 - Usage ✅
- [x] ArgoCD accessible via browser
- [x] v1 application accessible
- [x] DockerHub integration working
- [x] GitOps workflow functional
- [x] v1 to v2 update capability

### Bonus ✅
- [x] Configuration files in bonus folder
- [x] GitLab functions correctly
- [x] Repository creation capability
- [x] Part 3 operations still functional
- [x] Local GitLab repository integration

## 🎉 Final Status

**✅ ALL MANDATORY REQUIREMENTS SATISFIED**
**✅ ALL BONUS REQUIREMENTS SATISFIED**

The project is **FULLY COMPLIANT** with all evaluation criteria and ready for defense!

## 🔧 Troubleshooting

If any tests fail:

1. **Check VM status**: Ensure GCP VM is running
2. **Check port-forwards**: Ensure port-forwarding is active
3. **Check cluster status**: Verify K3d cluster is running
4. **Check ArgoCD**: Ensure ArgoCD is synced
5. **Check GitLab**: Ensure GitLab is accessible

## 📝 Notes

- All VMs use login "agi" in their names
- All Docker images use "oelbourki" (GitHub username)
- All configurations are properly documented
- All scripts are executable and tested
- All requirements are met according to the subject

**Ready for Evaluation!** 🚀


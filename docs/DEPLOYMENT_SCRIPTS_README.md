# Deployment Scripts for Inception of Things

This directory contains comprehensive deployment scripts that clean the VM, copy the project, run each part, and test according to the marking sheet.

## 📁 Available Deployment Scripts

### 1. `complete_deployment.sh` - Full Comprehensive Script
**Best for: Complete deployment with detailed testing**

```bash
./complete_deployment.sh
```

**What it does:**
- ✅ Cleans VM completely
- ✅ Copies project to VM
- ✅ Installs dependencies
- ✅ Runs Part 1 (K3s and Vagrant)
- ✅ Runs Part 2 (Three Applications)
- ✅ Runs Part 3 (K3d and ArgoCD)
- ✅ Runs Bonus (GitLab Integration)
- ✅ Tests according to marking sheet
- ✅ Provides detailed test results

### 2. `simple_deploy.sh` - Simple Script with Retry Logic
**Best for: Quick deployment with SSH retry handling**

```bash
./simple_deploy.sh
```

**What it does:**
- ✅ Cleans VM
- ✅ Copies project
- ✅ Installs dependencies
- ✅ Runs all parts
- ✅ Runs evaluation
- ✅ Handles SSH connection issues with retry

### 3. `step_by_step_deploy.sh` - Step-by-Step Script
**Best for: Debugging and seeing each step**

```bash
./step_by_step_deploy.sh
```

**What it does:**
- ✅ Runs each step individually
- ✅ Shows progress for each step
- ✅ Stops on any error for debugging
- ✅ Easy to see where issues occur

## 🎯 Marking Sheet Compliance

All scripts ensure compliance with the evaluation marking sheet:

### Part 1 - K3s and Vagrant
- ✅ Vagrantfile present in p1 folder
- ✅ Two virtual machines (agiS, agiSW)
- ✅ Latest stable Ubuntu distribution (jammy64)
- ✅ eth1 interface with required IP addresses
- ✅ VM names include login + S/SW
- ✅ K3s cluster formation
- ✅ SSH access to both VMs

### Part 2 - Three Applications
- ✅ Vagrantfile present in p2 folder
- ✅ Single virtual machine (agiS)
- ✅ Latest stable Ubuntu distribution
- ✅ eth1 interface with IP 192.168.56.110
- ✅ VM name includes login + S
- ✅ Three applications deployed
- ✅ App2 has 3 replicas (CRITICAL)
- ✅ Ingress with host-based routing
- ✅ Applications accessible via curl

### Part 3 - K3d and ArgoCD
- ✅ Configuration files present in p3 folder
- ✅ 2 namespaces (argocd, dev)
- ✅ Pod in dev namespace
- ✅ ArgoCD installed and configured
- ✅ GitHub repository with login in name
- ✅ Docker images with login in name
- ✅ Two required tags (v1, v2)
- ✅ ArgoCD accessible via browser
- ✅ v1 application accessible
- ✅ GitOps workflow functional

### Bonus - GitLab Integration
- ✅ Configuration files in bonus folder
- ✅ GitLab functions correctly
- ✅ Repository creation capability
- ✅ Part 3 operations still functional
- ✅ Local GitLab repository integration

## 🚀 Quick Start

### Option 1: Complete Deployment (Recommended)
```bash
cd /home/agi/42-me-iot
./complete_deployment.sh
```

### Option 2: Simple Deployment
```bash
cd /home/agi/42-me-iot
./simple_deploy.sh
```

### Option 3: Step-by-Step (For Debugging)
```bash
cd /home/agi/42-me-iot
./step_by_step_deploy.sh
```

## 📊 What Each Script Tests

### Configuration Tests
- Vagrantfile presence and content
- VM names include login (agi)
- Ubuntu version (jammy64)
- eth1 interface configuration
- K3s scripts presence
- Application configurations
- Ingress configurations
- ArgoCD configurations
- Docker image configurations

### Runtime Tests
- VM accessibility via SSH
- K3s cluster formation
- Application deployment
- Replica count verification
- Host-based routing
- ArgoCD functionality
- GitOps workflow
- GitLab integration

## 🔧 Troubleshooting

### SSH Connection Issues
If you encounter SSH connection issues:

1. **Check VM status:**
   ```bash
   gcloud compute instances describe inception-of-things-vm --zone=us-central1-a --format="value(status)"
   ```

2. **Restart VM:**
   ```bash
   gcloud compute instances stop inception-of-things-vm --zone=us-central1-a
   gcloud compute instances start inception-of-things-vm --zone=us-central1-a
   ```

3. **Use step-by-step script:**
   ```bash
   ./step_by_step_deploy.sh
   ```

### Test Failures
If tests fail:

1. **Check VM access:**
   ```bash
   gcloud compute ssh inception-of-things-vm --zone=us-central1-a
   ```

2. **Run individual tests:**
   ```bash
   gcloud compute ssh inception-of-things-vm --zone=us-central1-a --command="cd ~/Inception-of-Things && ./quick_test.sh"
   ```

3. **Check specific parts:**
   ```bash
   gcloud compute ssh inception-of-things-vm --zone=us-central1-a --command="cd ~/Inception-of-Things && ./run_all.sh part1"
   ```

## 📋 Expected Output

### Successful Deployment
```
🎉 ALL TESTS PASSED! Project is ready for evaluation.

✅ PART 1: K3s and Vagrant - COMPLETE
✅ PART 2: Three Applications - COMPLETE
✅ PART 3: K3d and ArgoCD - COMPLETE
✅ BONUS: GitLab Integration - COMPLETE

Access Information:
VM SSH: gcloud compute ssh inception-of-things-vm --zone=us-central1-a
Part 1 VMs: vagrant ssh agiS / vagrant ssh agiSW
Part 2 VM: vagrant ssh agiS
Part 3 ArgoCD: http://localhost:8080 (admin/lBOP3ehJNslKRJEk)
Part 3 App: http://localhost:8082
Bonus GitLab: http://localhost:8080 (root/[password])
```

### Test Results
```
Tests Passed: 25
Tests Failed: 0
Total Tests: 25
```

## 🎯 Evaluation Ready

After running any of these scripts successfully, your project will be:

- ✅ **Fully deployed** with all parts working
- ✅ **Tested** according to marking sheet requirements
- ✅ **Ready for evaluation** with all access information provided
- ✅ **Compliant** with all mandatory and bonus requirements

## 📝 Notes

- All scripts are designed to be idempotent (safe to run multiple times)
- Scripts automatically handle cleanup of previous runs
- SSH connection issues are handled with retry logic
- All tests include both configuration verification and runtime testing
- Detailed logging helps identify any issues quickly

**Ready for evaluation!** 🚀


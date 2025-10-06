# Inception of Things - Test Scripts

This directory contains comprehensive test scripts for the Inception of Things project.

## 📁 Available Scripts

### Individual Part Scripts
- **`run_part1.sh`** - Tests and runs Part 1 (K3s and Vagrant)
- **`run_part2.sh`** - Tests and runs Part 2 (Three Applications)
- **`run_part3.sh`** - Tests and runs Part 3 (K3d and ArgoCD)
- **`run_bonus.sh`** - Tests and runs Bonus (GitLab Integration)

### Master Scripts
- **`run_all.sh`** - Master script to run all parts or specific combinations
- **`quick_test.sh`** - Quick verification without running VMs
- **`evaluation_test_script.sh`** - Comprehensive testing with verbose output

### Utility Scripts
- **`setup_gcp_vm.sh`** - Sets up the GCP VM with nested virtualization
- **`connect_to_vm.sh`** - Helper script to connect to the GCP VM

## 🚀 Quick Start

### Run All Parts
```bash
./run_all.sh
```

### Run Specific Parts
```bash
./run_all.sh part1                    # Part 1 only
./run_all.sh part2                    # Part 2 only
./run_all.sh part3                    # Part 3 only
./run_all.sh bonus                    # Bonus only
./run_all.sh part1,part2              # Part 1 and Part 2
./run_all.sh part1,part3,bonus        # Multiple parts
```

### Clean and Run
```bash
./run_all.sh --clean all              # Clean everything and run all
./run_all.sh --clean part1            # Clean and run Part 1 only
```

### Quick Verification
```bash
./quick_test.sh                       # Quick test without running VMs
```

### Detailed Testing
```bash
./evaluation_test_script.sh all       # Comprehensive testing
./evaluation_test_script.sh part1     # Test specific part
```

## 📋 What Each Script Does

### `run_part1.sh`
- ✅ Verifies Vagrantfile configuration
- ✅ Checks VM names include login (agiS, agiSW)
- ✅ Validates eth1 interface configuration
- ✅ Starts Vagrant VMs
- ✅ Tests K3s cluster formation
- ✅ Verifies SSH access and hostnames

### `run_part2.sh`
- ✅ Verifies single VM configuration
- ✅ Checks three applications are configured
- ✅ Validates app2 has 3 replicas (CRITICAL)
- ✅ Tests ingress configuration
- ✅ Starts VM and deploys applications
- ✅ Tests host-based routing (app1.com, app2.com, app3.com)

### `run_part3.sh`
- ✅ Verifies K3d cluster setup
- ✅ Checks ArgoCD installation
- ✅ Validates GitHub repository configuration
- ✅ Tests Docker images with login (oelbourki)
- ✅ Deploys playground application
- ✅ Tests GitOps workflow
- ✅ Sets up port-forwarding for access

### `run_bonus.sh`
- ✅ Verifies bonus configuration files
- ✅ Installs GitLab in K3d cluster
- ✅ Configures ArgoCD for GitLab integration
- ✅ Creates local repository structure
- ✅ Tests Part 3 functionality preservation
- ✅ Sets up GitLab port-forwarding

## 🔧 Prerequisites

Before running any scripts, ensure:

1. **GCP VM is running:**
   ```bash
   gcloud compute instances start inception-of-things-vm --zone=us-central1-a
   ```

2. **You're authenticated with gcloud:**
   ```bash
   gcloud auth login
   ```

3. **VM has all dependencies installed:**
   ```bash
   ./setup_gcp_vm.sh
   ```

## 📊 Expected Output

### Part 1 Success
```
✅ PASS - Vagrantfile exists
✅ PASS - Two VMs configured
✅ PASS - VM names include login
✅ PASS - Ubuntu jammy64
✅ PASS - eth1 interfaces
✅ PASS - K3s cluster formed
```

### Part 2 Success
```
✅ PASS - Single VM configured
✅ PASS - VM name agiS
✅ PASS - Three applications
✅ PASS - App2 has 3 replicas
✅ PASS - Ingress configured
✅ PASS - Host-based routing working
```

### Part 3 Success
```
✅ PASS - K3d cluster running
✅ PASS - Namespaces exist
✅ PASS - ArgoCD running
✅ PASS - GitHub repo configured
✅ PASS - Docker images with login
✅ PASS - Application accessible
```

### Bonus Success
```
✅ PASS - Bonus files exist
✅ PASS - GitLab running
✅ PASS - GitLab accessible
✅ PASS - ArgoCD GitLab app configured
✅ PASS - Part 3 still functional
```

## 🌐 Access Information

After running the scripts, you can access:

### Part 1
- **VMs**: `vagrant ssh agiS` / `vagrant ssh agiSW`
- **Cluster**: `kubectl get nodes -o wide`

### Part 2
- **VM**: `vagrant ssh agiS`
- **Applications**: 
  - `curl -H "Host: app1.com" http://192.168.56.110`
  - `curl -H "Host: app2.com" http://192.168.56.110`
  - `curl -H "Host: app3.com" http://192.168.56.110`

### Part 3
- **ArgoCD UI**: http://localhost:8080
  - Username: `admin`
  - Password: `lBOP3ehJNslKRJEk`
- **Application**: http://localhost:8082
- **GitHub Repo**: https://github.com/oelbourki/oelbourki-iot-config

### Bonus
- **GitLab UI**: http://localhost:8080
  - Username: `root`
  - Password: (displayed in script output)

## 🐛 Troubleshooting

### Common Issues

1. **VM not running:**
   ```bash
   gcloud compute instances start inception-of-things-vm --zone=us-central1-a
   ```

2. **Port-forward not working:**
   ```bash
   # Kill existing port-forwards
   gcloud compute ssh inception-of-things-vm --zone=us-central1-a --command="pkill -f 'kubectl port-forward'"
   
   # Restart port-forwards
   ./run_part3.sh
   ```

3. **Vagrant VMs stuck:**
   ```bash
   # Clean and restart
   ./run_all.sh --clean part1
   ```

4. **K3d cluster issues:**
   ```bash
   # Delete and recreate
   gcloud compute ssh inception-of-things-vm --zone=us-central1-a --command="k3d cluster delete iot-cluster"
   ./run_part3.sh
   ```

### Debug Mode

For detailed debugging, run individual scripts and check output:
```bash
bash -x ./run_part1.sh
```

## 📝 Notes

- All scripts are designed to be idempotent (safe to run multiple times)
- Scripts automatically handle cleanup of previous runs when using `--clean`
- Port-forwards are started in background and may take a few seconds to become available
- GitLab installation can take 5-10 minutes to fully start
- All tests include both configuration verification and runtime testing

## 🎯 Evaluation Ready

These scripts ensure your project meets all evaluation requirements:

- ✅ **Part 1**: 2 VMs with K3s cluster
- ✅ **Part 2**: Single VM with 3 applications and ingress
- ✅ **Part 3**: K3d cluster with ArgoCD and GitOps
- ✅ **Bonus**: GitLab integration with local repository

**Ready for evaluation!** 🚀


# Inception-of-Things Modular Scripts

This directory contains modular scripts for the Inception-of-Things project, designed to be run independently for evaluation purposes.

## Scripts Overview

### Setup Scripts

#### `setup_vm.sh`
- **Purpose**: Sets up GCP VM and copies project (no execution)
- **What it does**:
  - Creates/starts GCP VM with nested virtualization
  - Copies SSH keys from host to VM
  - Copies project to VM (excluding .vagrant, .git, etc.)
  - Installs dependencies
  - **Does NOT run any parts**

### Execution Scripts

#### `run_p1.sh`
- **Purpose**: Runs Part 1 - K3s and Vagrant
- **What it does**:
  - Sets up Vagrant with two VMs (agiS and agiSW)
  - Installs and configures K3s cluster
  - Verifies cluster connectivity
- **Requirements**: Run from project root

#### `run_p2.sh`
- **Purpose**: Runs Part 2 - Three Applications
- **What it does**:
  - Sets up single VM with K3s
  - Deploys three applications with Ingress
  - Configures host-based routing
- **Requirements**: Run from project root

#### `run_p3.sh`
- **Purpose**: Runs Part 3 - K3d and ArgoCD
- **What it does**:
  - Creates K3d cluster with port mappings
  - Installs and configures ArgoCD
  - Deploys applications with GitOps
- **Requirements**: Run from project root

### Evaluation Scripts

#### `evaluate_p1.sh`
- **Purpose**: Evaluates Part 1 based on correction requirements
- **Tests**:
  - Vagrantfile configuration (2 VMs: agiS, agiSW)
  - VM connectivity and eth1 interfaces
  - K3s cluster functionality
  - Node status and connectivity

#### `evaluate_p2.sh`
- **Purpose**: Evaluates Part 2 based on correction requirements
- **Tests**:
  - Single VM with K3s
  - Three applications deployed
  - Ingress configuration
  - Host-based routing (app1.local, app2.local, app3.local)
  - App2 with 3 replicas

#### `evaluate_p3.sh`
- **Purpose**: Evaluates Part 3 based on correction requirements
- **Tests**:
  - K3d cluster setup
  - ArgoCD installation and configuration
  - Namespaces (argocd, dev)
  - Application pods in dev namespace
  - GitOps functionality

## Usage Instructions

### 1. Initial Setup
```bash
# Run from project root
./scripts/setup_vm.sh
```

### 2. Run Each Part Individually
```bash
# Part 1 - K3s and Vagrant
./scripts/run_p1.sh

# Part 2 - Three Applications
./scripts/run_p2.sh

# Part 3 - K3d and ArgoCD
./scripts/run_p3.sh
```

### 3. Evaluate Each Part
```bash
# Evaluate Part 1
./scripts/evaluate_p1.sh

# Evaluate Part 2
./scripts/evaluate_p2.sh

# Evaluate Part 3
./scripts/evaluate_p3.sh
```

## Evaluation Criteria

### Part 1 Requirements
- ✅ Vagrantfile with 2 VMs (agiS, agiSW)
- ✅ Latest stable Ubuntu distribution
- ✅ eth1 interface with required IP addresses
- ✅ VM names include login + S/SW
- ✅ K3s cluster with both nodes connected
- ✅ `kubectl get nodes -o wide` shows both nodes

### Part 2 Requirements
- ✅ Single VM with K3s
- ✅ Three applications deployed
- ✅ Ingress with host-based routing
- ✅ App2 with 3 replicas
- ✅ Applications accessible via curl with HOST headers

### Part 3 Requirements
- ✅ K3d cluster with port mappings
- ✅ ArgoCD installed and configured
- ✅ Namespaces: argocd, dev
- ✅ At least 1 pod in dev namespace
- ✅ ArgoCD accessible via web browser
- ✅ GitHub repository configuration
- ✅ Docker image usage

## Notes

- All scripts include comprehensive error handling and logging
- Scripts are designed to be run independently
- Each script performs cleanup before starting
- Evaluation scripts provide detailed pass/fail results
- Scripts follow the correction requirements exactly

## Troubleshooting

- Ensure you're running scripts from the project root
- Check that all dependencies are installed
- Verify VM connectivity before running evaluation scripts
- Check logs for detailed error information

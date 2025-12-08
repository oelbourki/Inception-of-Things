# 42 IOT - Inception-of-Things Project

A comprehensive Kubernetes and GitOps learning project that demonstrates container orchestration, cluster management, and continuous deployment practices using K3s, K3D, ArgoCD, and GitLab.

## 📋 Table of Contents

- [Overview](#overview)
- [Project Structure](#project-structure)
- [Prerequisites](#prerequisites)
- [Installation](#installation)
- [Project Parts](#project-parts)
  - [Part 1: K3s Cluster Setup](#part-1-k3s-cluster-setup)
  - [Part 2: Kubernetes Application Deployment](#part-2-kubernetes-application-deployment)
  - [Part 3: GitOps with ArgoCD](#part-3-gitops-with-argocd)
  - [Bonus: GitLab Integration](#bonus-gitlab-integration)
- [Usage](#usage)
- [Utilities](#utilities)
- [Configuration](#configuration)
- [Troubleshooting](#troubleshooting)

## 🎯 Overview

This project is divided into four progressive parts that build upon each other:

1. **Part 1**: Set up a K3s cluster using Vagrant and VirtualBox
2. **Part 2**: Deploy multiple applications on Kubernetes with Ingress
3. **Part 3**: Implement GitOps workflows with ArgoCD and K3D
4. **Bonus**: Integrate GitLab as a Git repository for ArgoCD

Each part is self-contained and can be run independently, but they are designed to be completed sequentially.

## 📁 Project Structure

```
iot/
├── p1/              # Part 1: K3s cluster setup
│   ├── Makefile
│   ├── Vagrantfile
│   ├── setup.sh
│   ├── scripts/     # Provisioning scripts
│   └── shared/      # Shared resources (tokens, etc.)
│
├── p2/              # Part 2: Application deployment
│   ├── Makefile
│   ├── Vagrantfile
│   ├── setup.sh
│   ├── scripts/
│   └── manifests/   # Kubernetes manifests
│       ├── app1/
│       ├── app2/
│       ├── app3/
│       └── ingress.yaml
│
├── p3/              # Part 3: GitOps with ArgoCD
│   ├── Makefile
│   ├── setup.sh
│   ├── scripts/
│   └── manifests/   # ArgoCD and application manifests
│       ├── argocd/
│       └── dev/
│
├── bonus/           # Bonus: GitLab integration
│   ├── Makefile
│   ├── setup.sh
│   ├── scripts/
│   └── manifests/
│
└── utils/           # Utility scripts
    ├── install_project_dependencies.sh
    ├── cleanup.sh
    └── cleanup_namespaces_and_nodes.sh
```

## 🔧 Prerequisites

### Required Software

- **VirtualBox** (for p1 and p2)
- **Vagrant** (for p1 and p2)
- **Docker** (for p3 and bonus)
- **kubectl** (Kubernetes CLI)
- **k3d** (for p3 and bonus)
- **ArgoCD CLI** (optional, for p3)
- **Git**

### Operating System

- **Linux** (primary support)
- **macOS** (supported for p3 and bonus)
- **WSL2** (Windows Subsystem for Linux)

### System Requirements

- Minimum 4GB RAM (8GB recommended)
- 20GB free disk space
- Virtualization support enabled in BIOS

## 🚀 Installation

### Quick Setup

1. **Clone the repository**:
   ```bash
   git clone <repository-url>
   cd iot
   ```

2. **Install all dependencies** (Linux):
   ```bash
   ./utils/install_project_dependencies.sh
   ```

   This script installs:
   - VirtualBox and Vagrant
   - Docker and k3d
   - kubectl and ArgoCD CLI
   - Helm and kustomize
   - Additional system tools

3. **Set up each project part**:
   ```bash
   cd p1 && ./setup.sh
   cd ../p2 && ./setup.sh
   cd ../p3 && ./setup.sh
   cd ../bonus && ./setup.sh
   ```

## 📚 Project Parts

### Part 1: K3s Cluster Setup

Creates a multi-node K3s cluster using Vagrant and VirtualBox.

**Features:**
- Server node (K3s master)
- Worker node (K3s agent)
- Automated cluster initialization
- Token-based node joining

**Usage:**
```bash
cd p1
make up          # Start the cluster
make status      # Check cluster status
make ssh-server  # SSH to server node
make ssh-worker  # SSH to worker node
make down        # Stop the cluster
make clean       # Clean up resources
```

**Configuration:**
- Edit `.env` file or set environment variables:
  - `USERNAME`: Your username (default: `oel-bour`)
  - `SERVER_IP`: Server node IP (default: `192.168.56.110`)
  - `WORKER_IP`: Worker node IP (default: `192.168.56.111`)
  - `VM_MEMORY`: VM memory in MB (default: `1024`)
  - `VM_CPUS`: Number of CPU cores (default: `2`)

**Access:**
- Server node: `ssh vagrant@192.168.56.110` (or use `make ssh-server`)
- Worker node: `ssh vagrant@192.168.56.111` (or use `make ssh-worker`)

### Part 2: Kubernetes Application Deployment

Deploys three web applications on the K3s cluster with Ingress routing.

**Features:**
- Three independent applications (app1, app2, app3)
- Kubernetes Services and Deployments
- Ingress controller for routing
- Host-based routing (app1.com, app2.com, app3.com)

**Usage:**
```bash
cd p2
make up          # Start cluster and deploy applications
make status      # Check cluster and application status
make logs        # View application logs
make down        # Stop the cluster
make clean       # Clean up resources
```

**Access:**
- App1: `http://app1.com` or `http://192.168.56.110`
- App2: `http://app2.com` or `http://192.168.56.110`
- App3: `http://app3.com` or `http://192.168.56.110`

**Note:** Add entries to `/etc/hosts` for hostname resolution:
```
192.168.56.110 app1.com app2.com app3.com
```

### Part 3: GitOps with ArgoCD

Implements GitOps workflows using ArgoCD and K3D.

**Features:**
- K3D Kubernetes cluster (lightweight, Docker-based)
- ArgoCD installation and configuration
- Development application deployment
- Ingress for ArgoCD UI access
- Automated sync policies

**Usage:**
```bash
cd p3
make up              # Setup GitOps environment
make status          # Check cluster and application status
make argocd-info     # Get ArgoCD access credentials
make logs            # View application logs
make down            # Stop the environment
make fclean          # Full cleanup
```

**Access:**
- ArgoCD UI: `http://localhost:8081` (via Ingress, no port-forward needed)
- Dev App: `http://localhost:8888`
- ArgoCD CLI: Use `make argocd-info` to get credentials

**Configuration:**
- Edit `.env` file or set environment variables:
  - `CLUSTER_NAME`: K3D cluster name (default: current username)
  - `K3D_SERVERS`: Number of server nodes (default: `1`)
  - `K3D_AGENTS`: Number of agent nodes (default: `3`)
  - `ARGOCD_NAMESPACE`: ArgoCD namespace (default: `argocd`)
  - `DEV_NAMESPACE`: Development namespace (default: `dev`)

### Bonus: GitLab Integration

Integrates GitLab CE as a Git repository for ArgoCD.

**Features:**
- GitLab CE installation in VM
- Repository migration from GitHub to GitLab
- ArgoCD repository configuration
- Port configuration (8885)

**Prerequisites:**
- Part 3 must be running (K3D cluster with ArgoCD)

**Usage:**
```bash
cd bonus
make up                      # Install GitLab CE
make gitlab-info             # Get GitLab access information
make gitlab-status           # Check GitLab service status
make migrate-repo            # Migrate repository from GitHub
make configure-argocd-repo   # Configure ArgoCD to use GitLab
make down                    # Uninstall GitLab
```

**Access:**
- GitLab UI: `http://localhost:8885`
- SSH Git: `ssh://git@192.168.57.10:2222/root/repo.git`

**Configuration:**
- Edit `.env` file:
  - `GITLAB_VM_IP`: GitLab VM IP (default: `192.168.57.10`)
  - `GITLAB_PORT`: GitLab port (default: `8885`)

## 🛠️ Usage

### Common Commands

Each project part provides a `Makefile` with helpful commands:

```bash
make help        # Show available commands
make check-env   # Validate prerequisites
make status      # Check current status
```

### Environment Variables

All parts support configuration via `.env` files. Create a `.env` file in each project directory:

**Example `.env` for p1:**
```bash
USERNAME=your-username
SERVER_IP=192.168.56.110
WORKER_IP=192.168.56.111
VM_MEMORY=2048
VM_CPUS=2
```

### Workflow Example

1. **Start Part 1**:
   ```bash
   cd p1
   make up
   make status
   ```

2. **Deploy applications (Part 2)**:
   ```bash
   cd ../p2
   make up
   make status
   ```

3. **Setup GitOps (Part 3)**:
   ```bash
   cd ../p3
   make up
   make argocd-info
   ```

4. **Integrate GitLab (Bonus)**:
   ```bash
   cd ../bonus
   make up
   make gitlab-info
   make migrate-repo
   make configure-argocd-repo
   ```

## 🔨 Utilities

### Dependency Installation

Install all project dependencies:
```bash
./utils/install_project_dependencies.sh
```

### Cleanup Scripts

**Full cleanup** (removes all clusters, Docker resources, kubectl config):
```bash
cd p3
make cleanup-full
```

**Namespace and node cleanup**:
```bash
cd p3
make cleanup-ns-nodes
```

**Individual cleanup**:
```bash
cd p1 && make clean
cd ../p2 && make clean
cd ../p3 && make fclean
```

## ⚙️ Configuration

### Network Configuration

**Part 1 & 2** (Vagrant/VirtualBox):
- Default network: `192.168.56.0/24`
- Server IP: `192.168.56.110`
- Worker IP: `192.168.56.111`

**Bonus** (GitLab VM):
- Default network: `192.168.57.0/24`
- GitLab IP: `192.168.57.10`

### Port Mappings

**Part 3** (K3D):
- `80`: HTTP traffic
- `8081`: ArgoCD UI
- `8181`: Additional services
- `8888`: Development application

**Bonus** (GitLab):
- `8885`: GitLab web interface
- `2222`: GitLab SSH

## 🐛 Troubleshooting

### Common Issues

**1. VirtualBox/Vagrant Issues:**
- Ensure VirtualBox is installed and running
- Check virtualization is enabled in BIOS
- Verify VM network settings

**2. Clock Sync Issues (Vagrant VMs):**
- The dependency installer includes clock sync fixes
- If issues persist, run: `sudo timedatectl set-ntp true`

**3. K3D Cluster Issues:**
- Ensure Docker is running: `docker ps`
- Check cluster status: `k3d cluster list`
- View cluster logs: `k3d cluster logs <cluster-name>`

**4. ArgoCD Access Issues:**
- Verify ArgoCD pods are running: `kubectl get pods -n argocd`
- Check Ingress configuration: `kubectl get ingress -n argocd`
- Use `make argocd-info` to get credentials

**5. GitLab Connection Issues:**
- Verify GitLab is running: `make gitlab-status`
- Check VM network connectivity
- Ensure port 8885 is accessible

### Getting Help

1. Check the `make help` output in each project directory
2. Review logs: `make logs` (where available)
3. Check status: `make status`
4. Verify prerequisites: `make check-env`

### Cleanup and Reset

If you encounter persistent issues, perform a full cleanup:

```bash
# Stop all running clusters
cd p1 && make down
cd ../p2 && make down
cd ../p3 && make fclean

# Full system cleanup (p3)
cd p3 && make cleanup-full

# Reinstall dependencies if needed
./utils/install_project_dependencies.sh
```

## 📝 Notes

- **Part 1 & 2** use Vagrant and VirtualBox, requiring more system resources
- **Part 3 & Bonus** use K3D and Docker, which are lighter and faster
- All parts are designed to run independently but complement each other
- Configuration files (`.env`) are gitignored by default
- Shared resources (tokens, kubeconfigs) are stored in `shared/` directories

## 🔗 Related Resources

- [K3s Documentation](https://k3s.io/)
- [K3D Documentation](https://k3d.io/)
- [ArgoCD Documentation](https://argo-cd.readthedocs.io/)
- [Kubernetes Documentation](https://kubernetes.io/docs/)
- [Vagrant Documentation](https://www.vagrantup.com/docs)

## 📄 License

This project is part of the 42 School curriculum.

---

**Author**: oel-bour (Otmane El Bourki)  
**Project**: 42 IOT - Inception-of-Things


# Bonus CLI - GitLab CE VM Installation

## Overview

This project installs GitLab CE **directly in the VM** (not in Kubernetes cluster). This approach is:
- ✅ **Faster**: 5-10 minutes vs 10-20 minutes
- ✅ **Simpler**: Standard Linux service (systemd)
- ✅ **Lighter**: Less resource usage (2.5-4.5 GB RAM vs 5-7 GB)
- ✅ **Direct**: No Service/Ingress complexity

## Quick Start

```bash
# 1. Setup environment
./setup.sh

# 2. Install GitLab CE in VM
make up

# 3. Get access info
make gitlab-info

# 4. Access GitLab
# From host: http://localhost:8885
# From VM: http://localhost:8885
# Login: root / [password from make gitlab-info]

# 5. Migrate repository (automatically creates repo in GitLab)
make migrate-repo
```

## Architecture

```
VM (192.168.57.10)
  └── GitLab CE (systemd service)
      ├── Nginx: Port 8885 (external)
      └── Puma: Port 8886 (internal)

K3D Cluster
  └── ArgoCD
      └── Watches GitLab via http://192.168.57.10:8885
```

## Configuration

### Ports
- **GitLab Nginx**: 8885 (external, accessible from host)
- **GitLab Puma**: 8886 (internal, not exposed)
- **SSH Git**: 2222 (Vagrant default)

### Repository
- **Name**: `oel-bour-playground-argocd`
- **Owner**: `root`
- **Visibility**: Public (required for ArgoCD)

### ArgoCD Application
- **Name**: `oel-bour-playground-app`
- **Label**: `oel-bour-playground`
- **Namespace**: `argocd`

## Available Commands

```bash
# Setup
make up                  # Install GitLab CE in VM
make down                # Uninstall GitLab CE
make clean               # Clean GitLab resources
make fclean              # Full cleanup

# GitLab Access
make gitlab-info         # Show GitLab credentials and access info
make gitlab-status       # Check GitLab service status
make reconfigure-port    # Reconfigure GitLab to use port 8885

# Migration
make migrate-repo        # Migrate repository from GitHub to GitLab (auto-creates repo)

# ArgoCD
make configure-argocd-repo  # Configure ArgoCD repository credentials

# Status
make status              # Show GitLab and ArgoCD status
make logs                # View GitLab logs
```

## Detailed Workflow

### Step 1: Install GitLab CE

```bash
make up
```

This will:
- Install Git and dependencies (if needed)
- Install GitLab CE package
- Configure GitLab for port 8885
- Display GitLab root password

### Step 2: Access GitLab UI

```bash
# From host machine (via port forwarding)
http://localhost:8885

# Or from VM
http://localhost:8885

# Or via VM IP
http://192.168.57.10:8885
```

**Login**: `root` / [password from `make gitlab-info`]

### Step 3: Migrate Repository

```bash
make migrate-repo
```

This will:
- ✅ Check if repository exists in GitLab
- ✅ **Automatically create repository** if it doesn't exist (via GitLab Rails console)
- ✅ Set repository to Public visibility
- ✅ Clone repository from GitHub
- ✅ Clone repository from GitLab
- ✅ Copy `manifests/` directory
- ✅ Push to GitLab
- ✅ Update ArgoCD Application to use GitLab

**No manual repository creation needed!**

### Step 4: Verify Integration

```bash
# Check ArgoCD Application
kubectl get application oel-bour-playground-app -n argocd

# Check sync status
kubectl get application oel-bour-playground-app -n argocd -o jsonpath='{.status.sync.status}'

# Verify app is running
kubectl get pods -n dev
curl http://localhost:8888/
```

## Access Information

### Web UI
- **From host**: http://localhost:8885
- **From VM**: http://localhost:8885
- **Via IP**: http://192.168.57.10:8885

### Git Access
- **HTTP**: `http://192.168.57.10:8885/root/oel-bour-playground-argocd.git`
- **SSH**: `ssh://git@192.168.57.10:2222/root/oel-bour-playground-argocd.git`

### From Cluster
- **HTTP**: `http://192.168.57.10:8885/root/oel-bour-playground-argocd.git`

## Troubleshooting

### GitLab not accessible
```bash
# Check service status
sudo gitlab-ctl status

# Check if port is listening
sudo netstat -tlnp | grep 8885

# View logs
sudo gitlab-ctl tail
```

### Repository migration fails
```bash
# Check GitLab is running
make gitlab-status

# Check repository exists
curl -I http://localhost:8885/root/oel-bour-playground-argocd

# Re-run migration
make migrate-repo
```

### ArgoCD can't access GitLab
```bash
# Configure repository credentials
make configure-argocd-repo

# Check ArgoCD application
kubectl get application oel-bour-playground-app -n argocd -o yaml
```

## Key Features

- ✅ **Automatic repository creation** via GitLab Rails console
- ✅ **Port conflict resolution** (uses 8885/8886 to avoid conflicts)
- ✅ **Consistent naming** with p3 (oel-bour-playground-app)
- ✅ **Public repository** automatically set for ArgoCD access
- ✅ **Full automation** - no manual steps required

## Differences from Bonus (K8s)

| Aspect | Bonus (K8s) | Bonus CLI (VM) |
|--------|-------------|----------------|
| **Installation** | Kubernetes pods | VM systemd service |
| **Time** | 10-20 minutes | 5-10 minutes |
| **Resources** | 5-7 GB RAM | 2.5-4.5 GB RAM |
| **Access** | http://gitlab.k3d.gitlab.com:8181 | http://192.168.57.10:8885 |
| **Management** | kubectl, Helm | systemctl, apt |
| **Complexity** | High | Low |

## Requirements

- Part 3 (p3) must be running (K3D cluster with ArgoCD)
- VM must have at least 4 GB RAM available
- GitLab CE requires root access for installation

## Notes

- Repository is automatically created as **Public** (required for ArgoCD)
- All names match p3 configuration for consistency
- Port 8885 is forwarded in Vagrantfile
- GitLab Rails console is used for repository creation (more reliable than API)

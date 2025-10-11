# Makefile Documentation (P3)

## Purpose

The P3 `Makefile` provides commands for managing a GitOps environment with K3D and ArgoCD. It orchestrates the setup of a modern containerized Kubernetes cluster with automated application deployment.

## Overview

This Makefile:
- Detects operating system (Linux/macOS)
- Installs prerequisites (Linux only)
- Creates K3D cluster
- Installs ArgoCD
- Deploys applications via GitOps
- Provides status and monitoring commands

## Key Features

### OS Detection

```makefile
UNAME_S := $(shell uname -s)
```

Detects `Linux` or `Darwin` (macOS) for platform-specific commands.

### Configuration Variables

```makefile
USERNAME ?= oel-bour
CLUSTER_NAME ?= oel-bour
K3D_PORT ?= 80:80
K3D_SERVERS ?= 1
K3D_AGENTS ?= 3
ARGOCD_NAMESPACE ?= argocd
DEV_NAMESPACE ?= dev
```

**New in P3**:
- `CLUSTER_NAME`: K3D cluster identifier
- `K3D_PORT`: Port mapping for Ingress
- `K3D_SERVERS/AGENTS`: Cluster topology
- `ARGOCD_NAMESPACE`: ArgoCD installation namespace

## Main Targets

### make up

```bash
make up
```

**Purpose**: Complete GitOps environment setup

**Linux**:
```makefile
sudo ./scripts/prerequisities.sh && ./scripts/k3d.sh && ./scripts/argocd-simple.sh && ./scripts/dev.sh
```

**macOS**:
```makefile
./scripts/k3d.sh && ./scripts/argocd-simple.sh && ./scripts/dev.sh
```

**Steps**:
1. Install prerequisites (Linux: Docker, kubectl, k3d)
2. Create K3D cluster (1 server + 3 agents)
3. Install ArgoCD
4. Deploy demo application via ArgoCD

**Output**:
```
[SUCCESS] GitOps environment is ready!
ArgoCD UI: http://localhost/argocd
Run 'make argocd-info' for login credentials
```

### make down

```bash
make down
```

**Purpose**: Stop and delete K3D cluster

**Actions**:
```makefile
k3d cluster delete $(CLUSTER_NAME)
```

Removes all cluster containers.

### make clean

```bash
make clean
```

**Purpose**: Clean up resources

**Actions**:
1. Calls `make down`
2. Removes `shared/kubeconfig`
3. Removes kubectl binaries

### make fclean

```bash
make fclean
```

**Purpose**: Full cleanup including system resources

**Actions**:
```makefile
sudo k3d cluster delete $(CLUSTER_NAME)
```

Uses sudo for system-level cleanup.

### make status

```bash
make status
```

**Purpose**: Comprehensive status check

**Output**:
```
GitOps Environment Status:
Username: oel-bour
Cluster: oel-bour
ArgoCD Namespace: argocd
Dev Namespace: dev

✓ K3D cluster is running

Cluster Status:
NAME              STATUS   ROLES                  AGE
oel-bour-server   Ready    control-plane,master   5m
oel-bour-agent-0  Ready    <none>                 5m
...

ArgoCD Status:
NAME                                READY   STATUS
argocd-server-xxx                   1/1     Running
argocd-repo-server-xxx              1/1     Running
...

Dev App Status:
NAME                          READY   STATUS
demo-app-frontend-xxx         1/1     Running
...
```

**Checks**:
- Cluster existence
- Node status
- ArgoCD pods
- Application pods

### make argocd-info

```bash
make argocd-info
```

**Purpose**: Display ArgoCD access credentials

**Output**:
```
ArgoCD Access Information:
URL: http://localhost/argocd
Login: admin
Password: <random-password>
```

**Implementation**:
```makefile
kubectl -n argocd get secret argocd-initial-admin-secret \
  -o jsonpath="{.data.password}" | base64 -d
```

Retrieves admin password from Kubernetes secret.

### make logs

```bash
make logs
```

**Purpose**: View application logs

**Shows**:
- ArgoCD server logs (last 10 lines)
- Dev application logs (last 10 lines)

**Implementation**:
```makefile
kubectl logs -n argocd -l app.kubernetes.io/name=argocd-server --tail=10
kubectl logs -n dev --all-containers=true --tail=10
```

### make check-env

```bash
make check-env
```

**Purpose**: Validate prerequisites

**Checks**:
- Docker installed
- kubectl installed
- k3d installed
- curl installed

**Exit codes**:
- `0`: All prerequisites present
- `1`: Missing required tool

## Differences from P1/P2

| Feature | P1/P2 | P3 |
|---------|-------|-----|
| **Target** | Vagrant VMs | K3D containers |
| **Prerequisites** | Vagrant, VirtualBox | Docker, kubectl, k3d |
| **Cluster Creation** | `vagrant up` | `k3d cluster create` |
| **Deployment** | Manual scripts | **GitOps via ArgoCD** |
| **Status** | VM status | **Cluster + ArgoCD + Apps** |
| **Logs** | Basic app logs | **ArgoCD + app logs** |
| **New Commands** | - | `argocd-info`, GitOps workflow |

## Usage Examples

### Complete Setup

```bash
# Initial setup
./setup.sh

# Start GitOps environment
make up

# Get ArgoCD credentials
make argocd-info

# Open browser to http://localhost/argocd
# Login with admin and password from above

# Check status
make status
```

### Development Workflow

```bash
# Start environment
make up

# Make changes to Git repository
# ArgoCD auto-syncs in ~3 minutes

# Or trigger manual sync in ArgoCD UI

# View logs
make logs

# Check status
make status

# When done
make down
```

### Troubleshooting Workflow

```bash
# Check overall status
make status

# View logs
make logs

# Check ArgoCD credentials
make argocd-info

# Full cleanup and restart
make fclean
make up
```

## Platform-Specific Behavior

### Linux

```makefile
ifeq ($(UNAME_S),Linux)
    sudo ./scripts/prerequisities.sh && ...
```

**Requires sudo** for:
- Installing Docker
- Installing kubectl
- Installing k3d

### macOS

```makefile
else ifeq ($(UNAME_S),Darwin)
    ./scripts/k3d.sh && ...
```

**Assumes**:
- Docker Desktop installed
- kubectl installed (via Homebrew)
- k3d installed (via Homebrew)

**No sudo** needed (Homebrew installations).

## Error Handling

### Unsupported OS

```makefile
else
    echo "[ERROR] Unsupported operating system"
    exit 1
```

Only Linux and macOS supported.

### Tool Not Found

```makefile
command -v docker >/dev/null 2>&1 || { echo "[ERROR] Docker is not installed"; exit 1; }
```

Fails fast if required tools missing.

## Best Practices

1. **Run check-env first** before troubleshooting
2. **Use argocd-info** to get credentials (don't guess)
3. **Check status regularly** to monitor health
4. **Use down/up** to reset environment
5. **Use fclean** for complete cleanup

## Advanced Usage

### Custom Cluster Configuration

Edit `.env`:
```bash
K3D_SERVERS=2      # Multiple server nodes (HA)
K3D_AGENTS=5       # More worker nodes
K3D_PORT=8080:80   # Different host port
```

Then:
```bash
make fclean
make up
```

### Manual ArgoCD Operations

```bash
# Create cluster
make up

# Get kubeconfig
export KUBECONFIG=$(k3d kubeconfig write oel-bour)

# Manual ArgoCD CLI operations
argocd login localhost:8080
argocd app list
argocd app sync demo-app
```

## Troubleshooting with Makefile

### Cluster won't start

```bash
make check-env  # Verify prerequisites
make fclean     # Clean everything
make up         # Start fresh
```

### ArgoCD not accessible

```bash
make status     # Check if pods are running
make logs       # Check for errors
make argocd-info  # Verify URL and credentials
```

### Applications not deploying

```bash
make logs       # Check ArgoCD logs
make status     # Verify app status
# Then check ArgoCD UI for sync errors
```

## References

- [K3D Documentation](https://k3d.io/)
- [ArgoCD Documentation](https://argo-cd.readthedocs.io/)
- [GNU Make Manual](https://www.gnu.org/software/make/manual/)


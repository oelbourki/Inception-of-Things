# P3 - GitOps with ArgoCD and K3D

## Overview

Part 3 (P3) introduces **GitOps** using **ArgoCD** on a **K3D** (K3s in Docker) cluster. This project demonstrates continuous deployment, automated synchronization, and declarative infrastructure management - all core principles of modern DevOps and cloud-native applications.

## Purpose

The goals of P3 are to:
- Set up a K3D Kubernetes cluster (K3s running in Docker)
- Install and configure ArgoCD for GitOps
- Deploy applications automatically from Git repositories
- Demonstrate self-healing and automated synchronization
- Showcase modern deployment practices without VirtualBox

## Key Concepts

### GitOps

**GitOps** is a paradigm where:
- Git is the single source of truth
- All changes are made via Git commits
- Automated tools sync Git state to cluster state
- Infrastructure is declarative and version-controlled

### ArgoCD

**ArgoCD** is a GitOps continuous delivery tool that:
- Monitors Git repositories for changes
- Automatically syncs changes to Kubernetes
- Provides web UI for visualization
- Implements self-healing (reverts manual changes)
- Supports rollback and history

### K3D

**K3D** is K3s in Docker:
- Lightweight Kubernetes in Docker containers
- Faster than VirtualBox VMs
- Runs on host machine directly
- Multiple nodes as containers
- Perfect for development/testing

## Architecture

```
┌─────────────────────────────────────────────────────┐
│              Host Machine (Linux/WSL2)              │
│                                                     │
│  ┌───────────────────────────────────────────────┐ │
│  │            Docker Engine                      │ │
│  │                                               │ │
│  │  ┌────────────┐  ┌────────────┐  ┌─────────┐│ │
│  │  │ K3s Server │  │ K3s Agent1 │  │ Agent2  ││ │
│  │  │(Container) │  │(Container) │  │(Contain)││ │
│  │  └────────────┘  └────────────┘  └─────────┘│ │
│  │                                               │ │
│  │         K3D Cluster: 1 server + 3 agents      │ │
│  │                                               │ │
│  │  ┌─────────────────────────────────────────┐ │ │
│  │  │         ArgoCD (argocd namespace)       │ │ │
│  │  │  - argocd-server                        │ │ │
│  │  │  - argocd-repo-server                   │ │ │
│  │  │  - argocd-application-controller        │ │ │
│  │  │  - argocd-dex-server                    │ │ │
│  │  │  - argocd-redis                         │ │ │
│  │  └─────────────────────────────────────────┘ │ │
│  │                                               │ │
│  │  ┌─────────────────────────────────────────┐ │ │
│  │  │       Demo App (demo namespace)         │ │ │
│  │  │  - Deployed by ArgoCD from Git          │ │ │
│  │  │  - Auto-synced on Git changes           │ │ │
│  │  └─────────────────────────────────────────┘ │ │
│  └───────────────────────────────────────────────┘ │
│                        ↕                            │
│     GitHub Repository (demo-argocd-repo)            │
│     - Kubernetes manifests                          │
│     - ArgoCD monitors and syncs                     │
│                                                     │
│  Access via localhost:                              │
│  - ArgoCD UI: http://localhost/argocd               │
│  - Demo App:  http://localhost                      │
└─────────────────────────────────────────────────────┘
```

## Project Structure

```
p3/
├── Makefile                    # Build automation
├── setup.sh                    # Initial setup
├── scripts/
│   ├── prerequisities.sh       # Install Docker, kubectl, k3d
│   ├── k3d.sh                  # Create K3D cluster
│   ├── argocd.sh               # Install ArgoCD
│   ├── argocd-simple.sh        # Simplified ArgoCD setup
│   └── dev.sh                  # Deploy demo application
├── manifests/
│   ├── argocd/
│   │   ├── namespace.yaml      # ArgoCD namespace
│   │   ├── resource.yaml       # ArgoCD installation
│   │   └── ingress.yaml        # ArgoCD Ingress
│   └── dev/
│       ├── namespace.yaml      # Demo app namespace
│       ├── app.yaml            # ArgoCD Application CRD
│       └── ingress.yaml        # Demo app Ingress
├── shared/                     # Kubeconfig storage
└── README.md
```

## Key Differences from P1 & P2

| Feature | P1 | P2 | P3 |
|---------|----|----|-----|
| **Platform** | VirtualBox VMs | VirtualBox VM | Docker containers (K3D) |
| **Nodes** | 2 VMs | 1 VM | 1 server + 3 agents (containers) |
| **Speed** | Slow (VM boot) | Medium | Fast (containers) |
| **Resources** | High (2GB+ RAM) | Medium (1GB RAM) | Low (~512MB) |
| **Deployment** | Manual scripts | Manual kubectl | **GitOps (ArgoCD)** |
| **Updates** | Manual | Manual | **Automated from Git** |
| **Self-healing** | No | No | **Yes** |
| **Web UI** | No | No | **ArgoCD UI** |
| **Focus** | Cluster setup | App deployment | **GitOps practices** |

## How It Works

### Setup Flow

```
1. make up
    ↓
2. prerequisities.sh (Linux only)
   - Installs Docker
   - Installs kubectl
   - Installs k3d
    ↓
3. k3d.sh
   - Creates K3D cluster (1 server + 3 agents)
   - Configures kubectl
   - Saves kubeconfig
    ↓
4. argocd-simple.sh
   - Creates argocd namespace
   - Installs ArgoCD resources
   - Configures Ingress
   - Retrieves admin password
    ↓
5. dev.sh
   - Creates ArgoCD Application CRD
   - Points to Git repository
   - ArgoCD syncs manifests from Git
   - Demo app deployed automatically
    ↓
6. Complete!
   - ArgoCD UI: http://localhost/argocd
   - Demo App: http://localhost
```

### GitOps Workflow

```
Developer                     Git Repository              ArgoCD                    Kubernetes
    │                              │                          │                          │
    ├─(1)─Edit manifests────────►│                          │                          │
    │                              │                          │                          │
    │                              │                          │                          │
    ├─(2)─Git commit & push──────►│                          │                          │
    │                              │                          │                          │
    │                              │◄────(3)─Poll changes─────┤                          │
    │                              │                          │                          │
    │                              ├──────(4)─Detect diff─────►│                          │
    │                              │                          │                          │
    │                              │                          ├──(5)─Sync (kubectl apply)►│
    │                              │                          │                          │
    │                              │                          │◄───(6)─Status────────────┤
    │                              │                          │                          │
    │◄─────(7)─View in UI──────────┼──────────────────────────┤                          │
    │                              │                          │                          │
```

**Steps**:
1. Developer edits Kubernetes manifests
2. Commits and pushes to Git
3. ArgoCD polls repository (default: every 3 minutes)
4. Detects changes (diff between Git and cluster)
5. Applies changes to cluster (syncs)
6. Monitors resource status
7. Shows status in UI

### Self-Healing

```
Manual Change to Cluster
    ↓
kubectl delete pod demo-app-xxx
    ↓
ArgoCD detects drift
    ↓
Compares cluster state vs Git state
    ↓
Finds difference
    ↓
Automatically re-syncs from Git
    ↓
Pod recreated (self-healed)
```

## Configuration

### .env File

```bash
USERNAME=oel-bour           # Cluster name prefix
CLUSTER_NAME=oel-bour       # K3D cluster name
K3D_PORT=80:80              # Port mapping (host:container)
K3D_SERVERS=1               # Number of server nodes
K3D_AGENTS=3                # Number of agent nodes
ARGOCD_NAMESPACE=argocd     # ArgoCD namespace
DEV_NAMESPACE=dev           # Demo app namespace
```

## Prerequisites

### Required Tools

- **Docker**: Container runtime
- **kubectl**: Kubernetes CLI
- **k3d**: K3s in Docker
- **curl**: HTTP client

### Installation (Linux)

Automated by `prerequisities.sh`:
```bash
sudo ./scripts/prerequisities.sh
```

### Installation (macOS)

```bash
brew install docker kubectl k3d
```

## Usage

### Quick Start

```bash
# Initial setup
./setup.sh

# Start everything
make up

# Check status
make status

# Get ArgoCD credentials
make argocd-info

# Access ArgoCD UI
# Browser: http://localhost/argocd
# Username: admin
# Password: (from argocd-info)

# Access demo app
# Browser: http://localhost
```

### Management Commands

```bash
# Show status
make status

# View logs
make logs

# Show ArgoCD info
make argocd-info

# Stop cluster
make down

# Clean up
make clean

# Full cleanup
make fclean
```

### Manual Operations

```bash
# Get nodes
kubectl get nodes

# Get ArgoCD pods
kubectl get pods -n argocd

# Get demo app
kubectl get pods -n dev

# Get all applications
kubectl get applications -n argocd

# Sync application manually
kubectl patch application demo-app -n argocd -p '{"operation":{"sync":{}}}'  --type merge

# View ArgoCD logs
kubectl logs -n argocd -l app.kubernetes.io/name=argocd-server
```

## ArgoCD Features Demonstrated

### 1. Automated Deployment

- Application defined by `app.yaml` (Application CRD)
- Points to Git repository
- ArgoCD automatically deploys manifests
- No manual `kubectl apply` needed

### 2. Continuous Synchronization

- ArgoCD polls Git every 3 minutes (default)
- Detects changes automatically
- Syncs changes to cluster
- Keeps cluster in sync with Git

### 3. Self-Healing

- ArgoCD monitors resource status
- Detects manual changes (kubectl edit, delete, etc.)
- Automatically reverts to Git state
- Ensures consistency

### 4. Declarative Configuration

- All resources defined in YAML
- Version-controlled in Git
- Single source of truth
- Easy rollback

### 5. Web UI

- Visual representation of applications
- Shows sync status, health
- Allows manual sync
- View logs and events
- Diff visualization

## ArgoCD Application CRD

The core of GitOps in P3:

```yaml
apiVersion: argoproj.io/v1alpha1
kind: Application
metadata:
  name: demo-app
  namespace: argocd
spec:
  project: default
  source:
    repoURL: https://github.com/oelbourki/demo-argocd-repo
    targetRevision: HEAD
    path: manifests
  destination:
    server: https://kubernetes.default.svc
    namespace: demo
  syncPolicy:
    automated:
      selfHeal: true
      prune: true
    syncOptions:
      - CreateNamespace=true
```

**Key fields**:
- `repoURL`: Git repository URL
- `path`: Path to manifests in repo
- `automated`: Enable auto-sync
- `selfHeal`: Enable self-healing
- `prune`: Remove resources deleted from Git
- `CreateNamespace`: Auto-create target namespace

## Demo Application

The demo app includes:
- **Frontend**: Nginx web server
- **Backend**: API service
- **Database**: PostgreSQL
- **Ingress**: External access

**Deployed via GitOps**:
- Manifests in Git repo
- ArgoCD syncs automatically
- Self-healing enabled
- Rollback via Git revert

## Access Points

### ArgoCD UI

```
URL: http://localhost/argocd
Username: admin
Password: Run 'make argocd-info' to get password
```

**Features**:
- View all applications
- See sync status
- Trigger manual sync
- View resource tree
- Check logs and events
- Diff between Git and cluster

### Demo Application

```
URL: http://localhost
```

Web interface deployed by ArgoCD.

## Networking

### Port Mapping

```
Host Port 80 → K3D LoadBalancer (Port 80) → Ingress Controller → Services
```

**Configuration**: `K3D_PORT=80:80` in `.env`

### Ingress Routes

```
http://localhost/argocd → ArgoCD UI
http://localhost/        → Demo App
```

Both use the same Ingress Controller with path-based routing.

## Troubleshooting

### K3D cluster won't start

```bash
# Check Docker is running
docker ps

# Check k3d installation
k3d version

# Delete and recreate
k3d cluster delete oel-bour
make up
```

### ArgoCD pods not ready

```bash
# Check pod status
kubectl get pods -n argocd

# Describe failing pods
kubectl describe pod <pod-name> -n argocd

# Check logs
kubectl logs -n argocd <pod-name>

# Wait longer (can take 2-5 minutes)
```

### Can't access ArgoCD UI

```bash
# Check Ingress
kubectl get ingress -n argocd

# Check ArgoCD server is running
kubectl get svc -n argocd argocd-server

# Check port mapping
docker ps | grep k3d

# Try port-forward
kubectl port-forward svc/argocd-server -n argocd 8080:443
# Access: https://localhost:8080
```

### Application not syncing

```bash
# Check application status
kubectl get application demo-app -n argocd

# Describe application
kubectl describe application demo-app -n argocd

# Manual sync
kubectl patch application demo-app -n argocd -p '{"operation":{"sync":{}}}' --type merge

# Check ArgoCD logs
kubectl logs -n argocd -l app.kubernetes.io/name=argocd-application-controller
```

### Git repository not accessible

```bash
# Check repo URL in Application
kubectl get application demo-app -n argocd -o yaml | grep repoURL

# Test repo access from host
curl -I https://github.com/oelbourki/demo-argocd-repo

# Check ArgoCD repo server logs
kubectl logs -n argocd -l app.kubernetes.io/name=argocd-repo-server
```

## Best Practices

1. **Keep Git as source of truth**: Never manually edit cluster resources
2. **Use Git branches**: Dev, staging, prod
3. **Implement Git workflows**: Pull requests for reviews
4. **Monitor ArgoCD**: Check sync status regularly
5. **Use selfHeal carefully**: Can revert intentional manual changes
6. **Set appropriate sync intervals**: Balance freshness vs load
7. **Implement RBAC**: Control who can sync applications
8. **Use ApplicationSets**: For managing multiple apps

## Learning Outcomes

After P3, you'll understand:
- **GitOps principles** and benefits
- **ArgoCD** architecture and features
- **K3D** for local Kubernetes development
- **Continuous deployment** vs continuous delivery
- **Declarative infrastructure** management
- **Self-healing** systems
- **Application CRDs** (Custom Resource Definitions)
- **Container-based Kubernetes** vs VMs

## Advantages of P3 Approach

Compared to P1/P2:

### Speed
- Containers start in seconds vs minutes for VMs
- No boot time
- Instant cluster creation

### Resources
- Lower memory footprint
- No hypervisor overhead
- More efficient

### Automation
- Git-driven deployments
- Self-healing
- No manual kubectl commands

### Scalability
- Easy to add nodes (containers)
- Fast scaling
- Simple to replicate

### Developer Experience
- Modern workflow
- Visual UI (ArgoCD)
- Git-based (familiar)
- Local development matches production

## Next Steps

After P3, explore:
- **Bonus**: GitLab integration, CI/CD pipelines
- **Multi-cluster**: Manage multiple clusters
- **ApplicationSets**: Deploy to many environments
- **Secrets management**: Sealed Secrets, Vault
- **Progressive delivery**: Canary, blue-green
- **Monitoring**: Prometheus, Grafana

## References

- [ArgoCD Documentation](https://argo-cd.readthedocs.io/)
- [K3D Documentation](https://k3d.io/)
- [GitOps Principles](https://opengitops.dev/)
- [Kubernetes Applications](https://kubernetes.io/docs/concepts/extend-kubernetes/api-extension/custom-resources/)
- [K3s Documentation](https://docs.k3s.io/)


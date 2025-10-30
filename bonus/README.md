# Bonus - GitLab Integration

Complete local CI/CD pipeline by integrating GitLab with Part 3 (ArgoCD GitOps).

## Overview

This bonus extends Part 3 by adding **GitLab** as a local Git repository, replacing GitHub. Everything runs locally in your K3D cluster.

### What This Does

1. **Installs GitLab** in the K3D cluster (using Helm charts)
2. **Migrates repository** from GitHub to local GitLab
3. **Updates ArgoCD** to use local GitLab instead of GitHub
4. **Maintains Part 3 functionality** - all sync, version changes, etc. still work

## Quick Start

```bash
# 1. Make sure Part 3 is running
cd ../p3-restructure
make up

# 2. Setup bonus environment
cd ../bonus
./setup.sh

# 3. Install GitLab
make up

# 4. Get GitLab access info
make gitlab-info

# 5. Start port-forward for GitLab UI
make gitlab-port-forward

# 6. Create repository in GitLab UI (see instructions below)

# 7. Migrate repository from GitHub to GitLab
make migrate-repo
```

## Prerequisites

- Part 3 must be running (K3D cluster with ArgoCD)
- Docker, kubectl, k3d installed
- Helm installed (will be installed by `prerequisites.sh`)
- Git installed (will be installed by `prerequisites.sh`)

## Project Structure

```
bonus/
├── README.md                    # This file
├── Makefile                     # Build automation
├── setup.sh                     # Initial setup script
├── .env                         # Environment variables (auto-generated)
├── .gitignore                   # Git ignore rules
├── scripts/                     # Setup and deployment scripts
│   ├── prerequisites.sh         # Install Git and Helm
│   ├── gitlab.sh               # Install GitLab via Helm
│   └── migrate-repo.sh         # Migrate GitHub → GitLab
├── manifests/                   # Kubernetes manifests
│   ├── gitlab/
│   │   └── namespace.yaml      # GitLab namespace
│   └── argocd/
│       └── app-gitlab.yaml     # ArgoCD Application (GitLab)
└── confs/                       # Legacy configurations (kept for reference)
    └── deploy.yaml
```

## Available Commands

```bash
# Setup
make up                  # Install GitLab
make down                # Uninstall GitLab
make clean               # Clean GitLab resources
make fclean              # Full cleanup

# GitLab Access
make gitlab-info         # Show GitLab credentials and access info
make gitlab-port-forward # Start port-forward for GitLab UI

# Migration
make migrate-repo        # Migrate repository from GitHub to GitLab

# Status
make status              # Show GitLab and ArgoCD status
make logs                # View GitLab logs
make check-env           # Validate prerequisites
```

## Detailed Workflow

### Step 1: Install GitLab

```bash
make up
```

This will:
- Install Git and Helm (if needed)
- Create `gitlab` namespace
- Install GitLab via Helm (takes 15-20 minutes)
- Display GitLab root password

### Step 2: Access GitLab UI

```bash
# Start port-forward
make gitlab-port-forward

# Open browser
# http://gitlab.k3d.gitlab.com or http://localhost:8080
```

**Login**: `root` / [password from `make gitlab-info`]

### Step 3: Create Repository in GitLab

In GitLab UI:
1. Click "New project" or "+" → "New project"
2. Project name: `wil-playground-argocd`
3. Owner: `root`
4. Visibility: **Public** (important for ArgoCD access)
5. **DO NOT** initialize with README
6. Click "Create project"

### Step 4: Migrate Repository

```bash
make migrate-repo
```

This will:
- Clone repository from GitHub
- Clone empty repository from GitLab
- Copy `manifests/` directory
- Push to GitLab
- Update ArgoCD Application to use GitLab

### Step 5: Verify Integration

```bash
# Check ArgoCD Application
kubectl get application wil-playground-app -n argocd

# Check sync status
kubectl get application wil-playground-app -n argocd -o jsonpath='{.status.sync.status}'

# Verify app is running
kubectl get pods -n dev
curl http://localhost:8888/
```

## Testing with Evaluator

### 1. Configuration Files Explanation

Be ready to explain:
- `scripts/gitlab.sh` - GitLab installation via Helm
- `scripts/migrate-repo.sh` - Repository migration process
- `manifests/argocd/app-gitlab.yaml` - ArgoCD configuration
- `manifests/gitlab/namespace.yaml` - Namespace definition

See `CONFIGURATION_FILES_EXPLANATION.md` for detailed explanations.

### 2. GitLab Testing

With evaluator:
1. Create a new repository in GitLab UI
2. Add a test file (e.g., `echo "test" > test.txt`)
3. Commit and push
4. Verify file appears in GitLab UI

### 3. Part 3 Integration Testing

1. **Verify ArgoCD uses GitLab**:
   ```bash
   kubectl get application wil-playground-app -n argocd -o yaml | grep repoURL
   # Should show: gitlab-webservice-default.gitlab.svc
   ```

2. **Test synchronization**:
   - Edit manifest in GitLab (change image version)
   - Push to GitLab
   - Watch ArgoCD sync automatically
   - Verify deployment updates

3. **Test version changes**:
   - Change `wil42/playground:v1` → `v2` in GitLab
   - Push changes
   - Verify ArgoCD syncs
   - Verify app updates (check curl response)

## Configuration Files Explained

### `scripts/gitlab.sh`
- **Purpose**: Installs GitLab using Helm charts
- **Why Helm**: GitLab has 10+ components; Helm manages all dependencies
- **Configuration**: Uses minimal config for local development (HTTP only)

### `scripts/migrate-repo.sh`
- **Purpose**: Migrates repository from GitHub to GitLab
- **Process**: Clone GitHub → Clone GitLab → Copy manifests → Push to GitLab
- **Updates**: ArgoCD Application to point to GitLab

### `manifests/argocd/app-gitlab.yaml`
- **Purpose**: ArgoCD Application pointing to local GitLab
- **Key**: Uses Kubernetes Service DNS for internal communication
- **URL**: `http://gitlab-webservice-default.gitlab.svc:8181/root/wil-playground-argocd.git`

## Troubleshooting

### GitLab Not Accessible
```bash
# Check if GitLab is running
kubectl get pods -n gitlab

# Check port-forward
ps aux | grep "port-forward.*gitlab"

# Restart port-forward
make gitlab-port-forward
```

### Migration Fails
- Ensure repository exists in GitLab UI
- Check port-forward is running
- Verify GitLab password is correct
- Check network connectivity

### ArgoCD Not Syncing
```bash
# Check ArgoCD Application status
kubectl get application -n argocd

# Check repository connection
kubectl describe application wil-playground-app -n argocd

# Force refresh
kubectl annotate application wil-playground-app -n argocd argocd.argoproj.io/refresh=normal
```

## Integration with Part 3

After migration:
- ✅ ArgoCD watches GitLab (not GitHub)
- ✅ All Part 3 features work (sync, self-heal, prune)
- ✅ Version changes work (v1 ↔ v2)
- ✅ Application deployment works
- ✅ Port 8888 access works (after patching service)

The only difference: **repository location** changed from GitHub to local GitLab.

## Architecture

```
┌─────────────────────────────────────────┐
│         K3D Cluster                     │
│                                         │
│  ┌─────────────┐    ┌─────────────┐   │
│  │   ArgoCD    │◄──►│   GitLab    │   │
│  │  (GitOps)   │    │  (Git Repo) │   │
│  └──────┬──────┘    └─────────────┘   │
│         │                               │
│  ┌──────▼──────┐                       │
│  │  Dev App    │                       │
│  │  (Port 8888)│                       │
│  └─────────────┘                       │
└─────────────────────────────────────────┘
```

## Additional Documentation

- `BONUS_ANALYSIS.md` - Deep analysis of requirements and architecture
- `CONFIGURATION_FILES_EXPLANATION.md` - Detailed file explanations for evaluter

## Notes

- GitLab installation takes **15-20 minutes** (first time)
- GitLab requires significant resources (ensure Docker has enough memory/CPU)
- Port-forward must remain running for GitLab UI access
- Repository must be **public** in GitLab for ArgoCD to access (or configure authentication)

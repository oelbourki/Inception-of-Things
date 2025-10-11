# setup.sh Documentation (Bonus)

## Purpose

The Bonus `setup.sh` script initializes the complete CI/CD pipeline environment by creating configuration files, directories, and preparing the system for GitLab, ArgoCD, and application deployments.

## Overview

This script prepares the Bonus project by:
- Creating `.env` with GitLab-specific configuration
- Setting up directory structure for multiple services
- Making scripts executable
- Providing setup guidance for the full CI/CD pipeline

## Key Differences from P3

| Feature | P3 setup.sh | Bonus setup.sh |
|---------|-------------|----------------|
| **Services** | ArgoCD only | **+ GitLab** |
| **Namespaces** | 2 (argocd, dev) | **3 (+ gitlab)** |
| **Configuration** | Basic | **Enhanced with GitLab URLs** |
| **Manifests** | argocd, dev | **+ gitlab** |
| **Output** | ArgoCD info | **+ GitLab info** |

## Script Content

### Header

```bash
#!/bin/bash
set -euo pipefail
```

Standard bash error handling.

### .env File Creation

```bash
if [ ! -f .env ]; then
    cat > .env << 'EOF'
# 42 IOT Bonus Project Configuration
USERNAME=oel-bour
CLUSTER_NAME=oel-bour
K3D_PORT=80:80
K3D_SERVERS=1
K3D_AGENTS=3
ARGOCD_NAMESPACE=argocd
GITLAB_NAMESPACE=gitlab          # New
DEV_NAMESPACE=dev
REPO_NAME=oel-bour               # New
GITHUB_USERNAME=oelbourki        # New
GITLAB_URL=http://localhost/gitlab/  # New
EOF
fi
```

**New Variables**:
- `GITLAB_NAMESPACE`: GitLab installation namespace
- `REPO_NAME`: Repository name for Git operations
- `GITHUB_USERNAME`: GitHub username for fallback
- `GITLAB_URL`: Internal GitLab URL

### Directory Structure

```bash
# Create shared directory
mkdir -p shared

# Verify manifests directory structure
if [ ! -d "manifests" ]; then
    mkdir -p manifests/{argocd,gitlab,dev}  # Added gitlab
fi
```

**Creates**:
```
manifests/
├── argocd/
├── gitlab/  ← New
└── dev/
```

### Output Information

```bash
echo "This will set up:"
echo "  - K3D Kubernetes cluster"
echo "  - ArgoCD for GitOps"
echo "  - GitLab for Git repository and CI/CD"  # New
echo "  - Development application with full pipeline"  # Enhanced
echo "  - Ingress for all services"  # Enhanced
echo ""
echo "Services will be available at:"
echo "  - ArgoCD: http://localhost/argocd"
echo "  - GitLab: http://localhost/gitlab"  # New
echo "  - Dev App: http://localhost (via ArgoCD)"
```

**Enhanced messaging**: Shows complete CI/CD stack.

## What Gets Created

### File Structure After Setup

```
bonus/
├── .env                    # Created with GitLab config
├── shared/                 # Created
│   └── (kubeconfig will be here)
└── manifests/             # Verified/Created
    ├── argocd/
    │   ├── namespace.yaml
    │   ├── resource.yaml
    │   └── ingress.yaml
    ├── gitlab/            # New directory
    │   ├── namespace.yaml
    │   ├── volume.yaml
    │   ├── deployment.yaml
    │   ├── service.yaml
    │   └── ingress.yaml
    └── dev/
        ├── namespace.yaml
        ├── app.yaml
        └── ingress.yaml
```

### .env Content

```bash
# 42 IOT Bonus Project Configuration
USERNAME=oel-bour
CLUSTER_NAME=oel-bour
K3D_PORT=80:80
K3D_SERVERS=1
K3D_AGENTS=3
ARGOCD_NAMESPACE=argocd
GITLAB_NAMESPACE=gitlab
DEV_NAMESPACE=dev
REPO_NAME=oel-bour
GITHUB_USERNAME=oelbourki
GITLAB_URL=http://localhost/gitlab/
```

## Usage

### First Time Setup

```bash
# Make executable
chmod +x setup.sh

# Run setup
./setup.sh
```

**Expected Output**:
```
42 IOT - Bonus Project Setup
===============================

Creating .env file...
✓ .env file created
✓ shared directory ready
✓ Scripts made executable
✓ Manifests directory structure ready

Setup complete!

Next steps:
1. Edit .env file if needed
2. Run 'make help' to see available commands
3. Run 'make up' to start the complete CI/CD pipeline

This will set up:
  - K3D Kubernetes cluster
  - ArgoCD for GitOps
  - GitLab for Git repository and CI/CD
  - Development application with full pipeline
  - Ingress for all services

Services will be available at:
  - ArgoCD: http://localhost/argocd
  - GitLab: http://localhost/gitlab
  - Dev App: http://localhost (via ArgoCD)
```

### Subsequent Runs

Running again preserves existing `.env`:

```bash
./setup.sh
```

**Output**:
```
✓ .env file already exists
✓ shared directory ready
✓ Scripts made executable
✓ Manifests directory structure ready
```

## Customization

### Custom Configuration

After running `setup.sh`, edit `.env`:

```bash
vi .env

# Example changes:
GITLAB_NAMESPACE=git
REPO_NAME=my-project
K3D_AGENTS=5  # More agents
```

### Reset to Defaults

```bash
rm .env
./setup.sh
```

## Validation

After setup, verify:

```bash
# Check .env exists and has GitLab config
cat .env | grep GITLAB

# Should show:
# GITLAB_NAMESPACE=gitlab
# GITLAB_URL=http://localhost/gitlab/

# Check manifests structure
ls -la manifests/

# Should show:
# argocd/
# gitlab/  ← Verify this exists
# dev/

# Verify GitLab manifests exist
ls manifests/gitlab/

# Should show:
# namespace.yaml
# volume.yaml
# deployment.yaml
# service.yaml
# ingress.yaml

# Check scripts are executable
ls -la scripts/*.sh

# Should show -rwxr-xr-x permissions
```

## Comparison with P3

### P3 setup.sh

```bash
mkdir -p manifests/{argocd,dev}

echo "  - K3D Kubernetes cluster"
echo "  - ArgoCD for GitOps"
echo "  - Development application"
```

### Bonus setup.sh

```bash
mkdir -p manifests/{argocd,gitlab,dev}  # Added gitlab

echo "  - K3D Kubernetes cluster"
echo "  - ArgoCD for GitOps"
echo "  - GitLab for Git repository and CI/CD"  # New
echo "  - Development application with full pipeline"  # Enhanced
```

**Changes**:
- Added GitLab namespace variable
- Added GitLab manifests directory
- Added REPO_NAME and GITLAB_URL
- Enhanced documentation output

## Integration with Workflow

### Complete Setup Flow

```
setup.sh
    ↓
Creates .env, shared/, manifests/{argocd,gitlab,dev}
    ↓
make up
    ↓
Makefile uses .env variables
    ↓
k3d.sh, argocd.sh, gitlab.sh, dev.sh
    ↓
Complete CI/CD pipeline running
```

### Dependency Chain

```
setup.sh → .env → Makefile
setup.sh → manifests/ → gitlab.sh, argocd.sh, dev.sh
setup.sh → scripts/ → All deployment scripts
```

## Best Practices

1. **Run setup.sh first** on fresh clone
2. **Verify GitLab manifests exist** before `make up`
3. **Don't commit .env** (add to .gitignore)
4. **Review .env values** for your environment
5. **Check available resources** (GitLab needs ~1GB RAM)

## Troubleshooting

### Missing GitLab Directory

If `manifests/gitlab/` doesn't exist:

```bash
# Create manually
mkdir -p manifests/gitlab

# Or re-run setup
rm -rf manifests
./setup.sh
```

### Wrong GitLab URL in .env

```bash
# Edit .env
vi .env

# Change GITLAB_URL to match your setup
GITLAB_URL=http://localhost:8081/gitlab/
```

### Scripts Not Executable

```bash
# Make executable manually
chmod +x scripts/*.sh

# Or re-run setup
./setup.sh
```

## Security Considerations

### .env File

Contains configuration but no secrets initially:
- Namespaces
- URLs
- Usernames (non-sensitive)

**Will contain secrets later**:
- `.gitlab_password` created by `gitlab.sh`
- Should be in `.gitignore`

### Shared Directory

- Will contain kubeconfig
- Sensitive cluster access
- Should not be committed

## When to Re-run

Re-run `setup.sh` if:
- Fresh repository clone
- Deleted `.env` or directories
- Want to reset to defaults
- Directory structure corrupted
- After major project updates

## Related Files

- `.env` - Created by this script
- `Makefile` - Uses environment variables
- `manifests/gitlab/*` - GitLab manifests (must exist)
- `scripts/gitlab.sh` - Deploys GitLab using manifests
- `scripts/argocd.sh` - Deploys ArgoCD
- `scripts/dev.sh` - Deploys applications

## References

- [GitLab Kubernetes Setup](https://docs.gitlab.com/charts/)
- [ArgoCD Installation](https://argo-cd.readthedocs.io/en/stable/getting_started/)
- [K3D Configuration](https://k3d.io/v5.0.0/usage/configfile/)


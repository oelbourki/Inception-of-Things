# 42 IOT - Bonus Project

A complete GitOps CI/CD pipeline featuring K3D, ArgoCD, GitLab, and automated application deployment.

## Quick Start

```bash
# Setup and start the complete CI/CD pipeline
make up

# Check pipeline status
make status

# Access services
make services-info

# Stop and clean up
make down
```

## Project Structure

```
bonus/
├── README.md           # This file
├── Makefile           # Build automation
├── .env               # Environment variables
├── .gitignore         # Git ignore rules
├── scripts/           # Setup and deployment scripts
│   ├── prerequisites.sh  # Install dependencies
│   ├── k3d.sh           # K3D cluster setup
│   ├── argocd.sh        # ArgoCD installation
│   ├── gitlab.sh        # GitLab installation
│   └── dev.sh           # Development app deployment
├── manifests/         # Kubernetes manifests
│   ├── argocd/        # ArgoCD configuration
│   ├── gitlab/        # GitLab configuration
│   └── dev/           # Development app configuration
└── shared/            # Shared resources
    ├── kubeconfig     # K3D kubeconfig
    └── gitlab_password # GitLab admin password
```

## What This Project Does

This project sets up a complete CI/CD pipeline:

1. **K3D Cluster** - Lightweight Kubernetes cluster
2. **ArgoCD** - GitOps continuous deployment
3. **GitLab** - Git repository and CI/CD platform
4. **Development App** - Sample application with GitOps workflow
5. **Complete Pipeline** - GitHub → GitLab → ArgoCD → Kubernetes

## Requirements

- Docker
- kubectl
- k3d
- curl
- git
- Linux or macOS

## Configuration

Edit `.env` file to customize:
- Username
- Cluster name
- Port mappings
- Repository settings

## Commands

- `make help` - Show all available commands
- `make up` - Setup complete CI/CD pipeline
- `make down` - Stop and clean up
- `make status` - Check pipeline status
- `make services-info` - Show service access information
- `make logs` - View application logs
- `make clean` - Clean up resources
- `make fclean` - Full cleanup including cluster deletion

## Accessing Services

After deployment:
- **ArgoCD UI**: http://localhost/argocd
- **GitLab**: http://localhost/gitlab
- **Development App**: http://localhost (via ArgoCD)

## CI/CD Workflow

1. **GitHub Repository** - Source code repository
2. **GitLab Mirror** - Local GitLab instance mirrors GitHub
3. **ArgoCD Monitoring** - ArgoCD watches GitLab repository
4. **Automatic Deployment** - Changes trigger automatic deployment
5. **Self-Healing** - System automatically recovers from failures

## GitOps Benefits

- **Declarative configuration** in Git
- **Automatic synchronization** with repository
- **Rollback capabilities** via Git history
- **Audit trail** and compliance
- **Self-healing** deployments

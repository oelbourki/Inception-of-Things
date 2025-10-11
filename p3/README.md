# 42 IOT - Project 3

A GitOps project using ArgoCD for continuous deployment with K3D (lightweight Kubernetes) cluster.

## Quick Start

```bash
# Setup and start the GitOps environment
make up

# Check cluster status
make status

# Access ArgoCD UI
make argocd-info

# Stop and clean up
make down
```

## Project Structure

```
p3/
├── README.md           # This file
├── Makefile           # Build automation
├── .env               # Environment variables
├── .gitignore         # Git ignore rules
├── scripts/           # Setup and deployment scripts
│   ├── prerequisites.sh  # Install dependencies
│   ├── k3d.sh           # K3D cluster setup
│   ├── argocd.sh        # ArgoCD installation
│   └── dev.sh           # Development app deployment
├── manifests/         # Kubernetes manifests
│   ├── argocd/        # ArgoCD configuration
│   │   ├── namespace.yaml
│   │   ├── resource.yaml
│   │   └── ingress.yaml
│   └── dev/           # Development app configuration
│       ├── namespace.yaml
│       ├── app.yaml
│       └── ingress.yaml
└── shared/            # Shared resources
    └── kubeconfig     # K3D kubeconfig
```

## What This Project Does

This project sets up a complete GitOps environment:

1. **K3D Cluster** - Lightweight Kubernetes cluster
2. **ArgoCD** - GitOps continuous deployment tool
3. **Development App** - Sample application deployed via GitOps
4. **Ingress** - Access to ArgoCD UI and applications

## Requirements

- Docker
- kubectl
- k3d
- curl
- Linux or macOS

## Configuration

Edit `.env` file to customize:
- Username
- Cluster name
- Port mappings
- Resource limits

## Commands

- `make help` - Show all available commands
- `make up` - Setup and start GitOps environment
- `make down` - Stop and clean up
- `make status` - Check cluster and application status
- `make argocd-info` - Show ArgoCD access information
- `make logs` - View application logs
- `make clean` - Clean up resources
- `make fclean` - Full cleanup including cluster deletion

## Accessing ArgoCD

After deployment:
- **ArgoCD UI**: http://localhost/argocd
- **Login**: admin
- **Password**: Retrieved via `make argocd-info`

## GitOps Workflow

1. ArgoCD monitors the Git repository
2. Changes are automatically deployed
3. Self-healing and pruning enabled
4. Full audit trail in ArgoCD UI

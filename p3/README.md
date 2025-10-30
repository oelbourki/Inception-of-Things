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
p3-restructure/
├── README.md           # This file
├── Makefile           # Build automation
├── setup.sh           # Initial setup script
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
│   │   └── service-patch.yaml  # LoadBalancer service config
│   └── dev/           # Development app configuration
│       ├── namespace.yaml
│       └── app.yaml
└── shared/            # Shared resources
    └── kubeconfig     # K3D kubeconfig
```

## What This Project Does

This project sets up a complete GitOps environment:

1. **K3D Cluster** - Lightweight Kubernetes cluster running in Docker
2. **ArgoCD** - GitOps continuous deployment tool
3. **Development App** - Sample application deployed via GitOps from GitHub
4. **Ingress** - Access to ArgoCD UI and applications

## Architecture

```
┌─────────────────────────────────────────┐
│         Host Machine                    │
│                                         │
│  ┌─────────────────────────────────┐   │
│  │         K3D Cluster             │   │
│  │  ┌──────────┐    ┌──────────┐  │   │
│  │  │  Server  │◄───┤  Agents  │  │   │
│  │  └────┬─────┘    └──────────┘  │   │
│  │       │                         │   │
│  │  ┌────▼─────┐                  │   │
│  │  │ ArgoCD   │                  │   │
│  │  │ (GitOps) │                  │   │
│  │  └────┬─────┘                  │   │
│  │       │                         │   │
│  │  ┌────▼─────┐                  │   │
│  │  │ Dev App  │                  │   │
│  │  └──────────┘                  │   │
│  └─────────────────────────────────┘   │
│         │                               │
│         └───────────────────────────────┼───────► GitHub Repository
│                                         │         (wil-playground-argocd)
└─────────────────────────────────────────┘
```

## Requirements

- Docker
- kubectl
- k3d
- curl
- Linux or macOS

## Quick Kubectl Setup

After running `make up`, if you need to use `kubectl` commands directly, run:

```bash
./scripts/kubectl-setup.sh
```

This will merge the k3d cluster's kubeconfig into your default kubectl config (`~/.kube/config`) so you can use `kubectl` commands without setting `KUBECONFIG` every time.

## Configuration

Edit `.env` file to customize:
- Username
- Cluster name
- Port mappings
- Resource limits
- Namespace names

## Commands

- `make help` - Show all available commands
- `make up` - Setup and start GitOps environment
- `make down` - Stop and clean up
- `make status` - Check cluster and application status
- `make argocd-info` - Show ArgoCD access information
- `make logs` - View application logs
- `make clean` - Clean up resources
- `make fclean` - Full cleanup including cluster deletion

### Cleanup Commands

- `make cleanup-full` - Complete system cleanup (WARNING: Removes ALL clusters, Docker resources, and kubectl config)
- `make cleanup-ns-nodes` - Clean namespaces and nodes only (safer option)

## Accessing ArgoCD

After deployment, ArgoCD is directly accessible via LoadBalancer service (configured in YAML):
- **ArgoCD UI**: http://localhost:8081/ (HTTP, insecure mode enabled - automatically exposed via k3d Ingress)
- **Login**: admin
- **Password**: Retrieved via `make argocd-info`

**Note**: No port-forward needed! The service is configured as `ClusterIP` type and exposed via Ingress (Traefik) in `manifests/argocd/ingress.yaml`. k3d maps port 8081 to the ingress controller via port mapping `8081:80@loadbalancer`. Insecure mode is enabled for easy local HTTP access. Access directly at `http://localhost:8081/`.

## GitOps Workflow

1. ArgoCD monitors the Git repository (wil-playground-argocd)
2. Changes are automatically deployed
3. Self-healing and pruning enabled
4. Full audit trail in ArgoCD UI

## Development Application

The development application (wil-app) is deployed via ArgoCD from:
- **Repository**: https://github.com/oelbourki/wil-playground-argocd
- **Namespace**: dev
- **Access**: http://localhost:8888

## Differences from P1 & P2

| Feature | P1 | P2 | P3 |
|---------|----|----|-----|
| **Platform** | VirtualBox VMs | VirtualBox VM | Docker containers (K3D) |
| **Nodes** | 2 VMs | 1 VM | 1 server + 3 agents (containers) |
| **Orchestration** | Manual | Manual | GitOps (ArgoCD) |
| **Deployment** | Scripts | Scripts | Git repository |


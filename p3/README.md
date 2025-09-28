# Part 3: K3d and Argo CD

This part implements a complete Kubernetes infrastructure using K3d and Argo CD for continuous deployment.

## Overview

Part 3 sets up a local Kubernetes cluster using K3d and implements GitOps practices with Argo CD. The infrastructure automatically deploys applications from a GitHub repository and supports version switching.

## Architecture

```
┌─────────────────┐    ┌─────────────────┐    ┌─────────────────┐
│   GitHub Repo   │    │    Argo CD      │    │   K3d Cluster   │
│   (agi-iot-    │───▶│   (Controller)  │───▶│   (Local K8s)   │
│    config)      │    │                 │    │                 │
└─────────────────┘    └─────────────────┘    └─────────────────┘
                                │                       │
                                ▼                       ▼
                       ┌─────────────────┐    ┌─────────────────┐
                       │   Dev Namespace │    │  Traefik Ingress│
                       │   (Application) │    │   (Port 8888)   │
                       └─────────────────┘    └─────────────────┘
```

## Prerequisites

- Docker running on your system
- Internet connection for downloading images and tools
- At least 4GB RAM available for the cluster

## Quick Start

### Option 1: Complete Automated Setup
```bash
# Make scripts executable
chmod +x scripts/*.sh

# Run the complete setup
./scripts/main_setup.sh
```

### Option 2: Step-by-Step Setup
```bash
# 1. Install tools (Docker, K3d, kubectl, Argo CD CLI)
./scripts/install_k3d_and_tools.sh

# 2. Create K3d cluster
./scripts/create_k3d_cluster.sh

# 3. Setup Argo CD
./scripts/setup_argocd.sh
```

## What Gets Created

### K3d Cluster
- **Name**: `iot-cluster`
- **Nodes**: 1 server + 2 agents
- **Port Mappings**:
  - `8080:80` - Argo CD UI
  - `8888:8888` - Your application

### Namespaces
- **argocd**: Argo CD system components
- **dev**: Your application deployment

### Services
- **Traefik**: Ingress controller for routing
- **Argo CD**: GitOps controller
- **Your App**: Playground application (accessible at localhost:8888)

## Configuration Files

- `confs/argocd-app.yaml`: Argo CD application configuration
- `confs/deployment.yaml`: Kubernetes deployment for your app

## Access Points

- **Argo CD UI**: http://localhost:8080
  - Username: `admin`
  - Password: Generated during setup (saved to `/tmp/argocd-password.txt`)
- **Your Application**: http://localhost:8888

## Testing Version Switching

1. **Access Argo CD**: http://localhost:8080
2. **Login**: admin / (password from setup)
3. **Find your app**: Look for `agi-playground` in Applications tab
4. **Update GitHub**: Change `v1` to `v2` in your repository's `deployment.yaml`
5. **Watch sync**: Argo CD will automatically detect and apply changes
6. **Verify**: Check http://localhost:8888 for the new version

## Troubleshooting

### Common Issues

**Cluster not starting:**
```bash
# Check Docker status
docker info

# Check available resources
free -h
df -h
```

**Argo CD not accessible:**
```bash
# Check Argo CD pods
kubectl get pods -n argocd

# Check port forwarding
netstat -tlnp | grep 8080
```

**Application not syncing:**
```bash
# Check Argo CD application status
kubectl get applications -n argocd

# Check application logs
kubectl logs -n argocd deployment/argocd-server
```

### Reset Everything
```bash
# Delete cluster
k3d cluster delete iot-cluster

# Start fresh
./scripts/main_setup.sh
```

## Next Steps

- **Bonus**: Implement GitLab integration (see `../bonus/` folder)
- **Production**: Consider using external Kubernetes clusters
- **Security**: Implement RBAC and network policies
- **Monitoring**: Add Prometheus and Grafana

## Support

If you encounter issues:
1. Check the troubleshooting section above
2. Verify all prerequisites are met
3. Check script logs for error messages
4. Ensure sufficient system resources

# Bonus: GitLab Integration

This bonus part extends Part 3 by adding a local GitLab instance to the K3d cluster, enabling complete local CI/CD workflows.

## Overview

The bonus implementation adds GitLab to your local Kubernetes cluster, allowing you to:
- Host Git repositories locally
- Manage code without external dependencies
- Test complete GitOps workflows locally
- Demonstrate enterprise-grade CI/CD capabilities

## Architecture

```
┌─────────────────┐    ┌─────────────────┐    ┌─────────────────┐
│   Local GitLab  │    │    Argo CD      │    │   K3d Cluster   │
│   Repository    │───▶│   (Controller)  │───▶│   (Local K8s)   │
│   (agi-iot-    │    │                 │    │                 │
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

- Part 3 must be fully functional
- At least 6GB RAM available (GitLab is resource-intensive)
- Helm installed in your system
- Docker running with sufficient resources

## Quick Start

### Complete Bonus Setup
```bash
# Make scripts executable
chmod +x scripts/*.sh

# Run the complete bonus setup
./scripts/complete_bonus_setup.sh
```

### Step-by-Step Setup
```bash
# 1. Ensure Part 3 is working
cd ../p3
./scripts/main_setup.sh

# 2. Return to bonus and setup GitLab
cd ../bonus
./scripts/setup_gitlab.sh
```

## What Gets Created

### GitLab Instance
- **Namespace**: `gitlab`
- **Components**: GitLab, PostgreSQL, Redis, MinIO
- **Access**: Via Traefik ingress
- **Repository**: `agi-iot-config` (automatically created)

### Updated Argo CD
- **New Application**: `agi-playground-gitlab`
- **Source**: Local GitLab repository instead of GitHub
- **Sync Policy**: Automated with pruning and self-healing

## Configuration Files

- `confs/argocd-gitlab-app.yaml`: Argo CD application pointing to local GitLab
- `scripts/setup_gitlab.sh`: GitLab installation and configuration
- `scripts/complete_bonus_setup.sh`: Complete bonus infrastructure setup

## Access Points

- **GitLab**: http://gitlab.local (or the URL shown during setup)
  - Username: `root`
  - Password: Generated during setup (saved to `/tmp/gitlab-password.txt`)
- **Argo CD**: http://localhost:8080
- **Your Application**: http://localhost:8888

## Testing the Complete Workflow

### 1. Access GitLab
```bash
# Get GitLab URL and password
cat /tmp/gitlab-password.txt
# Access the URL shown during setup
```

### 2. Clone Repository
```bash
# Clone the local repository
git clone http://gitlab.local/root/agi-iot-config.git
cd agi-iot-config
```

### 3. Make Changes
```bash
# Edit deployment.yaml to change version
sed -i 's/v1/v2/g' k8s/deployment.yaml

# Commit and push
git add .
git commit -m "Update to v2"
git push origin master
```

### 4. Watch Argo CD Sync
- Access Argo CD at http://localhost:8080
- Watch your application automatically sync
- Verify the version change at http://localhost:8888

## Resource Requirements

### Minimum Requirements
- **RAM**: 6GB total
- **CPU**: 2 cores
- **Storage**: 10GB free space

### Recommended Requirements
- **RAM**: 8GB total
- **CPU**: 4 cores
- **Storage**: 20GB free space

## Troubleshooting

### Common Issues

**GitLab not starting:**
```bash
# Check GitLab pods
kubectl get pods -n gitlab

# Check resource usage
kubectl top pods -n gitlab
```

**Insufficient resources:**
```bash
# Check cluster resources
kubectl describe nodes

# Consider reducing GitLab replicas in setup_gitlab.sh
```

**Repository not accessible:**
```bash
# Check GitLab service
kubectl get svc -n gitlab

# Check ingress configuration
kubectl get ingress -n gitlab
```

### Reset GitLab
```bash
# Delete GitLab installation
helm uninstall gitlab -n gitlab

# Delete namespace
kubectl delete namespace gitlab

# Reinstall
./scripts/setup_gitlab.sh
```

## Advanced Configuration

### Customizing GitLab
Edit `scripts/setup_gitlab.sh` to modify:
- Resource limits
- Replica counts
- Storage configuration
- Ingress settings

### Adding GitLab Runners
To enable CI/CD pipelines:
1. Uncomment gitlab-runner section in setup script
2. Configure runner registration token
3. Set up pipeline configurations

### External Access
To make GitLab accessible from outside the cluster:
1. Configure proper ingress with external IP
2. Set up DNS resolution
3. Configure SSL certificates

## Performance Optimization

### Resource Tuning
- Adjust memory and CPU limits in GitLab values
- Use persistent volumes for better performance
- Configure proper resource requests

### Scaling
- Increase replica counts for high availability
- Use external databases for production use
- Implement proper backup strategies

## Security Considerations

### Access Control
- Change default root password after first login
- Create proper user accounts and groups
- Implement RBAC policies

### Network Security
- Use network policies to restrict access
- Implement proper ingress security
- Consider using HTTPS with proper certificates

## Next Steps

- **Production**: Deploy to external Kubernetes clusters
- **Monitoring**: Add Prometheus and Grafana for GitLab
- **Backup**: Implement automated backup strategies
- **CI/CD**: Create comprehensive pipeline configurations
- **Security**: Implement advanced security policies

## Support

For issues with the bonus implementation:
1. Ensure Part 3 is fully functional first
2. Check resource availability
3. Verify all prerequisites are met
4. Check script logs for detailed error messages
5. Consider reducing resource requirements if needed

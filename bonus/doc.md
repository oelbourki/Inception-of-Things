# Bonus - Complete CI/CD Pipeline with GitLab and ArgoCD

## Overview

The Bonus project builds upon P3 by adding **GitLab** to create a complete CI/CD (Continuous Integration/Continuous Deployment) pipeline. This demonstrates a full production-like DevOps workflow with Git repository, CI/CD automation, and GitOps deployment all running in a K3D cluster.

## Purpose

The goals of the Bonus project are to:
- Set up a complete CI/CD pipeline on Kubernetes
- Deploy GitLab as an internal Git repository and CI/CD platform
- Integrate GitLab with ArgoCD for GitOps
- Demonstrate end-to-end automated deployment workflow
- Show how developers can push code changes that automatically deploy

## Key Additions Over P3

| Feature | P3 | Bonus |
|---------|-----|-------|
| **Git Repository** | External (GitHub) | **Internal (GitLab)** |
| **CI/CD Platform** | None | **GitLab CI** |
| **Pipeline** | Simple GitOps | **Full CI/CD + GitOps** |
| **Services** | ArgoCD, Demo App | **+ GitLab** |
| **Complexity** | Medium | **High** |
| **Port Forwarding** | Minimal | **Multiple services** |
| **Access Points** | 2 (ArgoCD, App) | **4+ (GitLab, ArgoCD, Apps)** |

## Architecture

```
┌──────────────────────────────────────────────────────────────────┐
│                   Host Machine (Linux/WSL2)                      │
│                                                                  │
│  ┌────────────────────────────────────────────────────────────┐ │
│  │                    Docker Engine                           │ │
│  │                                                            │ │
│  │  ┌──────────────┐  ┌──────────────┐  ┌──────────────┐   │ │
│  │  │ K3s Server   │  │ K3s Agent 1  │  │ K3s Agent 2  │   │ │
│  │  │ (Container)  │  │ (Container)  │  │ (Container)  │ ...│ │
│  │  └──────────────┘  └──────────────┘  └──────────────┘   │ │
│  │                                                            │ │
│  │         K3D Cluster: 1 server + 3 agents                  │ │
│  │                                                            │ │
│  │  ┌──────────────────────────────────────────────────────┐ │ │
│  │  │    GitLab (gitlab namespace)                         │ │ │
│  │  │  - Git repository                                    │ │ │
│  │  │  - CI/CD pipelines                                   │ │ │
│  │  │  - Container registry                                │ │ │
│  │  │  - Persistent storage                                │ │ │
│  │  │  📦 Port 8081 → GitLab UI                            │ │ │
│  │  └──────────────────────────────────────────────────────┘ │ │
│  │                           ↕ (Git push/CI)                 │ │
│  │  ┌──────────────────────────────────────────────────────┐ │ │
│  │  │    ArgoCD (argocd namespace)                         │ │ │
│  │  │  - Monitors GitLab repositories                      │ │ │
│  │  │  - Syncs manifests to cluster                        │ │ │
│  │  │  - Self-healing & rollback                           │ │ │
│  │  │  📦 Port 8080 → ArgoCD UI                            │ │ │
│  │  └──────────────────────────────────────────────────────┘ │ │
│  │                           ↕ (GitOps sync)                 │ │
│  │  ┌──────────────────────────────────────────────────────┐ │ │
│  │  │    Applications (dev, simple-game, etc.)             │ │ │
│  │  │  - Deployed by ArgoCD from GitLab                    │ │ │
│  │  │  - Automatically updated on Git changes              │ │ │
│  │  │  - Multiple applications in different namespaces     │ │ │
│  │  │  📦 Ports 8082, 8084, ... → Applications             │ │ │
│  │  └──────────────────────────────────────────────────────┘ │ │
│  └────────────────────────────────────────────────────────────┘ │
│                                                                  │
│  Access via localhost:                                          │
│  - GitLab:  http://localhost:8081/gitlab                       │
│  - ArgoCD:  https://localhost:8080                             │
│  - Apps:    http://localhost:8082, 8084, ...                   │
└──────────────────────────────────────────────────────────────────┘
```

## Complete CI/CD Workflow

```
Developer                   GitLab                    GitLab CI          ArgoCD               Kubernetes
    │                          │                          │                 │                       │
    ├─(1)─Edit code──────────►│                          │                 │                       │
    │                          │                          │                 │                       │
    ├─(2)─Git commit & push───►│                          │                 │                       │
    │                          │                          │                 │                       │
    │                          ├─(3)─Trigger CI pipeline─►│                 │                       │
    │                          │                          │                 │                       │
    │                          │                          ├─(4)─Build image─►│                       │
    │                          │                          │                 │                       │
    │                          │                          ├─(5)─Run tests───►│                       │
    │                          │                          │                 │                       │
    │                          │                          ├─(6)─Push to registry                     │
    │                          │                          │                 │                       │
    │                          │◄─(7)─Update manifests────┤                 │                       │
    │                          │                          │                 │                       │
    │                          │                          │  (8)─ArgoCD polls│                       │
    │                          ├──────────────────────────────────────────►│                       │
    │                          │                          │                 │                       │
    │                          │                          │                 ├─(9)─Detect changes───►│
    │                          │                          │                 │                       │
    │                          │                          │                 ├─(10)─Apply manifests─►│
    │                          │                          │                 │                       │
    │                          │                          │                 │◄─(11)─Status─────────┤
    │                          │                          │                 │                       │
    │◄─(12)─View deployment────┼──────────────────────────────────────────┤                       │
```

**Steps**:
1. Developer edits application code
2. Commits and pushes to GitLab
3. GitLab CI pipeline triggered automatically
4. CI builds Docker image
5. CI runs tests
6. CI pushes image to registry
7. CI updates Kubernetes manifests with new image tag
8. ArgoCD polls GitLab repository
9. ArgoCD detects manifest changes
10. ArgoCD applies changes to cluster
11. Kubernetes reports status
12. Developer views deployment in ArgoCD/GitLab

## Project Structure

```
bonus/
├── Makefile                    # Enhanced automation
├── setup.sh                    # Initial setup with GitLab
├── start-ports.sh              # Port forwarding management ⭐
├── scripts/
│   ├── prerequisities.sh       # Install tools
│   ├── k3d.sh                  # Create K3D cluster
│   ├── argocd.sh               # Install ArgoCD
│   ├── gitlab.sh               # Install GitLab ⭐
│   └── dev.sh                  # Deploy applications
├── manifests/
│   ├── argocd/
│   │   ├── namespace.yaml
│   │   ├── resource.yaml
│   │   └── ingress.yaml
│   ├── gitlab/                 # GitLab manifests ⭐
│   │   ├── namespace.yaml
│   │   ├── volume.yaml         # Persistent storage
│   │   ├── deployment.yaml     # GitLab deployment
│   │   ├── service.yaml        # GitLab service
│   │   └── ingress.yaml        # GitLab Ingress
│   └── dev/
│       ├── namespace.yaml
│       ├── app.yaml            # ArgoCD Application
│       └── ingress.yaml
├── shared/                     # Kubeconfig storage
├── .gitlab_password            # GitLab admin password (generated)
└── README.md
```

⭐ = New/Enhanced compared to P3

## Configuration

### .env File

```bash
USERNAME=oel-bour
CLUSTER_NAME=oel-bour
K3D_PORT=80:80
K3D_SERVERS=1
K3D_AGENTS=3
ARGOCD_NAMESPACE=argocd
GITLAB_NAMESPACE=gitlab          # New: GitLab namespace
DEV_NAMESPACE=dev
REPO_NAME=oel-bour
GITHUB_USERNAME=oelbourki
GITLAB_URL=http://localhost/gitlab/  # New: Internal GitLab URL
```

## GitLab Integration

### GitLab Components

1. **Git Repository**
   - Internal Git hosting
   - Version control for code and manifests
   - Alternative to GitHub/GitLab.com

2. **CI/CD Pipelines**
   - Automated testing
   - Docker image building
   - Manifest generation
   - Deploy automation

3. **Container Registry**
   - Store Docker images
   - Private image hosting
   - Used by Kubernetes deployments

4. **Web Interface**
   - Code browsing
   - Pipeline monitoring
   - Issue tracking
   - Merge requests

### GitLab Resources

**Persistent Volume**: 
- Stores Git data
- Preserves across pod restarts
- Uses K8s PersistentVolumeClaim

**Deployment**:
- Single GitLab pod
- Runs GitLab CE (Community Edition)
- Configured for Kubernetes environment

**Service**:
- ClusterIP service
- Exposes GitLab internally
- Port 80 for HTTP

**Ingress**:
- Path: `/gitlab`
- External access via localhost

## Port Forwarding Management

### start-ports.sh Script

The bonus includes a dedicated script to manage multiple port forwards:

```bash
./start-ports.sh
```

**Forwards**:
- Port 8081 → GitLab UI
- Port 8080 → ArgoCD UI
- Port 8082 → Playground App
- Port 8084 → Simple Game App

**Features**:
- Automatically starts all forwards
- Kills existing forwards before starting
- Verifies services are accessible
- Background processes for continuous forwarding

### Why Port Forwarding?

In a real environment, you'd use:
- **LoadBalancer**: Cloud provider load balancer
- **NodePort**: Direct node access
- **Ingress**: Production Ingress controller

For local K3D:
- **Port forwarding**: Simple localhost access
- No external IP configuration needed
- Works across all platforms
- Easy to start/stop

## Usage

### Quick Start

```bash
# Initial setup
./setup.sh

# Start complete pipeline
make up

# Get service credentials
make services-info

# Access services:
# GitLab:  http://localhost:8081/gitlab
# ArgoCD:  https://localhost:8080
# Apps:    http://localhost:8082, 8084
```

### Service Access

```bash
# Get all credentials and URLs
make services-info

# Output:
# ArgoCD:
#   URL: http://localhost/argocd
#   Username: admin
#   Password: <random>
#
# GitLab:
#   URL: http://localhost/gitlab
#   Username: root
#   Password: <random>
#
# Development App:
#   URL: http://localhost (via ArgoCD)
```

### Management Commands

```bash
# Show pipeline status
make status

# View logs from all services
make logs

# Start port forwarding (if stopped)
make start-ports

# Stop port forwarding
make stop-ports

# Restart everything
make fclean
make up
```

### Development Workflow

```bash
# 1. Access GitLab
open http://localhost:8081/gitlab

# 2. Login with root/<password from services-info>

# 3. Create/clone repository

# 4. Make code changes

# 5. Git push to GitLab

# 6. GitLab CI pipeline runs automatically

# 7. ArgoCD detects changes and syncs

# 8. View deployment in ArgoCD UI
open https://localhost:8080

# 9. Access deployed application
open http://localhost:8082
```

## CI/CD Pipeline Example

### .gitlab-ci.yml

```yaml
stages:
  - build
  - test
  - deploy

build:
  stage: build
  script:
    - docker build -t myapp:$CI_COMMIT_SHA .
    - docker push myapp:$CI_COMMIT_SHA

test:
  stage: test
  script:
    - pytest tests/

deploy:
  stage: deploy
  script:
    - sed -i "s/image:.*/image: myapp:$CI_COMMIT_SHA/" k8s/deployment.yaml
    - git add k8s/deployment.yaml
    - git commit -m "Update image to $CI_COMMIT_SHA"
    - git push
```

**Flow**:
1. Build Docker image
2. Run tests
3. Update manifest with new image tag
4. Push manifest change
5. ArgoCD syncs new manifest
6. Kubernetes rolls out new version

## Advantages of Internal GitLab

### vs External (GitHub)

**Pros**:
- No external dependencies
- Full control
- Private by default
- Integrated CI/CD
- Container registry included
- Works offline

**Cons**:
- Resource intensive (~1GB RAM)
- Slower startup
- Single point of failure
- Manual backup needed
- Limited compared to GitLab.com

### Use Cases

**Good for**:
- Learning CI/CD
- Air-gapped environments
- Private projects
- Custom workflows
- Enterprise requirements

**Not ideal for**:
- Limited resources
- Quick prototypes
- Public projects
- Team collaboration (use cloud)

## Resource Requirements

### Minimum

- **RAM**: 4GB (GitLab alone needs ~1GB)
- **CPU**: 4 cores
- **Disk**: 10GB

### Recommended

- **RAM**: 8GB+
- **CPU**: 6+ cores
- **Disk**: 20GB+

### Breakdown

```
K3D Server:        500MB
K3D Agents (3):    300MB each
GitLab:            1GB
ArgoCD:            300MB
Applications:      200MB
Total:             ~3GB minimum
```

## Troubleshooting

### GitLab Not Starting

```bash
# Check pod status
kubectl get pods -n gitlab

# Describe pod
kubectl describe pod <gitlab-pod> -n gitlab

# Check logs
kubectl logs <gitlab-pod> -n gitlab

# Common issues:
# - Insufficient memory
# - Volume mount issues
# - Ingress conflicts
```

### GitLab Service Not Accessible

```bash
# Check service
kubectl get svc -n gitlab

# Check Ingress
kubectl get ingress -n gitlab

# Test internal access
kubectl port-forward svc/gitlab-service -n gitlab 9999:80
curl http://localhost:9999
```

### Port Forwarding Issues

```bash
# Stop all existing forwards
pkill -f "kubectl port-forward"

# Restart port forwarding
./start-ports.sh

# Check if ports are in use
lsof -i :8081
lsof -i :8080
```

### Pipeline Not Triggering

```bash
# Check GitLab CI/CD settings
# Ensure .gitlab-ci.yml exists in repo

# Check GitLab runner
# Bonus may not include runner - use GitLab.com runners or add one

# Verify webhook configuration
# Check GitLab → Settings → Webhooks
```

## Best Practices

1. **Resource Management**: Monitor memory/CPU usage
2. **Persistent Storage**: Back up GitLab data regularly
3. **Access Control**: Change default passwords immediately
4. **Network Policies**: Implement for production
5. **CI/CD Security**: Use secrets for sensitive data
6. **ArgoCD Integration**: Use Git tags for releases
7. **Monitoring**: Add Prometheus/Grafana
8. **Logging**: Centralize with EFK stack

## Learning Outcomes

After completing the Bonus project, you'll understand:
- **Full CI/CD pipeline** setup and operation
- **GitLab** installation and configuration in Kubernetes
- **CI/CD integration** with GitOps (GitLab → ArgoCD)
- **Port forwarding** for local development
- **Persistent storage** in Kubernetes
- **Multi-service orchestration** and dependencies
- **End-to-end automation** from code to deployment
- **Complete DevOps workflow** in practice

## Comparison with P3

| Aspect | P3 | Bonus |
|--------|-----|-------|
| **Complexity** | Medium | High |
| **Services** | 2 (ArgoCD, App) | 4+ (+ GitLab) |
| **Git** | External | Internal |
| **CI/CD** | None | Full pipeline |
| **Resources** | ~1GB RAM | ~3GB RAM |
| **Setup Time** | 5 minutes | 15+ minutes |
| **Production-like** | Partial | Very close |
| **Learning Curve** | Medium | Steep |

## Next Steps

After the Bonus project, explore:
- **GitLab Runners**: Add CI/CD runners
- **Helm Charts**: Package applications
- **Monitoring**: Prometheus + Grafana
- **Logging**: EFK/ELK stack
- **Service Mesh**: Istio or Linkerd
- **Multi-cluster**: Deploy across clusters
- **Progressive Delivery**: Canary/Blue-Green
- **Security**: Vault, Sealed Secrets
- **Observability**: Tracing with Jaeger

## References

- [GitLab Kubernetes Integration](https://docs.gitlab.com/ee/user/project/clusters/add_existing_cluster.html)
- [GitLab CI/CD](https://docs.gitlab.com/ee/ci/)
- [ArgoCD with GitLab](https://argo-cd.readthedocs.io/en/stable/user-guide/private-repositories/)
- [K3D Multi-Service Setup](https://k3d.io/v5.0.0/usage/guides/)
- [Kubernetes Persistent Volumes](https://kubernetes.io/docs/concepts/storage/persistent-volumes/)


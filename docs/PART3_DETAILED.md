# Part 3: K3d and ArgoCD - Detailed Documentation

## Overview

Part 3 introduces GitOps principles using K3D (lightweight Kubernetes) and ArgoCD for continuous deployment. This part demonstrates modern DevOps practices, declarative configuration management, and automated application deployment workflows.

## Architecture

```
┌─────────────────────────────────────────────────────────────┐
│                    Host Machine                            │
│  ┌─────────────────────────────────────────────────────┐    │
│  │                K3D Cluster                         │    │
│  │  ┌─────────────────┐    ┌─────────────────┐        │    │
│  │  │   Server Node   │    │  Agent Nodes    │        │    │
│  │  │   (K3s Master)  │◄──►│  (K3s Agents)   │        │    │
│  │  └─────────────────┘    └─────────────────┘        │    │
│  │           │                       │                │    │
│  │  ┌────────▼────────┐    ┌────────▼────────┐        │    │
│  │  │   ArgoCD        │    │   Demo App      │        │    │
│  │  │  (GitOps)       │    │  (Managed)      │        │    │
│  │  └────────┬────────┘    └─────────────────┘        │    │
│  └───────────┼─────────────────────────────────────────┘    │
└──────────────┼─────────────────────────────────────────────┘
               │
    ┌──────────▼──────────┐
    │   GitHub Repo       │
    │  (Source of Truth)  │
    └─────────────────────┘
```

## Key Concepts

### 1. K3D vs K3s
- **K3s**: Lightweight Kubernetes for production
- **K3D**: K3s in Docker for local development
- **Benefits**: Faster setup, easier cleanup, local development

### 2. GitOps Principles
- **Declarative**: Desired state in Git
- **Automated**: Continuous synchronization
- **Self-healing**: Automatic recovery
- **Auditable**: Complete change history

### 3. ArgoCD Features
- **GitOps**: Git as source of truth
- **Multi-cluster**: Manage multiple clusters
- **RBAC**: Role-based access control
- **Web UI**: Visual management interface

## File Structure Analysis

### 1. K3D Setup Script (`scripts/k3d.sh`)

**Purpose**: Creates and configures K3D cluster

#### Environment Loading
```bash
# Load environment variables
if [ -f .env ]; then
    source .env
fi

# Default values
USERNAME=${USERNAME:-$(whoami)}
CLUSTER_NAME=${CLUSTER_NAME:-$USERNAME}
K3D_PORT=${K3D_PORT:-80:80}
K3D_SERVERS=${K3D_SERVERS:-1}
K3D_AGENTS=${K3D_AGENTS:-3}
```

**Why Important**:
- Configurable cluster parameters
- Sensible defaults
- Environment-specific settings
- Follows 12-factor app principles

#### Cluster Creation
```bash
if k3d cluster create "$CLUSTER_NAME" \
    --port "$K3D_PORT" \
    --servers "$K3D_SERVERS" \
    --agents "$K3D_AGENTS"; then
    log_success "K3D cluster created successfully"
else
    log_error "Cluster creation failed! Check if Docker is running and k3d is installed"
    exit 1
fi
```

**Configuration Explanation**:
- `--port "$K3D_PORT"`: Maps host port 80 to cluster port 80
- `--servers "$K3D_SERVERS"`: Number of master nodes (1)
- `--agents "$K3D_AGENTS"`: Number of worker nodes (3)

**Why Important**:
- Port mapping enables external access
- Multi-agent setup for load balancing
- Error handling for common issues

#### Kubeconfig Management
```bash
# Export kubeconfig
log_info "Configuring kubectl..."
export KUBECONFIG="$(k3d kubeconfig write "$CLUSTER_NAME")"

# Save kubeconfig to shared directory
mkdir -p shared
cp "$(k3d kubeconfig write "$CLUSTER_NAME")" shared/kubeconfig
log_success "Kubeconfig saved to shared/kubeconfig"
```

**Why Important**:
- Configures kubectl for cluster access
- Saves configuration for persistence
- Enables cluster management

### 2. ArgoCD Installation Script (`scripts/argocd.sh`)

**Purpose**: Installs and configures ArgoCD for GitOps

#### Namespace Creation
```bash
# Create ArgoCD namespace
log_info "Creating ArgoCD namespace..."
kubectl apply -f ./manifests/argocd/namespace.yaml
log_success "Namespace created"
```

**Why Important**:
- Isolates ArgoCD resources
- Follows Kubernetes best practices
- Enables resource management

#### Resource Installation
```bash
# Install ArgoCD resources
log_info "Installing ArgoCD resources..."
kubectl apply -n "$ARGOCD_NAMESPACE" -f ./manifests/argocd/resource.yaml > /dev/null
log_success "ArgoCD resources installed"
```

**Why Important**:
- Installs all ArgoCD components
- Uses official ArgoCD manifests
- Provides complete GitOps platform

#### Pod Readiness Check
```bash
# Wait for ArgoCD pods to be running
log_info "Waiting for ArgoCD pods to be ready..."
expected_pods=7
running_pods=0
timeout=300
elapsed=0

while [ $elapsed -lt $timeout ]; do
    running_pods=$(kubectl get pods -n "$ARGOCD_NAMESPACE" --field-selector=status.phase=Running 2>/dev/null | grep -c "argocd" || echo "0")
    # Remove any whitespace/newlines
    running_pods=$(echo "$running_pods" | tr -d '\n\r' | xargs)
    
    if [ "$running_pods" -eq "$expected_pods" ]; then
        log_success "All ArgoCD pods are running ($running_pods/$expected_pods)"
        break
    else
        log_progress "Waiting for pods... ($running_pods/$expected_pods) - ${elapsed}s"
        sleep 5
        elapsed=$((elapsed + 5))
    fi
done
```

**Why Important**:
- Ensures all components are ready
- Prevents race conditions
- Provides progress feedback
- Implements timeout protection

#### Credential Retrieval
```bash
# Retrieve admin password
log_info "Retrieving ArgoCD admin credentials..."
password=$(kubectl -n "$ARGOCD_NAMESPACE" get secret argocd-initial-admin-secret -o jsonpath="{.data.password}" 2>/dev/null | base64 -d 2>/dev/null || echo "")

if [ -n "$password" ]; then
    log_success "ArgoCD credentials retrieved"
    echo ""
    echo "=========================================="
    echo "ArgoCD Access Information:"
    echo "URL: http://localhost/argocd"
    echo "Username: admin"
    echo "Password: $password"
    echo "=========================================="
    echo ""
else
    log_warning "Could not retrieve ArgoCD password"
    log_info "You can get it manually with:"
    log_info "kubectl -n $ARGOCD_NAMESPACE get secret argocd-initial-admin-secret -o jsonpath='{.data.password}' | base64 -d"
fi
```

**Why Important**:
- Provides access credentials
- Enables immediate usage
- Shows manual fallback
- Improves user experience

### 3. Development Application Script (`scripts/dev.sh`)

**Purpose**: Deploys demo application via ArgoCD

#### ArgoCD Application Deployment
```bash
# Deploy ArgoCD application (pointing to local demo repo)
log_info "Deploying ArgoCD application for GitOps..."
kubectl apply -n "$ARGOCD_NAMESPACE" -f ./manifests/dev/app.yaml > /dev/null
log_success "ArgoCD application deployed"
```

**Why Important**:
- Creates ArgoCD application resource
- Points to Git repository
- Enables GitOps workflow

#### Sync Status Monitoring
```bash
# Wait for application to be synced
log_info "Waiting for application to be synced by ArgoCD..."
timeout=300
elapsed=0

while [ $elapsed -lt $timeout ]; do
    sync_status=$(kubectl get application demo-app -n "$ARGOCD_NAMESPACE" -o jsonpath='{.status.sync.status}' 2>/dev/null || echo "Unknown")
    
    if [ "$sync_status" = "Synced" ]; then
        log_success "Application is synced and ready"
        break
    elif [ "$sync_status" = "OutOfSync" ]; then
        log_warning "Application is out of sync, waiting for ArgoCD to sync..."
    else
        log_progress "Application status: $sync_status, waiting..."
    fi
    
    sleep 10
    elapsed=$((elapsed + 10))
done
```

**Why Important**:
- Monitors GitOps synchronization
- Provides status feedback
- Implements timeout protection
- Handles different sync states

## ArgoCD Application Configuration

### Application Resource (`manifests/dev/app.yaml`)

```yaml
apiVersion: argoproj.io/v1alpha1
kind: Application
metadata:
  name: demo-app
  namespace: argocd
  labels:
    app.kubernetes.io/name: demo-app
    app.kubernetes.io/version: "1.0.0"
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
    - PrunePropagationPolicy=foreground
    - PruneLast=true
  revisionHistoryLimit: 10
```

### Configuration Analysis

#### Source Configuration
```yaml
source:
  repoURL: https://github.com/oelbourki/demo-argocd-repo
  targetRevision: HEAD
  path: manifests
```

**Why Important**:
- Points to Git repository
- Uses HEAD (latest commit)
- Specifies manifest path
- Enables GitOps workflow

#### Destination Configuration
```yaml
destination:
  server: https://kubernetes.default.svc
  namespace: demo
```

**Why Important**:
- Targets current cluster
- Creates dedicated namespace
- Enables resource isolation

#### Sync Policy
```yaml
syncPolicy:
  automated:
    selfHeal: true
    prune: true
  syncOptions:
  - CreateNamespace=true
  - PrunePropagationPolicy=foreground
  - PruneLast=true
  revisionHistoryLimit: 10
```

**Configuration Explanation**:
- `selfHeal: true`: Automatically fixes drift
- `prune: true`: Removes deleted resources
- `CreateNamespace=true`: Creates namespace if missing
- `PrunePropagationPolicy=foreground`: Waits for deletion
- `PruneLast=true`: Deletes resources last
- `revisionHistoryLimit: 10`: Keeps 10 revisions

**Why Important**:
- Enables full GitOps automation
- Provides self-healing capabilities
- Maintains resource consistency
- Enables rollback functionality

## GitOps Workflow

### 1. Repository Structure
```
demo-argocd-repo/
├── manifests/
│   ├── namespace.yaml
│   ├── deployment.yaml
│   ├── service.yaml
│   └── ingress.yaml
└── README.md
```

**Why Important**:
- Organized manifest structure
- Clear separation of concerns
- Easy to navigate and maintain

### 2. Continuous Deployment Process
1. **Code Change**: Developer pushes to Git
2. **ArgoCD Detection**: ArgoCD detects changes
3. **Sync Process**: ArgoCD syncs changes
4. **Resource Update**: Kubernetes resources updated
5. **Health Check**: ArgoCD verifies health

### 3. Self-Healing Process
1. **Drift Detection**: ArgoCD detects configuration drift
2. **Automatic Sync**: ArgoCD syncs to desired state
3. **Resource Update**: Kubernetes resources updated
4. **Health Verification**: ArgoCD verifies health

## Ingress Configuration

### ArgoCD Ingress (`manifests/argocd/ingress.yaml`)

**Purpose**: Provides external access to ArgoCD UI

**Key Features**:
- Host-based routing
- SSL termination
- Path-based routing
- External access

**Why Important**:
- Enables web UI access
- Provides secure access
- Follows Kubernetes patterns
- Enables external management

## Demo Application Features

### 1. Multi-Tier Architecture
- **Frontend**: Nginx web server
- **Backend**: API service
- **Database**: PostgreSQL
- **Ingress**: External access

### 2. GitOps Features Demonstrated
- **Declarative Configuration**: All config in Git
- **Self-Healing**: Automatic recovery
- **Rolling Updates**: Zero-downtime updates
- **Configuration Management**: Centralized config
- **Service Discovery**: Automatic service discovery
- **Persistent Storage**: Database persistence
- **Health Checks**: Application monitoring

### 3. Production-Ready Features
- **Resource Limits**: CPU and memory limits
- **Health Checks**: Liveness and readiness probes
- **Persistent Storage**: Database persistence
- **Service Mesh**: Service communication
- **Monitoring**: Health monitoring

## Usage Workflow

### 1. Initial Setup
```bash
cd p3
make up
```

**What Happens**:
1. Creates K3D cluster
2. Installs ArgoCD
3. Deploys demo application
4. Configures ingress
5. Starts port forwarding

### 2. Accessing Services
```bash
# ArgoCD UI
open http://localhost/argocd

# Demo Application
open http://localhost
```

### 3. GitOps Operations
```bash
# Check application status
kubectl get applications -n argocd

# Check sync status
kubectl get application demo-app -n argocd -o yaml

# Force sync
kubectl patch application demo-app -n argocd --type merge -p '{"operation":{"sync":{"syncStrategy":{"force":true}}}}'
```

### 4. Monitoring and Debugging
```bash
# Check ArgoCD logs
kubectl logs -n argocd -l app.kubernetes.io/name=argocd-server

# Check application logs
kubectl logs -n demo -l app=demo-app

# Check resource status
kubectl get all -n demo
```

## Troubleshooting

### Common Issues

#### 1. K3D Cluster Creation Failures
**Symptoms**: Cluster creation fails
**Causes**:
- Docker not running
- Insufficient resources
- Port conflicts

**Solutions**:
```bash
# Check Docker status
docker ps

# Check available resources
docker system df

# Check port usage
netstat -tulpn | grep :80
```

#### 2. ArgoCD Installation Issues
**Symptoms**: ArgoCD pods not starting
**Causes**:
- Resource constraints
- Network issues
- Configuration errors

**Solutions**:
```bash
# Check pod status
kubectl get pods -n argocd

# Check events
kubectl get events -n argocd

# Check logs
kubectl logs -n argocd -l app.kubernetes.io/name=argocd-server
```

#### 3. Application Sync Issues
**Symptoms**: Application not syncing
**Causes**:
- Repository access issues
- Configuration errors
- Resource conflicts

**Solutions**:
```bash
# Check application status
kubectl get application demo-app -n argocd -o yaml

# Check sync status
kubectl describe application demo-app -n argocd

# Force sync
kubectl patch application demo-app -n argocd --type merge -p '{"operation":{"sync":{"syncStrategy":{"force":true}}}}'
```

## Performance Considerations

### 1. Resource Allocation
- **K3D Cluster**: 1 server + 3 agents
- **ArgoCD**: 7 pods running
- **Demo App**: Multi-tier application

### 2. Scaling Strategies
- **Horizontal**: Add more agents
- **Vertical**: Increase resource limits
- **Auto-scaling**: HPA (not implemented)

### 3. Storage Considerations
- **Persistent Volumes**: Database storage
- **ConfigMaps**: Configuration storage
- **Secrets**: Credential storage

## Security Considerations

### 1. Network Security
- **Ingress**: External access control
- **Network Policies**: Pod communication
- **TLS**: Encrypted communication

### 2. Access Control
- **RBAC**: Role-based access
- **Service Accounts**: Pod authentication
- **Secrets**: Credential management

### 3. GitOps Security
- **Repository Access**: Secure Git access
- **Secret Management**: Encrypted secrets
- **Audit Trail**: Complete change history

## Best Practices Demonstrated

### 1. GitOps Principles
- **Declarative**: All config in Git
- **Automated**: Continuous synchronization
- **Self-healing**: Automatic recovery
- **Auditable**: Complete change history

### 2. Kubernetes Patterns
- **Namespaces**: Resource isolation
- **Labels**: Resource identification
- **Selectors**: Resource selection
- **Controllers**: Automated management

### 3. DevOps Practices
- **Infrastructure as Code**: All config in code
- **Continuous Deployment**: Automated deployment
- **Monitoring**: Health monitoring
- **Documentation**: Comprehensive docs

## Next Steps

After completing Part 3, you should have:
- Understanding of GitOps principles
- Experience with ArgoCD
- Knowledge of K3D
- Foundation for Bonus (GitLab integration)

The GitOps environment is now ready for advanced CI/CD features in the Bonus part.


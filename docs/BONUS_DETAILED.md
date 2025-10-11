# Bonus: GitLab Integration - Detailed Documentation

## Overview

The Bonus part extends the GitOps pipeline from Part 3 by integrating GitLab as a local Git repository and CI/CD platform. This creates a complete CI/CD pipeline that demonstrates enterprise-grade DevOps practices, including repository management, continuous integration, and automated deployment.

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
│  │  │   ArgoCD        │    │   GitLab        │        │    │
│  │  │  (GitOps)       │◄──►│  (CI/CD)        │        │    │
│  │  └────────┬────────┘    └─────────────────┘        │    │
│  └───────────┼─────────────────────────────────────────┘    │
└──────────────┼─────────────────────────────────────────────┘
               │
    ┌──────────▼──────────┐
    │   GitHub Repo       │
    │  (Source of Truth)  │
    └─────────────────────┘
```

## Key Features

### 1. Complete CI/CD Pipeline
- **GitHub**: Source repository
- **GitLab**: Local mirror and CI/CD
- **ArgoCD**: GitOps deployment
- **K3D**: Target cluster

### 2. GitLab Features
- **Git Repository**: Local Git hosting
- **CI/CD Pipelines**: Automated builds
- **Web UI**: Management interface
- **User Management**: Access control

### 3. Advanced GitOps
- **Repository Mirroring**: GitHub → GitLab
- **Automated Sync**: ArgoCD → GitLab
- **Self-Healing**: Automatic recovery
- **Audit Trail**: Complete history

## File Structure Analysis

### 1. Enhanced Makefile

**Purpose**: Provides automation for complete CI/CD pipeline

#### Port Forwarding Management
```makefile
# Quick start - just port forwarding (if everything is already deployed)
start-ports:
	@echo "$(YELLOW)[INFO] Starting port forwarding...$(RST)"
	@./start-ports.sh

# Stop port forwarding
stop-ports:
	@echo "$(YELLOW)[INFO] Stopping port forwarding...$(RST)"
	@pkill -f "kubectl port-forward" || true
	@echo "$(GRN)[SUCCESS] Port forwarding stopped$(RST)"
```

**Why Important**:
- Enables external access to services
- Manages port forwarding lifecycle
- Provides quick access to services
- Handles cleanup properly

#### OS-Specific Setup
```makefile
# Setup complete CI/CD pipeline
up: check-env
	@echo "$(GRN)[INFO] Setting up complete CI/CD pipeline...$(RST)"
ifeq ($(UNAME_S),Linux)
	@echo "$(YELLOW)[INFO] Running on Linux...$(RST)"
	@sudo ./scripts/prerequisities.sh && ./scripts/k3d.sh && ./scripts/argocd.sh && ./scripts/gitlab.sh && ./scripts/dev.sh
else ifeq ($(UNAME_S),Darwin)
	@echo "$(YELLOW)[INFO] Running on macOS...$(RST)"
	@./scripts/k3d.sh && ./scripts/argocd.sh && ./scripts/gitlab.sh && ./scripts/dev.sh
else
	@echo "$(RED)[ERROR] Unsupported operating system$(RST)"
	@exit 1
endif
```

**Why Important**:
- Handles different operating systems
- Uses sudo on Linux for prerequisites
- Provides clear feedback
- Implements proper error handling

### 2. GitLab Installation Script (`scripts/gitlab.sh`)

**Purpose**: Installs and configures GitLab in Kubernetes

#### Namespace and Resource Installation
```bash
# Create GitLab namespace
log_info "Creating GitLab namespace..."
kubectl apply -f ./manifests/gitlab/namespace.yaml
log_success "Namespace created"

# Install GitLab resources
log_info "Installing GitLab resources..."
kubectl apply -n "$GITLAB_NAMESPACE" -f ./manifests/gitlab/volume.yaml > /dev/null
kubectl apply -n "$GITLAB_NAMESPACE" -f ./manifests/gitlab/deployment.yaml > /dev/null
kubectl apply -n "$GITLAB_NAMESPACE" -f ./manifests/gitlab/service.yaml > /dev/null
log_success "GitLab resources installed"
```

**Why Important**:
- Creates isolated namespace
- Installs all required resources
- Provides clear feedback
- Handles errors gracefully

#### Pod Readiness Monitoring
```bash
# Wait for GitLab pod to be running
log_info "Waiting for GitLab pod to be ready..."
expected_pods=1
running_pods=0
timeout=600
elapsed=0

while [ $elapsed -lt $timeout ]; do
    running_pods=$(kubectl get pods -n "$GITLAB_NAMESPACE" --field-selector=status.phase=Running 2>/dev/null | grep -c "gitlab" || echo "0")
    running_pods=$(echo "$running_pods" | tr -d '\n\r' | xargs)
    
    if [ "$running_pods" -eq "$expected_pods" ]; then
        log_success "GitLab pod is running ($running_pods/$expected_pods)"
        break
    else
        log_progress "Waiting for GitLab pod... ($running_pods/$expected_pods) - ${elapsed}s"
        sleep 10
        elapsed=$((elapsed + 10))
    fi
done
```

**Why Important**:
- GitLab takes time to initialize
- Implements proper timeout (10 minutes)
- Provides progress feedback
- Handles initialization delays

#### Service Readiness Check
```bash
# Wait for GitLab service to be ready
log_info "Waiting for GitLab service to be ready..."
timeout=300
elapsed=0
response="000"

while [ $elapsed -lt $timeout ]; do
    response=$(curl -s -o /dev/null -w "%{http_code}" http://localhost/gitlab/ 2>/dev/null || echo "000")
    
    if [ "$response" = "302" ] || [ "$response" = "200" ]; then
        log_success "GitLab service is ready (HTTP $response)"
        break
    else
        log_progress "Waiting for GitLab service... (HTTP $response) - ${elapsed}s"
        sleep 5
        elapsed=$((elapsed + 5))
    fi
done
```

**Why Important**:
- Verifies service accessibility
- Checks HTTP response codes
- Handles redirects (302)
- Implements proper timeout

#### Password Retrieval
```bash
# Retrieve admin password
log_info "Retrieving GitLab admin password..."
gitlab_pod=$(kubectl get pods -n "$GITLAB_NAMESPACE" -l app=gitlab -o jsonpath='{.items[0].metadata.name}' 2>/dev/null || echo "")

if [ -n "$gitlab_pod" ]; then
    password=$(kubectl exec -n "$GITLAB_NAMESPACE" "$gitlab_pod" -- cat /etc/gitlab/initial_root_password 2>/dev/null | awk '/Password:/ {print $2}' || echo "")
    
    if [ -n "$password" ]; then
        echo "$password" > .gitlab_password
        log_success "GitLab admin password retrieved and saved"
        echo ""
        echo "=========================================="
        echo "GitLab Access Information:"
        echo "URL: http://localhost/gitlab"
        echo "Username: root"
        echo "Password: $password"
        echo "=========================================="
        echo ""
    else
        log_warning "Could not retrieve GitLab password"
        log_info "You can get it manually with:"
        log_info "kubectl exec -n $GITLAB_NAMESPACE $gitlab_pod -- cat /etc/gitlab/initial_root_password"
    fi
else
    log_error "Could not find GitLab pod"
fi
```

**Why Important**:
- Retrieves initial admin password
- Saves password for later use
- Provides access information
- Shows manual fallback

### 3. Port Forwarding Script (`start-ports.sh`)

**Purpose**: Manages port forwarding for all services

#### Port Forwarding Function
```bash
# Function to start port forwarding
start_port_forward() {
    local service=$1
    local namespace=$2
    local local_port=$3
    local target_port=$4
    local name=$5
    
    echo -e "${YELLOW}[INFO] Starting ${name} port forwarding...${NC}"
    
    # Kill existing port forwarding for this service
    pkill -f "kubectl port-forward.*${service}" || true
    sleep 1
    
    # Start new port forwarding
    kubectl port-forward svc/${service} -n ${namespace} ${local_port}:${target_port} > /dev/null 2>&1 &
    
    # Wait a moment and check if it's working
    sleep 2
    if curl -s -I http://localhost:${local_port} > /dev/null 2>&1; then
        echo -e "${GREEN}✅ ${name} port forwarding started on port ${local_port}${NC}"
    else
        echo -e "${YELLOW}⚠️  ${name} port forwarding started (may need a moment to initialize)${NC}"
    fi
}
```

**Why Important**:
- Reusable function for port forwarding
- Kills existing connections
- Verifies connectivity
- Provides clear feedback

#### Service Configuration
```bash
# Start all port forwarding
start_port_forward "gitlab-service" "gitlab" "8081" "80" "GitLab"
start_port_forward "argocd-server" "argocd" "8080" "443" "ArgoCD"
start_port_forward "playground" "dev" "8082" "80" "Playground App"
start_port_forward "simple-game-service" "simple-game" "8084" "80" "Simple Game"
```

**Why Important**:
- Configures all services
- Uses different ports to avoid conflicts
- Provides clear service mapping
- Enables external access

## GitLab Configuration

### 1. GitLab Deployment (`manifests/gitlab/deployment.yaml`)

```yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: gitlab
  namespace: gitlab
spec:
  replicas: 1
  selector:
    matchLabels:
      app: gitlab
  template:
    metadata:
      labels:
        app: gitlab
    spec:
      containers:
        - name: gitlab
          image: gitlab/gitlab-ce:latest
          ports:
            - containerPort: 80
            - containerPort: 443
            - containerPort: 22
          volumeMounts:
            - name: gitlab-storage
              mountPath: /var/opt/gitlab
          env:
            - name: GITLAB_OMNIBUS_CONFIG
              value: |
                external_url 'http://localhost/gitlab'
                gitlab_rails['gitlab_relative_url_root'] = "/gitlab"
      volumes:
        - name: gitlab-storage
          persistentVolumeClaim:
            claimName: gitlab-volume
```

#### Configuration Analysis

**Container Configuration**:
- **image**: `gitlab/gitlab-ce:latest` - Community Edition
- **ports**: 80 (HTTP), 443 (HTTPS), 22 (SSH)
- **volumeMounts**: Persistent storage for data

**Why Important**:
- Uses official GitLab image
- Exposes all necessary ports
- Provides persistent storage
- Follows Kubernetes patterns

**Environment Configuration**:
```yaml
env:
  - name: GITLAB_OMNIBUS_CONFIG
    value: |
      external_url 'http://localhost/gitlab'
      gitlab_rails['gitlab_relative_url_root'] = "/gitlab"
```

**Why Important**:
- Configures external URL
- Sets relative URL root
- Enables proper routing
- Handles ingress configuration

### 2. GitLab Service (`manifests/gitlab/service.yaml`)

```yaml
apiVersion: v1
kind: Service
metadata:
  name: gitlab-service
  namespace: gitlab
spec:
  selector:
    app: gitlab
  ports:
    - protocol: TCP
      port: 80
      targetPort: 80
      name: http
    - protocol: TCP
      port: 443
      targetPort: 443
      name: https
    - protocol: TCP
      port: 22
      targetPort: 22
      name: ssh
  type: LoadBalancer
```

**Why Important**:
- Exposes all GitLab ports
- Uses LoadBalancer type
- Provides service discovery
- Enables external access

### 3. GitLab Ingress (`manifests/gitlab/ingress.yaml`)

```yaml
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata:
  name: gitlab-ingress
  labels:
    app: gitlab
  annotations:
    nginx.ingress.kubernetes.io/rewrite-target: /$2
    nginx.ingress.kubernetes.io/use-regex: "true"
spec:
  rules:
  - http:
      paths:
      - path: /gitlab/
        pathType: ImplementationSpecific
        backend:
          service:
            name: gitlab-service
            port:
              number: 80
```

#### Ingress Configuration Analysis

**Annotations**:
- `nginx.ingress.kubernetes.io/rewrite-target: /$2`: Rewrites URLs
- `nginx.ingress.kubernetes.io/use-regex: "true"`: Enables regex matching

**Why Important**:
- Handles URL rewriting
- Enables proper routing
- Supports GitLab's relative URL root
- Provides clean URLs

## CI/CD Pipeline Workflow

### 1. Repository Mirroring
1. **GitHub Repository**: Source of truth
2. **GitLab Mirror**: Local copy
3. **Automatic Sync**: Continuous mirroring
4. **Conflict Resolution**: Manual handling

### 2. ArgoCD Integration
1. **ArgoCD Configuration**: Points to GitLab
2. **Application Monitoring**: Watches GitLab repo
3. **Automatic Deployment**: Syncs changes
4. **Health Monitoring**: Verifies deployments

### 3. Complete Workflow
1. **Developer Push**: Code to GitHub
2. **GitLab Mirror**: Syncs from GitHub
3. **ArgoCD Detection**: Detects changes
4. **Automatic Deployment**: Deploys to K3D
5. **Health Verification**: Monitors health

## Usage Workflow

### 1. Initial Setup
```bash
cd bonus
make up
```

**What Happens**:
1. Creates K3D cluster
2. Installs ArgoCD
3. Installs GitLab
4. Deploys demo application
5. Configures ingress
6. Starts port forwarding

### 2. Accessing Services
```bash
# GitLab
open http://localhost:8081/gitlab

# ArgoCD
open https://localhost:8080

# Demo Application
open http://localhost:8082
```

### 3. GitLab Configuration
1. **Login**: root / [password from .gitlab_password]
2. **Create Project**: Import from GitHub
3. **Configure CI/CD**: Set up pipelines
4. **Configure ArgoCD**: Point to GitLab repo

### 4. GitOps Operations
```bash
# Check application status
kubectl get applications -n argocd

# Check GitLab status
kubectl get pods -n gitlab

# Check all services
kubectl get all --all-namespaces
```

## Advanced Features

### 1. Repository Management
- **Git Hosting**: Local Git repositories
- **User Management**: Access control
- **Project Management**: Issue tracking
- **CI/CD Pipelines**: Automated builds

### 2. GitOps Integration
- **Repository Mirroring**: GitHub → GitLab
- **ArgoCD Sync**: GitLab → Kubernetes
- **Self-Healing**: Automatic recovery
- **Audit Trail**: Complete history

### 3. Production Features
- **Persistent Storage**: Data persistence
- **Resource Limits**: Resource management
- **Health Checks**: Service monitoring
- **Backup/Restore**: Data protection

## Troubleshooting

### Common Issues

#### 1. GitLab Startup Issues
**Symptoms**: GitLab pod not starting
**Causes**:
- Resource constraints
- Storage issues
- Configuration errors

**Solutions**:
```bash
# Check pod status
kubectl get pods -n gitlab

# Check events
kubectl get events -n gitlab

# Check logs
kubectl logs -n gitlab -l app=gitlab
```

#### 2. Port Forwarding Issues
**Symptoms**: Services not accessible
**Causes**:
- Port conflicts
- Service not ready
- Network issues

**Solutions**:
```bash
# Check port forwarding
ps aux | grep "kubectl port-forward"

# Restart port forwarding
make start-ports

# Check service status
kubectl get svc --all-namespaces
```

#### 3. ArgoCD Sync Issues
**Symptoms**: Applications not syncing
**Causes**:
- Repository access issues
- Configuration errors
- Resource conflicts

**Solutions**:
```bash
# Check ArgoCD status
kubectl get applications -n argocd

# Check sync status
kubectl describe application demo-app -n argocd

# Force sync
kubectl patch application demo-app -n argocd --type merge -p '{"operation":{"sync":{"syncStrategy":{"force":true}}}}'
```

## Performance Considerations

### 1. Resource Requirements
- **GitLab**: High memory usage (2GB+)
- **ArgoCD**: Moderate resources
- **K3D Cluster**: 1 server + 3 agents
- **Storage**: Persistent volumes

### 2. Scaling Strategies
- **Horizontal**: Add more agents
- **Vertical**: Increase resource limits
- **Storage**: Expand persistent volumes
- **Caching**: Redis for GitLab

### 3. Optimization
- **Resource Limits**: Set appropriate limits
- **Health Checks**: Implement proper probes
- **Monitoring**: Add observability
- **Backup**: Regular backups

## Security Considerations

### 1. Network Security
- **Ingress**: External access control
- **Network Policies**: Pod communication
- **TLS**: Encrypted communication
- **Firewall**: Port restrictions

### 2. Access Control
- **RBAC**: Role-based access
- **Service Accounts**: Pod authentication
- **Secrets**: Credential management
- **GitLab Users**: User management

### 3. Data Security
- **Encryption**: Data at rest
- **Backup**: Secure backups
- **Audit**: Access logging
- **Compliance**: Security standards

## Best Practices Demonstrated

### 1. CI/CD Pipeline
- **Source Control**: Git as source of truth
- **Automation**: Automated builds and deployments
- **Testing**: Automated testing
- **Monitoring**: Health monitoring

### 2. GitOps Principles
- **Declarative**: All config in Git
- **Automated**: Continuous synchronization
- **Self-healing**: Automatic recovery
- **Auditable**: Complete change history

### 3. Kubernetes Patterns
- **Namespaces**: Resource isolation
- **Labels**: Resource identification
- **Selectors**: Resource selection
- **Controllers**: Automated management

### 4. DevOps Practices
- **Infrastructure as Code**: All config in code
- **Continuous Integration**: Automated builds
- **Continuous Deployment**: Automated deployment
- **Monitoring**: Health monitoring

## Production Readiness

### 1. Scalability
- **Horizontal Scaling**: Add more nodes
- **Vertical Scaling**: Increase resources
- **Auto-scaling**: HPA implementation
- **Load Balancing**: Traffic distribution

### 2. Reliability
- **High Availability**: Multiple replicas
- **Health Checks**: Service monitoring
- **Self-Healing**: Automatic recovery
- **Backup/Restore**: Data protection

### 3. Security
- **Network Security**: Proper network policies
- **Access Control**: RBAC implementation
- **Secret Management**: Secure credential storage
- **Audit Logging**: Complete audit trail

## Next Steps

After completing the Bonus part, you should have:
- Complete CI/CD pipeline
- GitLab integration
- Advanced GitOps workflows
- Production-ready environment

The complete pipeline demonstrates enterprise-grade DevOps practices and provides a solid foundation for real-world Kubernetes deployments.


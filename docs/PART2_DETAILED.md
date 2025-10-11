# Part 2: K3s Applications with Ingress - Detailed Documentation

## Overview

Part 2 builds upon the K3s cluster from Part 1 by deploying multiple web applications with ingress routing. This part demonstrates application deployment, service management, and ingress configuration using Traefik (K3s's built-in ingress controller).

## Architecture

```
┌─────────────────────────────────────────────────────────────┐
│                    Host Machine                            │
│  ┌─────────────────────────────────────────────────────┐    │
│  │                K3s Cluster                         │    │
│  │  ┌─────────────────┐    ┌─────────────────┐        │    │
│  │  │   Server Node   │    │  Worker Node    │        │    │
│  │  │   (K3s Master)  │◄──►│  (K3s Agent)    │        │    │
│  │  │   192.168.56.110│    │  192.168.56.111 │        │    │
│  │  └─────────────────┘    └─────────────────┘        │    │
│  │           │                       │                │    │
│  │  ┌────────▼────────┐    ┌────────▼────────┐        │    │
│  │  │   Traefik       │    │   App Pods      │        │    │
│  │  │  (Ingress)      │    │  (App1,2,3)     │        │    │
│  │  └────────┬────────┘    └─────────────────┘        │    │
│  └───────────┼─────────────────────────────────────────┘    │
└──────────────┼─────────────────────────────────────────────┘
               │
    ┌──────────▼──────────┐
    │   External Access   │
    │  app1.com, app2.com │
    │  app3.com (default) │
    └─────────────────────┘
```

## File Structure Analysis

### 1. Enhanced Vagrantfile

**Purpose**: Extends Part 1's Vagrantfile with application deployment

**Key Differences from Part 1**:
- Single VM (server only)
- Enhanced provisioning script
- Application manifests included

**Why Single VM**:
- Focuses on application deployment
- Reduces resource requirements
- Simplifies ingress configuration
- Demonstrates single-node deployment

### 2. Enhanced Makefile

**Purpose**: Provides automation for application deployment and management

**Key Features**:

#### Application Management
```makefile
status:
	@echo "$(YELLOW)Application Status:$(RST)"
	@kubectl get pods,svc,ingress 2>/dev/null || echo "$(RED)✗ Cannot connect to cluster$(RST)"
```

**Why Important**:
- Shows all application components
- Helps with troubleshooting
- Provides quick status overview

#### Logging Commands
```makefile
logs:
	@echo "$(YELLOW)[INFO] Fetching application logs...$(RST)"
	@kubectl logs -l app=app-one --tail=10 2>/dev/null || echo "$(RED)✗ Cannot fetch logs$(RST)"
```

**Why Important**:
- Enables debugging
- Shows application output
- Helps identify issues

### 3. Enhanced Server Script (`scripts/server.sh`)

**Purpose**: Installs K3s and deploys applications automatically

#### Application Deployment Section
```bash
# Deploy applications
log_app "Deploying Application 1..."
kubectl create configmap app-one-html --from-file /vagrant_shared/app1/index.html
kubectl apply -f /vagrant_shared/app1/deployment.yaml
kubectl apply -f /vagrant_shared/app1/service.yaml
log_success "Application 1 deployed"
```

**Why Important**:
- Automated deployment process
- Uses ConfigMaps for content
- Applies all necessary resources
- Provides clear feedback

#### Deployment Verification
```bash
# Wait for deployments to be ready
log_info "Waiting for applications to be ready..."
kubectl wait --for=condition=available --timeout=300s deployment/app-one-deployment
kubectl wait --for=condition=available --timeout=300s deployment/app-two-deployment
kubectl wait --for=condition=available --timeout=300s deployment/app-three-deployment
```

**Why Important**:
- Ensures applications are ready before completion
- Prevents race conditions
- Provides timeout protection
- Validates deployment success

## Application Manifests

### 1. App1 - Single Replica Application

#### Deployment (`manifests/apps/app1/deployment.yaml`)
```yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: app-one-deployment
spec:
  replicas: 1
  selector:
    matchLabels:
      app: app-one
  template:
    metadata:
      labels:
        app: app-one
    spec:
      containers:
        - name: app-one
          image: nginx:latest
          ports:
            - containerPort: 80
          volumeMounts:
            - name: html-volume
              mountPath: /usr/share/nginx/html
      volumes:
        - name: html-volume
          configMap:
            name: app-one-html
```

**Key Components**:
- **replicas: 1**: Single instance
- **selector**: Matches pod labels
- **template**: Pod specification
- **volumeMounts**: Mounts ConfigMap as volume
- **volumes**: Defines ConfigMap volume

**Why Important**:
- Demonstrates basic deployment
- Shows volume mounting
- Uses ConfigMap for content
- Follows Kubernetes best practices

#### Service (`manifests/apps/app1/service.yaml`)
```yaml
apiVersion: v1
kind: Service
metadata:
  name: app-one-service
spec:
  selector:
    app: app-one
  ports:
    - protocol: TCP
      port: 80
      targetPort: 80
```

**Key Components**:
- **selector**: Matches deployment labels
- **port**: Service port (80)
- **targetPort**: Container port (80)

**Why Important**:
- Provides stable network endpoint
- Enables service discovery
- Abstracts pod details
- Required for ingress

#### HTML Content (`manifests/apps/app1/index.html`)
```html
<!DOCTYPE html>
<html>
  <head>
    <title>App1</title>
  </head>
  <body>
    <h1>You are in app one, congratulations!</h1>
  </body>
</html>
```

**Why Important**:
- Provides visual differentiation
- Demonstrates content management
- Shows ConfigMap usage
- Enables testing

### 2. App2 - Multi-Replica Application

#### Deployment Configuration
```yaml
spec:
  replicas: 3
  selector:
    matchLabels:
      app: app-two
```

**Key Differences from App1**:
- **replicas: 3**: Three instances
- **app: app-two**: Different label
- Same structure, different content

**Why Important**:
- Demonstrates scaling
- Shows load balancing
- Tests high availability
- Follows project requirements

### 3. App3 - Default Application

#### Deployment Configuration
```yaml
spec:
  replicas: 1
  selector:
    matchLabels:
      app: app-three
```

**Key Features**:
- Single replica like App1
- Different content
- Serves as default route

**Why Important**:
- Demonstrates default routing
- Shows fallback behavior
- Tests ingress configuration

## Ingress Configuration

### Ingress Resource (`manifests/ingress.yaml`)

```yaml
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata:
  name: apps-ingress
spec:
  rules:
    - host: app1.com
      http:
        paths:
          - path: /
            pathType: Prefix
            backend:
              service:
                name: app-one-service
                port:
                  number: 80
    - host: app2.com
      http:
        paths:
          - path: /
            pathType: Prefix
            backend:
              service:
                name: app-two-service
                port:
                  number: 80
    - host: app3.com
      http:
        paths:
          - path: /
            pathType: Prefix
            backend:
              service:
                name: app-three-service
                port:
                  number: 80
    - http:
        paths:
          - path: /
            pathType: Prefix
            backend:
              service:
                name: app-three-service
                port:
                  number: 80
```

### Ingress Rules Analysis

#### Host-Based Routing
```yaml
- host: app1.com
  http:
    paths:
      - path: /
        pathType: Prefix
        backend:
          service:
            name: app-one-service
            port:
              number: 80
```

**Why Important**:
- Routes based on Host header
- Enables multiple domains
- Provides clean URLs
- Follows HTTP standards

#### Default Route
```yaml
- http:
    paths:
      - path: /
        pathType: Prefix
        backend:
          service:
            name: app-three-service
            port:
              number: 80
```

**Why Important**:
- Handles unmatched requests
- Provides fallback behavior
- Ensures all traffic is handled
- Follows project requirements

### Traefik Integration

**How It Works**:
1. Traefik is installed with K3s by default
2. Ingress resources are automatically detected
3. Routes are configured dynamically
4. SSL termination is handled automatically

**Why Important**:
- No additional configuration needed
- Automatic service discovery
- Built-in load balancing
- Production-ready features

## ConfigMap Management

### Content Storage
```bash
kubectl create configmap app-one-html --from-file /vagrant_shared/app1/index.html
```

**Why Important**:
- Separates content from code
- Enables content updates
- Follows 12-factor app principles
- Simplifies deployment

### Volume Mounting
```yaml
volumeMounts:
  - name: html-volume
    mountPath: /usr/share/nginx/html
volumes:
  - name: html-volume
    configMap:
      name: app-one-html
```

**Why Important**:
- Makes content available to containers
- Enables dynamic content updates
- Follows Kubernetes patterns
- Maintains separation of concerns

## Network Flow

### Request Processing
1. **Client Request**: `http://app1.com`
2. **DNS Resolution**: Resolves to server IP
3. **Traefik Processing**: Reads Host header
4. **Route Matching**: Matches app1.com rule
5. **Service Resolution**: Routes to app-one-service
6. **Pod Selection**: Load balances to app-one pod
7. **Response**: Returns HTML content

### Load Balancing (App2)
1. **Multiple Pods**: 3 replicas running
2. **Service Discovery**: Service finds all pods
3. **Load Balancing**: Traefik distributes requests
4. **Health Checks**: Unhealthy pods are excluded

## Testing and Verification

### 1. Application Access
```bash
# Test App1
curl -H "Host: app1.com" http://192.168.56.110

# Test App2
curl -H "Host: app2.com" http://192.168.56.110

# Test App3 (default)
curl http://192.168.56.110
```

### 2. Load Balancing Test
```bash
# Test App2 load balancing
for i in {1..10}; do
  curl -H "Host: app2.com" http://192.168.56.110
done
```

### 3. Status Verification
```bash
# Check all resources
kubectl get pods,svc,ingress

# Check specific app
kubectl get pods -l app=app-two

# Check logs
kubectl logs -l app=app-one
```

## Troubleshooting

### Common Issues

#### 1. Applications Not Starting
**Symptoms**: Pods in Pending or CrashLoopBackOff
**Causes**:
- Image pull failures
- Resource constraints
- Configuration errors

**Solutions**:
```bash
# Check pod status
kubectl get pods

# Check pod logs
kubectl logs <pod-name>

# Check events
kubectl get events
```

#### 2. Ingress Not Working
**Symptoms**: 404 or connection refused
**Causes**:
- Ingress not applied
- Service not running
- Host header issues

**Solutions**:
```bash
# Check ingress status
kubectl get ingress

# Check service status
kubectl get svc

# Test with Host header
curl -H "Host: app1.com" http://192.168.56.110
```

#### 3. Load Balancing Issues
**Symptoms**: Always hitting same pod
**Causes**:
- Single pod running
- Service configuration
- Traefik configuration

**Solutions**:
```bash
# Check replica count
kubectl get deployment app-two-deployment

# Scale deployment
kubectl scale deployment app-two-deployment --replicas=3

# Check service endpoints
kubectl get endpoints app-two-service
```

## Performance Considerations

### 1. Resource Allocation
- **Memory**: 1GB per VM
- **CPU**: 2 cores per VM
- **Storage**: Minimal requirements

### 2. Scaling Strategies
- **Horizontal**: Add more replicas
- **Vertical**: Increase resource limits
- **Auto-scaling**: HPA (not implemented)

### 3. Load Balancing
- **Round-robin**: Default Traefik behavior
- **Health checks**: Automatic pod exclusion
- **Session affinity**: Not configured

## Security Considerations

### 1. Network Security
- **Private network**: Isolated from host
- **No external access**: Local development only
- **Service mesh**: Not implemented

### 2. Application Security
- **No authentication**: Public access
- **No encryption**: HTTP only
- **No RBAC**: Default permissions

### 3. Container Security
- **Base images**: nginx:latest
- **No security scanning**: Not implemented
- **No secrets management**: Not required

## Best Practices Demonstrated

### 1. Application Design
- **Single responsibility**: Each app has one purpose
- **Stateless**: No persistent state
- **Configurable**: Content via ConfigMaps

### 2. Kubernetes Patterns
- **Deployments**: For application management
- **Services**: For network abstraction
- **Ingress**: For external access
- **ConfigMaps**: For configuration

### 3. Infrastructure as Code
- **Manifests**: All configuration in YAML
- **Automation**: Scripted deployment
- **Version control**: All files tracked

## Next Steps

After completing Part 2, you should have:
- Understanding of application deployment
- Experience with ingress configuration
- Knowledge of service management
- Foundation for Part 3 (GitOps)

The applications are now ready for GitOps deployment and continuous integration in Part 3.


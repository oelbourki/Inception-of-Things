# server.sh Documentation (P2)

## Purpose

The P2 `server.sh` script installs K3s server and automatically deploys three web applications with Ingress routing. Unlike P1's server script which only sets up K3s, this version includes complete application deployment automation.

## Overview

This script:
1. Installs K3s server (like P1)
2. Creates ConfigMaps from HTML files
3. Deploys three applications (Deployments and Services)
4. Configures Ingress for routing
5. Waits for all applications to be ready

## Key Differences from P1

| Feature | P1 server.sh | P2 server.sh |
|---------|--------------|--------------|
| **Purpose** | K3s server setup only | K3s + application deployment |
| **ConfigMaps** | None | 3 ConfigMaps from HTML |
| **Deployments** | None | 3 Deployments |
| **Services** | None | 3 Services |
| **Ingress** | None | 1 Ingress |
| **Waiting** | Token generation | + Deployment ready status |
| **Complexity** | ~90 lines | ~114 lines |

## Script Structure

### Configuration

```bash
SERVER_IP="${1:-192.168.56.110}"
LOG_PREFIX="[K3S-SERVER]"
```

Same as P1, receives IP as argument from Vagrantfile.

### Logging Functions

```bash
log_info()    # Blue - informational
log_success() # Green - success
log_warning() # Yellow - warnings
log_error()   # Red - errors
log_app()     # Cyan - application-specific (NEW)
```

**New**: `log_app()` for application deployment messages.

### Error Handling

```bash
handle_error() {
    log_error "Script failed at line $1"
    exit 1
}
trap 'handle_error $LINENO' ERR
```

Same robust error handling as P1.

## Operations

### Phase 1: K3s Installation (Same as P1)

#### System Update

```bash
log_info "Updating system packages..."
apt update -y
```

#### K3s Installation

```bash
export K3S_KUBECONFIG_MODE="644"
export INSTALL_K3S_EXEC="server --node-external-ip=${SERVER_IP} --bind-address=${SERVER_IP} --flannel-iface=eth1"

curl -sfL https://get.k3s.io | sh -
```

**Configuration**:
- Kubeconfig readable by all users (644)
- External IP: 192.168.56.110
- Bind to specific IP
- Flannel on eth1 interface

#### Environment Setup

```bash
echo 'export PATH="/sbin:$PATH"' >> "$HOME/.bashrc"
echo "alias k='kubectl'" | sudo tee /etc/profile.d/00-aliases.sh > /dev/null
```

#### Wait for K3s

```bash
log_info "Waiting for K3s to be ready..."
sleep 10
```

**Simple wait**: 10 seconds for K3s to initialize fully.

### Phase 2: Application Deployment (NEW)

#### Deploy Application 1

```bash
log_app "Deploying Application 1..."
kubectl create configmap app-one-html --from-file /vagrant_shared/app1/index.html
kubectl apply -f /vagrant_shared/app1/deployment.yaml
kubectl apply -f /vagrant_shared/app1/service.yaml
log_success "Application 1 deployed"
```

**Steps**:
1. **ConfigMap**: Create from HTML file
2. **Deployment**: Create 1 replica nginx pod
3. **Service**: Expose on ClusterIP

**ConfigMap Command**:
- `--from-file` reads `/vagrant_shared/app1/index.html`
- Creates ConfigMap with key `index.html`
- Will be mounted in pod at `/usr/share/nginx/html`

#### Deploy Application 2

```bash
log_app "Deploying Application 2..."
kubectl create configmap app-two-html --from-file /vagrant_shared/app2/index.html
kubectl apply -f /vagrant_shared/app2/deployment.yaml
kubectl apply -f /vagrant_shared/app2/service.yaml
log_success "Application 2 deployed"
```

**Special**: App2 has **3 replicas** (defined in deployment.yaml) for load balancing demonstration.

#### Deploy Application 3

```bash
log_app "Deploying Application 3..."
kubectl create configmap app-three-html --from-file /vagrant_shared/app3/index.html
kubectl apply -f /vagrant_shared/app3/deployment.yaml
kubectl apply -f /vagrant_shared/app3/service.yaml
log_success "Application 3 deployed"
```

**Special**: App3 serves as default backend in Ingress.

#### Deploy Ingress

```bash
log_app "Deploying Ingress..."
kubectl apply -f /vagrant_shared/ingress.yaml
log_success "Ingress deployed"
```

**Purpose**: Configure Traefik routing:
- `app1.com` → app-one-service
- `app2.com` → app-two-service
- `app3.com` → app-three-service
- `default` → app-three-service

### Phase 3: Wait for Ready (NEW)

```bash
log_info "Waiting for applications to be ready..."
kubectl wait --for=condition=available --timeout=300s deployment/app-one-deployment
kubectl wait --for=condition=available --timeout=300s deployment/app-two-deployment
kubectl wait --for=condition=available --timeout=300s deployment/app-three-deployment
```

**Purpose**: Ensure all deployments are fully operational before completing

**Parameters**:
- `--for=condition=available`: Wait for deployment to have required replicas
- `--timeout=300s`: Maximum 5 minutes wait
- Fails if any deployment doesn't become ready

**Why important?**
- Ensures script doesn't complete with failing apps
- Verifies images pulled successfully
- Confirms pods are running

### Phase 4: Completion Message

```bash
log_success "K3s server and applications setup complete!"
log_info "Server IP: ${SERVER_IP}"
log_info "Applications available at:"
log_info "  - App1: http://app1.com or http://${SERVER_IP}"
log_info "  - App2: http://app2.com or http://${SERVER_IP}"
log_info "  - App3: http://app3.com or http://${SERVER_IP}"
log_info ""
log_info "Use 'kubectl get pods,svc,ingress' to check status"
```

**Enhanced output**: Provides clear next steps and access URLs.

## Manifest Files Used

The script expects these files in `/vagrant_shared` (from host's `./manifests`):

### Required Files

```
/vagrant_shared/
├── app1/
│   ├── deployment.yaml  ← Applied
│   ├── service.yaml     ← Applied
│   └── index.html       ← Used for ConfigMap
├── app2/
│   ├── deployment.yaml  ← Applied
│   ├── service.yaml     ← Applied
│   └── index.html       ← Used for ConfigMap
├── app3/
│   ├── deployment.yaml  ← Applied
│   ├── service.yaml     ← Applied
│   └── index.html       ← Used for ConfigMap
└── ingress.yaml         ← Applied
```

**Total**: 10 files (3 apps × 3 files + 1 ingress)

## Deployment Architecture

### Resource Creation Order

```
1. ConfigMaps (3)
   ├── app-one-html
   ├── app-two-html
   └── app-three-html
   ↓
2. Deployments (3)
   ├── app-one-deployment (1 replica)
   ├── app-two-deployment (3 replicas)
   └── app-three-deployment (1 replica)
   ↓
3. Services (3)
   ├── app-one-service
   ├── app-two-service
   └── app-three-service
   ↓
4. Ingress (1)
   └── apps-ingress
```

**Why this order?**
- ConfigMaps must exist before Deployments reference them
- Services can be created anytime (selector matches pods)
- Ingress created last (references services)

### Network Flow

```
External Request
    ↓
Traefik Ingress Controller (port 80)
    ↓
Checks Host header + Ingress rules
    ↓
Routes to appropriate Service
    ↓
Service ClusterIP (10.43.x.x:80)
    ↓
Load balances to Pod(s)
    ↓
Nginx container (port 80)
    ↓
Serves HTML from ConfigMap volume
```

## Execution Context

### Called by Vagrant

```ruby
# In Vagrantfile:
server.vm.provision "shell", path: "./scripts/server.sh", args: [server_ip]
```

**Environment**:
- Runs as root
- VM has internet access (for K3s download)
- Shared folder mounted at `/vagrant_shared`
- First argument: `192.168.56.110`

### Filesystem Access

```
Host: ./manifests/app1/index.html
  ↓ (Vagrant synced folder)
VM: /vagrant_shared/app1/index.html
  ↓ (kubectl create configmap)
ConfigMap: app-one-html
  ↓ (mounted in pod)
Container: /usr/share/nginx/html/index.html
```

## Error Scenarios

### ConfigMap Creation Fails

```bash
kubectl create configmap app-one-html --from-file /vagrant_shared/app1/index.html
```

**Fails if**:
- File doesn't exist
- Shared folder not mounted
- ConfigMap already exists

**Solution**: Use `kubectl create configmap --dry-run=client -o yaml | kubectl apply -f -` for idempotency, or delete existing ConfigMap first.

### Deployment Fails

```bash
kubectl apply -f /vagrant_shared/app1/deployment.yaml
```

**Fails if**:
- YAML syntax error
- Invalid Kubernetes resource
- Referenced ConfigMap doesn't exist
- Image pull fails

### Wait Times Out

```bash
kubectl wait --for=condition=available --timeout=300s deployment/app-one-deployment
```

**Times out if**:
- Image can't be pulled
- Pod crashes on start
- Insufficient resources
- ConfigMap volume mount fails

**Debug**:
```bash
kubectl describe deployment app-one-deployment
kubectl describe pod <pod-name>
kubectl logs <pod-name>
```

## Verification

After script completes, verify:

### Check Pods

```bash
kubectl get pods

# Expected:
# app-one-deployment-xxx     1/1   Running
# app-two-deployment-xxx     1/1   Running
# app-two-deployment-yyy     1/1   Running
# app-two-deployment-zzz     1/1   Running
# app-three-deployment-xxx   1/1   Running
```

### Check Services

```bash
kubectl get svc

# Expected:
# app-one-service     ClusterIP   10.43.x.x   80/TCP
# app-two-service     ClusterIP   10.43.x.x   80/TCP
# app-three-service   ClusterIP   10.43.x.x   80/TCP
```

### Check Ingress

```bash
kubectl get ingress

# Expected:
# apps-ingress   traefik   app1.com,app2.com,app3.com   80   5m
```

### Test Applications

```bash
# From host machine:
curl -H "Host: app1.com" http://192.168.56.110
curl -H "Host: app2.com" http://192.168.56.110
curl -H "Host: app3.com" http://192.168.56.110
curl http://192.168.56.110  # Default to app3
```

## Idempotency Considerations

The script is **NOT fully idempotent**:

### Non-idempotent Operations

```bash
kubectl create configmap app-one-html --from-file ...
```

**Problem**: Fails if ConfigMap already exists

**Solutions**:
1. Delete first: `kubectl delete configmap app-one-html --ignore-not-found`
2. Use apply: `kubectl create configmap ... --dry-run=client -o yaml | kubectl apply -f -`

### Idempotent Operations

```bash
kubectl apply -f /vagrant_shared/app1/deployment.yaml
```

**kubectl apply** is idempotent:
- Creates if doesn't exist
- Updates if exists
- No error on repeated calls

## Performance Considerations

### Total Deployment Time

```
K3s Installation: ~30-60s
  + Wait for K3s: 10s
  + ConfigMaps creation: ~2s
  + Deployments/Services: ~5s
  + Image pulls: ~30-60s (first time, nginx:latest)
  + Wait for ready: ~10-30s
= Total: ~90-180s (1.5-3 minutes)
```

### Optimization Opportunities

1. **Parallel deployment**: Deploy all apps simultaneously
2. **Pre-pull images**: Cache nginx:latest
3. **Reduce wait time**: Use smarter readiness checks
4. **Combined manifests**: Single `kubectl apply -f manifests/`

## Best Practices

1. **Check exit codes**: Script uses `set -e` to fail fast
2. **Verify shared folder**: Ensure manifests accessible
3. **Monitor logs**: Watch output for errors
4. **Test manifests**: Validate YAML before running
5. **Use idempotent commands**: Prepare for re-runs

## Troubleshooting

### "Cannot find file"

```
Error: /vagrant_shared/app1/index.html: no such file
```

**Cause**: Shared folder not mounted or file missing

**Fix**:
```bash
# On host:
ls manifests/app1/index.html

# In VM:
vagrant ssh oel-bour-S
ls /vagrant_shared/app1/index.html
```

### "Deployment not available"

```
error: timed out waiting for the condition on deployments/app-one-deployment
```

**Cause**: Pods not starting

**Debug**:
```bash
kubectl get pods
kubectl describe deployment app-one-deployment
kubectl logs <pod-name>
```

### "ConfigMap already exists"

```
Error: configmaps "app-one-html" already exists
```

**Cause**: Re-running script

**Fix**:
```bash
kubectl delete configmap app-one-html app-two-html app-three-html
# Re-run script
```

## Related Files

- `Vagrantfile` - Calls this script
- `manifests/app1/deployment.yaml` - App1 definition
- `manifests/app1/service.yaml` - App1 service
- `manifests/app1/index.html` - App1 content
- (Similar for app2, app3)
- `manifests/ingress.yaml` - Routing configuration

## References

- [K3s Installation](https://docs.k3s.io/installation)
- [kubectl create configmap](https://kubernetes.io/docs/reference/kubectl/generated/kubectl_create/kubectl_create_configmap/)
- [kubectl apply](https://kubernetes.io/docs/reference/kubectl/generated/kubectl_apply/)
- [kubectl wait](https://kubernetes.io/docs/reference/kubectl/generated/kubectl_wait/)
- [Traefik Ingress](https://doc.traefik.io/traefik/providers/kubernetes-ingress/)

## Exit Codes

- **0**: Success (K3s installed, all apps deployed and ready)
- **1**: Error (installation failure, deployment failure, timeout)


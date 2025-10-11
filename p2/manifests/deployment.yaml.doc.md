# deployment.yaml Documentation

## Purpose

The `deployment.yaml` files define Kubernetes Deployment resources that manage application pods. Each of the three applications (app1, app2, app3) has its own deployment configuration with different replica counts.

## Overview

Deployments in P2:
- **App1**: 1 replica - Single instance application
- **App2**: 3 replicas - Load-balanced application
- **App3**: 1 replica - Default/fallback application

All use nginx with HTML content from ConfigMaps.

## Example: App1 Deployment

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

## Breakdown

### API Version and Kind

```yaml
apiVersion: apps/v1
kind: Deployment
```

- **API Group**: `apps/v1` (stable Deployment API)
- **Kind**: Deployment (manages ReplicaSets and Pods)

### Metadata

```yaml
metadata:
  name: app-one-deployment
```

- **Name**: Unique identifier for the Deployment
- Used in kubectl commands: `kubectl get deployment app-one-deployment`
- Referenced by wait command in provisioning script

### Replica Count

```yaml
spec:
  replicas: 1
```

**App1**: 1 replica (single pod)

**Why 1?**
- Simple application
- Demonstrates single-instance deployment
- Lower resource usage

**App2 difference**:
```yaml
spec:
  replicas: 3
```

**Why 3 for App2?**
- Demonstrates load balancing
- Shows horizontal scaling
- Multiple pods serve requests

### Selector

```yaml
spec:
  selector:
    matchLabels:
      app: app-one
```

**Purpose**: Identifies which pods belong to this Deployment

**How it works**:
- Deployment manages pods with label `app: app-one`
- Must match `template.metadata.labels`
- Used by Deployment controller to count replicas

### Pod Template

```yaml
spec:
  template:
    metadata:
      labels:
        app: app-one
    spec:
      # Pod specification
```

**Template**: Blueprint for creating pods

**Labels**: Applied to every pod created
- Must match `selector.matchLabels`
- Used by Service selector
- Used for `kubectl` filtering

### Container Specification

```yaml
containers:
  - name: app-one
    image: nginx:latest
    ports:
      - containerPort: 80
```

**Container Name**: `app-one`
- Identifies container within pod
- Used in `kubectl logs pod-name -c app-one`

**Image**: `nginx:latest`
- Official nginx image from Docker Hub
- Latest tag (auto-updates, not recommended for production)
- Lightweight web server
- ~140MB compressed

**Container Port**: 80
- Nginx listens on port 80
- Exposed to pod network
- Service targets this port

### Volume Mounts

```yaml
volumeMounts:
  - name: html-volume
    mountPath: /usr/share/nginx/html
```

**Purpose**: Mount ConfigMap content into container

**Mount Path**: `/usr/share/nginx/html`
- Default nginx document root
- Replaces default nginx welcome page
- All files in ConfigMap appear here

**Volume Name**: `html-volume`
- References volume in `spec.volumes`
- Name is arbitrary but must match

### Volumes

```yaml
volumes:
  - name: html-volume
    configMap:
      name: app-one-html
```

**Volume Type**: ConfigMap
- Injects configuration data as files
- Created by provisioning script: `kubectl create configmap app-one-html --from-file index.html`

**ConfigMap Content**:
- Key: `index.html` (from filename)
- Value: HTML content
- Mounted as: `/usr/share/nginx/html/index.html`

## Deployment Variants

### App1 Deployment

```yaml
metadata:
  name: app-one-deployment
spec:
  replicas: 1
  selector:
    matchLabels:
      app: app-one
  # ... rest identical except names
```

**Characteristics**:
- 1 replica
- Selector: `app: app-one`
- ConfigMap: `app-one-html`

### App2 Deployment

```yaml
metadata:
  name: app-two-deployment
spec:
  replicas: 3  # ← Different!
  selector:
    matchLabels:
      app: app-two
  # ... rest similar
```

**Characteristics**:
- **3 replicas** (load balancing demo)
- Selector: `app: app-two`
- ConfigMap: `app-two-html`

### App3 Deployment

```yaml
metadata:
  name: app-three-deployment
spec:
  replicas: 1
  selector:
    matchLabels:
      app: app-three
  # ... rest similar
```

**Characteristics**:
- 1 replica
- Selector: `app: app-three`
- ConfigMap: `app-three-html`
- Serves as default in Ingress

## Deployment Lifecycle

### Creation

```bash
kubectl apply -f /vagrant_shared/app1/deployment.yaml
```

**Process**:
1. API server validates YAML
2. Deployment controller creates ReplicaSet
3. ReplicaSet controller creates Pod(s)
4. Scheduler assigns Pod to node
5. Kubelet pulls image
6. Kubelet starts container
7. Container runs nginx
8. Nginx mounts ConfigMap volume
9. Pod becomes Ready

### Verification

```bash
# Check deployment
kubectl get deployment app-one-deployment

# Output:
# NAME                 READY   UP-TO-DATE   AVAILABLE   AGE
# app-one-deployment   1/1     1            1           5m

# Check pods
kubectl get pods -l app=app-one

# Output:
# NAME                                  READY   STATUS    RESTARTS   AGE
# app-one-deployment-7d4b5c9f8d-abc123  1/1     Running   0          5m
```

### Status Check

```bash
kubectl describe deployment app-one-deployment
```

**Shows**:
- Replica status
- Selector
- Pod template
- Events (creation, scaling, errors)

## ConfigMap Integration

### ConfigMap Creation (in server.sh)

```bash
kubectl create configmap app-one-html --from-file /vagrant_shared/app1/index.html
```

**Result**:
```yaml
apiVersion: v1
kind: ConfigMap
metadata:
  name: app-one-html
data:
  index.html: |
    <!DOCTYPE html>
    <html>
    <head><title>App1</title></head>
    <body><h1>Application 1</h1></body>
    </html>
```

### Volume Mount Flow

```
Host: ./manifests/app1/index.html
    ↓ (Vagrant sync)
VM: /vagrant_shared/app1/index.html
    ↓ (kubectl create configmap)
ConfigMap: app-one-html
    ↓ (referenced in Deployment)
Volume: html-volume
    ↓ (mounted in container)
Container: /usr/share/nginx/html/index.html
    ↓ (served by nginx)
User: http://app1.com/
```

## Resource Requirements

### Per Pod (Estimated)

```
nginx container: ~10MB RAM, minimal CPU
ConfigMap mount: <1MB
Total: ~15MB per pod
```

### Total for P2

```
App1: 1 pod  × 15MB = 15MB
App2: 3 pods × 15MB = 45MB
App3: 1 pod  × 15MB = 15MB
Total: 75MB (well within 1GB VM)
```

## Scaling

### Manual Scaling

```bash
# Scale app1 to 3 replicas
kubectl scale deployment app-one-deployment --replicas=3

# Scale back to 1
kubectl scale deployment app-one-deployment --replicas=1
```

### Edit Deployment

```bash
# Edit manifest
vi manifests/app1/deployment.yaml
# Change: replicas: 3

# Apply changes
kubectl apply -f manifests/app1/deployment.yaml
```

### Horizontal Pod Autoscaler

```bash
# Auto-scale based on CPU (not configured in P2)
kubectl autoscale deployment app-one-deployment --min=1 --max=5 --cpu-percent=80
```

## Rolling Updates

### Update Image

```bash
# Update to specific nginx version
kubectl set image deployment/app-one-deployment app-one=nginx:1.25

# Check rollout status
kubectl rollout status deployment/app-one-deployment
```

### Update ConfigMap Content

```bash
# Edit HTML on host
vi manifests/app1/index.html

# Recreate ConfigMap
kubectl delete configmap app-one-html
kubectl create configmap app-one-html --from-file manifests/app1/index.html

# Restart deployment to pick up changes
kubectl rollout restart deployment/app-one-deployment
```

## Troubleshooting

### Pods Not Starting

```bash
# Check pod status
kubectl get pods -l app=app-one

# Describe pod for details
kubectl describe pod <pod-name>

# Check logs
kubectl logs <pod-name>
```

**Common issues**:
- Image pull failure (check internet)
- ConfigMap not found (check it exists)
- Insufficient resources (check node capacity)

### ConfigMap Not Mounted

```bash
# Check ConfigMap exists
kubectl get configmap app-one-html

# Verify content
kubectl describe configmap app-one-html

# Check mount in pod
kubectl exec <pod-name> -- ls -la /usr/share/nginx/html

# Should show index.html
```

### Wrong Content Served

```bash
# Exec into pod
kubectl exec -it <pod-name> -- /bin/bash

# Check mounted file
cat /usr/share/nginx/html/index.html

# Test nginx directly
curl localhost:80
```

## Best Practices

1. **Specify resource limits** (not in P2 for simplicity):
```yaml
resources:
  requests:
    memory: "64Mi"
    cpu: "100m"
  limits:
    memory: "128Mi"
    cpu: "200m"
```

2. **Use specific image tags** instead of `latest`:
```yaml
image: nginx:1.25-alpine
```

3. **Add health checks**:
```yaml
livenessProbe:
  httpGet:
    path: /
    port: 80
  initialDelaySeconds: 10
readinessProbe:
  httpGet:
    path: /
    port: 80
  initialDelaySeconds: 5
```

4. **Set replica count appropriately**:
- Development: 1 replica
- Production: 3+ replicas for HA

5. **Use labels consistently**:
- Match selector
- Use for Service selector
- Use for monitoring

## Security Considerations

### Image Security

```yaml
image: nginx:latest
```

**Issues**:
- `latest` can change unexpectedly
- Unknown vulnerabilities

**Better**:
```yaml
image: nginx:1.25-alpine  # Specific, smaller image
```

### Container User

Nginx runs as root by default (security concern).

**Better**: Use nginx unprivileged image:
```yaml
image: nginxinc/nginx-unprivileged:latest
```

### ConfigMap Security

ConfigMaps are **not encrypted**:
- Don't store passwords
- Don't store API keys
- Use Secrets for sensitive data

## Related Files

- `manifests/app1/service.yaml` - Exposes this Deployment
- `manifests/app1/index.html` - Content for ConfigMap
- `manifests/ingress.yaml` - Routes traffic to Service
- `scripts/server.sh` - Creates ConfigMap and applies Deployment

## References

- [Kubernetes Deployments](https://kubernetes.io/docs/concepts/workloads/controllers/deployment/)
- [ConfigMaps](https://kubernetes.io/docs/concepts/configuration/configmap/)
- [Pod Lifecycle](https://kubernetes.io/docs/concepts/workloads/pods/pod-lifecycle/)
- [Scaling Applications](https://kubernetes.io/docs/concepts/workloads/controllers/deployment/#scaling-a-deployment)

## Testing Checklist

After deploying:

```bash
# Check deployment exists
kubectl get deployment app-one-deployment

# Check replicas ready
kubectl get deployment app-one-deployment -o wide

# Check pods running
kubectl get pods -l app=app-one

# Test application
kubectl port-forward deployment/app-one-deployment 8080:80
curl http://localhost:8080

# Or via Ingress
curl -H "Host: app1.com" http://192.168.56.110
```

All should return the HTML content from your ConfigMap.


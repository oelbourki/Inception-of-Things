# P3 - Ports Explained

## Port Mapping Overview

### K3D Cluster Port
- **Host Port**: 80
- **Container Port**: 80
- **Configuration**: `K3D_PORT=80:80` in Makefile

This maps your host machine's port 80 to the K3D cluster's port 80.

### ArgoCD Ports

#### 1. ArgoCD Web UI (Access from your machine)
```
http://localhost/argocd
```
- **Path**: `/argocd`
- **Service**: `argocd-server`
- **Port**: 80 (via Ingress)

#### 2. Wil's Application
```
http://localhost:8888
```
- **Service**: `wil-playground`
- **Port**: 8888 (via Ingress)

## Internal ArgoCD Ports (Inside K3D)

From the ArgoCD resource configuration, these are the internal ports ArgoCD uses:

| Service | Internal Port | Purpose |
|---------|--------------|----------|
| argocd-server | 80, 443 | Main web UI and API |
| argocd-server | 8083 | Metrics |
| argocd-repo-server | 8081 | Git repository access |
| argocd-repo-server | 8084 | Repository server |
| argocd-application-controller | 8082 | Application controller |
| argocd-redis | 6379 | Redis cache |
| argocd-dex-server | 5556, 5557, 5558 | Authentication server |

## Access Points

### From Your Host Machine

1. **ArgoCD UI**:
   ```
   URL: http://localhost/argocd
   Username: admin
   Password: (get with `make argocd-info`)
   ```

2. **Wil's Application**:
   ```
   URL: http://localhost:8888
   Method: curl http://localhost:8888
   Response: {"status":"ok", "message": "v1"}
   ```

## Port Configuration Files

### K3D Cluster Creation
```bash
# In p3/scripts/k3d.sh
K3D_PORT=${K3D_PORT:-80:80}  # Maps host:80 to container:80
```

### ArgoCD Ingress
```yaml
# p3/manifests/argocd/ingress.yaml
spec:
  rules:
  - http:
      paths:
      - path: /argocd
        pathType: Prefix
        backend:
          service:
            name: argocd-server
            port:
              number: 80
```

### Wil's Application Ingress
```yaml
# p3/manifests/dev/ingress.yaml
spec:
  rules:
  - http:
      paths:
      - path: /
        pathType: Prefix
        backend:
          service:
            name: wil-playground
            port:
              number: 8888
```

## Port Flow Diagram

```
Your Browser                K3D Cluster                    Kubernetes Services
    │                           │                                │
    ├─ curl localhost:80    ────┼──────────────────┐             │
    │                           │                  │             │
    │                           │                  ▼             │
    │                     ┌─────┴─────┐    ┌────────────────┐    │
    │                     │  Port 80   │───│  Ingress       │    │
    │                     │  Mapping   │    │  Controller    │    │
    ├─ curl localhost:80  └────────────┘    └────────────────┘    │
    │  /argocd                                                    │
    │                             │                               │
    │                             └───────────► ArgoCD UI         │
    │                                            (argocd-server)  │
    │                                                             │
    └─ curl localhost:8888                                        │
                                                                   │
                                       ┌──────────────────────────┘
                                       ▼
                                       wil-playground
                                       (Port 8888)
```

## Summary

### What You Need to Know

1. **ArgoCD UI**: `http://localhost/argocd` (port 80)
2. **Wil's App**: `http://localhost:8888` (port 8888)
3. Both use Ingress controller in K3D
4. Internal ports don't matter - you access via localhost

### Test Commands

```bash
# Test ArgoCD
curl http://localhost/argocd

# Test Wil's app
curl http://localhost:8888

# Get ArgoCD password
make argocd-info
# Then access: http://localhost/argocd
```


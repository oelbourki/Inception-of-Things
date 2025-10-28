# P3 - Port Configuration

## Port Allocation

### Port 80 - K3D Ingress (HTTP)
This is the main entry point for the cluster, routed by path:

- **Path**: `/argocd`
- **Service**: `argocd-server`
- **Access**: `http://localhost/argocd`

### Port 8888 - Wil's Application
Direct port for the playground application:

- **Service**: `wil-playground`
- **Access**: `http://localhost:8888`

## Configuration Summary

### ArgoCD Configuration
```yaml
# manifests/argocd/ingress.yaml
path: /argocd
service: argocd-server
port: 80
```

Access: `http://localhost/argocd`

### Wil's Application Configuration
```yaml
# manifests/dev/deployment.yaml
containerPort: 8888

# manifests/dev/service.yaml
port: 8888
targetPort: 8888

# manifests/dev/ingress.yaml
port: 8888
```

Access: `http://localhost:8888`

## Complete Access URLs

1. **ArgoCD UI**: `http://localhost/argocd`
2. **Wil's App**: `http://localhost:8888`

Both work independently!

## Testing Commands

```bash
# Test ArgoCD (should show login page or redirect)
curl http://localhost/argocd

# Test Wil's app (after deployment)
curl http://localhost:8888
# Expected: {"status":"ok", "message": "v1"}
```


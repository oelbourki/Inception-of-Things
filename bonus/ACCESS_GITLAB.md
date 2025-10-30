# GitLab Access Guide

## Current Setup

GitLab is accessible via **port-forward on port 8080**. This does NOT conflict with ArgoCD which uses port 8081.

## Quick Access

```bash
# Start port-forward (if not already running)
make gitlab-port-forward

# Or manually:
kubectl port-forward svc/gitlab-webservice-default -n gitlab 8080:8181
```

Then open: **http://localhost:8080**

## Port Mapping

| Service | Port | Type | URL |
|---------|------|------|-----|
| ArgoCD | 8081 | Ingress/Traefik | http://localhost:8081 |
| GitLab | 8080 | Port-forward | http://localhost:8080 |
| Wil App | 8888 | LoadBalancer | http://localhost:8888 |

✅ **No conflicts!** Each service uses a different port.

## Why http://gitlab.k3d.gitlab.com Doesn't Work

The domain `gitlab.k3d.gitlab.com` is configured in `/etc/hosts` to point to `127.0.0.1`, but:
- Port-forward is on **8080**, not 80
- Browsers default to port **80** for HTTP URLs without explicit port
- So `http://gitlab.k3d.gitlab.com` tries port 80, which isn't forwarded

## Solution Options

### Option 1: Use Port-Forward (Current - Recommended)
```bash
make gitlab-port-forward
# Access: http://localhost:8080
```

### Option 2: Use Ingress with k3d Port Mapping (Advanced)

If you want to use `http://gitlab.k3d.gitlab.com` directly:

1. **Recreate cluster with port 8080 mapped**:
   ```bash
   cd ../p3-restructure
   # Edit scripts/k3d.sh or .env to add:
   K3D_PORT="80:80@loadbalancer 8081:80@loadbalancer 8080:80@loadbalancer 8888:8888@loadbalancer"
   make fclean
   make up
   ```

2. **Apply Ingress** (already created):
   ```bash
   cd ../bonus
   kubectl apply -f manifests/gitlab/ingress.yaml
   ```

3. **Access**: http://gitlab.k3d.gitlab.com

⚠️ **Note**: Option 2 requires recreating the cluster. Option 1 (port-forward) works immediately without changes.

## Verify Port-Forward is Running

```bash
ps aux | grep "port-forward.*gitlab" | grep -v grep
```

If running, you'll see the kubectl port-forward process.

## Stop Port-Forward

```bash
pkill -f "kubectl.*port-forward.*gitlab-webservice.*8080"
```

Or the Makefile command will handle it automatically.


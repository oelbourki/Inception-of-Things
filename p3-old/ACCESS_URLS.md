# P3 - Access URLs

## After Setup is Complete

### 1. ArgoCD UI
```
URL: http://localhost/argocd
Username: admin
Password: (get with `make argocd-info`)
```

### 2. Wil's Application
```
URL: http://localhost:8888
Test: curl http://localhost:8888
Expected: {"status":"ok", "message": "v1"}
```

## Port Configuration

### Host Machine
- Port 80 → K3D cluster (for ArgoCD and other path-based ingress)
- Port 8888 → K3D cluster (specifically for Wil's application)

### Inside K3D Cluster
- ArgoCD UI: Available on port 80 via Ingress `/argocd` path
- Wil's App: Available on port 8888 via Ingress

## Commands to Test

```bash
# Check namespaces
kubectl get ns
# Should show: argocd, dev

# Check ArgoCD application
kubectl get application -n argocd
kubectl get application wil-playground-app -n argocd

# Check pod in dev namespace
kubectl get pods -n dev
# Should show: wil-playground-xxxxx

# Check ingress
kubectl get ingress -A

# Test ArgoCD
curl http://localhost/argocd

# Test Wil's app (after GitHub repo is created and pushed)
curl http://localhost:8888
# Should return: {"status":"ok", "message": "v1"}
```

## Update to v2

Once you have v1 working, update to v2:

```bash
# Edit deployment.yaml in GitHub repo
# Change: wil42/playground:v1 → wil42/playground:v2

# Commit and push
git add deployment.yaml
git commit -m "Update to v2"
git push origin main

# Wait for ArgoCD sync (or manually sync in ArgoCD UI)

# Verify
curl http://localhost:8888
# Should return: {"status":"ok", "message": "v2"}
```


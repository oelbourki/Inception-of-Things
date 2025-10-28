# GitHub Repository Setup for Part 3 Evaluation

## ✅ Current Configuration Analysis

### What's Set Up:
1. ✅ ArgoCD Application points to: `https://github.com/oel-bour/wil-playground-argocd`
2. ✅ Uses Wil's image: `wil42/playground:v1` (can switch to v2)
3. ✅ Namespace: `dev`
4. ✅ Service: Port 8888

### What Still Needs to Be Done:

## 🔴 Critical: You MUST Create the GitHub Repository!

The ArgoCD Application configuration is pointing to a GitHub repository that **YOU MUST CREATE**:

```
Repository: https://github.com/oel-bour/wil-playground-argocd
(Currently DOES NOT EXIST - YOU MUST CREATE IT!)
```

## Step-by-Step Setup

### 1. Create GitHub Repository

```bash
# On GitHub website or via CLI:
gh repo create wil-playground-argocd --public
# OR
# Go to GitHub.com → New Repository
# Name: wil-playground-argocd (includes your login!)
# Public repository
```

### 2. Add Required Files to Repository

The repository MUST contain these 3 files:

```bash
cd /path/to/your/repo

# File 1: deployment.yaml
cat > deployment.yaml << 'EOF'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: wil-playground
  namespace: dev
spec:
  replicas: 1
  selector:
    matchLabels:
      app: wil-playground
  template:
    metadata:
      labels:
        app: wil-playground
    spec:
      containers:
      - name: wil-playground
        image: wil42/playground:v1
        ports:
        - containerPort: 8888
        env:
        - name: PORT
          value: "8888"
EOF

# File 2: service.yaml
cat > service.yaml << 'EOF'
apiVersion: v1
kind: Service
metadata:
  name: wil-playground
  namespace: dev
spec:
  selector:
    app: wil-playground
  ports:
  - protocol: TCP
    port: 8888
    targetPort: 8888
  type: ClusterIP
EOF

# File 3: ingress.yaml
cat > ingress.yaml << 'EOF'
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata:
  name: wil-playground-ingress
  namespace: dev
  labels:
    app: wil-playground
  annotations:
    ingress.kubernetes.io/ssl-redirect: "false"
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
EOF

# Commit and push
git add .
git commit -m "Initial deployment with wil42/playground:v1"
git push origin main
```

### 3. Verify Repository Contents

Your repository should look like this:

```
wil-playground-argocd/
├── deployment.yaml  ← Uses wil42/playground:v1
├── service.yaml     ← Service on port 8888
└── ingress.yaml     ← Ingress configuration
```

### 4. Update ArgoCD to Sync

Once you push to GitHub, ArgoCD should automatically detect and sync:

```bash
# Check ArgoCD application status
kubectl get application wil-playground-app -n argocd

# Check sync status
kubectl get application wil-playground-app -n argocd -o yaml | grep sync
```

## Evaluation Checklist

### Part 3 - Configuration (✅ = Ready / ❌ = Need to Fix)

- ✅ **Start infrastructure**: `make up` in p3/
- ✅ **Configuration files present**: Files are in p3/manifests/
- ✅ **Check content**: You can explain what each file does
- ✅ **2 namespaces**: `argocd` and `dev` will be created
- ✅ **1 pod in dev**: Wil-playground pod will run
- ✅ **Understand namespace vs pod**: Can explain
- ✅ **Services running**: Will run after `make up`
- ✅ **ArgoCD installed**: Installed by scripts
- ✅ **GitHub repo name**: `wil-playground-argocd` (includes login: wil)
- ✅ **Docker image**: `wil42/playground` (Wil's image)
- ✅ **Two tags**: v1 and v2 available on DockerHub

### Part 3 - Usage (✅ = Possible / ⚠️ = Need GitHub Repo)

- ⚠️ **Understand ArgoCD**: Need to navigate UI
- ⚠️ **Access v1**: `curl http://localhost:8888` (need app running)
- ✅ **Verify Dockerhub**: Image is `wil42/playground`
- ⚠️ **Update via GitHub**: Change v1 → v2 in deployment.yaml
- ⚠️ **Commit and push**: `git commit && git push`
- ⚠️ **Auto-update triggered**: ArgoCD detects and syncs
- ⚠️ **Manual sync if needed**: Can do in ArgoCD UI
- ⚠️ **Verify synchronization**: Check with curl

## Quick Commands for Evaluation

### Setup and Start
```bash
cd p3
make up
```

### Check Configuration
```bash
kubectl get ns                    # Should show argocd and dev
kubectl get pods -n dev           # Should show wil-playground pod
kubectl get svc -n dev            # Should show wil-playground service
kubectl get ingress -n dev        # Should show ingress
```

### Access Application
```bash
curl http://localhost:8888         # Should return v1 message
```

### Get ArgoCD Credentials
```bash
make argocd-info                  # Shows username and password
# Or manually:
kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath="{.data.password}" | base64 -d
# Username: admin
```

### Update to v2 (Demonstration)
```bash
# 1. Clone your GitHub repo
git clone https://github.com/oel-bour/wil-playground-argocd
cd wil-playground-argocd

# 2. Edit deployment.yaml
sed -i 's/wil42\/playground:v1/wil42\/playground:v2/g' deployment.yaml

# 3. Commit and push
git add deployment.yaml
git commit -m "Update to v2"
git push

# 4. Wait for ArgoCD to sync (or manually sync in UI)

# 5. Verify
curl http://localhost:8888         # Should now return v2 message
```

## What Still Needs Your Action

1. **Create the GitHub repository**: `wil-playground-argocd`
2. **Add the 3 manifest files**: deployment.yaml, service.yaml, ingress.yaml
3. **Initial commit**: Push with v1 version
4. **Test the setup**: Run `make up` and verify everything works

## Ready for Evaluation?

Once you complete the GitHub repository setup, your setup will be ready for evaluation! All the other pieces are already configured correctly.


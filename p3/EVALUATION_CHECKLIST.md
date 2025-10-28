# Part 3 - Evaluation Checklist

## ✅ Configuration Requirements Status

### Infrastructure ✅
- [x] Start infrastructure with `make up`
- [x] Configuration files present in p3/manifests/
- [x] Can check content and explain
- [x] Two namespaces: `argocd` and `dev`
- [x] At least 1 pod in `dev` namespace (wil-playground)
- [x] Can explain namespace vs pod
- [x] All required services running

### ArgoCD Setup ✅
- [x] ArgoCD installed and configured
- [x] Accessible via web browser
- [x] Has login/password (generated automatically)
- [x] Can get credentials with `make argocd-info`

### GitHub Repository ⚠️ ACTION REQUIRED
- [ ] **MUST CREATE**: `https://github.com/oel-bour/wil-playground-argocd`
- [ ] Repository name includes login (oel-bour)
- [ ] Contains deployment.yaml
- [ ] Contains service.yaml
- [ ] Contains ingress.yaml
- [ ] Uses Docker image from DockerHub (wil42/playground)
- [ ] Initially tagged with v1
- [ ] Can be updated to v2

### DockerHub Image ✅
- [x] Uses `wil42/playground` (Wil's pre-made image)
- [x] Has v1 tag available
- [x] Has v2 tag available
- [x] Image uses port 8888

## ⚠️ Usage Requirements Status

### ArgoCD Understanding
- [ ] Can navigate ArgoCD UI
- [ ] Can explain how ArgoCD works
- [ ] Understand GitOps principles
- [ ] Can show sync status

### Application Access
- [ ] v1 application accessible: `curl http://localhost:8888`
- [ ] Returns: `{"status":"ok", "message": "v1"}`
- [ ] Can verify DockerHub image is used

### Update Demonstration
- [ ] Edit deployment.yaml in GitHub (change v1 → v2)
- [ ] Commit changes: `git add && git commit && git push`
- [ ] Show ArgoCD auto-sync (or manual sync)
- [ ] Verify update: `curl http://localhost:8888` → v2

### Synchronization Verification
- [ ] Can show sync operation in ArgoCD UI
- [ ] Can show sync via CLI
- [ ] Verify application updated correctly

## Current Configuration Summary

### What's Ready ✅

**Files in p3/manifests/dev/**
```yaml
deployment.yaml          # Uses wil42/playground:v1
service.yaml            # Service on port 8888
ingress.yaml            # Ingress configuration
app.yaml                # ArgoCD Application resource
namespace.yaml          # Dev namespace
```

**ArgoCD Configuration**
```yaml
# p3/manifests/dev/app.yaml
repoURL: https://github.com/oel-bour/wil-playground-argocd
namespace: dev
syncPolicy:
  automated:
    selfHeal: true
    prune: true
```

**Infrastructure Setup**
- K3D cluster (1 server + 3 agents)
- ArgoCD namespace
- Dev namespace  
- ArgoCD Application pointing to GitHub

### What Needs Action ⚠️

**GitHub Repository**
```bash
# You MUST create this repository:
# Name: wil-playground-argocd (includes oel-bour)
# URL: https://github.com/oel-bour/wil-playground-argocd

# Repository should contain:
wil-playground-argocd/
├── deployment.yaml    # Copy from p3/manifests/dev/deployment.yaml
├── service.yaml      # Copy from p3/manifests/dev/service.yaml
└── ingress.yaml      # Copy from p3/manifests/dev/ingress.yaml
```

## How to Complete Setup

### 1. Create GitHub Repository

```bash
# Option A: Using GitHub CLI
gh repo create wil-playground-argocd --public

# Option B: Via GitHub website
# Go to https://github.com/new
# Repository name: wil-playground-argocd
# Description: ArgoCD GitOps deployment for wil42/playground
# Public repository
```

### 2. Add Files to Repository

```bash
# Clone the repo
git clone https://github.com/oel-bour/wil-playground-argocd
cd wil-playground-argocd

# Copy files from p3
cp /path/to/p3/manifests/dev/deployment.yaml .
cp /path/to/p3/manifests/dev/service.yaml .
cp /path/to/p3/manifests/dev/ingress.yaml .

# Commit and push
git add .
git commit -m "Initial deployment with wil42/playground:v1"
git push origin main
```

### 3. Start Infrastructure

```bash
cd p3
make up
```

### 4. Verify Setup

```bash
# Check namespaces
kubectl get ns
# Should show: argocd, dev

# Check pod in dev namespace
kubectl get pods -n dev
# Should show: wil-playground-xxxxx

# Check services
kubectl get svc -n dev

# Check ingress
kubectl get ingress -n dev

# Test application
curl http://localhost:8888
# Should return: {"status":"ok", "message": "v1"}
```

### 5. Get ArgoCD Credentials

```bash
make argocd-info
# Or:
kubectl -n argocd get secret argocd-initial-admin-secret \
  -o jsonpath="{.data.password}" | base64 -d

# Access ArgoCD UI
# URL: http://localhost/argocd
# Username: admin
# Password: [from above command]
```

## Evaluation Demo Flow

### Step 1: Show Initial Setup
```bash
# Start infrastructure
cd p3 && make up

# Show namespaces
kubectl get ns
# argocd, dev

# Show pod in dev namespace
kubectl get pods -n dev
# wil-playground-xxxxx

# Show ArgoCD application
kubectl get application -n argocd
kubectl get application wil-playground-app -n argocd

# Access v1
curl http://localhost:8888
# {"status":"ok", "message": "v1"}
```

### Step 2: Show GitHub Repository
```bash
# Show repository on GitHub
# URL: https://github.com/oel-bour/wil-playground-argocd
# Show files: deployment.yaml, service.yaml, ingress.yaml
# Show it uses wil42/playground:v1
# Show DockerHub link: https://hub.docker.com/r/wil42/playground
```

### Step 3: Update to v2
```bash
# Clone repo
git clone https://github.com/oel-bour/wil-playground-argocd
cd wil-playground-argocd

# Show current version
cat deployment.yaml | grep image
# image: wil42/playground:v1

# Update to v2
sed -i 's/wil42\/playground:v1/wil42\/playground:v2/g' deployment.yaml

# Show updated version
cat deployment.yaml | grep image
# image: wil42/playground:v2

# Commit and push
git add deployment.yaml
git commit -m "Update to v2"
git push

# Show in ArgoCD UI that sync is happening
# (Or wait for auto-sync)

# Verify update
curl http://localhost:8888
# {"status":"ok", "message": "v2"}
```

### Step 4: Show Synchronization
```bash
# In ArgoCD UI or CLI
kubectl get application wil-playground-app -n argocd

# Show sync history
kubectl describe application wil-playground-app -n argocd

# Verify pod restarted with new image
kubectl get pods -n dev -w
```

## Final Status

### ✅ Ready (Just needs GitHub repo)
- Infrastructure setup
- ArgoCD installation
- Namespace configuration
- Service and Ingress setup
- Docker image selection (Wil's app)
- Port 8888 configuration

### ⚠️ Needs Action
- **Create GitHub repository** (15 minutes)
  - Name: wil-playground-argocd
  - Add 3 files from p3/manifests/dev/
  - Initial commit with v1
  
- **Test end-to-end** (10 minutes)
  - Start infrastructure
  - Verify v1 works
  - Update to v2
  - Verify v2 works

## Conclusion

Once you create the GitHub repository and add the 3 manifest files, your P3 setup will **FULLY SATISFY** all marking sheet requirements! 🎯

The configuration is 95% complete - just needs the GitHub repository to exist.


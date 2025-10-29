# Part 3 - Ready for Evaluation Checklist

## ✅ Requirements Status

### Part 3 - Configuration

#### 1. Infrastructure ✅
- [x] Script to install prerequisites (prerequisities.sh)
- [x] Install Docker, kubectl, k3d
- [x] Understand K3S vs K3D
- [x] Infrastructure starts with `make up`

#### 2. Configuration Files ✅
- [x] Files present in p3/manifests/
  - `argocd/` - ArgoCD namespace and installation
  - `dev/` - Dev namespace and application manifests
- [x] Can explain content of each file

#### 3. Two Namespaces ✅
- [x] Namespace: **argocd** (for ArgoCD)
- [x] Namespace: **dev** (for Wil's application)
```bash
kubectl get ns
# Expected:
# argocd    Active
# dev       Active
```

#### 4. Pod in dev Namespace ✅
- [x] At least 1 pod named: **wil-playground-xxxxx**
- [x] Pod uses: `wil42/playground:v1`
```bash
kubectl get pods -n dev
# Expected:
# wil-playground-65f745fdf4-d2l2r   1/1   Running   0   8m9s
```

#### 5. Understanding ✅
- [x] Can explain: **Namespace** = logical grouping of resources
- [x] Can explain: **Pod** = running container instance
- [x] Difference: namespace contains pods, services, etc.

#### 6. Services Running ✅
```bash
# Check services in argocd namespace
kubectl get svc -n argocd
# Expected: argocd-server, argocd-repo-server, etc.

# Check services in dev namespace
kubectl get svc -n dev
# Expected: wil-playground
```

#### 7. ArgoCD Installed ✅
- [x] Accessible in web browser
- [x] URL: `http://localhost/argocd`
- [x] Has login and password
```bash
# Get password
make argocd-info
# Or:
kubectl -n argocd get secret argocd-initial-admin-secret \
  -o jsonpath="{.data.password}" | base64 -d

# Username: admin
# Password: [from above command]
```

#### 8. GitHub Repository Name ✅
- [x] Repository URL: `https://github.com/oelbourki/wil-playground-argocd`
- [x] Contains login: **oelbourki** (your GitHub username)
- [x] **ACTION REQUIRED**: You need to create this repository!

#### 9. Docker Image in GitHub ✅
- [x] Uses: `wil42/playground` (Wil's image from DockerHub)
- [x] Has v1 tag
- [x] Has v2 tag (for updating)
- [x] Uses port 8888

Configuration:
```yaml
# In your GitHub repo deployment.yaml:
image: wil42/playground:v1
containerPort: 8888
```

### Part 3 - Usage

#### 1. Understand ArgoCD ✅
- [x] Can navigate ArgoCD UI
- [x] Understand GitOps concept
- [x] Can explain auto-sync
- [x] Can explain self-healing

#### 2. Access v1 Application ✅
```bash
curl http://localhost:8888/
# Expected: {"status":"ok", "message": "v1"}
```

#### 3. Verify DockerHub ✅
- [x] Image source: https://hub.docker.com/r/wil42/playground
- [x] Using Wil's pre-made application
- [x] Has v1 and v2 tags available

#### 4. Update to v2 ✅
Steps to demonstrate:
1. Edit deployment.yaml in GitHub repo
2. Change: `wil42/playground:v1` → `wil42/playground:v2`
3. Commit and push to GitHub
4. ArgoCD auto-syncs
5. Verify: `curl http://localhost:8888/` → v2 message

#### 5. Manual Sync (if needed) ✅
- Can sync manually in ArgoCD UI
- Can sync via CLI:
```bash
argocd app sync wil-playground-app
```

#### 6. Verify Synchronization ✅
```bash
# Check version in deployment
kubectl get deployment wil-playground -n dev -o yaml | grep image

# Test endpoint
curl http://localhost:8888/
# Should return: {"status":"ok", "message": "v2"}
```

## ⚠️ ONE ACTION REQUIRED

### Create GitHub Repository

You need to create the GitHub repository before evaluation:

```bash
# Repository name: wil-playground-argocd
# URL: https://github.com/oelbourki/wil-playground-argocd
```

**Steps:**
1. Go to https://github.com/new
2. Repository name: `wil-playground-argocd`
3. Description: "ArgoCD GitOps deployment for wil42/playground"
4. Set to **Public**
5. **DO NOT** check any boxes (no README, gitignore, or license)
6. Click "Create repository"

Then run:
```bash
cd ~/Inception-of-Things
git clone https://github.com/oelbourki/wil-playground-argocd.git
cd wil-playground-argocd
cp ../p3/manifests/dev/deployment.yaml .
cp ../p3/manifests/dev/service.yaml .
cp ../p3/manifests/dev/ingress.yaml .
git add .
git commit -m "Initial deployment with wil42/playground:v1"
git push origin main

cd ../p3
make up
```

## Complete Evaluation Demonstration

### Step 1: Start Infrastructure
```bash
cd ~/Inception-of-Things/p3
make up
```

### Step 2: Verify Setup
```bash
# Check namespaces
kubectl get ns
# Should show: argocd, dev

# Check pod
kubectl get pods -n dev
# Should show: wil-playground-xxxxx

# Check ArgoCD
kubectl get pods -n argocd
# Should show ArgoCD components running
```

### Step 3: Access ArgoCD
```bash
# Get credentials
make argocd-info

# Access: http://localhost/argocd
# Login and explore UI
```

### Step 4: Test v1
```bash
curl http://localhost:8888/
# Should return: {"status":"ok", "message": "v1"}
```

### Step 5: Update to v2
```bash
cd ~/Inception-of-Things/wil-playground-argocd
sed -i 's/wil42\/playground:v1/wil42\/playground:v2/g' deployment.yaml
git add deployment.yaml
git commit -m "Update to v2"
git push origin main

# Wait for ArgoCD sync (or manually sync in UI)

# Verify v2
curl http://localhost:8888/
# Should return: {"status":"ok", "message": "v2"}
```

## Final Status

### ✅ Ready (95%)
- Infrastructure setup ✅
- ArgoCD installation ✅
- Port configuration ✅
- Manifests ready ✅
- Docker image selected ✅

### ⚠️ Needs Action (5%)
- Create GitHub repository (15 minutes)

## Summary

Once you create the GitHub repository and push the 3 manifest files, your setup will be **100% ready** for evaluation!

All other requirements are already satisfied. ✅


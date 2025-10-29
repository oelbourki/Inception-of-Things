# Final P3 Setup - Step by Step

## Step 1: Create GitHub Repository

1. Go to: https://github.com/new
2. Fill in:
   - **Repository name**: `wil-playground-argocd`
   - **Description**: ArgoCD GitOps deployment for wil42/playground
   - Check **Public**
   - **DO NOT** check "Add a README file"
   - **DO NOT** check "Add .gitignore"
   - **DO NOT** check "Choose a license"
3. Click **Create repository**

## Step 2: Clone and Setup Repository

Open a NEW terminal window (or cd to a different directory):

```bash
# Go to a clean directory
cd ~/

# Clone YOUR repository (the one you just created)
git clone https://github.com/oelbourki/wil-playground-argocd.git

# Enter the repository
cd wil-playground-argocd

# Copy the 3 manifest files from p3
cp ../Inception-of-Things/p3/manifests/dev/deployment.yaml .
cp ../Inception-of-Things/p3/manifests/dev/service.yaml .
cp ../Inception-of-Things/p3/manifests/dev/ingress.yaml .

# Verify files are there
ls -la
# Should show: deployment.yaml, service.yaml, ingress.yaml

# Add, commit and push
git add deployment.yaml service.yaml ingress.yaml
git commit -m "Initial deployment with wil42/playground:v1"
git push origin main
```

## Step 3: Start P3 Infrastructure

```bash
cd ~/Inception-of-Things/p3
make up
```

## Step 4: Verify Everything Works

```bash
# Check namespaces
kubectl get ns
# Should show: argocd, dev

# Check pod in dev namespace
kubectl get pods -n dev
# Should show: wil-playground-xxxxx

# Test application
curl http://localhost:8888
# Should return: {"status":"ok", "message": "v1"}

# Get ArgoCD credentials
make argocd-info

# Access ArgoCD UI
# URL: http://localhost/argocd
# Username: admin
# Password: [from make argocd-info]
```

## Step 5: Test v1 → v2 Update

```bash
# Edit deployment to use v2
cd ~/wil-playground-argocd
sed -i 's/wil42\/playground:v1/wil42\/playground:v2/g' deployment.yaml

# Commit and push
git add deployment.yaml
git commit -m "Update to v2"
git push origin main

# Wait for ArgoCD to sync (1-2 minutes) or manually sync in UI

# Verify
curl http://localhost:8888
# Should return: {"status":"ok", "message": "v2"}
```

## What URL Goes Where

### In app.yaml (already configured):
```yaml
repoURL: https://github.com/oelbourki/wil-playground-argocd
```
This is already correct in `p3/manifests/dev/app.yaml`

### Your GitHub repository URL:
```
https://github.com/oelbourki/wil-playground-argocd
```

## Current Issue in Your Terminal

You're seeing this warning:
```
warning: adding embedded git repository: wil-playground-argocd
```

This is because you cloned the repository inside your main Inception-of-Things directory. 

**Solution:** Work with the GitHub repository in a separate location:
- Create it at `~/wil-playground-argocd` (in your home directory)
- Not inside the main Inception-of-Things project

## Directory Structure Should Be

```
~/
├── Inception-of-Things/     ← Main project
│   └── p3/                  ← P3 configuration
│
└── wil-playground-argocd/   ← GitHub repository (separate)
    ├── deployment.yaml
    ├── service.yaml
    └── ingress.yaml
```

Two separate directories, not one inside the other!


# GitHub Repository Setup Steps

## Your GitHub Credentials
- **Username**: oelbourki
- **Email**: otmane.elbourki@gmail.com
- **Repository**: wil-playground-argocd

## Complete Setup Instructions

### Step 1: Configure Git
```bash
git config --global user.email "otmane.elbourki@gmail.com"
git config --global user.name "oelbourki"
```

### Step 2: Authenticate GitHub (if needed)
```bash
# Option A: GitHub CLI (if installed)
gh auth login

# Option B: Use Personal Access Token
# Go to: https://github.com/settings/tokens
# Create token with 'repo' permissions
```

### Step 3: Create the GitHub Repository

**Option A: Using GitHub Website**
1. Go to https://github.com/new
2. Repository name: `wil-playground-argocd`
3. Description: "ArgoCD GitOps deployment for wil42/playground"
4. Set to **Public**
5. Click "Create repository"

**Option B: Using GitHub CLI**
```bash
gh repo create wil-playground-argocd --public --source=. --push=false
```

### Step 4: Clone and Setup Repository
```bash
cd ~/Inception-of-Things

# Clone your new repository
git clone https://github.com/oelbourki/wil-playground-argocd.git
cd wil-playground-argocd
```

### Step 5: Add Manifest Files
```bash
# Copy the manifest files from p3
cp ~/Inception-of-Things/p3/manifests/dev/deployment.yaml .
cp ~/Inception-of-Things/p3/manifests/dev/service.yaml .
cp ~/Inception-of-Things/p3/manifests/dev/ingress.yaml .

# Verify files are there
ls -la
# Should show: deployment.yaml, service.yaml, ingress.yaml
```

### Step 6: Commit and Push
```bash
# Add all files
git add deployment.yaml service.yaml ingress.yaml

# Commit
git commit -m "Initial deployment with wil42/playground:v1"

# Push to GitHub
git push origin main
```

### Step 7: Verify on GitHub
Go to: https://github.com/oelbourki/wil-playground-argocd

You should see 3 files:
- deployment.yaml (with wil42/playground:v1)
- service.yaml
- ingress.yaml

### Step 8: Start P3 Infrastructure
```bash
cd ~/Inception-of-Things/p3
make up
```

### Step 9: Verify Setup
```bash
# Check namespaces
kubectl get ns
# Should show: argocd, dev

# Check ArgoCD application
kubectl get application -n argocd
kubectl get application wil-playground-app -n argocd

# Check pod in dev namespace
kubectl get pods -n dev

# Test the application
curl http://localhost:8888
# Should return: {"status":"ok", "message": "v1"}
```

## Testing v1 to v2 Update

### Update to v2 (Demonstration)
```bash
# Clone repository
cd ~/Inception-of-Things
git clone https://github.com/oelbourki/wil-playground-argocd.git temp-update
cd temp-update

# Or if already cloned
cd wil-playground-argocd

# Edit deployment to use v2
sed -i 's/wil42\/playground:v1/wil42\/playground:v2/g' deployment.yaml

# Verify the change
cat deployment.yaml | grep image
# Should show: image: wil42/playground:v2

# Commit and push
git add deployment.yaml
git commit -m "Update to v2"
git push origin main

# Wait for ArgoCD to sync (check UI or wait 1-2 minutes)

# Verify the update
curl http://localhost:8888
# Should return: {"status":"ok", "message": "v2"}
```

## Troubleshooting

### If GitHub CLI not working
Use the web interface instead:
1. Go to https://github.com/new
2. Create repository manually
3. Upload files via web interface or use:
```bash
git clone https://github.com/oelbourki/wil-playground-argocd.git
# Add files
git add .
git commit -m "Initial commit"
git push origin main
```

### If git push fails with authentication
```bash
# Use Personal Access Token
# 1. Go to https://github.com/settings/tokens
# 2. Generate new token (classic)
# 3. Copy the token
# 4. Use as password when prompted
```

## Quick One-Liner Setup

Once git is configured, you can do:

```bash
# Set git config
git config --global user.email "otmane.elbourki@gmail.com"
git config --global user.name "oelbourki"

# Navigate to project
cd ~/Inception-of-Things

# Create repo directory and files
mkdir -p github-temp/wil-playground-argocd
cd github-temp/wil-playground-argocd

# Initialize git repo
git init -b main

# Copy manifest files
cp ../../p3/manifests/dev/deployment.yaml .
cp ../../p3/manifests/dev/service.yaml .
cp ../../p3/manifests/dev/ingress.yaml .

# Create the repository on GitHub (you need to do this manually on github.com/new)
# Then connect and push:
# git remote add origin https://github.com/oelbourki/wil-playground-argocd.git
# git add .
# git commit -m "Initial deployment with wil42/playground:v1"
# git push -u origin main
```


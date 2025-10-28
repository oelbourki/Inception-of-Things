# Step-by-Step Setup Instructions for P3

## Current Directory Structure
```
~/Inception-of-Things/
├── p3/
│   ├── manifests/dev/
│   │   ├── deployment.yaml  ← Need this
│   │   ├── service.yaml     ← Need this
│   │   └── ingress.yaml     ← Need this
```

## Step-by-Step Commands

### Step 1: Create Repository on GitHub Website

**IMPORTANT: You must create the repository FIRST on GitHub!**

1. Go to: https://github.com/new
2. Repository name: `wil-playground-argocd`
3. Description: "ArgoCD GitOps for wil42/playground"
4. Set to **Public** (required!)
5. **DO NOT** check "Add a README file"
6. Click "Create repository"

### Step 2: Clone the Empty Repository

```bash
cd ~/Inception-of-Things

# Clone the repository you just created
git clone https://github.com/oelbourki/wil-playground-argocd.git

# Enter the repository
cd wil-playground-argocd
```

### Step 3: Copy Manifest Files

```bash
# Copy the 3 required files from p3
cp ../p3/manifests/dev/deployment.yaml .
cp ../p3/manifests/dev/service.yaml .
cp ../p3/manifests/dev/ingress.yaml .

# Verify files are there
ls -la
# Should show: deployment.yaml, service.yaml, ingress.yaml
```

### Step 4: Push to GitHub

```bash
# Add files
git add deployment.yaml service.yaml ingress.yaml

# Commit
git commit -m "Initial deployment with wil42/playground:v1"

# Push to GitHub
git push origin main
```

### Step 5: Verify on GitHub

Go to: https://github.com/oelbourki/wil-playground-argocd

You should see:
- deployment.yaml
- service.yaml  
- ingress.yaml

### Step 6: Start P3 Infrastructure

```bash
cd ~/Inception-of-Things/p3
make up
```

### Step 7: Check Status

```bash
# Wait for everything to start (may take 2-3 minutes)

# Check namespaces
kubectl get ns
# Should show: argocd, dev

# Check ArgoCD application
kubectl get application -n argocd

# Check pods in dev namespace
kubectl get pods -n dev
# Should show: wil-playground-xxxxx

# Test application
curl http://localhost:8888
# Should return: {"status":"ok", "message": "v1"}
```

## Complete Command Sequence

Here's the complete sequence in one go (after creating repo on GitHub):

```bash
# Navigate to project root
cd ~/Inception-of-Things

# Clone the repository you created
git clone https://github.com/oelbourki/wil-playground-argocd.git

# Enter repository
cd wil-playground-argocd

# Copy manifest files
cp ../p3/manifests/dev/deployment.yaml .
cp ../p3/manifests/dev/service.yaml .
cp ../p3/manifests/dev/ingress.yaml .

# Add and commit
git add deployment.yaml service.yaml ingress.yaml
git commit -m "Initial deployment with wil42/playground:v1"
git push origin main

# Go to p3 and start
cd ../p3
make up
```

## What to Expect

After `make up`, you should see:

1. K3D cluster created
2. ArgoCD installed
3. ArgoCD application configured
4. Pod running in dev namespace
5. Application accessible on port 8888

## Get ArgoCD Credentials

```bash
# From p3 directory
cd ~/Inception-of-Things/p3
make argocd-info

# Or manually:
kubectl -n argocd get secret argocd-initial-admin-secret \
  -o jsonpath="{.data.password}" | base64 -d

# Access: http://localhost/argocd
# Username: admin
# Password: [from above]
```

## Testing v1 → v2 Update

Once everything is running:

```bash
# Edit deployment to use v2
cd ~/Inception-of-Things/wil-playground-argocd
sed -i 's/wil42\/playground:v1/wil42\/playground:v2/g' deployment.yaml

# Commit and push
git add deployment.yaml
git commit -m "Update to v2"
git push origin main

# Wait for ArgoCD sync (1-2 minutes)

# Verify
curl http://localhost:8888
# Should now return: {"status":"ok", "message": "v2"}
```

## Troubleshooting

### Repository not found error
- Make sure you created the repository on GitHub website first
- Check the repository name is exactly: `wil-playground-argocd`

### Files not found error
- Make sure you're in the correct directory
- Check p3/manifests/dev/ directory exists

### Make up fails
- Make sure you're in the p3 directory
- Check prerequisites are installed (Docker, kubectl, k3d)


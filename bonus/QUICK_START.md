# Bonus - Quick Start Guide

## Prerequisites Check

```bash
# Ensure Part 3 is running
cd ../p3-restructure
make status

# If not running, start it:
make up
```

## Step-by-Step Setup

### 1. Initial Setup

```bash
cd bonus
./setup.sh
```

This creates the `.env` file with your username.

### 2. Install GitLab

```bash
make up
```

**This takes 15-20 minutes!** GitLab is large and takes time to initialize.

### 3. Get GitLab Access

```bash
make gitlab-info
```

This shows:
- GitLab URL
- Root username
- Password

### 4. Start GitLab Port-Forward

```bash
make gitlab-port-forward
```

### 5. Access GitLab UI

Open browser: `http://gitlab.k3d.gitlab.com` or `http://localhost:8080`

Login with credentials from step 3.

### 6. Create Repository in GitLab UI

1. Click **"New project"** or **"+"** → **"New project"**
2. Project name: `wil-playground-argocd`
3. Owner: `root`
4. Visibility: **Public** ⚠️ (important!)
5. **DO NOT** initialize with README
6. Click **"Create project"**

### 7. Migrate Repository from GitHub

```bash
make migrate-repo
```

This automatically:
- Clones from GitHub
- Copies manifests to GitLab repo
- Pushes to GitLab
- Updates ArgoCD to use GitLab

### 8. Verify Everything Works

```bash
# Check ArgoCD Application
make status

# Verify app is running
curl http://localhost:8888/

# Check ArgoCD is watching GitLab
kubectl get application wil-playground-app -n argocd -o yaml | grep repoURL
# Should show: gitlab-webservice-default.gitlab.svc
```

## Testing with Evaluator

### Test 1: Create New Repository

In GitLab UI:
1. Create new project: `test-repo`
2. Add file: `echo "Hello" > hello.txt`
3. Commit and push
4. Verify in GitLab UI

### Test 2: Version Change

```bash
# Edit deployment in GitLab
# Change: wil42/playground:v2 → v1
# Push to GitLab

# Watch ArgoCD sync
kubectl get application wil-playground-app -n argocd -w

# Verify app updated
curl http://localhost:8888/
# Should reflect version change
```

### Test 3: Verify Part 3 Still Works

- ✅ ArgoCD syncs automatically
- ✅ Self-healing works
- ✅ Version changes work
- ✅ Application accessible on port 8888

## Troubleshooting

### GitLab Not Starting

```bash
# Check pods
kubectl get pods -n gitlab

# Check logs
make logs

# Increase Docker resources if needed
```

### Port-Forward Issues

```bash
# Kill existing port-forwards
pkill -f "port-forward.*gitlab"

# Restart
make gitlab-port-forward
```

### Migration Fails

- Ensure repository exists in GitLab
- Verify port-forward is running
- Check GitLab password is correct
- Ensure repository is public

## Clean Commands

```bash
# Remove GitLab (keeps Part 3)
make down

# Full cleanup
make fclean
```


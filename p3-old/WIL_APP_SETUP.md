# Using Wil's Application (wil42/playground) in Part 3

## Quick Answer

**YES, you still need GitHub!** 

Here's why:

## Understanding the Two Components

### 1. DockerHub (The Application Image)
- **Image**: `wil42/playground:v1` and `wil42/playground:v2`
- **What it is**: The actual application code (already built)
- **Your role**: Nothing - it's already there!
- **URL**: https://hub.docker.com/r/wil42/playground

### 2. GitHub (The Kubernetes Manifests)
- **What it is**: Your Kubernetes configuration files
- **Contains**: deployment.yaml, service.yaml, ingress.yaml
- **Your role**: YOU MUST CREATE AND MANAGE THIS
- **Why**: ArgoCD needs manifests in Git to deploy

## What You're Responsible For

You must create a **public GitHub repository** that contains:

```
your-github-repo/
├── deployment.yaml  # Points to wil42/playground:v1 or v2
├── service.yaml     # Service configuration
└── ingress.yaml      # Ingress configuration
```

## The Subject Requirements

1. ✅ Use Wil's pre-made application from DockerHub
2. ❌ Create a public GitHub repository with your manifests
3. ❌ Name must include your login (e.g., `oel-bour-playground-argocd`)
4. ❌ Deploy using ArgoCD (which reads from GitHub)
5. ❌ Demonstrate version switching via Git

## Why Both?

```
GitHub (Your Manifests)          DockerHub (Wil's Images)
     ↓                                   ↓
"This is what I want"            "Here's the app code"
     ↓                                   ↓
  deployment.yaml                 wil42/playground:v1
     ├─ image: wil42/playground:v1 ────┘
     ├─ ports: [8888]
     └─ env: [PORT=8888]
```

Your `deployment.yaml` in GitHub references Wil's image from DockerHub!

## Demonstration Flow

This is what you'll show during the evaluation:

### Step 1: Initial Deployment (v1)
```bash
# GitHub contains:
# deployment.yaml → image: wil42/playground:v1

$ kubectl get pods -n dev
NAME                              READY   STATUS
wil-playground-xxx                1/1     Running

$ curl http://localhost:8888
{"status":"ok", "message": "v1"}
```

### Step 2: Update in GitHub (v2)
```bash
# Edit deployment.yaml in GitHub
# Change: wil42/playground:v1 → wil42/playground:v2
git commit -m "Update to v2"
git push
```

### Step 3: ArgoCD Auto-Syncs
```bash
# ArgoCD detects the change
# Automatically updates the deployment
# Pulls new image from DockerHub

$ curl http://localhost:8888
{"status":"ok", "message": "v2"}  # ← Version changed!
```

## What the Subject Wants to See

They want to verify you understand:

1. **GitOps principle**: Git is the source of truth
2. **ArgoCD automation**: Automatic deployment from Git changes
3. **Version management**: How to switch between v1 and v2
4. **Git repository**: You can manage infrastructure as code

## Setup Instructions

### 1. Create GitHub Repository

```bash
# Repository name MUST include your login
# Examples:
#   oel-bour-playground-argocd
#   oel-bour-wil-playground
#   oel-bour-argocd-wil

git init wil-playground-argocd
cd wil-playground-argocd
```

### 2. Add Manifests

Copy these files from p3/manifests/dev/:

- `deployment.yaml` - Uses wil42/playground:v1
- `service.yaml` - Service configuration
- `ingress.yaml` - Ingress configuration

### 3. Configure ArgoCD

Your ArgoCD Application points to this GitHub repo:

```yaml
# p3/manifests/dev/app.yaml
source:
  repoURL: https://github.com/oel-bour/wil-playground-argocd
  targetRevision: HEAD
  path: .
```

### 4. Test Version Switching

```bash
# Edit deployment.yaml
sed -i 's/wil42\/playground:v1/wil42\/playground:v2/g' deployment.yaml

# Commit and push
git add deployment.yaml
git commit -m "Update to v2"
git push

# Watch ArgoCD sync automatically
# curl to verify version change
```

## Complete File Structure

Your GitHub repository should have:

```
wil-playground-argocd/
├── deployment.yaml      # Line 10: image: wil42/playground:v1
├── service.yaml         # Service config for port 8888
└── ingress.yaml         # Ingress config
```

That's it! Simple and clean.

## Key Points

- ✅ Wil's images are ready on DockerHub (you don't build anything)
- ✅ You create manifests in GitHub (deployment/service/ingress)
- ✅ ArgoCD reads from GitHub and deploys
- ✅ Changing the version in GitHub updates the running app

## Evaluation Check

During evaluation, you'll demonstrate:

1. Create cluster and ArgoCD: `make up`
2. Show initial deployment: `curl http://localhost:8888` → v1
3. Edit deployment.yaml in GitHub: change to v2
4. Push to GitHub: `git push`
5. Show ArgoCD syncs: Watch in ArgoCD UI or command
6. Verify version change: `curl http://localhost:8888` → v2

This proves you understand GitOps! 🎯


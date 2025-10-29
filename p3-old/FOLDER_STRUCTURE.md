# P3 Folder Structure Explanation

## Complete Directory Tree

```
p3/
├── 📄 Makefile                 # Build commands (`make up`, `make down`, etc.)
├── 📄 setup.sh                 # Initial setup script
├── 📄 README.md                # Project documentation
│
├── 📂 manifests/               # Kubernetes manifests directory
│   ├── 📂 argocd/             # Files for ArgoCD namespace
│   │   ├── namespace.yaml      # Creates "argocd" namespace
│   │   ├── resource.yaml       # ArgoCD installation manifests
│   │   └── ingress.yaml        # ArgoCD UI access configuration
│   │
│   └── 📂 dev/                 # Files for dev namespace
│       ├── namespace.yaml      # Creates "dev" namespace
│       ├── app.yaml            # ⭐ ArgoCD Application resource
│       ├── deployment.yaml     # Wil's app deployment (v1)
│       ├── deployment-v1.yaml  # Backup/copy of v1
│       ├── service.yaml        # Service configuration
│       ├── ingress.yaml        # Ingress configuration
│       └── kustomization.yaml  # Kustomize config (optional)
│
├── 📂 scripts/                 # Automation scripts
│   ├── prerequisities.sh       # Install Docker, kubectl, k3d
│   ├── k3d.sh                  # Create K3D cluster
│   ├── argocd.sh               # Install ArgoCD
│   ├── argocd-simple.sh        # Simplified ArgoCD install
│   └── dev.sh                  # Deploy dev application
│
└── 📂 shared/                  # Shared resources
    └── kubeconfig              # K3D cluster kubeconfig

📚 Documentation files (recently created):
├── EVALUATION_CHECKLIST.md
├── GITHUB_REPO_SETUP.md
├── GITHUB_SETUP_STEPS.md
├── SETUP_INSTRUCTIONS.md
└── WIL_APP_SETUP.md
```

## Key Files Explained

### 🎯 Most Important File: `manifests/dev/app.yaml`

This is the **ArgoCD Application** resource. It tells ArgoCD:
- Where to find your manifests (GitHub repository)
- Which namespace to deploy to (dev)
- How to sync (automatically)
- What to do if someone manually changes things (self-heal)

```yaml
metadata:
  name: wil-playground-app
  namespace: argocd
spec:
  source:
    repoURL: https://github.com/oelbourki/wil-playground-argocd  ← Points to GitHub
    path: .                        ← Uses all files in repo root
  destination:
    server: https://kubernetes.default.svc
    namespace: dev                 ← Deploys to dev namespace
  syncPolicy:
    automated:                     ← Auto-syncs when Git changes
      selfHeal: true
      prune: true
```

### 📝 Manifest Files (for GitHub repository)

These 3 files will go into your GitHub repository:

1. **deployment.yaml** - The application deployment
   - Uses `wil42/playground:v1` image
   - Runs on port 8888
   - Currently references v1, will switch to v2

2. **service.yaml** - Kubernetes service
   - Exposes the pod on port 8888
   - Type: ClusterIP

3. **ingress.yaml** - Ingress configuration
   - Routes external traffic to the service
   - Access via port 8888

### 🚀 Scripts Directory

- **prerequisities.sh**: Installs all required software (Docker, kubectl, k3d)
- **k3d.sh**: Creates the K3D Kubernetes cluster
- **argocd-simple.sh**: Installs ArgoCD
- **dev.sh**: Creates the ArgoCD Application resource

### 🏗️ Build Process

When you run `make up`, this is what happens:

```
make up
  ↓
1. Check prerequisites (Docker, kubectl, k3d)
  ↓
2. prerequisities.sh (if on Linux)
  ↓
3. k3d.sh → Creates K3D cluster
  ↓
4. argocd-simple.sh → Installs ArgoCD in "argocd" namespace
  ↓
5. dev.sh → Creates ArgoCD Application
  ↓
6. ArgoCD reads app.yaml
  ↓
7. ArgoCD connects to GitHub repository
  ↓
8. ArgoCD pulls manifests from GitHub
  ↓
9. ArgoCD deploys to "dev" namespace
  ↓
10. Done! Application running
```

## How GitOps Works in This Structure

### Current State (What's in p3/)

```
p3/manifests/dev/app.yaml
    ↓
    Tells ArgoCD: "Go to GitHub and get these files"
    ↓
    repoURL: https://github.com/oelbourki/wil-playground-argocd
              ↓
         (Doesn't exist yet!)
```

### What You Need to Create

```
GitHub: oelbourki/wil-playground-argocd
├── deployment.yaml  ← Points to wil42/playground:v1
├── service.yaml     ← Service on port 8888
└── ingress.yaml     ← Ingress configuration
```

### The Flow

```
1. p3/manifests/dev/app.yaml (in your local p3/)
   ↓ "Points to GitHub"
2. GitHub repository (you create this)
   │ Contains: deployment.yaml, service.yaml, ingress.yaml
   ↓
3. ArgoCD reads from GitHub
   ↓
4. Deploys to Kubernetes (dev namespace)
   ↓
5. Application runs!
```

## Why Two Locations?

You might wonder: Why have files in both p3/ and GitHub?

- **p3/manifests/dev/**: These are the **setup/configuration** files
  - They configure ArgoCD itself
  - They tell ArgoCD where to find your **actual** manifests
  - These are part of your project structure

- **GitHub Repository**: This contains the **actual application** manifests
  - ArgoCD reads these to deploy the app
  - You modify these to update the application
  - This is what demonstrates GitOps

## Summary

### What's Already Set Up ✅
- p3/manifests/dev/app.yaml points to GitHub
- Scripts to set up everything
- Kubernetes manifests for configuration

### What's Missing ❌
- GitHub repository: `oelbourki/wil-playground-argocd`
  - Contains: deployment.yaml, service.yaml, ingress.yaml

### What You Need to Do
1. Create GitHub repository
2. Copy 3 files from p3/manifests/dev/ to GitHub repo
3. Push to GitHub
4. Run `make up` in p3/
5. Done!


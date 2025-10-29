# Push Files to GitHub Repository

## Files to Push

You only need these **3 files** from `p3/manifests/dev/`:

1. **deployment.yaml** - Wil's app deployment
2. **service.yaml** - Service configuration  
3. **ingress.yaml** - Ingress configuration

## Commands to Push

If your repository is already created at `https://github.com/oelbourki/wil-playground-argocd`, run these commands:

```bash
# Navigate to the cloned repository
cd ~/wil-playground-argocd

# Copy the 3 files from p3
cp ~/Inception-of-Things/p3/manifests/dev/deployment.yaml .
cp ~/Inception-of-Things/p3/manifests/dev/service.yaml .
cp ~/Inception-of-Things/p3/manifests/dev/ingress.yaml .

# Verify files
ls -la
# Should show:
# deployment.yaml
# service.yaml
# ingress.yaml
# (plus .git folder and any other files)

# Add and commit
git add deployment.yaml service.yaml ingress.yaml
git commit -m "Initial deployment with wil42/playground:v1"
git push origin main
```

## What Gets Pushed

Your GitHub repository will only contain:
```
wil-playground-argocd/
├── deployment.yaml    (uses wil42/playground:v1)
├── service.yaml       (service on port 8888)
└── ingress.yaml       (ingress configuration)
```

## NOT What Gets Pushed

**DO NOT** push these files:
- ❌ p3/manifests/dev/app.yaml (this is the ArgoCD Application resource, stays in p3)
- ❌ Any other files from p3/
- ❌ The p3/ folder itself

## Why Only These 3 Files?

These 3 files are the **Kubernetes manifests** that ArgoCD will read from GitHub:
- They define WHAT to deploy (the deployment)
- They define HOW to expose it (service and ingress)
- ArgoCD reads them from GitHub and applies them to the cluster

The app.yaml file stays in p3 because:
- It's the ArgoCD Application resource
- It tells ArgoCD where to find these 3 manifests (the GitHub repo)
- It's applied directly to the cluster (not pulled from Git)

## After Pushing

Once these 3 files are on GitHub, when you run `make up` in p3:

1. ArgoCD reads app.yaml from p3/manifests/dev/
2. app.yaml points to your GitHub repository
3. ArgoCD pulls the 3 manifest files from GitHub
4. ArgoCD deploys them to the dev namespace
5. Application runs on port 8888!

## Verify on GitHub

After pushing, go to:
```
https://github.com/oelbourki/wil-playground-argocd
```

You should see:
- deployment.yaml
- service.yaml
- ingress.yaml

That's it! Just 3 files. ✅


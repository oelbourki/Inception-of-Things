# Introduction
This app launches a kubernetes cluster using [k3d](https://github.com/artainmo/DevOps/tree/main/kubernetes#k3d---launch-local-kubernetes-cluster) wherein [Argo-CD](https://github.com/artainmo/DevOps/tree/main/kubernetes#argo-cd) is used to synchronize the running kubernetes cluster with a [git repository](https://github.com/artainmo/inception-of-things/tree/main/p3/app) containing kubernetes configuration files to run as an app inside the kubernetes cluster. This automates moving files from a development to production environment and is part of the [CI/CD pipeline](https://github.com/artainmo/DevOps#CICD-pipelines).

# Use
### Prerequisites
This app is designed for **Ubuntu/Linux**. Make sure you have:
- Docker installed and running
- kubectl installed
- k3d installed
- sudo access for installing packages

The setup script will automatically install:
- ArgoCD CLI (if not present)
- xsel (for clipboard support)

### Start
```
make
```
Restart the whole app with `make re`.<br>
Remove the app and clean workspace with `make clean`.<br>

For more advanced commands look at the makefile.

### Manual Installation (if needed)
If you need to install dependencies manually:
```bash
sudo apt-get update
sudo apt-get install -y xsel
sudo apt-get install -y gh  # GitHub CLI (optional, for verification)

# Install ArgoCD CLI
curl -sSL -o argocd-linux-amd64 https://github.com/argoproj/argo-cd/releases/latest/download/argocd-linux-amd64
sudo install -m 555 argocd-linux-amd64 /usr/local/bin/argocd
rm argocd-linux-amd64
```

# Bonus Configuration Files - Detailed Explanation

This document explains **every configuration file** in the `bonus/` folder for the evaluator.

## File Structure

```
bonus/
├── README.md                    # Basic setup instructions
├── scripts/
│   ├── gitlab.sh               # GitLab installation script
│   └── update_repo.sh          # Repository migration script
└── confs/
    └── deploy.yaml             # ArgoCD Application configuration
```

---

## 1. `bonus/scripts/gitlab.sh`

### Purpose
Installs GitLab in the K3D Kubernetes cluster using Helm charts.

### Why This Approach?
- **Complexity**: GitLab has 10+ components (database, Redis, web UI, runner, etc.)
- **Helm Charts**: Official GitLab charts handle all dependencies automatically
- **Production-Ready**: Pre-configured with best practices
- **Latest Version**: Always uses latest official GitLab from charts.gitlab.io

### Line-by-Line Explanation

```bash
#!/bin/bash
```
Standard bash shebang.

```bash
sudo apt install git
```
Installs Git (required for repository cloning/operations).

```bash
sudo kubectl create namespace gitlab
```
Creates dedicated `gitlab` namespace for isolation and organization.

```bash
sudo snap install helm --classic
```
Installs Helm v3 (package manager for Kubernetes). `--classic` allows full system access.

```bash
HOST_ENTRY="127.0.0.1 gitlab.k3d.gitlab.com"
# ... adds to /etc/hosts
```
Adds local DNS entry so `gitlab.k3d.gitlab.com` resolves to localhost. Required for GitLab web UI access.

```bash
sudo helm repo add gitlab https://charts.gitlab.io/
sudo helm repo update
```
Adds official GitLab Helm repository and updates index.

```bash
sudo helm upgrade --install gitlab gitlab/gitlab \
  -n gitlab \
  -f https://gitlab.com/gitlab-org/charts/gitlab/raw/master/examples/values-minikube-minimum.yaml \
  --set global.hosts.domain=k3d.gitlab.com \
  --set global.hosts.externalIP=0.0.0.0 \
  --set global.hosts.https=false \
  --timeout 600s
```

**Configuration Explanation**:
- `upgrade --install`: Install if missing, upgrade if exists (idempotent)
- `-n gitlab`: Deploy to gitlab namespace
- `-f values-minikube-minimum.yaml`: Uses minimal resource configuration (suitable for local/dev)
- `global.hosts.domain`: Sets GitLab domain to `k3d.gitlab.com`
- `global.hosts.externalIP=0.0.0.0`: Makes GitLab accessible on all interfaces
- `global.hosts.https=false`: Disables HTTPS (HTTP only for local development)
- `--timeout 600s`: Allows 10 minutes for installation (GitLab takes time)

```bash
sudo kubectl wait --for=condition=ready --timeout=1200s pod -l app=webservice -n gitlab
```
Waits up to 20 minutes for GitLab web service pod to be ready. GitLab initialization is slow.

```bash
sudo kubectl get secret gitlab-gitlab-initial-root-password -n gitlab -o jsonpath="{.data.password}" | base64 --decode
```
Retrieves auto-generated root password from Kubernetes secret (base64 encoded).

```bash
sudo kubectl port-forward svc/gitlab-webservice-default -n gitlab 80:8181 2>&1 >/dev/null &
```
Forwards local port 80 to GitLab service port 8181. This allows accessing GitLab at `http://localhost` or `http://gitlab.k3d.gitlab.com`.

### Key Points
- ✅ Uses official GitLab Helm charts (latest version)
- ✅ Minimal configuration for local development
- ✅ HTTP only (no TLS/HTTPS complexity)
- ✅ Port-forward for external access
- ✅ Auto-generated root password

---

## 2. `bonus/scripts/update_repo.sh`

### Purpose
Migrates the `wil-playground-argocuwait` repository from GitHub to local GitLab and updates ArgoCD.

### Prerequisites
- GitLab must be running
- GitLab repository must be created manually in UI: `root/oelbourki` (or `root/oel-bour`)

### Line-by-Line Explanation

```bash
username="oel-bour"
```
Hardcoded username (should be dynamic like Part 3 uses `$(whoami)`).

```bash
GITLAB_PASS=$(sudo kubectl get secret gitlab-gitlab-initial-root-password -n gitlab -o jsonpath="{.data.password}" | base64 --decode)
```
Retrieves GitLab root password for authentication.

```bash
sudo echo "machine gitlab.k3d.gitlab.com
login root
password ${GITLAB_PASS}" > ~/.netrc
```
Creates `.netrc` file for Git credential storage. This allows Git operations without interactive password prompts.

```bash
sudo mv ~/.netrc /root/
sudo chmod 600 /root/.netrc
```
Moves `.netrc` to root home (if script runs as root) and sets restrictive permissions.

```bash
sudo git clone http://gitlab.k3d.gitlab.com/root/${username}.git git_repo
```
Clones the **empty** GitLab repository (must be created in GitLab UI first).

```bash
sudo git clone https://github.com/oelbourki/${username}.git git_${username}
```
Clones the **source** repository from GitHub (contains the manifests).

```bash
#ifndef mv git_${username}/manifests git_repo/
```
Copies the `manifests/` directory from GitHub repo to GitLab repo.

```bash
sudo rm -rf git_${username}/
```
Removes temporary GitHub clone (keeps only GitLab version).

```bash
cd git_repo
sudo git add *
sudo git commit -m "update"
sudo git push
```
Stages, commits, and pushes manifests to GitLab repository.

```bash
sudo kubectl apply -f ../confs/deploy.yaml
```
Applies ArgoCD Application configuration that points to GitLab instead of GitHub.

### Key Points
- ✅ Preserves Git history structure
- ✅ Transfers all manifest files
- ✅ Updates ArgoCD to use GitLab
- ⚠️ Requires manual repository creation first
- ⚠️ Uses hardcoded username

---

## 3. `bonus/confs/deploy.yaml`

### Purpose
ArgoCD Application resource that configures ArgoCD to watch the **local GitLab repository** instead of GitHub.

### Comparison: Part 3 vs Bonus

**Part 3 (GitHub)**:
```yaml
source:
  repoURL: https://github.com/oelbourki/wil-playground-argocd
  targetRevision: HEAD
  path: manifests
```

**Bonus (Local GitLab)**:
```yaml
source:
  repoURL: http://gitlab-webservice-default.gitlab.svc:8181/root/oelbourki.git
  targetRevision: HEAD
  path: manifests
```

### Line-by-Line Explanation

```yaml
apiVersion: argoproj.io/v1alpha1
kind: Application
```
Standard ArgoCD Application resource (GitOps configuration).

```yaml
metadata:
  name: wil-app
  namespace: argocd
```
- `name`: Application name in ArgoCD UI
- `namespace`: ArgoCD namespace (where ArgoCD is installed)

```yaml
spec:
  project: default
```
ArgoCD project (access control grouping). `default` allows all.

```yaml
  source:
    repoURL: http://gitlab-webservice-default.gitlab.svc:8181/root/oelbourki.git
    targetRevision: HEAD
    path: manifests
```

**Repository URL Breakdown**:
- `http://`: HTTP protocol (no TLS)
- `gitlab-webservice-default`: Kubernetes Service name (GitLab web service)
- `.gitlab`: Namespace where GitLab runs
- `.svc`: Kubernetes internal service DNS domain
- `:8181`: GitLab internal HTTP port
- `/root/oelbourki.git`: GitLab repository path (user `root`, project `oelbourki`)

**Why Kubernetes Service DNS?**
- Pods can communicate using internal cluster DNS
- No need for external networking
- More secure (internal only)
- Faster (no network hop)

**targetRevision**: `HEAD` means "latest commit on default branch"

**path**: `manifests` - directory containing Kubernetes manifests (same as Part 3)

```yaml
  destination:
    server: https://kubernetes.default.svc
    namespace: dev
```
- `server`: Target Kubernetes cluster (`kubernetes.default.svc` = local cluster)
- `namespace`: Where to deploy resources (`dev` namespace)

```yaml
  syncPolicy:
    automated:
      prune: true
      selfHeal: true
```

**Automated Sync Policy**:
- `automated`: ArgoCD syncs automatically when Git changes
- `prune`: Remove resources if deleted from Git
- `selfHeal`: Revert manual changes to match Git state

**Missing Options** (compared to Part 3):
- No `syncOptions` (like `CreateNamespace=true`)
- No `revisionHistoryLimit`
- Simpler configuration for bonus

### Key Differences from Part 3

| Aspect | Part 3 | Bonus |
|--------|--------|-------|
| **Repository** | External GitHub | Local GitLab |
| **URL Type** | Public HTTPS | Internal HTTP |
| **Authentication** | Public (none) | Internal cluster |
| **Network** | Internet | Cluster DNS |
| **Access** | Anyone with URL | Cluster-internal only |

---

## Summary: What Each File Does

1. **`gitlab.sh`**: Installs GitLab → Makes GitLab available in cluster
2. **`update_repo.sh`**: Migrates code → Transfers repository to GitLab
3. **`deploy.yaml`**: Configures ArgoCD → Points ArgoCD to GitLab

### The Complete Flow

```
1. gitlab.sh runs
   ↓
2. GitLab installed in cluster
   ↓
3. Repository created manually in GitLab UI
   ↓
4. update_repo.sh runs
   ↓
5. Manifests copied from GitHub to GitLab
   ↓
6. deploy.yaml applied
   ↓
7. ArgoCD watches GitLab instead of GitHub
   ↓
8. Code changes in GitLab → ArgoCD syncs → Kubernetes updates
```

---

## Testing & Verification

### 1. Verify GitLab Installation
```bash
kubectl get pods -n gitlab
kubectl get svc -n gitlab
```

### 2. Verify Repository Migration
```bash
# Check GitLab UI shows repository
# Check files exist in GitLab
```

### 3. Verify ArgoCD Configuration
```bash
kubectl get application wil-app -n argocd
kubectl describe application wil-app -n argocd
```

### 4. Test Sync
```bash
# Make change in GitLab repo
# Push to GitLab
# Watch ArgoCD sync automatically
kubectl get pods -n dev
```

---

## Common Questions During Evaluation

**Q: Why Helm instead of plain Kubernetes manifests?**
A: GitLab has 10+ interdependent components. Helm manages all dependencies, configurations, and lifecycle. Official GitLab charts are production-tested.

**Q: Why namespace `gitlab`?**
A: Isolation - separates GitLab resources from ArgoCD and application resources. Sos of best practice.

**Q: Why Kubernetes Service DNS instead of external URL?**
A: Internal cluster communication is more secure and faster. No need for external networking.

**Q: Why HTTP instead of HTTPS?**
A: Local development - avoids certificate management complexity. Production would use HTTPS.

**Q: How does ArgoCD access GitLab?**
A: ArgoCD pods use Kubernetes Service DNS (`gitlab-webservice-default.gitlab.svc`) to connect to GitLab. This works because both run in the same cluster.

**Q: What if GitLab is down?**
A: ArgoCD will show sync errors until GitLab is available. Once GitLab is back, ArgoCD automatically retries.


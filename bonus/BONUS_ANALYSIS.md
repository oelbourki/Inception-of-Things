# Bonus Part - Deep Analysis & Requirements

## Overview

The Bonus extends **Part 3** by integrating **GitLab** as a local Git repository, replacing GitHub. This creates a **complete local CI/CD pipeline** where all components run in your K3D cluster.

## Requirements Breakdown

### Core Requirements

1. **GitLab must run locally** (in K3D cluster, not on host machine)
2. **Latest official GitLab version** (via Helm charts from GitLab)
3. **Dedicated namespace**: `gitlab` 
4. **Part 3 must still work** - ArgoCD, dev app, everything
5. **ArgoCD must use local GitLab** instead of GitHub
6. **Everything in `bonus/` folder** at repository root

### Evaluation Checklist

#### 1. Configuration Files Explanation
- ✅ Evaluator checks `bonus/` folder files
- ✅ You must explain each configuration file's purpose
- ✅ Show understanding of GitLab, ArgoCD, and integration

#### 2. GitLab Testing
- ✅ Create a new repository **with the evaluated group**
- ✅ Add code to the repository
- ✅ Verify operation is successful in GitLab UI
- ✅ This proves GitLab works end-to-end

#### 3. Part 3 Integration Testing
- ✅ **ArgoCD must use local GitLab repo** (not GitHub)
- ✅ Verify synchronization works
- ✅ Test version changes (v1 → v2 like Part 3)
- ✅ Ensure no errors in deployment

## Current Bonus Folder Structure

```
bonus/
├── README.md                    # Basic instructions
├── scripts/
│   ├── gitlab.sh               # Installs GitLab via Helm
│   └── update_repo.sh          # Migrates repo from GitHub to GitLab
└── confs/
    └── deploy.yaml             # ArgoCD Application using GitLab repo
```

## Detailed File Analysis

### 1. `bonus/scripts/gitlab.sh`

**Purpose**: Installs GitLab in the K3D cluster using Helm

**What it does**:
1. Installs `git` and `helm` packages
2. Creates `gitlab` namespace
3. Adds `/etc/hosts` entry: `127.0.0.1 gitlab.k3d.gitlab.com`
4. Installs GitLab via Helm chart with minimal configuration
5. Waits for GitLab pods to be ready
6. Retrieves and displays root password
7. Sets up port-forward for GitLab web UI (port 80)

**Key Configuration**:
```bash
--set global.hosts.domain=k3d.gitlab.com
--set global.hosts.externalIP=0.0.0.0
--set global.hosts.https=false
```
- Uses HTTP (not HTTPS) for local development
- Domain: `gitlab.k3d.gitlab.com`
- Accessible via port-forward on `localhost:80`

**Service Name**: `gitlab-webservice-default` (port 8181 internally)

### 2. `bonus/scripts/update_repo.sh`

**Purpose**: Migrates the wil-playground repository from GitHub to local GitLab

**What it does**:
1. Gets GitLab root password from Kubernetes secret
2. Sets up Git credentials in `~/.netrc` for authentication
3. Clones the **empty** GitLab repo (must be created manually first)
4. Clones the **source** repo from GitHub
5. Copies `manifests/` directory from GitHub repo to GitLab repo
6. Commits and pushes to GitLab
7. Updates ArgoCD Application to use GitLab repo

**Prerequisites**:
- GitLab repository must exist: `root/oelbourki` (or `root/oel-bour`)
- Repository must be created **manually** in GitLab UI first

**GitLab Repo URL**: `http://gitlab-webservice-default.gitlab.svc:8181/root/oelbourki.git`
- Uses internal Kubernetes service DNS
- Port 8181 (GitLab internal web service port)

### 3. `bonus/confs/deploy.yaml`

**Purpose**: ArgoCD Application resource pointing to local GitLab

**Key Differences from Part 3**:
```yaml
# Part 3 (GitHub):
repoURL: https://github.com/oelbourki/wil-playground-argocd

# Bonus (Local GitLab):
repoURL: http://gitlab-webservice-default.gitlab.svc:8181/root/oelbourki.git
```

**What it does**:
- Creates ArgoCD Application in `argocd` namespace
- Points to local GitLab repository
- Uses `manifests` path (same as đart 3)
- Enables automated sync with self-heal and prune

**Service URL Explanation**:
- `gitlab-webservice-default`: GitLab web service name
- `.gitlab`: Namespace
- `.svc`: Kubernetes service DNS
- `:8181`: GitLab internal HTTP port

## Integration Flow

### Current Flow (Part 3)
```
GitHub Repository → ArgoCD → Kubernetes Resources
```

### Bonus Flow
```
Local GitLab Repository → ArgoCD → Kubernetes Resources
     ↑
  (Local push/pull)
```

### Complete Workflow

1. **Setup GitLab** (one time)
   ```bash
   ./bonus/scripts/gitlab.sh
   # Wait 15-20 minutes for GitLab to start
   ```

2. **Create Repository in GitLab UI**
   - Access: `http://gitlab.k3d.gitlab.com` (via port-forward)
   - Login: `root` / [password from secret]
   - Create project: `oelbourki` (or your username)
   - Make it public

3. **Migrate Repository**
   ```bash
   ./bonus/scripts/update_repo.sh
   # Copies manifests from GitHub to GitLab
   ```

4. **Update ArgoCD Application**
   ```bash
   kubectl apply -f bonus/confs/deploy.yaml
   # ArgoCD now watches GitLab instead of GitHub
   ```

5. **Test Version Changes**
   - Edit manifest in GitLab (change image v1 → v2)
   - Push to GitLab
   - ArgoCD automatically syncs
   - Verify app updates in Kubernetes

## Gaps & Improvements Needed

### Issues with Current Implementation

1. **Manual Steps Required**
   - GitLab repository must be created manually
   - Port-forward must be running for GitLab access
   - No automation for initial setup

2. **Hardcoded Values**
   - Username hardcoded as `oel-bour` or `oelbourki`
   - Repository name hardcoded
   - No dynamic username detection

3. **No Makefile Integration**
   - Bonus doesn't follow p3-restructure pattern
   - No `make` commands for setup
   - Difficult to integrate with Part 3

4. **Port Configuration**
   - GitLab port-forward on port 80 (conflicts with k3d default)
   - No Ingress configuration for GitLab
   - Manual port-forward management

5. **No Integrated Setup**
   - Bonus is standalone, not integrated with `p3-restructure`
   - Can't run `make up` to get everything working
   - Requires running Part 3 first, then bonus separately

### Recommended Improvements

1. **Restructure Bonus Following p3-restructure Pattern**
   ```
   bonus/
   ├── Makefile                 # make up, make down, etc.
   ├── setup.sh                 # Initial setup
   ├── README.md                # Comprehensive docs
   ├── scripts/
   │   ├── prerequisites.sh     # Install Helm, git, etc.
   │   ├── gitlab.sh            # Install GitLab via Helm
   │   ├── migrate-repo.sh      # Migrate GitHub → GitLab
   │   └── configure-argocd.sh  # Update ArgoCD app
   └── manifests/
       ├── gitlab/
       │   └── namespace.yaml   # GitLab namespace
       └── argocd/
           └── app-gitlab.yaml  # ArgoCD app for GitLab repo
   ```

2. **Automate Repository Creation**
   - Use GitLab API to create repository programmatically
   - Or provide clear instructions in script output

3. **Dynamic Username**
   - Use `$(whoami)` for username detection
   - Make repository name configurable

4. **Better GitLab Access**
   - Use Ingress instead of port-forward
   - Or dedicated port mapping in k3d config

5. **Integration with Part 3**
   - Option 1: Extend `p3-restructure` to optionally use GitLab
   - Option 2: Make bonus work alongside Part 3
   - Option 3: Create unified setup script

## Testing Checklist for Evaluation

### 1. Configuration Files (What Evaluator Checks)

**Files to Explain**:
- `bonus/scripts/gitlab.sh` - GitLab installation
- `bonus/scripts/update_repo.sh` - Repository migration
- `bonus/confs/deploy.yaml` - ArgoCD configuration
- Any Helm values files
- Namespace manifests
- Ingress configurations (if any)

**Key Points to Explain**:
- Why Helm is used (easiest way to install GitLab)
- GitLab namespace isolation
- Service URLs and DNS resolution
- ArgoCD integration mechanism
- Port forwarding vs Ingress trade-offs

### 2. GitLab Testing Steps

1. **Access GitLab**
   ```bash
   kubectl port-forward svc/gitlab-webservice-default -n gitlab 8082:8181
   # Open: http://localhost:8082
   ```

2. **Login**
   - Username: `root`
   - Password: `kubectl get secret gitlab-gitlab-initial-root-password -n gitlab -o jsonpath="{.data.password}" | base64 --decode`

3. **Create Repository** (with evaluator)
   - Name: `wil-playground-argocd`
   - Visibility: Public
   - Initialize with README: No

4. **Add Code**
   - Clone repo locally
   - Add sample file: `echo "test" > test.txt`
   - Commit and push
   - Verify in GitLab UI

### 3. Part 3 Integration Testing

1. **Verify ArgoCD Application**
   ```bash
   kubectl get application wil-app -n argocd
   kubectl get application wil-app -n argocd -o yaml
   ```

2. **Check Repository URL**
   - Should point to GitLab, not GitHub
   - Verify sync status is "Synced"

3. **Test Version Change**
   ```bash
   # Edit deployment in GitLab
   # Change image: wil42/playground:v1 → v2
   # Push to GitLab
   # Watch ArgoCD sync automatically
   ```

4. **Verify Application**
   ```bash
   curl http://localhost:8888/
   # Should show updated version
   ```

## Key Concepts Explained

### 1. Why Helm for GitLab?

GitLab is **complex** with many components:
- PostgreSQL database
- Redis cache
- Gitaly (Git storage)
- GitLab Rails (web UI)
- GitLab Runner (CI/CD)
- Multiple sidecars

Helm charts:
- ✅ Pre-configured with sensible defaults
- ✅ Manages all dependencies
- ✅ Handles resource limits
- ✅ Production-ready configuration
- ✅ Official GitLab support

### 2. Kubernetes Service DNS

GitLab service URL: `http://gitlab-webservice-default.gitlab.svc:8181`

Breaking it down:
- `gitlab-webservice-default`: Service name
- `gitlab`: Namespace
- `svc`: Service subdomain (Kubernetes internal DNS)
- `8181`: Port number

This allows pods to communicate using internal cluster DNS.

### 3. Repository Migration Strategy

The `update_repo.sh` script:
1. Clones from GitHub (source of truth)
2. Clones from GitLab (empty, newly created)
3. Copies manifests directory
4. Pushes to GitLab

This ensures:
- ✅ All manifests are transferred
- ✅ Git history is preserved (if needed)
- ✅ ArgoCD can immediately sync

### 4. ArgoCD Repository Configuration

ArgoCD needs:
- **Repository URL**: Where to fetch manifests
- **gate**: Authentication credentials (if private)
- **Path**: Which directory contains manifests
- **Target Revision**: Branch/tag to monitor

For local GitLab:
- URL uses Kubernetes service DNS
- No authentication needed (public repo or internal cluster)
- Same path as GitHub: `manifests`
- HEAD branch for latest changes

## Summary

### What Works Well

✅ GitLab installation via Helm  
✅ Basic repository migration  
✅ ArgoCD integration concept  

### What Needs Improvement

⚠️ Manual repository creation  
⚠️ No Makefile/integration  
⚠️ Hardcoded values  
⚠️ No automated testing  
⚠️ Port-forward management  

### Next Steps

1. Restructure bonus folder following p3-restructure pattern
2. Create comprehensive Makefile
3. Automate repository creation
4. Integrate with Part 3 setup
5. Add documentation for each configuration file
6. Create testing scripts for evaluation


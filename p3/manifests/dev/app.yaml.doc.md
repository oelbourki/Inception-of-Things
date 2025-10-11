# app.yaml Documentation (ArgoCD Application)

## Purpose

The `app.yaml` file defines an ArgoCD **Application** Custom Resource Definition (CRD) that connects a Git repository to a Kubernetes cluster. This is the core resource that enables GitOps - automated deployment and synchronization from Git.

## Overview

This Application CRD:
- Points to a Git repository
- Specifies which path contains manifests
- Defines the target Kubernetes namespace
- Configures automated sync and self-healing
- Enables namespace auto-creation

## Complete File

```yaml
apiVersion: argoproj.io/v1alpha1
kind: Application
metadata:
  name: demo-app
  namespace: argocd
  labels:
    app.kubernetes.io/name: demo-app
    app.kubernetes.io/version: "1.0.0"
spec:
  project: default
  source:
    repoURL: https://github.com/oelbourki/demo-argocd-repo
    targetRevision: HEAD
    path: manifests
  destination:
    server: https://kubernetes.default.svc
    namespace: demo
  syncPolicy:
    automated:
      selfHeal: true
      prune: true
    syncOptions:
    - CreateNamespace=true
    - PrunePropagationPolicy=foreground
    - PruneLast=true
  revisionHistoryLimit: 10
```

## Breakdown

### API Version and Kind

```yaml
apiVersion: argoproj.io/v1alpha1
kind: Application
```

- **API Group**: `argoproj.io/v1alpha1` (ArgoCD CRD)
- **Kind**: Application (ArgoCD's custom resource)

**Not** a native Kubernetes resource - requires ArgoCD installed.

### Metadata

```yaml
metadata:
  name: demo-app
  namespace: argocd
  labels:
    app.kubernetes.io/name: demo-app
    app.kubernetes.io/version: "1.0.0"
```

**name**: `demo-app`
- Identifier for this Application
- Shown in ArgoCD UI
- Used in CLI: `argocd app get demo-app`

**namespace**: `argocd`
- **Must be in ArgoCD namespace**
- ArgoCD watches this namespace for Applications
- Don't confuse with destination namespace

**labels**: Standard Kubernetes labels
- For filtering and organization
- Shown in ArgoCD UI

### Project

```yaml
spec:
  project: default
```

**ArgoCD Project**: Logical grouping of applications
- `default`: Built-in project (no restrictions)
- Can create custom projects with RBAC, allowed sources, etc.

### Source Configuration

```yaml
spec:
  source:
    repoURL: https://github.com/oelbourki/demo-argocd-repo
    targetRevision: HEAD
    path: manifests
```

**repoURL**: `https://github.com/oelbourki/demo-argocd-repo`
- Git repository URL
- ArgoCD clones this repo
- Can be GitHub, GitLab, Bitbucket, etc.
- **Public repo** (no credentials needed)
- For private: add credentials in ArgoCD

**targetRevision**: `HEAD`
- Git reference to track
- `HEAD`: Latest commit on default branch
- Can be: branch name (`main`), tag (`v1.0.0`), commit SHA

**path**: `manifests`
- Directory in repo containing Kubernetes manifests
- ArgoCD applies all YAML files in this path
- Supports nested directories

**Example repo structure**:
```
demo-argocd-repo/
├── README.md
└── manifests/          ← This path
    ├── deployment.yaml
    ├── service.yaml
    └── ingress.yaml
```

### Destination

```yaml
spec:
  destination:
    server: https://kubernetes.default.svc
    namespace: demo
```

**server**: `https://kubernetes.default.svc`
- Target Kubernetes cluster
- `kubernetes.default.svc`: The cluster where ArgoCD is running
- For remote clusters: specify different API server URL

**namespace**: `demo`
- Target namespace for deployed resources
- All manifests deployed here
- Created automatically if `CreateNamespace=true`

### Sync Policy

```yaml
spec:
  syncPolicy:
    automated:
      selfHeal: true
      prune: true
    syncOptions:
      - CreateNamespace=true
      - PrunePropagationPolicy=foreground
      - PruneLast=true
```

#### Automated Sync

```yaml
automated:
  selfHeal: true
  prune: true
```

**automated**: Enable automatic synchronization
- ArgoCD syncs changes without manual intervention
- Polls Git every 3 minutes (default)
- Applies changes automatically

**selfHeal**: `true`
- Revert manual changes
- If someone runs `kubectl delete pod`, ArgoCD recreates it
- Ensures cluster matches Git exactly

**prune**: `true`
- Delete resources removed from Git
- If you remove a file from Git, ArgoCD deletes the resource
- Keeps cluster clean

#### Sync Options

```yaml
syncOptions:
  - CreateNamespace=true
  - PrunePropagationPolicy=foreground
  - PruneLast=true
```

**CreateNamespace=true**
- Auto-create target namespace if it doesn't exist
- No need to manually create `demo` namespace

**PrunePropagationPolicy=foreground**
- How to delete resources
- `foreground`: Delete dependents first, then owner
- Ensures clean deletion order

**PruneLast=true**
- Run prune as last step
- Prevents accidental deletion before sync

### Revision History

```yaml
spec:
  revisionHistoryLimit: 10
```

**revisionHistoryLimit**: `10`
- Number of ReplicaSets to keep for rollback
- Similar to Deployment history
- Allows rollback to previous versions

## How It Works

### Initial Deployment

```
1. kubectl apply -f app.yaml
    ↓
2. ArgoCD Application Controller detects new Application
    ↓
3. Clones Git repository
    ↓
4. Reads manifests from 'manifests/' directory
    ↓
5. Creates 'demo' namespace (CreateNamespace=true)
    ↓
6. Applies all manifests to 'demo' namespace
    ↓
7. Monitors resource status
    ↓
8. Reports sync status in UI
```

### Continuous Sync

```
ArgoCD Loop (every 3 minutes):

1. Poll Git repository
    ↓
2. Compare Git state vs Cluster state
    ↓
3. If different:
    ├─ Apply changes (automated sync)
    └─ Update resources
    ↓
4. If manual changes detected:
    └─ Revert to Git state (selfHeal)
    ↓
5. If resources deleted from Git:
    └─ Delete from cluster (prune)
```

### Self-Healing Example

```
User action:
kubectl delete pod demo-app-frontend-xxx -n demo

ArgoCD detects:
- Deployment expects 1 replica
- Currently 0 replicas running
- Drift detected

ArgoCD action:
- Syncs from Git
- Recreates pod
- Restores desired state

Time: ~30 seconds to 3 minutes
```

## Application States

### Sync Status

- **Synced**: Cluster matches Git exactly
- **OutOfSync**: Differences detected
- **Unknown**: Unable to compare

### Health Status

- **Healthy**: All resources running correctly
- **Progressing**: Resources being created/updated
- **Degraded**: Some resources failing
- **Missing**: Expected resources not found

## Viewing Application Status

### ArgoCD UI

```
http://localhost/argocd
→ Applications
→ demo-app
```

Shows:
- Sync status
- Health status
- Resource tree
- Recent syncs
- Diff view

### CLI

```bash
# Get application info
argocd app get demo-app

# Sync manually
argocd app sync demo-app

# Show diff
argocd app diff demo-app

# View history
argocd app history demo-app
```

### kubectl

```bash
# Get application
kubectl get application demo-app -n argocd

# Describe
kubectl describe application demo-app -n argocd

# Get sync status
kubectl get application demo-app -n argocd -o jsonpath='{.status.sync.status}'

# Get health status
kubectl get application demo-app -n argocd -o jsonpath='{.status.health.status}'
```

## Customization Examples

### Track Specific Branch

```yaml
spec:
  source:
    repoURL: https://github.com/oelbourki/demo-argocd-repo
    targetRevision: develop  # Track 'develop' branch
    path: manifests
```

### Multiple Manifests Directories

Deploy separate Application for each:

```yaml
# app-frontend.yaml
spec:
  source:
    path: manifests/frontend

# app-backend.yaml
spec:
  source:
    path: manifests/backend
```

### Manual Sync Only

```yaml
spec:
  syncPolicy: {}  # No automated section
```

Requires manual sync via UI or CLI.

### Disable Self-Heal

```yaml
spec:
  syncPolicy:
    automated:
      selfHeal: false  # Allow manual changes
      prune: true
```

### Private Repository

Requires adding credentials first:

```bash
argocd repo add https://github.com/private/repo \
  --username <username> \
  --password <token>
```

Then use in Application:
```yaml
spec:
  source:
    repoURL: https://github.com/private/repo
```

## Troubleshooting

### Application Not Syncing

```bash
# Check application status
kubectl describe application demo-app -n argocd

# Look for errors in conditions
kubectl get application demo-app -n argocd -o yaml | grep -A 10 conditions

# Check repo server logs
kubectl logs -n argocd -l app.kubernetes.io/name=argocd-repo-server
```

**Common issues**:
- Invalid Git URL
- Private repo without credentials
- Path doesn't exist in repo
- Invalid YAML in manifests

### Sync Failing

```bash
# View sync operation details
argocd app get demo-app

# Check recent operations
kubectl get application demo-app -n argocd -o yaml | grep -A 20 operation

# Manual sync with details
argocd app sync demo-app --prune --dry-run
```

### Self-Heal Not Working

```bash
# Verify selfHeal is enabled
kubectl get application demo-app -n argocd -o jsonpath='{.spec.syncPolicy.automated.selfHeal}'

# Should output: true

# Check application controller logs
kubectl logs -n argocd -l app.kubernetes.io/name=argocd-application-controller
```

### Resources Not Pruned

```bash
# Verify prune is enabled
kubectl get application demo-app -n argocd -o jsonpath='{.spec.syncPolicy.automated.prune}'

# Manually trigger prune
argocd app sync demo-app --prune
```

## Best Practices

1. **Use specific branches/tags** in production (not HEAD)
2. **Enable selfHeal carefully** - can revert intentional manual changes
3. **Use Projects** for RBAC and isolation
4. **Monitor sync status** regularly
5. **Test manifests** before pushing to tracked branch
6. **Use Git branches** for environments (dev, staging, prod)
7. **Implement CI/CD** to validate manifests before merge
8. **Document repo structure** for team understanding

## References

- [ArgoCD Application CRD](https://argo-cd.readthedocs.io/en/stable/operator-manual/declarative-setup/#applications)
- [Sync Policies](https://argo-cd.readthedocs.io/en/stable/user-guide/auto_sync/)
- [Sync Options](https://argo-cd.readthedocs.io/en/stable/user-guide/sync-options/)
- [Projects](https://argo-cd.readthedocs.io/en/stable/user-guide/projects/)


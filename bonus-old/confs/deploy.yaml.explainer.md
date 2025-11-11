### Purpose
- Defines an Argo CD `Application` that syncs Kubernetes manifests from a Git repository into the `dev` namespace.

### Kind/Version
- `apiVersion: argoproj.io/v1alpha1`
- `kind: Application`

### metadata
- `name: wil-app`: the Argo CD application name.
- `namespace: argocd`: must be in the Argo CD control-plane namespace so the Argo CD controller can reconcile it.

### spec
- `project: default`: logical grouping within Argo CD (RBAC and source/destination restrictions can be defined per project).
- `source`:
  - `repoURL`: `http://gitlab-webservice-default.gitlab.svc:8181/root/oelbourki.git`
    - Git repo to read from. Here it points to the in-cluster GitLab service URL.
  - `targetRevision: HEAD`: tracks the HEAD of the default branch.
  - `path: manifests`: subdirectory in the repo containing K8s YAMLs.
- `destination`:
  - `server: https://kubernetes.default.svc`: in-cluster API server.
  - `namespace: dev`: where resources will be applied. Ensure the namespace exists (or use `syncOptions: CreateNamespace=true`).
- `syncPolicy.automated`:
  - `prune: true`: delete resources in cluster that are no longer present in Git.
  - `selfHeal: true`: revert out-of-band changes in-cluster back to Git desired state.

### Usage Notes
- If the `dev` namespace does not exist, add `syncOptions: [CreateNamespace=true]`.
- Ensure Argo CD has network access/credentials to reach the repository (for in-cluster GitLab, a repo or base URL secret might be required).

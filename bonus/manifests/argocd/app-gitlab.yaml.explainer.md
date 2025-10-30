### Purpose
- Argo CD `Application` definition to deploy manifests from an in-cluster GitLab repository into `dev` namespace.

### apiVersion/kind
- `apiVersion: argoproj.io/v1alpha1`
- `kind: Application`

### metadata
- `name: wil-playground-app`: application identifier in Argo CD.
- `namespace: argocd`: must reside in the Argo CD control namespace.
- Labels:
  - `app.kubernetes.io/name`: logical app name.
  - `app.kubernetes.io/version`: arbitrary version label for metadata.
  - `source: gitlab`: indicates source origin (free-form label, useful for filtering).

### spec
- `project: default`: uses Argo CD's default project.
- `source`:
  - `repoURL`: `http://gitlab-webservice-default.gitlab.svc:8181/root/wil-playground-argocd.git`
  - `targetRevision: HEAD`: tracks latest default branch.
  - `path: manifests`: directory in repo with K8s YAML.
- `destination`:
  - `server: https://kubernetes.default.svc`: in-cluster control-plane.
  - `namespace: dev`: target namespace for resources.
- `syncPolicy`:
  - `automated.selfHeal: true`: revert drift automatically.
  - `automated.prune: true`: garbage-collect resources removed from Git.
  - `syncOptions`:
    - `CreateNamespace=true`: auto-create `dev` if missing.
    - `PrunePropagationPolicy=foreground`: cascade deletion in foreground to clean dependents.
    - `PruneLast=true`: prune after apply to avoid ordering issues.
- `revisionHistoryLimit: 10`: retain 10 historical sync revisions for rollback/inspection.

### Operational Notes
- Requires a repository credential Secret labeled `argocd.argoproj.io/secret-type=repository` if the repo is private or if base URL auth is needed.
- On Git push (e.g., change image tag v1→v2), Argo CD will auto-sync and update deployment.

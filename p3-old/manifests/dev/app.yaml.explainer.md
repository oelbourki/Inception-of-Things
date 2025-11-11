### Purpose
- Defines the Argo CD `Application` that deploys the demo app from GitHub into the `dev` namespace.

### source
- `repoURL`: `https://github.com/oelbourki/wil-playground-argocd`
- `targetRevision: HEAD`: tracks default branch head.
- `path: manifests`: the subdirectory with K8s YAMLs.

### destination
- `server: https://kubernetes.default.svc`: in-cluster API.
- `namespace: dev`.

### syncPolicy
- `automated.selfHeal: true`, `automated.prune: true`: drift correction and garbage collection.
- `syncOptions`:
  - `CreateNamespace=true`: auto-create `dev` if missing.
  - `PrunePropagationPolicy=foreground`, `PruneLast=true`: safe deletion order.

### Other
- `revisionHistoryLimit: 10`: keeps 10 revisions for easy rollback.

### Notes
- To switch versions (e.g., `v1` → `v2`), update the image tag in the source repo and Argo CD will reconcile.

### Purpose
- Provides Argo CD with credentials to access a Git repository hosted on the in-cluster GitLab instance. Argo CD reads this Secret to authenticate when pulling manifests.

### apiVersion/kind
- `apiVersion: v1`
- `kind: Secret`

### metadata
- `name: gitlab-repo-credentials`
- `namespace: argocd`
- `labels.argocd.argoproj.io/secret-type: repository`: REQUIRED label for Argo CD to treat this Secret as a repository credential.

### type
- `Opaque`: generic key/value Secret.

### stringData
- `type: git`: indicates Git repository type (Argo CD reads this convention).
- `url: http://gitlab-webservice-default.gitlab.svc:8181`: the base GitLab URL or repo URL.
- `username: root`: GitLab username for HTTP auth.
- `password: <value>`: GitLab password/token. In this repo it’s a placeholder that will be set/overwritten by scripts.

### Notes/Best Practices
- Prefer scripting the Secret creation to avoid committing actual credentials. The Makefile and `migrate-repo.sh` dynamically create/update this Secret.
- If authenticating a specific repository, set `url` to the full repo URL (e.g., `.../root/wil-playground-argocd.git`). If using base URL, Argo CD can reuse credentials across repos on that host.
- Consider using personal access tokens over passwords in real setups.

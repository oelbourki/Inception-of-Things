### Purpose
- Orchestrates Bonus (GitLab integration) lifecycle: install, configure, migrate repos, and view status. Wraps scripts and kubectl/helm/k3d commands.

### Key Variables
- `ENV_FILE`: `.env` auto-included if present; any defined vars are exported.
- `USERNAME`, `CLUSTER_NAME`: default to current user (`whoami`).
- `GITLAB_NAMESPACE`: default `gitlab`.
- `ARGOCD_NAMESPACE`: default `argocd`.
- `DEV_NAMESPACE`: default `dev`.
- `GITLAB_DOMAIN`: default `gitlab.k3d.gitlab.com` (must resolve to your cluster, typically via `/etc/hosts`).
- `UNAME_S`: OS detection to branch Linux/macOS install path.

### Phony Targets
- `help` (default): prints available commands.
- `check-env`: verifies Docker, kubectl, k3d, helm, git installed; also verifies `argocd` namespace exists (Part 3 must be set up).
- `check-p3`: ensures K3d cluster `$(CLUSTER_NAME)` exists and `$(ARGOCD_NAMESPACE)` is present.
- `up`: runs `scripts/prerequisites.sh` and `scripts/gitlab.sh` to install GitLab; prints access hints. Requires `check-env` and `check-p3` success.
- `down`: uninstalls Helm release `gitlab` in `$(GITLAB_NAMESPACE)` if present.
- `clean`: runs `down`, then deletes `$(GITLAB_NAMESPACE)`.
- `fclean`: alias to perform full cleanup (currently prints success after `clean`).
- `status`: if cluster exists, shows pods in `$(GITLAB_NAMESPACE)` and Argo CD `Application` list in `$(ARGOCD_NAMESPACE)`.
- `gitlab-info`: prints Ingress URL, default login `root`, and retrieves initial root password from secret `gitlab-gitlab-initial-root-password`.
- `gitlab-port-forward`: background port-forward of `svc/gitlab-webservice-default` port 80 to local 8181; provides stop instruction.
- `migrate-repo`: runs `scripts/migrate-repo.sh` to copy manifests from GitHub repo to GitLab project and set up Argo CD credentials.
- `configure-argocd-repo`: creates/updates an Argo CD repository Secret with root credentials pointing to the in-cluster GitLab service and forces Argo CD refresh on app `wil-playground-app`.
- `logs`: tails GitLab webservice logs label `app=webservice` in `$(GITLAB_NAMESPACE)`.

### Notable Command Details
- `export KUBECONFIG=$(k3d kubeconfig write $(CLUSTER_NAME))`: ensures kubectl context targets the K3d cluster.
- Secrets:
  - Root password read via: `kubectl get secret ... -o jsonpath='{.data.password}' | base64 -d`.
- Labels/annotations:
  - Secret is labeled `argocd.argoproj.io/secret-type=repository` to be recognized by Argo CD.

### Usage Tips
- Ensure `/etc/hosts` contains `127.0.0.1 gitlab.k3d.gitlab.com` or map k3d ports accordingly for Ingress access.
- Run in order: `make up` → `make gitlab-info` → `make migrate-repo` → verify Argo CD sync.

### Purpose
- Automates migration of a GitHub repository (manifests) to in-cluster GitLab and configures Argo CD to use it. Handles credentials, repo creation, copy, push, and Argo CD secret/application updates.

### Inputs and Defaults
- Reads optional `.env` at project root.
- `USERNAME`: default `whoami`
- `CLUSTER_NAME`: default `$USERNAME`
- `GITLAB_NAMESPACE`: default `gitlab`
- `GITLAB_DOMAIN`: default `gitlab.k3d.gitlab.com`
- `REPO_NAME`: default `wil-playground-argocd`
- `GITHUB_USER`: default `oelbourki`
- `KUBECONFIG`: exported via `k3d kubeconfig write "$CLUSTER_NAME"`

### Flow
1. Validate GitLab installation (`kubectl get ns $GITLAB_NAMESPACE`).
2. Fetch GitLab root password from secret `gitlab-gitlab-initial-root-password`.
3. Create `~/.netrc` entry for HTTP auth to `$GITLAB_DOMAIN` with `root` credentials.
4. Check connectivity: if `$GITLAB_DOMAIN` not reachable, fallback to `http://localhost:8080` guidance (requires port-forward).
5. Create GitLab project via API (`/api/v4/projects`):
   - Tries `PRIVATE-TOKEN: $GITLAB_PASSWORD` header, then basic auth `root:$GITLAB_PASSWORD` if needed.
   - If already exists, attempts to enforce `visibility: public`.
   - Falls back to manual creation guidance if API creation fails.
6. Clone GitHub source repo `https://github.com/$GITHUB_USER/$REPO_NAME.git` into temp dir.
7. Prepare target GitLab repo URL: `http://$GITLAB_DOMAIN/root/$REPO_NAME.git` (or localhost if fallback).
8. If GitLab repo exists, clone; otherwise init empty `target_repo` and set remote.
9. Copy `manifests/` from source repo to target repo; commit and push (tries `main`, `master`, or `HEAD`).
10. Configure Argo CD repository Secret `gitlab-repo-credentials` pointing to in-cluster GitLab base URL with root/password and label `argocd.argoproj.io/secret-type=repository`.
11. Apply Argo CD Application from `manifests/argocd/app-gitlab.yaml` if present and trigger refresh.
12. Print migration summary and next steps.

### External APIs and Commands
- GitLab API v4: create/update/check projects.
- `kubectl` (secrets, services, apps), `git`, `curl`.

### Security Considerations
- Stores password in `~/.netrc` (permission set to 600).
- Avoid committing generated secrets.

### Usage
- Ensure GitLab installed and accessible: `make up` and optionally `make gitlab-port-forward`.
- Run via Makefile: `make migrate-repo`.
- Verify in GitLab UI and Argo CD sync status.

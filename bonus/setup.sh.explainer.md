### Purpose
- Initializes the bonus environment by writing a `.env` with GitLab/Argo CD defaults and providing next steps.

### Behavior
- Creates `.env` with:
  - `USERNAME`, `CLUSTER_NAME` → `whoami`
  - Namespaces: `gitlab`, `argocd`, `dev`
  - `GITLAB_DOMAIN=gitlab.k3d.gitlab.com`, `GITLAB_PORT=8080`
- Prints guidance to run Part 3 first and then `make up` here.

### Notes
- Keep `.env` in sync with Part 3 names where applicable to avoid mismatched cluster names.

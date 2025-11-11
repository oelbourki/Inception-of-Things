### Purpose
- Installs GitLab into the existing K3D cluster using the official Helm chart with a minimal local-friendly configuration, configures hostname resolution, creates Ingress, and prints credentials.

### Inputs
- `.env` variables: `USERNAME`, `CLUSTER_NAME`, `GITLAB_NAMESPACE` (default `gitlab`), `GITLAB_DOMAIN` (default `gitlab.k3d.gitlab.com`).

### Steps
1. Ensure K3D cluster exists; export `KUBECONFIG` for it.
2. Create `gitlab` namespace (apply manifest if available).
3. Add `127.0.0.1 gitlab.k3d.gitlab.com` to `/etc/hosts` (best-effort, OS-aware).
4. Add Helm repo `gitlab` and `helm upgrade --install gitlab gitlab/gitlab` with minimal values:
   - `global.hosts.domain=k3d.gitlab.com`
   - `global.hosts.externalIP=0.0.0.0`
   - `global.hosts.https=false`
5. Wait for GitLab webservice pods (label `app=webservice`) to be ready (up to 20 minutes).
6. Apply Ingress `manifests/gitlab/ingress.yaml` to expose on k3d LB (port 8181 mapping expected).
7. Retrieve root password from secret `gitlab-gitlab-initial-root-password` and print access info.

### Notes
- Installation is heavy and time-consuming; ensure Docker resources are sufficient.
- For access: either Ingress `http://gitlab.k3d.gitlab.com:8181` or port-forward per Makefile helper.

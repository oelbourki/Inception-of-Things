### Purpose
- Installs Argo CD into the cluster, enables insecure HTTP for local access, and creates an Ingress for http://localhost:8081/.

### Steps
1. Source `.env`, set `KUBECONFIG` for the K3D cluster.
2. Install Helm if missing (used for broader setup; ArgoCD installed via upstream manifests here).
3. Create `argocd` namespace (and apply optional `manifests/argocd/namespace.yaml`).
4. Apply upstream Argo CD install YAML.
5. Wait for key pods (server and controller) to be ready (best-effort with timeouts).
6. Patch `argocd-cmd-params-cm` to set `server.insecure=true` and `server.basehref=/`; restart server deployment.
7. Apply `manifests/argocd/ingress.yaml` to expose UI at port 8081 (via k3d port mapping).
8. Retrieve and print initial admin password from `argocd-initial-admin-secret`.

### Notes
- Insecure mode is acceptable for local labs; for production, use TLS and auth hardening.
- Ingress relies on Traefik and the `K3D_PORT` mapping `8081:80@loadbalancer`.

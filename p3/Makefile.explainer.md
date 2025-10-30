### Purpose
- Automates GitOps environment setup with K3D and Argo CD, exposing services via Ingress/LoadBalancer and providing status/log helpers.

### Variables
- Loaded from `.env` if present.
- `USERNAME`, `CLUSTER_NAME` default to current user.
- `K3D_PORT`: space-separated port mappings for k3d loadbalancer (e.g., `8081:80@loadbalancer`, `8888:8888@loadbalancer`).
- `K3D_SERVERS`, `K3D_AGENTS`: cluster size.
- Namespaces: `ARGOCD_NAMESPACE`, `DEV_NAMESPACE`.

### Key Targets
- `up`: runs `scripts/prerequisites.sh` (Linux), then `k3d.sh`, `argocd.sh`, `dev.sh`. Prints ArgoCD and app URLs.
- `down`: deletes K3D cluster `$(CLUSTER_NAME)`.
- `clean`/`fclean`: remove shared kubeconfig; ensure cluster deleted.
- `cleanup-full`/`cleanup-ns-nodes`: maintenance helpers.
- `status`: shows nodes and pod status across namespaces.
- `argocd-info`: prints admin password and port-forward instructions (alternative to Ingress access).
- `logs`: fetches ArgoCD and dev app logs.
- `check-env`: validates docker, kubectl, k3d, curl.

### Notes
- Exposed URLs rely on `K3D_PORT` mappings and the ArgoCD Ingress/service configuration.

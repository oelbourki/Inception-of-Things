### Purpose
- Documents the GitOps-based Part 3 environment: K3D cluster, Argo CD, dev app from Git, and ingress exposure.

### Highlights
- Quick start and command reference mirror the Makefile.
- Architecture diagram clarifies K3D/ArgoCD/dev-app relationships.
- Access: ArgoCD via http://localhost:8081 (Ingress), app via http://localhost:8888.
- GitOps flow: commit to repo → ArgoCD auto-syncs → app updates.

### Operational Notes
- If Ingress not reachable, verify `K3D_PORT` mappings and Traefik is enabled by default in K3D.
- Use `./scripts/kubectl-setup.sh` to merge kubeconfig for direct kubectl usage.

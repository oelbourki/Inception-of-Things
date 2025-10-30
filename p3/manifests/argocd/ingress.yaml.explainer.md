### Purpose
- Exposes Argo CD UI via Traefik Ingress at `http://localhost` paths, mapping both `/ui` and `/` to the `argocd-server` Service.

### apiVersion/kind
- `apiVersion: networking.k8s.io/v1`
- `kind: Ingress`

### metadata
- `name: argocd-server-ingress`
- `namespace: argocd`
- `annotations`:
  - `ingress.kubernetes.io/ssl-redirect: "false"`: no HTTPS redirect.
  - `traefik.ingress.kubernetes.io/rule-type: PathPrefix`: path-prefix matching.

### spec
- `ingressClassName: traefik`
- Rule for `host: localhost` with paths:
  - `/ui` → service `argocd-server:80`
  - `/` → service `argocd-server:80`

### Notes
- Works with k3d mapping `8081:80@loadbalancer` to access UI at `http://localhost:8081/`.

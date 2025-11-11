### Purpose
- Publishes the in-cluster GitLab web service externally via Traefik Ingress so you can access GitLab with a friendly hostname.

### apiVersion/kind
- `apiVersion: networking.k8s.io/v1`
- `kind: Ingress`

### metadata
- `name: gitlab-ingress`
- `namespace: gitlab`: must match where GitLab is installed.
- `annotations`:
  - `ingress.kubernetes.io/ssl-redirect: "false"`: disable HTTPS redirect (plain HTTP). Traefik supports `traefik.ingress.kubernetes.io/redirect-entry-point` as well—this key works for compatibility but Traefik-specific annotations are preferred.
  - `traefik.ingress.kubernetes.io/rule-type: PathPrefix`: treat rules as path-prefix matches.

### spec
- `ingressClassName: traefik`: selects Traefik Ingress controller (default in k3s/k3d).
- `rules[0].host: gitlab.k3d.gitlab.com`: external hostname. Ensure DNS or `/etc/hosts` maps this to your cluster/localhost.
- `http.paths[0]`:
  - `path: /`, `pathType: Prefix`: match all paths under `/`.
  - `backend.service.name: gitlab-webservice-default`: the GitLab Webservice service name.
  - `backend.service.port.number: 8181`: service port exposed by GitLab chart.

### Usage Notes
- For local dev, add to `/etc/hosts`: `127.0.0.1 gitlab.k3d.gitlab.com` and ensure k3d ports map Traefik to localhost.
- Alternatively, `make gitlab-port-forward` provides access at `http://localhost:8181` without relying on Ingress host resolution.

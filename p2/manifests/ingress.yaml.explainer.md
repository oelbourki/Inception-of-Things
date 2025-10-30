### Purpose
- Routes HTTP traffic to one of three services based on the Host header; defaults to app3 when no host matches.

### apiVersion/kind
- `apiVersion: networking.k8s.io/v1`
- `kind: Ingress`

### metadata
- `name: apps-ingress`

### spec.rules
- `host: app1.com` → backend `service.name: app-one-service`, `port: 80`.
- `host: app2.com` → backend `service.name: app-two-service`, `port: 80`.
- `host: app3.com` → backend `service.name: app-three-service`, `port: 80`.
- A catch-all rule without host routes `/` to `app-three-service` (default).

### Notes
- Ensure your Ingress controller (e.g., Traefik in K3s) is installed and active.
- For local testing, add entries to `/etc/hosts` mapping `app1.com`, `app2.com`, `app3.com` to the VM IP.

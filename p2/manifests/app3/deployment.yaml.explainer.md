### Purpose
- Deploys app3 as a single NGINX pod and acts as the default site in the Ingress catch-all rule.

### spec
- `replicas: 1`
- Labels: `app: app-three`
- Container: `nginx:latest`, port 80
- HTML injected by `app-three-html` ConfigMap mounted at `/usr/share/nginx/html`.

### Notes
- Ensure the Ingress default rule points to `app-three-service` to match the subject’s default app behavior.

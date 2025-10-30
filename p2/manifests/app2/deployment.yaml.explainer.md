### Purpose
- Deploys app2 with three NGINX replicas to satisfy the subject's scaling requirement.

### spec
- `replicas: 3`: runs three pods for availability and to demonstrate scaling/round-robin via Service/Ingress.
- Labels: `app: app-two` for selector and pod template.
- Container `nginx:latest`, port 80.
- ConfigMap-backed HTML mounted at `/usr/share/nginx/html` via `app-two-html`.

### Notes
- Validate replica count: `kubectl get deploy app-two-deployment -o jsonpath='{.spec.replicas}'` should be 3.

### Purpose
- Patches `argocd-server` Service to `LoadBalancer` with HTTP(80) and HTTPS(443) ports forwarding to container port 8080.

### Why
- Combined with k3d port mapping and Ingress, it enables local HTTP access without port-forwarding.

### Fields
- `type: LoadBalancer`: asks the environment’s load balancer (k3d’s embedded) to expose it.
- `selector.app.kubernetes.io/name: argocd-server`: ensures the Service targets the server pods.
- `ports`:
  - `http`: external 80 → targetPort 8080
  - `https`: external 443 → targetPort 8080

### Notes
- In this lab, TLS termination is not configured; both ports point to HTTP 8080 while insecure mode is enabled.

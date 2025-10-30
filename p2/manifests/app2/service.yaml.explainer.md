### Purpose
- Fronts `app=app-two` pods on port 80 for Ingress to route traffic.

### spec
- `selector.app: app-two`
- `ports`: `port: 80` to `targetPort: 80` on the NGINX container.

### Notes
- Combined with 3 replicas, requests should be load balanced round-robin across pods.

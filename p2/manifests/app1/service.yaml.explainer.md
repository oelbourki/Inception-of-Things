### Purpose
- Exposes pods labeled `app=app-one` on port 80 within the cluster; the Ingress points to this Service.

### spec
- `selector.app: app-one`: targets pods from the Deployment.
- `ports`: service `port: 80` mapping to `targetPort: 80` on the pods.

### Notes
- Default `ClusterIP` service type is implied; no external NodePort/LoadBalancer is used since Ingress handles external access.

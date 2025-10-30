### Purpose
- Deploys app1 as a single NGINX pod serving static HTML from a ConfigMap.

### spec
- `replicas: 1`: single pod.
- `selector.matchLabels.app: app-one`: ties Deployment to Pod template.
- Pod template labels: `app: app-one`.
- Container `nginx:latest` exposing port 80.
- `volumeMounts`: mount `html-volume` at `/usr/share/nginx/html` to serve custom index.html.
- `volumes.configMap.name: app-one-html`: ConfigMap must be created before/with this deployment.

### Notes
- Updating the ConfigMap content requires a rollout or pod restart to refresh mounted files (K8s may update projected volumes automatically with some delay, but rollout ensures consistency).

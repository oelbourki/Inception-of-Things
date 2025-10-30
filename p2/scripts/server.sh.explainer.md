### Purpose
- Provisions K3s server and deploys three NGINX-backed apps plus an Ingress using synced manifests.

### Parameters
- `$1` → `SERVER_IP` (default `192.168.56.110`): used for advertised/bind addresses.

### K3s Server Settings
- `K3S_KUBECONFIG_MODE=644` for convenient kubeconfig.
- `INSTALL_K3S_EXEC`: `server --node-external-ip=${SERVER_IP} --bind-address=${SERVER_IP} --flannel-iface=eth1`.

### Deployment Flow
1. Install K3s server.
2. Setup environment (`/sbin` PATH, `k` alias).
3. Wait for K3s to stabilize.
4. For each app (1..3):
   - `kubectl create configmap app-<name>-html --from-file /vagrant_shared/appX/index.html`
   - `kubectl apply -f /vagrant_shared/appX/deployment.yaml`
   - `kubectl apply -f /vagrant_shared/appX/service.yaml`
5. Apply ingress: `kubectl apply -f /vagrant_shared/ingress.yaml`.
6. Wait until deployments are available via `kubectl wait`.

### Notes
- HTML content is injected via ConfigMap volume mounts into NGINX.
- App2 uses 3 replicas to satisfy the subject requirement.

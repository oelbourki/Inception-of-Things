### Purpose
- Installs and configures K3s in server mode on the Server VM, advertises the external IP on `eth1`, and shares the cluster join token via the Vagrant shared folder.

### Parameters
- `$1` → `SERVER_IP` (default `192.168.56.110`): used for `--node-external-ip` and `--bind-address`.

### Key Environment Variables
- `K3S_KUBECONFIG_MODE=644`: makes kubeconfig world-readable for convenience.
- `INSTALL_K3S_EXEC`:
  - `server`: run control-plane.
  - `--node-external-ip=${SERVER_IP}`: address shown in `kubectl get nodes -o wide`.
  - `--bind-address=${SERVER_IP}`: API/server bind.
  - `--flannel-iface=eth1`: ensures CNI binds to the private network interface.

### Flow
1. `apt update -y`: refresh package lists (curl is in base image; installer uses curl).
2. Install K3s via installer: `curl -sfL https://get.k3s.io | sh -`.
3. Wait for `/var/lib/rancher/k3s/server/node-token` to exist; timeout after 60s.
4. Copy token to `/vagrant_shared/token` for worker to read.
5. Convenience setup: export PATH for `/sbin`, create `k` alias via `/etc/profile.d/00-aliases.sh`.

### Notes
- Token sharing via synced folder avoids exposing secrets in scripts/env.
- If networking differs, adjust `--flannel-iface` and ensure `eth1` exists with correct IP.

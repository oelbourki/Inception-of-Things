### Purpose
- Installs K3s in agent mode on the Worker VM and joins it to the server using the token shared via Vagrant sync folder.

### Parameters
- `$1` → `MASTER_IP` (default `192.168.56.110`): server API endpoint address.

### Key Environment Variables
- `K3S_TOKEN_FILE=/vagrant_shared/token`: path to join token.
- `K3S_URL="https://${MASTER_IP}:6443"`: K3s server API endpoint.
- `INSTALL_K3S_EXEC="--flannel-iface=eth1"`: CNI binds to private interface.

### Flow
1. `apt update -y` and install `curl`.
2. Wait (up to 60s) until `/vagrant_shared/token` is present.
3. Install agent via `curl -sfL https://get.k3s.io | sh -`.
4. Add quality-of-life settings: PATH for `/sbin` and `k` alias.

### Notes
- If the agent cannot reach the server, verify `MASTER_IP`, networking, and that server is up.
- Ensure `eth1` exists with the configured IP on both VMs.

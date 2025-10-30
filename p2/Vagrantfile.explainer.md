### Purpose
- Provisions a single VM (server) with K3s and deploys three apps via a provisioning script. Syncs `manifests/` into the guest for kubectl apply operations.

### Env Loading
- Reads `.env` lines into `ENV`.
- Variables: `USERNAME` (default `oel-bour`), `SERVER_IP` (`192.168.56.110`), `VM_MEMORY` (`1024`), `VM_CPUS` (`2`).

### Global Config
- Synced folder: `./manifests` → `/vagrant_shared` so the script can read YAMLs and HTML.
- VirtualBox provider: applies memory and CPU to the VM.

### Server VM (`<username>S`)
- Hostname/name: `<username>S`.
- Box: `bento/debian-12`.
- Network: `private_network` at `SERVER_IP` (eth1).
- Provisioner: `./scripts/server.sh` with `SERVER_IP` arg (sets advertised/bind addresses and deploys apps/ingress).

### Rationale
- Single-node K3s keeps part 2 minimal while demonstrating Ingress host routing and replicas.
- Synced manifests allow simple development iteration by editing host files.

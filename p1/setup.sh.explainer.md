### Purpose
- Bootstraps the `p1` project by creating `.env`, ensuring the shared directory exists, and making scripts executable.

### Actions
- If `.env` is absent, writes defaults:
  - `USERNAME=oel-bour`
  - `SERVER_IP=192.168.56.110`
  - `WORKER_IP=192.168.56.111`
  - `NETWORK_CIDR=192.168.56.0/24`
  - `VM_MEMORY=1024`, `VM_CPUS=2`
- Ensures `shared/` directory exists (required for token exchange with Vagrant synced folder mapping to `/vagrant_shared`).
- `chmod +x scripts/*.sh`: guarantees provisioning scripts are executable for Vagrant.

### Why It’s Used
- Reduces setup friction and ensures consistent environment across evaluators’ machines.
- `.env` allows easy customization without editing `Vagrantfile` directly.

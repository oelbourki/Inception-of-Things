### Purpose
- Initializes Part 2 environment: `.env`, `shared/`, script permissions, and manifests structure.

### Actions
- Creates `.env` with defaults if missing:
  - `USERNAME`, `SERVER_IP`, `NETWORK_CIDR`, `VM_MEMORY`, `VM_CPUS`.
- Ensures `shared/` exists.
- `chmod +x scripts/*.sh`.
- Verifies/creates `manifests` structure; if absent, creates `manifests/apps/{app1,app2,app3}` (note: actual repo uses `manifests/app{1,2,3}` paths; synced path `/vagrant_shared/appX` is expected).

### Notes
- Run before `make up` to avoid missing files/permissions during provisioning.

### Purpose
- Creates a fresh K3D cluster with configurable servers/agents and port mappings, then merges kubeconfig into `~/.kube/config` and verifies access.

### Inputs
- `USERNAME`, `CLUSTER_NAME`, `K3D_PORT`, `K3D_SERVERS`, `K3D_AGENTS` (from `.env` with sane defaults).

### Behavior
- Deletes existing cluster with same name before creation.
- Builds the `k3d cluster create` command by expanding each mapping from `K3D_PORT` as `--port <mapping>`.
- Writes kubeconfig, merges it into default, sets context `k3d-<CLUSTER_NAME>`.
- Saves kubeconfig to `shared/kubeconfig` for convenience.
- Validates connectivity with `kubectl get nodes`.

### Notes
- Ensure Docker is running; K3D relies on Docker.
- Adjust `K3D_PORT` to expose desired services via k3d load balancer.

### Purpose
- Automates Part 2 lifecycle: bring up the VM, deploy apps, check/log status.

### Variables
- `USERNAME`, `SERVER_IP`, `VM_MEMORY`, `VM_CPUS` loaded from `.env` if present.

### Targets
- `help` (default): overview of commands.
- `up`: `vagrant up` to provision K3s and apply manifests via `scripts/server.sh`.
- `down`: `vagrant destroy -f`.
- `clean`: removes `shared/token` and `.vagrant/` after `down`.
- `ssh-server`: opens SSH into `<USERNAME>S`.
- `status`: prints env, checks token, running status, and runs `kubectl get pods,svc,ingress` inside the VM.
- `logs`: tails logs for each app via label selectors.
- `check-env`: validates Vagrant and VirtualBox.

### Notes
- `status` executes kubectl from inside the VM to avoid host kubeconfig issues.

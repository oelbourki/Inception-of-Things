### Purpose
- Automates lifecycle for Part 1: bring up/destroy Vagrant VMs, check prerequisites, and provide quick SSH/status helpers.

### Variables
- `ENV_FILE=.env`: included if present; exports variables.
- Defaults:
  - `USERNAME=oel-bour`, `SERVER_IP=192.168.56.110`, `WORKER_IP=192.168.56.111`
  - `VM_MEMORY=1024`, `VM_CPUS=2` (used in `Vagrantfile`)

### Targets
- `help` (default): lists commands.
- `up`: `vagrant up` to start both VMs; echoes configured IPs.
- `down`: `vagrant destroy -f` to stop and delete VMs.
- `clean`: runs `down`, removes `shared/token` and `.vagrant/`.
- `ssh-server`: `vagrant ssh $(USERNAME)S`.
- `ssh-worker`: `vagrant ssh $(USERNAME)SW`.
- `status`: prints env values, checks token presence and `vagrant status`.
- `check-env`: validates `vagrant` and `vboxmanage` availability.

### Notes
- Pair with `setup.sh` to generate `.env` and ensure executables before `make up`.

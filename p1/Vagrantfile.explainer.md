### Purpose
- Provisions two VirtualBox VMs via Vagrant: a K3s server (`<login>S`) and a K3s agent (`<login>SW`). It wires a shared folder for token exchange and shells out to provisioning scripts.

### Env Loading
- Reads `.env` manually if present and exports lines as `ENV[key]=value`. Keys used:
  - `USERNAME`: VM name prefix
  - `SERVER_IP`, `WORKER_IP`: IPs for eth1 private network
  - `VM_MEMORY`, `VM_CPUS`: VirtualBox resources

### Variables
- `username`: defaults to `oel-bour` if env missing.
- `server_ip`, `worker_ip`: defaults `192.168.56.110` and `192.168.56.111`.
- `vm_memory`: string to integer; default `1024`.
- `vm_cpus`: string to integer; default `2`.

### Global Config
- `config.vm.synced_folder "./shared", "/vagrant_shared"`: host→guest shared directory used to pass the K3s join token.
- `config.vm.provider "virtualbox"`: sets `vb.memory` and `vb.cpus` from variables for every VM.

### Server VM (`<username>S`)
- `server.vm.hostname = "<username>S"`
- `server.vm.provider ... vb.name = "<username>S"`: VirtualBox UI name.
- `server.vm.box = "bento/debian-12"`: guest OS image.
- `server.vm.network "private_network", ip: server_ip`: defines eth1 with the required IP.
- `server.vm.provision "shell", path: "./scripts/server.sh", args: [server_ip]`: runs server setup with explicit external IP passed to script.

### Worker VM (`<username>SW`)
- Similar settings with `worker_ip` and provisioning path `./scripts/agent.sh`, passing the `server_ip` so the agent can join the server.

### Why These Params
- Debian 12 is a stable minimal base for K3s.
- Private network `eth1` is mandated by the subject and used for flannel/advertised addresses.
- Shared folder enables secure token passing without hardcoding secrets.
- Shell provisioners keep the Vagrantfile declarative while scripts encapsulate install logic.

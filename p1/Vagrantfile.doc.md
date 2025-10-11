# Vagrantfile Documentation

## Purpose

The `Vagrantfile` is the core configuration file for Vagrant that defines and orchestrates two virtual machines to create a K3s cluster. It specifies VM properties, networking, provisioning scripts, and resource allocation.

## Overview

This Vagrantfile creates a two-node K3s cluster:
- **Server Node (Master)**: Runs the K3s control plane
- **Worker Node (Agent)**: Runs workloads and connects to the master

## Configuration Variables

### Environment Variables (from .env)

| Variable | Default | Description |
|----------|---------|-------------|
| `USERNAME` | `oel-bour` | Prefix for VM names |
| `SERVER_IP` | `192.168.56.110` | IP address of server node |
| `WORKER_IP` | `192.168.56.111` | IP address of worker node |
| `VM_MEMORY` | `1024` | Memory allocation per VM (MB) |
| `VM_CPUS` | `2` | CPU cores per VM |

### Environment Loading

The file includes custom Ruby code to load environment variables from `.env`:

```ruby
if File.exist?('.env')
  File.readlines('.env').each do |line|
    next if line.strip.empty? || line.start_with?('#')
    key, value = line.strip.split('=', 2)
    ENV[key] = value
  end
end
```

This allows configuration without requiring the `dotenv` gem.

## VM Definitions

### Global Configuration

```ruby
Vagrant.configure("2") do |config|
  config.vm.synced_folder "./shared", "/vagrant_shared"
  config.vm.provider "virtualbox" do |vb|
    vb.memory = vm_memory
    vb.cpus = vm_cpus
  end
end
```

- **Synced Folder**: `./shared` on host maps to `/vagrant_shared` in VMs (for token exchange)
- **Provider**: VirtualBox with configurable resources
- **API Version**: Vagrant API version 2

### Server Node Configuration

```ruby
config.vm.define "#{username}S" do |server|
  server.vm.hostname = "#{username}S"
  server.vm.box = "bento/debian-12"
  server.vm.network "private_network", ip: server_ip
  server.vm.provision "shell", path: "./scripts/server.sh", args: [server_ip]
end
```

**Properties:**
- **Name**: `{username}S` (e.g., `oel-bour-S`)
- **Base Image**: Debian 12 from Bento
- **Network**: Private network with static IP
- **Provisioning**: Executes `server.sh` with server IP as argument

### Worker Node Configuration

```ruby
config.vm.define "#{username}SW" do |worker|
  worker.vm.hostname = "#{username}SW"
  worker.vm.box = "bento/debian-12"
  worker.vm.network "private_network", ip: worker_ip
  worker.vm.provision "shell", path: "./scripts/agent.sh", args: [server_ip]
end
```

**Properties:**
- **Name**: `{username}SW` (e.g., `oel-bour-SW`)
- **Base Image**: Debian 12 from Bento
- **Network**: Private network with static IP
- **Provisioning**: Executes `agent.sh` with server IP as argument

## Networking

### Private Network

Both VMs are connected via a VirtualBox private network:
- **Type**: Host-only network
- **CIDR**: 192.168.56.0/24 (default VirtualBox range)
- **Server**: 192.168.56.110
- **Worker**: 192.168.56.111
- **Interface**: eth1 (eth0 is NAT for internet access)

### Network Flow

```
Host Machine
    ↓
[NAT Network - eth0] ← Internet access
[Private Network - eth1] ← Cluster communication
    ↓
Server (192.168.56.110) ↔ Worker (192.168.56.111)
```

## Provisioning Flow

1. **Vagrant Up**
   - Downloads Debian 12 box if not cached
   - Creates VMs with specified resources
   - Configures networking

2. **Server Provisioning**
   - Executes `scripts/server.sh 192.168.56.110`
   - Installs K3s server
   - Generates cluster token
   - Writes token to `/vagrant_shared/token`

3. **Worker Provisioning**
   - Executes `scripts/agent.sh 192.168.56.110`
   - Waits for token in `/vagrant_shared/token`
   - Installs K3s agent
   - Joins cluster using token

## Shared Folder

The shared folder mechanism enables communication between nodes:

```
Host: ./shared/
  ↓ (mounted as)
VMs: /vagrant_shared/
  └── token (written by server, read by worker)
```

## Base Box

**Box**: `bento/debian-12`
- **Provider**: Bento project (Chef)
- **OS**: Debian 12 (Bookworm)
- **Type**: Minimal server installation
- **Benefits**: 
  - Well-maintained and regularly updated
  - Includes VirtualBox Guest Additions
  - Optimized for Vagrant

## Resource Requirements

### Minimum
- **RAM**: 1GB per VM (2GB total)
- **CPU**: 1 core per VM (2 cores total)
- **Disk**: ~5GB per VM (10GB total)

### Recommended
- **RAM**: 2GB per VM (4GB total)
- **CPU**: 2 cores per VM (4 cores total)
- **Disk**: ~10GB per VM (20GB total)

## Usage Examples

### Start both VMs
```bash
vagrant up
```

### Start specific VM
```bash
vagrant up oel-bour-S    # Server only
vagrant up oel-bour-SW   # Worker only
```

### SSH into VMs
```bash
vagrant ssh oel-bour-S   # Connect to server
vagrant ssh oel-bour-SW  # Connect to worker
```

### Check VM status
```bash
vagrant status
```

### Destroy VMs
```bash
vagrant destroy -f
```

### Reload configuration
```bash
vagrant reload
```

## Customization

### Change VM resources
Edit `.env`:
```bash
VM_MEMORY=2048  # Increase to 2GB
VM_CPUS=4       # Increase to 4 cores
```

### Change IP addresses
Edit `.env`:
```bash
SERVER_IP=192.168.56.120
WORKER_IP=192.168.56.121
```

### Change username prefix
Edit `.env`:
```bash
USERNAME=myuser
# VMs will be named: myuser-S and myuser-SW
```

## Troubleshooting

### Box download fails
```bash
# Manually download box
vagrant box add bento/debian-12
```

### Network conflicts
```bash
# Check VirtualBox networks
vboxmanage list hostonlyifs

# Remove conflicting networks
vboxmanage hostonlyif remove vboxnet0
```

### Provisioning fails
```bash
# Re-provision without destroying
vagrant provision

# Re-provision specific VM
vagrant provision oel-bour-S
```

### Shared folder issues
```bash
# Reinstall VirtualBox Guest Additions
vagrant plugin install vagrant-vbguest
vagrant vbguest --do install
```

## Best Practices

1. **Always use setup.sh first** to ensure proper directory structure
2. **Check available resources** before increasing VM allocation
3. **Use make commands** instead of direct vagrant commands
4. **Keep .env in .gitignore** to avoid committing sensitive data
5. **Clean up regularly** with `make clean` to free resources

## Related Files

- `scripts/server.sh` - Server provisioning script
- `scripts/agent.sh` - Worker provisioning script
- `Makefile` - Automation commands
- `.env` - Configuration file
- `setup.sh` - Initial setup script

## References

- [Vagrant Documentation](https://www.vagrantup.com/docs)
- [VirtualBox Networking](https://www.virtualbox.org/manual/ch06.html)
- [K3s Documentation](https://docs.k3s.io/)
- [Bento Boxes](https://app.vagrantup.com/bento)


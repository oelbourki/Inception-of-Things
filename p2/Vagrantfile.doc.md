# Vagrantfile Documentation (P2)

## Purpose

The P2 `Vagrantfile` creates a **single-node K3s cluster** focused on application deployment and Ingress configuration. Unlike P1's multi-node setup, this simplified configuration allows focusing on Kubernetes workload management rather than cluster topology.

## Overview

This Vagrantfile:
- Creates a single VM running K3s server
- Shares the `manifests/` directory for application deployment
- Automatically deploys three web applications with Ingress routing

## Key Differences from P1

| Feature | P1 Vagrantfile | P2 Vagrantfile |
|---------|----------------|----------------|
| **VMs** | 2 (server + worker) | 1 (server only) |
| **Shared Folder** | `./shared` (token) | `./manifests` (app configs) |
| **Purpose** | Cluster creation | App deployment |
| **Complexity** | Multi-node networking | Single-node simplicity |

## Configuration

### Environment Variables

```ruby
username = ENV['USERNAME'] || 'oel-bour'
server_ip = ENV['SERVER_IP'] || '192.168.56.110'
vm_memory = (ENV['VM_MEMORY'] || '1024').to_i
vm_cpus = (ENV['VM_CPUS'] || '2').to_i
```

**Variables**:
- `USERNAME`: VM name prefix (default: `oel-bour`)
- `SERVER_IP`: Static IP for server (default: `192.168.56.110`)
- `VM_MEMORY`: RAM in MB (default: `1024`)
- `VM_CPUS`: CPU cores (default: `2`)

**Note**: No `WORKER_IP` needed as there's only one node.

### Environment Loading

```ruby
if File.exist?('.env')
  File.readlines('.env').each do |line|
    next if line.strip.empty? || line.start_with?('#')
    key, value = line.strip.split('=', 2)
    ENV[key] = value
  end
end
```

Loads configuration from `.env` file without requiring the `dotenv` gem.

## VM Definition

### Global Configuration

```ruby
Vagrant.configure("2") do |config|
  # Shared folder for manifests
  config.vm.synced_folder "./manifests", "/vagrant_shared"
  
  # VirtualBox provider settings
  config.vm.provider "virtualbox" do |vb|
    vb.memory = vm_memory
    vb.cpus = vm_cpus
  end
end
```

**Synced Folder**:
- **Host**: `./manifests/` - Contains Kubernetes YAML files and HTML content
- **Guest**: `/vagrant_shared` - Accessible inside the VM
- **Purpose**: Share application manifests and configuration

**Resources**:
- **Memory**: Default 1GB (suitable for 3 small applications)
- **CPUs**: Default 2 cores (adequate for single-node cluster)

### Server Node

```ruby
config.vm.define "#{username}S" do |server|
  server.vm.hostname = "#{username}S"
  server.vm.provider "virtualbox" do |vb|
    vb.name = "#{username}S"
  end

  server.vm.box = "bento/debian-12"
  server.vm.network "private_network", ip: server_ip
  server.vm.provision "shell", path: "./scripts/server.sh", args: [server_ip]
end
```

**Properties**:
- **Name**: `{username}S` (e.g., `oel-bour-S`)
- **Box**: Debian 12 (Bento)
- **IP**: Configurable via `.env`
- **Provisioning**: Runs `server.sh` which:
  - Installs K3s
  - Creates ConfigMaps from HTML files
  - Deploys applications
  - Configures Ingress

## Shared Folder Structure

```
Host: ./manifests/
  ├── app1/
  │   ├── deployment.yaml
  │   ├── service.yaml
  │   └── index.html
  ├── app2/
  │   ├── deployment.yaml
  │   ├── service.yaml
  │   └── index.html
  ├── app3/
  │   ├── deployment.yaml
  │   ├── service.yaml
  │   └── index.html
  └── ingress.yaml

VM: /vagrant_shared/
  └── (same structure, synced)
```

The provisioning script accesses these files at `/vagrant_shared/*` paths.

## Provisioning Process

```
Vagrant Up
    ↓
Create VM (Debian 12)
    ↓
Configure Network (192.168.56.110)
    ↓
Mount Shared Folder (./manifests → /vagrant_shared)
    ↓
Run server.sh
    ├── Install K3s
    ├── Create ConfigMaps from HTML files
    ├── Apply Deployments
    ├── Apply Services
    └── Apply Ingress
    ↓
Wait for Deployments Ready
    ↓
Complete
```

## Networking

### Single Node Simplicity

```
Host Machine (192.168.56.1)
    ↓
Private Network (192.168.56.0/24)
    ↓
Server VM (192.168.56.110)
    ├── eth0: NAT (Internet)
    └── eth1: 192.168.56.110 (Host access)
```

**Interfaces**:
- **eth0**: NAT network for internet access
- **eth1**: Host-only network (192.168.56.110)

**Access**:
- From host: `http://192.168.56.110`
- With hostnames: `http://app1.com` (requires `/etc/hosts`)

## Resource Requirements

### Minimum
- **RAM**: 1GB
- **CPU**: 1 core
- **Disk**: ~5GB

### Recommended
- **RAM**: 2GB (for comfortable operation with 3 apps)
- **CPU**: 2 cores (better responsiveness)
- **Disk**: ~10GB

### Resource Calculation

```
K3s Server: ~300MB
System: ~200MB
App1 (1 replica): ~10MB
App2 (3 replicas): ~30MB
App3 (1 replica): ~10MB
----------------------------
Total: ~550MB (comfortable with 1GB)
```

## Usage

### Start Cluster and Deploy Apps

```bash
# One command to create everything
vagrant up

# Output shows:
# - VM creation
# - K3s installation
# - Application deployment
# - Access URLs
```

### Access Specific VM

```bash
# Only one VM in P2
vagrant ssh oel-bour-S
```

### Check Status

```bash
vagrant status

# Output:
# Current machine states:
# oel-bour-S    running (virtualbox)
```

### Destroy VM

```bash
vagrant destroy -f
```

## Customization

### Change Resources

Edit `.env`:
```bash
VM_MEMORY=2048  # Increase to 2GB
VM_CPUS=4       # Increase to 4 cores
```

Then:
```bash
vagrant reload
```

### Change IP

Edit `.env`:
```bash
SERVER_IP=192.168.56.120
```

Then:
```bash
vagrant destroy
vagrant up
```

### Change VM Name

Edit `.env`:
```bash
USERNAME=myproject
# VM will be named: myproject-S
```

## Advantages of Single-Node Setup

**Benefits**:
- **Simplicity**: No token sharing, no worker coordination
- **Speed**: Faster provisioning (one VM vs two)
- **Resources**: Lower host machine requirements
- **Focus**: Concentrate on applications, not infrastructure

**Trade-offs**:
- No high availability
- No workload distribution
- Limited to single node's resources
- Can't demonstrate node scheduling

## Comparison with P1

### P1 Vagrantfile
```ruby
config.vm.define "#{username}S" do |server|
  # Server configuration
end

config.vm.define "#{username}SW" do |worker|
  # Worker configuration
end
```

### P2 Vagrantfile
```ruby
config.vm.define "#{username}S" do |server|
  # Server configuration only
end
# No worker definition
```

**Why?**
- P1 focuses on cluster architecture
- P2 focuses on application deployment
- Single node is sufficient for Kubernetes workload concepts

## Shared Folder Deep Dive

### Why Manifests Folder?

```ruby
config.vm.synced_folder "./manifests", "/vagrant_shared"
```

**Advantages**:
- Manifests visible inside VM for `kubectl apply`
- HTML files accessible for ConfigMap creation
- Easy to modify on host, changes reflected in VM
- No need to copy files manually

### Access from Provisioning Script

```bash
# In server.sh:
kubectl create configmap app-one-html --from-file /vagrant_shared/app1/index.html
kubectl apply -f /vagrant_shared/app1/deployment.yaml
kubectl apply -f /vagrant_shared/app1/service.yaml
```

## Troubleshooting

### Shared Folder Not Mounted

**Symptoms**:
```
provisioning script fails to find /vagrant_shared
```

**Solution**:
```bash
# Check VirtualBox Guest Additions
vagrant plugin install vagrant-vbguest
vagrant vbguest --do install
vagrant reload
```

### VM Not Accessible

**Symptoms**:
```
Can't access http://192.168.56.110
```

**Check**:
```bash
# Verify VM is running
vagrant status

# Verify IP
vagrant ssh oel-bour-S
ip addr show eth1
# Should show 192.168.56.110

# Ping from host
ping 192.168.56.110
```

### Provisioning Fails

**Symptoms**:
```
K3s installation or app deployment fails
```

**Debug**:
```bash
# SSH to VM
vagrant ssh oel-bour-S

# Check logs
sudo journalctl -u k3s -n 100

# Check manifests accessible
ls /vagrant_shared/

# Manual provision
sudo /vagrant/scripts/server.sh 192.168.56.110
```

### Resource Issues

**Symptoms**:
```
VMs running slow, pods pending
```

**Solution**:
```bash
# Increase resources in .env
VM_MEMORY=2048
VM_CPUS=4

# Reload
vagrant reload
```

## Best Practices

1. **Use setup.sh first** to create proper directory structure
2. **Verify manifests exist** before running `vagrant up`
3. **Keep .env in .gitignore** for environment-specific config
4. **Use make commands** instead of direct vagrant commands
5. **Clean up regularly** with `vagrant destroy` to free resources

## Related Files

- `scripts/server.sh` - Provisioning script that uses shared folder
- `manifests/*` - Application files shared with VM
- `Makefile` - Convenient commands wrapping Vagrant
- `.env` - Configuration file
- `setup.sh` - Initial setup script

## References

- [Vagrant Synced Folders](https://www.vagrantup.com/docs/synced-folders)
- [Vagrant Networking](https://www.vagrantup.com/docs/networking)
- [VirtualBox Provider](https://www.vagrantup.com/docs/providers/virtualbox)
- [K3s Single Server Setup](https://docs.k3s.io/installation/requirements)


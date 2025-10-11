# Part 1: K3s and Vagrant - Detailed Documentation

## Overview

Part 1 establishes the foundation of our Kubernetes learning journey by creating a multi-node K3s cluster using Vagrant and VirtualBox. This part demonstrates the core concepts of container orchestration, cluster management, and infrastructure automation.

## Architecture

```
┌─────────────────────────────────────────────────────────────┐
│                    Host Machine                            │
│  ┌─────────────────┐              ┌─────────────────┐      │
│  │   Server Node   │              │  Worker Node    │      │
│  │   (K3s Master)  │◄────────────►│  (K3s Agent)    │      │
│  │   192.168.56.110│              │  192.168.56.111 │      │
│  │   oel-bourS     │              │   oel-bourSW    │      │
│  └─────────────────┘              └─────────────────┘      │
└─────────────────────────────────────────────────────────────┘
```

## File Structure Analysis

### 1. Vagrantfile

**Purpose**: Defines the virtual machine infrastructure using Vagrant

**Key Components**:

```ruby
# Environment Configuration
username = ENV['USERNAME'] || 'oel-bour'
server_ip = ENV['SERVER_IP'] || '192.168.56.110'
worker_ip = ENV['WORKER_IP'] || '192.168.56.111'
vm_memory = (ENV['VM_MEMORY'] || '1024').to_i
vm_cpus = (ENV['VM_CPUS'] || '2').to_i
```

**Why Important**: 
- Centralizes configuration management
- Allows easy customization via environment variables
- Follows the 12-factor app methodology

**Server Node Configuration**:
```ruby
config.vm.define "#{username}S" do |server|
  server.vm.hostname = "#{username}S"
  server.vm.box = "bento/debian-12"
  server.vm.network "private_network", ip: server_ip
  server.vm.provision "shell", path: "./scripts/server.sh", args: [server_ip]
end
```

**Why Important**:
- Uses Debian 12 (stable, lightweight)
- Private network ensures isolation
- Automated provisioning via shell scripts
- Consistent naming convention

**Worker Node Configuration**:
```ruby
config.vm.define "#{username}SW" do |worker|
  worker.vm.hostname = "#{username}SW"
  worker.vm.box = "bento/debian-12"
  worker.vm.network "private_network", ip: worker_ip
  worker.vm.provision "shell", path: "./scripts/agent.sh", args: [server_ip]
end
```

**Why Important**:
- Follows naming convention (S = Server, SW = ServerWorker)
- Same base image for consistency
- Passes server IP for cluster joining

### 2. Makefile

**Purpose**: Provides automation and standardization for common operations

**Key Features**:

#### Color Coding System
```makefile
BBLU    = \033[1;34m
BGREEN  = \033[1;32m
BRED    = \033[1;31m
BYELLOW = \033[1;33m
```

**Why Important**: 
- Improves user experience with colored output
- Makes errors and success messages easily distinguishable
- Professional appearance

#### Environment Loading
```makefile
ifneq (,$(wildcard $(ENV_FILE)))
    include $(ENV_FILE)
    export
endif
```

**Why Important**:
- Loads configuration from .env file
- Exports variables to subprocesses
- Graceful handling of missing .env file

#### Main Targets

**`up` Target**:
```makefile
up: check-env
	@echo "$(GRN)[INFO] Starting K3s cluster...$(RST)"
	@vagrant up
	@echo "$(BGREEN)[SUCCESS] Cluster is ready!$(RST)"
```

**Why Important**:
- Validates prerequisites before execution
- Provides clear feedback to user
- Single command to start entire cluster

**`status` Target**:
```makefile
status:
	@echo "$(YELLOW)Cluster Status:$(RST)"
	@echo "Username: $(USERNAME)"
	@echo "Server IP: $(SERVER_IP)"
	@echo "Worker IP: $(WORKER_IP)"
	@if [ -f shared/token ]; then \
		echo "$(GRN)✓ Token file exists$(RST)"; \
	else \
		echo "$(RED)✗ Token file missing$(RST)"; \
	fi
```

**Why Important**:
- Provides cluster health information
- Checks critical components (token file)
- Helps with troubleshooting

### 3. Server Setup Script (`scripts/server.sh`)

**Purpose**: Installs and configures K3s in server mode

#### Error Handling
```bash
set -euo pipefail
trap 'handle_error $LINENO' ERR
```

**Why Important**:
- `set -e`: Exits on any command failure
- `set -u`: Exits on undefined variables
- `set -o pipefail`: Exits on pipe failures
- `trap`: Provides error context for debugging

#### Logging System
```bash
log_info() {
    echo -e "${BLUE}${LOG_PREFIX}${NC} $1"
}
log_success() {
    echo -e "${GREEN}${LOG_PREFIX}${NC} $1"
}
log_warning() {
    echo -e "${YELLOW}${LOG_PREFIX}${NC} $1"
}
log_error() {
    echo -e "${RED}${LOG_PREFIX}${NC} $1"
}
```

**Why Important**:
- Consistent logging format
- Color-coded message types
- Easy to identify issues during setup

#### K3s Installation
```bash
export K3S_KUBECONFIG_MODE="644"
export INSTALL_K3S_EXEC="server --node-external-ip=${SERVER_IP} --bind-address=${SERVER_IP} --flannel-iface=eth1"

if ! curl -sfL https://get.k3s.io | sh -; then
    log_error "Failed to install K3s"
    exit 1
fi
```

**Configuration Explanation**:
- `K3S_KUBECONFIG_MODE="644"`: Makes kubeconfig readable by all users
- `--node-external-ip`: Sets external IP for node identification
- `--bind-address`: Binds to specific IP (not localhost)
- `--flannel-iface=eth1`: Uses private network interface for pod networking

**Why Important**:
- Ensures proper network configuration
- Makes cluster accessible from host
- Uses correct network interface for pod communication

#### Token Sharing
```bash
TIMEOUT=60
while [ ! -f /var/lib/rancher/k3s/server/node-token ]; do
    sleep 2
    TIMEOUT=$((TIMEOUT - 2))
    if [ "$TIMEOUT" -le 0 ]; then
        log_error "Timeout waiting for token generation"
        exit 1
    fi
done

if cp /var/lib/rancher/k3s/server/node-token /vagrant_shared/token; then
    log_success "Token shared successfully"
else
    log_error "Failed to share token"
    exit 1
fi
```

**Why Important**:
- Waits for token generation (asynchronous process)
- Implements timeout to prevent infinite waiting
- Shares token via shared folder for worker node access
- Provides clear success/failure feedback

### 4. Agent Setup Script (`scripts/agent.sh`)

**Purpose**: Installs and configures K3s in agent mode

#### Token Waiting
```bash
TIMEOUT=60
while [ ! -f "/vagrant_shared/token" ]; do
    sleep 2
    TIMEOUT=$((TIMEOUT - 2))
    if [ "$TIMEOUT" -le 0 ]; then
        log_error "Timeout waiting for master token"
        exit 1
    fi
done
```

**Why Important**:
- Ensures server is ready before agent installation
- Prevents race conditions
- Implements proper timeout handling

#### Agent Installation
```bash
export K3S_TOKEN_FILE=/vagrant_shared/token
export K3S_URL="https://${MASTER_IP}:6443"
export INSTALL_K3S_EXEC="--flannel-iface=eth1"

if ! curl -sfL https://get.k3s.io | sh -; then
    log_error "Failed to install K3s agent"
    exit 1
fi
```

**Configuration Explanation**:
- `K3S_TOKEN_FILE`: Points to shared token file
- `K3S_URL`: Master node API server URL
- `--flannel-iface=eth1`: Uses same network interface as master

**Why Important**:
- Uses shared token for authentication
- Connects to correct master node
- Maintains network consistency

## Network Configuration

### Private Network Setup
```ruby
server.vm.network "private_network", ip: server_ip
worker.vm.network "private_network", ip: worker_ip
```

**Why Important**:
- Creates isolated network between VMs
- Prevents conflicts with host network
- Enables direct VM-to-VM communication

### IP Address Assignment
- **Server**: 192.168.56.110
- **Worker**: 192.168.56.111

**Why Important**:
- Predictable IP addresses for configuration
- Follows project requirements
- Easy to remember and configure

## Shared Resources

### Token File (`shared/token`)
**Purpose**: Enables worker node to join the cluster

**Location**: `/vagrant_shared/token` (inside VMs)
**Content**: K3s cluster join token

**Why Important**:
- Secure cluster joining mechanism
- No manual token copying required
- Automated cluster formation

## Usage Workflow

### 1. Initial Setup
```bash
cd p1
make up
```

**What Happens**:
1. Checks prerequisites (Vagrant, VirtualBox)
2. Starts both VMs
3. Installs K3s server on master
4. Installs K3s agent on worker
5. Forms cluster automatically

### 2. Verification
```bash
make status
```

**What Happens**:
1. Shows configuration
2. Checks token file existence
3. Verifies VM status

### 3. Access
```bash
make ssh-server    # Access master node
make ssh-worker    # Access worker node
```

**What Happens**:
1. Establishes SSH connection
2. Provides shell access to VM
3. Ready for kubectl commands

### 4. Cleanup
```bash
make down          # Stop VMs
make clean         # Remove all resources
```

**What Happens**:
1. Destroys VMs
2. Removes shared files
3. Cleans up Vagrant state

## Troubleshooting

### Common Issues

#### 1. VM Startup Failures
**Symptoms**: VMs fail to start
**Causes**: 
- Insufficient RAM
- VirtualBox not installed
- Port conflicts

**Solutions**:
```bash
# Check available memory
free -h

# Verify VirtualBox installation
vboxmanage --version

# Check port usage
netstat -tulpn | grep :22
```

#### 2. Token Sharing Issues
**Symptoms**: Worker node cannot join cluster
**Causes**:
- Token file not created
- Network connectivity issues
- Timing issues

**Solutions**:
```bash
# Check token file
ls -la shared/token

# Verify network connectivity
ping 192.168.56.110

# Check server logs
vagrant ssh oel-bourS
sudo journalctl -u k3s
```

#### 3. Cluster Connection Issues
**Symptoms**: kubectl commands fail
**Causes**:
- Wrong kubeconfig
- Network issues
- Service not running

**Solutions**:
```bash
# Check kubeconfig
export KUBECONFIG=/etc/rancher/k3s/k3s.yaml
kubectl get nodes

# Verify services
sudo systemctl status k3s
```

## Security Considerations

### 1. Network Isolation
- Private network prevents external access
- No port forwarding to host
- Isolated from internet

### 2. Token Management
- Tokens stored in shared folder
- No hardcoded credentials
- Automatic cleanup

### 3. Service Configuration
- K3s runs as systemd service
- Proper file permissions
- No root access required for kubectl

## Performance Optimization

### 1. Resource Allocation
```ruby
vm_memory = (ENV['VM_MEMORY'] || '1024').to_i
vm_cpus = (ENV['VM_CPUS'] || '2').to_i
```

**Why Important**:
- Configurable resource allocation
- Prevents resource starvation
- Optimizes for development

### 2. Network Optimization
- Single network interface
- No unnecessary port forwarding
- Optimized for local development

## Best Practices Demonstrated

### 1. Infrastructure as Code
- All configuration in code
- Version controlled
- Reproducible

### 2. Automation
- Single command deployment
- Automated error handling
- Consistent environment

### 3. Documentation
- Clear comments
- Comprehensive README
- Troubleshooting guides

### 4. Error Handling
- Graceful failure handling
- Clear error messages
- Proper exit codes

## Next Steps

After completing Part 1, you should have:
- A working K3s cluster
- Understanding of cluster architecture
- Experience with infrastructure automation
- Foundation for Part 2 (applications)

The cluster is now ready for deploying applications and exploring Kubernetes features in Part 2.

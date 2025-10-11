# agent.sh Documentation

## Purpose

The `agent.sh` script installs and configures a K3s agent node (worker node) that joins the existing K3s cluster. It's executed automatically by Vagrant during worker VM provisioning.

## Overview

This script runs on the worker VM (oel-bour-SW) to:
1. Wait for the server node to generate its token
2. Install K3s in agent mode
3. Join the cluster using the server's token
4. Configure proper networking

## Script Header

```bash
#!/bin/bash
set -euo pipefail
```

**Flags**:
- `-e`: Exit immediately on error
- `-u`: Treat unset variables as errors
- `-o pipefail`: Pipeline fails if any command fails

## Configuration

```bash
MASTER_IP="${1:-192.168.56.110}"
LOG_PREFIX="[K3S-AGENT]"
```

- **MASTER_IP**: IP of server node (from argument or default)
- **LOG_PREFIX**: Identifier for log messages

## Color Definitions

```bash
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'  # No Color
```

ANSI escape codes for colored terminal output.

## Logging Functions

### log_info()
```bash
log_info() {
    echo -e "${BLUE}${LOG_PREFIX}${NC} $1"
}
```
Logs informational messages in blue.

### log_success()
```bash
log_success() {
    echo -e "${GREEN}${LOG_PREFIX}${NC} $1"
}
```
Logs success messages in green.

### log_warning()
```bash
log_warning() {
    echo -e "${YELLOW}${LOG_PREFIX}${NC} $1"
}
```
Logs warning messages in yellow.

### log_error()
```bash
log_error() {
    echo -e "${RED}${LOG_PREFIX}${NC} $1"
}
```
Logs error messages in red.

## Error Handling

```bash
handle_error() {
    log_error "Script failed at line $1"
    exit 1
}

trap 'handle_error $LINENO' ERR
```

- Catches errors and reports the line number
- Automatically triggered by `set -e`
- Provides debugging information

## Main Operations

### 1. System Update

```bash
log_info "Updating system packages..."
apt update -y
apt-get install -y curl
```

**Purpose**: 
- Update package lists
- Ensure curl is available for K3s installation

### 2. Wait for Server Token

```bash
log_info "Waiting for master node token..."
TIMEOUT=60
while [ ! -f "/vagrant_shared/token" ]; do
    sleep 2
    TIMEOUT=$((TIMEOUT - 2))
    if [ "$TIMEOUT" -le 0 ]; then
        log_error "Timeout waiting for master token"
        exit 1
    fi
done

log_success "Master token found"
```

#### Wait Loop

- **Maximum wait**: 60 seconds
- **Poll interval**: 2 seconds
- **Token location**: `/vagrant_shared/token`
- **Failure**: Exit with error if timeout

#### Why Wait?

The agent node may provision before the server completes:
```
Timeline:
0s:  Both VMs start provisioning
10s: Server installs K3s
15s: Server generates token  ← Agent needs to wait for this
20s: Agent finds token
25s: Agent joins cluster
```

### 3. K3s Agent Installation

```bash
log_info "Installing K3s agent..."
log_info "Master node: ${MASTER_IP}"

export K3S_TOKEN_FILE=/vagrant_shared/token
export K3S_URL="https://${MASTER_IP}:6443"
export INSTALL_K3S_EXEC="--flannel-iface=eth1"

if ! curl -sfL https://get.k3s.io | sh -; then
    log_error "Failed to install K3s agent"
    exit 1
fi
```

#### Environment Variables

**K3S_TOKEN_FILE**
```bash
export K3S_TOKEN_FILE=/vagrant_shared/token
```
- Path to file containing cluster token
- Read by K3s installer
- Alternative to `K3S_TOKEN` environment variable

**K3S_URL**
```bash
export K3S_URL="https://${MASTER_IP}:6443"
```
- Full URL to K3s server API
- Port 6443 is standard Kubernetes API port
- HTTPS required (K3s uses TLS)

**INSTALL_K3S_EXEC**
```bash
export INSTALL_K3S_EXEC="--flannel-iface=eth1"
```
- Agent-specific configuration
- `--flannel-iface=eth1`: Use eth1 for pod networking
- Must match server configuration

#### Interface Selection (eth1)

```
eth0: NAT network (10.0.2.15)        → Internet access
eth1: Private network (192.168.56.111) → Cluster communication
```

**Why eth1?**
- Consistent with server configuration
- Static IP from Vagrantfile
- Flannel CNI uses this for pod-to-pod communication

#### Installation Process

The K3s installer:
1. Downloads K3s binary
2. Reads token from `K3S_TOKEN_FILE`
3. Connects to server at `K3S_URL`
4. Authenticates using token
5. Registers node with cluster
6. Starts K3s agent service

### 4. Environment Setup

```bash
log_info "Setting up environment..."
echo 'export PATH="/sbin:$PATH"' >> "$HOME/.bashrc"
echo "alias k='kubectl'" | sudo tee /etc/profile.d/00-aliases.sh > /dev/null
```

#### Path Setup
Adds `/sbin` to PATH for system commands.

#### Kubectl Alias
Creates system-wide `k` alias for `kubectl`:
- Saved in `/etc/profile.d/00-aliases.sh`
- Available to all users
- Convenient for cluster operations

### 5. Completion Message

```bash
log_success "K3s agent setup complete!"
log_info "Connected to master: ${MASTER_IP}"
```

Confirms successful installation and shows master IP.

## K3s Components Installed

The script installs this systemd service:

- **k3s-agent.service**: K3s agent daemon
  - Automatically starts on boot
  - Maintains connection to server
  - Runs kubelet and kube-proxy

### Verification

```bash
systemctl status k3s-agent
```

## Generated Files

```
/var/lib/rancher/k3s/
└── agent/
    ├── client-ca.crt
    ├── client-kubelet.crt
    ├── client-kubelet.key
    └── ...

/etc/rancher/k3s/
└── (agent-specific config)
```

**Note**: Agent doesn't have kubeconfig by default. Use server's kubeconfig for cluster management.

## Network Configuration

### Interfaces

```
eth0 (NAT):          10.0.2.15        → Internet
eth1 (Host-Only):    192.168.56.111   → Cluster
```

### K3s Networking

- **Server API**: Connects to 192.168.56.110:6443
- **Flannel CNI**: Uses eth1 for pod networking
- **Kubelet**: Registers with server using eth1 IP
- **Pod CIDR**: Assigned by server (from 10.42.0.0/16)

## Usage

### Automatic (Vagrant)

```bash
# Defined in Vagrantfile
worker.vm.provision "shell", path: "./scripts/agent.sh", args: [server_ip]
```

Vagrant automatically runs this during `vagrant up`.

### Manual Execution

```bash
# SSH to worker VM
vagrant ssh oel-bour-SW

# Run script (as root)
sudo /vagrant/scripts/agent.sh 192.168.56.110
```

## Verification

### Check K3s Agent Service

```bash
# SSH to worker
vagrant ssh oel-bour-SW

# Check service status
sudo systemctl status k3s-agent

# Check logs
sudo journalctl -u k3s-agent -f
```

### Check Node Registration

```bash
# SSH to server
vagrant ssh oel-bour-S

# Check nodes
kubectl get nodes

# Expected output:
# NAME           STATUS   ROLES                  AGE
# oel-bour-s     Ready    control-plane,master   5m
# oel-bour-sw    Ready    <none>                 2m
```

### Check Network Connectivity

```bash
# From worker, test connection to server
curl -k https://192.168.56.110:6443

# Should return: "Unauthorized" (expected, means API is reachable)
```

## Timing and Dependencies

### Provisioning Sequence

```
t=0:   Vagrant starts both VMs
t=30:  Server provisions (server.sh)
       ├── Installs K3s
       └── Writes token to /vagrant_shared/token
t=30:  Worker provisions (agent.sh)
       ├── Waits for token (blocked)
t=45:  Token appears
       └── Agent installs and joins
t=60:  Cluster ready
```

### Critical Dependencies

```
Server Token → Shared Folder → Agent Installation
```

**What if server fails?**
- Agent waits 60 seconds
- Times out and fails
- Vagrant reports provisioning error

## Troubleshooting

### Token Not Found (Timeout)

```bash
# Check if server generated token
vagrant ssh oel-bour-S
sudo ls -la /var/lib/rancher/k3s/server/node-token

# Check shared folder
ls -la shared/

# Check server status
vagrant ssh oel-bour-S
sudo systemctl status k3s
```

### Agent Installation Fails

```bash
# Check logs
vagrant ssh oel-bour-SW
sudo journalctl -u k3s-agent -n 50

# Check connectivity to server
ping 192.168.56.110
curl -k https://192.168.56.110:6443

# Check token content
cat /vagrant_shared/token
```

### Node Not Appearing in Cluster

```bash
# Check agent service
vagrant ssh oel-bour-SW
sudo systemctl status k3s-agent

# Check agent logs
sudo journalctl -u k3s-agent --since "5 minutes ago"

# On server, check API
vagrant ssh oel-bour-S
kubectl get nodes -o wide
```

### Network Issues

```bash
# Verify eth1 configuration
vagrant ssh oel-bour-SW
ip addr show eth1
# Should show: 192.168.56.111

# Check routes
ip route

# Test connectivity
ping 192.168.56.110
```

## Common Issues

### Issue: "Failed to install K3s agent"

**Causes**:
- No internet connection
- Invalid token
- Server not reachable
- Firewall blocking port 6443

**Solutions**:
```bash
# Test internet
ping 8.8.8.8

# Test server connectivity
telnet 192.168.56.110 6443

# Check token
cat /vagrant_shared/token
# Should be non-empty, format: K10xxx...::server:xxx...
```

### Issue: "Timeout waiting for master token"

**Causes**:
- Server provisioning failed
- Token not written to shared folder
- Shared folder mount issue

**Solutions**:
```bash
# Check server status
vagrant status

# Re-provision server
vagrant provision oel-bour-S

# Check shared mount
vagrant ssh oel-bour-SW
mount | grep vagrant
```

### Issue: Node shows "NotReady"

**Causes**:
- Flannel not configured
- Network plugin issues
- CNI problems

**Solutions**:
```bash
# Check node details
kubectl describe node oel-bour-sw

# Check flannel pods
kubectl get pods -n kube-system -l app=flannel

# Check agent logs
vagrant ssh oel-bour-SW
sudo journalctl -u k3s-agent --since "10 minutes ago"
```

## Security Considerations

### Token Handling

- Token provides cluster admin access
- Only shared via Vagrant private folder
- Not exposed to host network
- Cleaned up with `make clean`

### TLS Communication

- All communication with server uses HTTPS
- K3s auto-generates certificates
- Agent validates server certificate

## Related Files

- `Vagrantfile` - Calls this script with server IP
- `scripts/server.sh` - Creates the token this script uses
- `shared/token` - Token file read by this script
- `Makefile` - Provides commands to manage VMs

## References

- [K3s Agent Configuration](https://docs.k3s.io/reference/agent-config)
- [K3s Networking](https://docs.k3s.io/networking)
- [K3s Installation](https://docs.k3s.io/installation)
- [Flannel CNI](https://github.com/flannel-io/flannel)

## Exit Codes

- **0**: Success (agent joined cluster)
- **1**: Error (timeout, installation failure, connectivity issue)


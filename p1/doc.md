# P1 - K3s Multi-Node Cluster

## Overview

Part 1 (P1) of the 42 IoT project sets up a basic **K3s (lightweight Kubernetes) cluster** with a multi-node architecture using Vagrant and VirtualBox. This project demonstrates fundamental concepts of distributed Kubernetes clusters with one server (master) node and one agent (worker) node.

## Purpose

The goal of P1 is to:
- Create a multi-node K3s cluster using virtual machines
- Establish proper networking between cluster nodes
- Share cluster tokens between nodes for authentication
- Provide a foundation for container orchestration

## Architecture

```
┌─────────────────────────────────────────┐
│         Host Machine (WSL2/Linux)       │
│                                         │
│  ┌──────────────┐    ┌──────────────┐  │
│  │   Server VM  │    │   Worker VM  │  │
│  │ (oel-bour-S) │◄───┤ (oel-bour-SW)│  │
│  │              │    │              │  │
│  │  K3s Server  │    │  K3s Agent   │  │
│  │ 192.168.56.110   │192.168.56.111│  │
│  └──────────────┘    └──────────────┘  │
│         │                    │         │
│         └────────────────────┘         │
│           Shared Folder                │
│           (Token Exchange)             │
└─────────────────────────────────────────┘
```

## Project Structure

```
p1/
├── Vagrantfile           # VM configuration and orchestration
├── Makefile             # Build automation and commands
├── setup.sh             # Initial project setup script
├── scripts/
│   ├── server.sh        # K3s server node installation
│   └── agent.sh         # K3s agent node installation
├── shared/              # Shared folder for token exchange
└── README.md            # Project documentation
```

## Key Components

### 1. **Vagrantfile**
Defines the virtual machine configuration:
- **Server Node (oel-bour-S)**: K3s master node at 192.168.56.110
- **Worker Node (oel-bour-SW)**: K3s agent node at 192.168.56.111
- Uses Debian 12 (bento/debian-12) as the base image
- Configurable memory (default: 1024MB) and CPUs (default: 2)

### 2. **Makefile**
Provides convenient commands for cluster management:
- `make up` - Start the cluster
- `make down` - Stop and destroy the cluster
- `make clean` - Clean up all resources
- `make ssh-server` - SSH into server node
- `make ssh-worker` - SSH into worker node
- `make status` - Show cluster status

### 3. **Setup Script**
Initializes the project:
- Creates `.env` file with default configuration
- Sets up shared directory for token exchange
- Makes scripts executable

### 4. **Server Script**
Installs and configures the K3s server node:
- Updates system packages
- Installs K3s in server mode
- Generates and shares cluster token
- Configures networking on eth1 interface

### 5. **Agent Script**
Installs and configures the K3s agent node:
- Waits for server token
- Connects to K3s server using the token
- Joins the cluster as a worker node

## Configuration

Configuration is managed through the `.env` file:

```bash
USERNAME=oel-bour          # Username prefix for VMs
SERVER_IP=192.168.56.110   # Server node IP address
WORKER_IP=192.168.56.111   # Worker node IP address
NETWORK_CIDR=192.168.56.0/24  # Network CIDR
VM_MEMORY=1024             # Memory per VM (MB)
VM_CPUS=2                  # CPUs per VM
```

## How It Works

1. **VM Creation**: Vagrant creates two VirtualBox VMs based on Debian 12
2. **Network Setup**: Private network is configured with static IPs
3. **Server Installation**: Server node installs K3s and generates a token
4. **Token Sharing**: Token is written to shared folder
5. **Agent Connection**: Worker node reads the token and joins the cluster
6. **Cluster Ready**: Both nodes are connected and ready for workloads

## Prerequisites

- **Vagrant**: VM orchestration tool
- **VirtualBox**: Virtualization platform
- **Sufficient Resources**: At least 2GB RAM and 4 CPU cores recommended

## Usage

```bash
# Initial setup
./setup.sh

# Start the cluster
make up

# Check cluster status
make status

# SSH to server
make ssh-server

# Inside server, check nodes
kubectl get nodes

# Stop cluster
make down

# Complete cleanup
make clean
```

## Networking

- **Private Network**: 192.168.56.0/24
- **Server IP**: 192.168.56.110
- **Worker IP**: 192.168.56.111
- **Interface**: eth1 (Vagrant private network)
- **K3s API**: Server listens on port 6443

## Security

- Token-based authentication between nodes
- Token stored in shared folder (only accessible to VMs)
- K3s uses TLS for all communications
- Kubeconfig permissions set to 644

## Success Criteria

A successful P1 setup should have:
- ✓ Both VMs running
- ✓ K3s server operational on server node
- ✓ K3s agent connected to server
- ✓ Both nodes visible in `kubectl get nodes`
- ✓ Nodes in "Ready" status

## Troubleshooting

Common issues and solutions:
- **Token not found**: Ensure server starts before worker
- **Connection refused**: Check firewall and network configuration
- **Node not ready**: Wait for K3s to complete initialization
- **VirtualBox errors**: Ensure VirtualBox kernel modules are loaded

## Next Steps

After completing P1:
- Move to P2 for application deployment and Ingress configuration
- Learn about Kubernetes manifests and services
- Explore K3s features and capabilities


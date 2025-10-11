# 42 IOT - Project 1

A Kubernetes (K3s) cluster setup for IoT development using Vagrant and VirtualBox.

## Quick Start

```bash
# Start the cluster
make up

# Access server node
make ssh-server

# Access worker node  
make ssh-worker

# Stop the cluster
make down
```

## Project Structure

```
p1/
├── README.md           # This file
├── Makefile           # Build automation
├── Vagrantfile        # VM configuration
├── .env               # Environment variables
├── .gitignore         # Git ignore rules
├── scripts/           # Provisioning scripts
│   ├── server.sh      # Server node setup
│   └── agent.sh       # Worker node setup
└── shared/            # Shared resources
    └── token          # K3s cluster token
```

## Requirements

- Vagrant
- VirtualBox
- 4GB+ RAM available for VMs

## Configuration

Edit `.env` file to customize:
- Username
- Network settings
- VM resources

## Commands

- `make help` - Show all available commands
- `make up` - Start the cluster
- `make down` - Stop the cluster
- `make clean` - Clean up resources
- `make ssh-server` - SSH to server node
- `make ssh-worker` - SSH to worker node

# 42 IOT - Project 2

A Kubernetes application deployment project featuring multiple web applications with ingress routing using K3s.

## Quick Start

```bash
# Start the cluster and deploy applications
make up

# Access server node
make ssh-server

# Check application status
make status

# Stop the cluster
make down
```

## Project Structure

```
p2/
├── README.md           # This file
├── Makefile           # Build automation
├── Vagrantfile        # VM configuration
├── .env               # Environment variables
├── .gitignore         # Git ignore rules
├── scripts/           # Provisioning scripts
│   └── server.sh      # Server setup with app deployment
├── manifests/         # Kubernetes manifests
│   ├── apps/          # Application deployments
│   │   ├── app1/      # First web application
│   │   ├── app2/      # Second web application
│   │   └── app3/      # Third web application
│   └── ingress.yaml   # Ingress configuration
└── shared/            # Shared resources
    └── token          # K3s cluster token
```

## Applications

This project deploys 3 web applications:

- **App1** (app1.com) - "You are in app one, congratulations!"
- **App2** (app2.com) - Second application
- **App3** (app3.com) - Third application (also serves as default)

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
- `make up` - Start cluster and deploy applications
- `make down` - Stop the cluster
- `make clean` - Clean up resources
- `make ssh-server` - SSH to server node
- `make status` - Check application status
- `make logs` - View application logs

## Accessing Applications

After deployment, you can access the applications at:
- http://app1.com (or via server IP)
- http://app2.com (or via server IP)  
- http://app3.com (or via server IP)
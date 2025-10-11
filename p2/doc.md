# P2 - K3s Single Node with Applications and Ingress

## Overview

Part 2 (P2) of the 42 IoT project demonstrates Kubernetes application deployment and Ingress configuration. Unlike P1 which focused on cluster setup, P2 shows how to deploy multiple web applications on a single-node K3s cluster and route traffic using Ingress rules based on hostnames.

## Purpose

The goals of P2 are to:
- Deploy multiple applications on a K3s cluster
- Configure Kubernetes Ingress for routing
- Use ConfigMaps for application configuration
- Implement host-based routing (virtual hosts)
- Demonstrate K3s Traefik integration

## Architecture

```
┌─────────────────────────────────────────────────┐
│            Host Machine (WSL2/Linux)            │
│                                                 │
│  ┌───────────────────────────────────────────┐ │
│  │         Server VM (oel-bour-S)            │ │
│  │          K3s Server Node                  │ │
│  │        192.168.56.110                     │ │
│  │                                           │ │
│  │  ┌─────────────────────────────────────┐ │ │
│  │  │      Traefik Ingress Controller     │ │ │
│  │  │                                     │ │ │
│  │  │  app1.com → App1 (1 replica)       │ │ │
│  │  │  app2.com → App2 (3 replicas)      │ │ │
│  │  │  app3.com → App3 (1 replica)       │ │ │
│  │  │  default   → App3 (fallback)       │ │ │
│  │  └─────────────────────────────────────┘ │ │
│  └───────────────────────────────────────────┘ │
│                                                 │
│  manifests/ (shared folder)                    │
│  ├── app1/ (deployment, service, html)         │
│  ├── app2/ (deployment, service, html)         │
│  ├── app3/ (deployment, service, html)         │
│  └── ingress.yaml                              │
└─────────────────────────────────────────────────┘
```

## Project Structure

```
p2/
├── Vagrantfile              # Single VM configuration
├── Makefile                # Build automation and commands
├── setup.sh                # Initial project setup script
├── scripts/
│   └── server.sh           # K3s server + app deployment
├── manifests/              # Kubernetes manifests (shared to VM)
│   ├── app1/
│   │   ├── deployment.yaml  # App1 deployment (1 replica)
│   │   ├── service.yaml     # App1 service
│   │   └── index.html       # App1 web content
│   ├── app2/
│   │   ├── deployment.yaml  # App2 deployment (3 replicas)
│   │   ├── service.yaml     # App2 service
│   │   └── index.html       # App2 web content
│   ├── app3/
│   │   ├── deployment.yaml  # App3 deployment (1 replica)
│   │   ├── service.yaml     # App3 service
│   │   └── index.html       # App3 web content
│   └── ingress.yaml        # Ingress routing configuration
├── shared/                 # Shared folder for tokens
└── README.md              # Project documentation
```

## Key Components

### 1. Single-Node Cluster

Unlike P1's multi-node setup, P2 uses:
- **Single VM**: oel-bour-S only (no worker)
- **Purpose**: Simplify application deployment focus
- **Resources**: 1GB RAM, 2 CPUs (configurable)

### 2. Three Applications

Each application is a simple nginx web server:

**App1**:
- **Replicas**: 1
- **Purpose**: Single-instance application
- **Access**: http://app1.com

**App2**:
- **Replicas**: 3
- **Purpose**: Demonstrate load balancing
- **Access**: http://app2.com

**App3**:
- **Replicas**: 1
- **Purpose**: Default/fallback application
- **Access**: http://app3.com or http://192.168.56.110

### 3. ConfigMaps

Each application uses a ConfigMap to inject HTML content:
- Created from `index.html` files
- Mounted into nginx containers
- Allows customization without rebuilding images

### 4. Services

Each application has a ClusterIP service:
- **Type**: ClusterIP (internal only)
- **Port**: 80
- **Selector**: Matches application pods

### 5. Ingress

Single Ingress resource routes to all applications:
- **Controller**: Traefik (bundled with K3s)
- **Host-based routing**: Different domains → different services
- **Default backend**: Fallback to app3

## How It Works

### Deployment Flow

1. **VM Creation**: Vagrant creates single Debian 12 VM
2. **K3s Installation**: `server.sh` installs K3s server
3. **ConfigMap Creation**: HTML files loaded as ConfigMaps
4. **Application Deployment**: Deployments and Services created
5. **Ingress Setup**: Traefik routes traffic to services
6. **Wait for Ready**: Script waits for all deployments

### Traffic Flow

```
User Request
    ↓
http://app1.com:80
    ↓
Traefik Ingress Controller (on VM)
    ↓
Checks Host header
    ↓
Routes to appropriate Service
    ↓
Service load-balances to Pod(s)
    ↓
Nginx serves HTML from ConfigMap
    ↓
Response
```

### Host-Based Routing

**Ingress Rules**:
```yaml
app1.com → app-one-service:80   (1 pod)
app2.com → app-two-service:80   (3 pods, load-balanced)
app3.com → app-three-service:80 (1 pod)
default  → app-three-service:80 (no Host header)
```

## Configuration

Configuration is managed through `.env`:

```bash
USERNAME=oel-bour          # Username prefix for VM
SERVER_IP=192.168.56.110   # Server node IP address
NETWORK_CIDR=192.168.56.0/24  # Network CIDR
VM_MEMORY=1024             # Memory (MB)
VM_CPUS=2                  # CPU cores
```

## Kubernetes Resources

### Deployments

All three deployments use:
- **Image**: nginx:latest
- **Container Port**: 80
- **Volume Mount**: ConfigMap → /usr/share/nginx/html
- **Replicas**: 1 (app1, app3) or 3 (app2)

### Services

All three services use:
- **Type**: ClusterIP
- **Port**: 80 → 80
- **Selector**: app label

### Ingress

Single Ingress with:
- **4 rules**: app1.com, app2.com, app3.com, default
- **Path type**: Prefix
- **Path**: /
- **Controller**: Traefik (K3s default)

## Usage

### Setup and Start

```bash
# Initial setup
./setup.sh

# Start cluster and deploy apps
make up

# Check status
make status
```

### Access Applications

**Option 1: Using hostnames (requires /etc/hosts)**

```bash
# Add to /etc/hosts on host machine
192.168.56.110 app1.com app2.com app3.com

# Access via browser or curl
curl http://app1.com
curl http://app2.com
curl http://app3.com
```

**Option 2: Using IP with Host header**

```bash
curl -H "Host: app1.com" http://192.168.56.110
curl -H "Host: app2.com" http://192.168.56.110
curl -H "Host: app3.com" http://192.168.56.110
```

**Option 3: Direct IP (default route)**

```bash
# Falls back to app3
curl http://192.168.56.110
```

### Management Commands

```bash
# Check cluster and app status
make status

# View application logs
make logs

# SSH to server
make ssh-server

# Inside server, inspect resources
kubectl get pods,svc,ingress
kubectl describe ingress apps-ingress
kubectl logs -l app=app-one

# Stop cluster
make down

# Complete cleanup
make clean
```

## Traefik Integration

K3s includes Traefik by default:
- **Version**: Traefik v2.x
- **Deployment**: Runs as pods in kube-system namespace
- **Service**: LoadBalancer type (uses host ports)
- **Ports**: 80 (HTTP), 443 (HTTPS)

### Verify Traefik

```bash
# SSH to server
make ssh-server

# Check Traefik pods
kubectl get pods -n kube-system -l app.kubernetes.io/name=traefik

# Check Traefik service
kubectl get svc -n kube-system traefik
```

## Load Balancing

App2 demonstrates load balancing with 3 replicas:

```bash
# Multiple requests will be distributed
for i in {1..10}; do
  curl -H "Host: app2.com" http://192.168.56.110
  echo ""
done
```

Each request may be served by a different pod (round-robin by default).

## ConfigMaps

HTML content is injected via ConfigMaps:

### Creation
```bash
kubectl create configmap app-one-html --from-file index.html
```

### Usage in Deployment
```yaml
volumes:
  - name: html-volume
    configMap:
      name: app-one-html
volumeMounts:
  - name: html-volume
    mountPath: /usr/share/nginx/html
```

### Benefits
- No custom Docker image needed
- Easy content updates
- Separation of code and configuration

## Prerequisites

- **Vagrant**: VM orchestration
- **VirtualBox**: Virtualization platform
- **Resources**: At least 1GB RAM, 2 CPU cores

## Differences from P1

| Feature | P1 | P2 |
|---------|----|----|
| **Nodes** | 2 (server + worker) | 1 (server only) |
| **Focus** | Cluster setup | Application deployment |
| **Applications** | None | 3 nginx apps |
| **Ingress** | No | Yes (Traefik) |
| **Services** | No | Yes (3 ClusterIP) |
| **ConfigMaps** | No | Yes (3 HTML configs) |
| **Networking** | Node-to-node | Service routing |

## Success Criteria

A successful P2 setup should have:
- ✓ VM running with K3s
- ✓ All 3 deployments running
- ✓ All 3 services created
- ✓ Ingress configured and routing correctly
- ✓ Traefik controller operational
- ✓ Applications accessible via hostnames or IP

## Troubleshooting

### Applications not accessible

```bash
# Check pod status
kubectl get pods

# Check services
kubectl get svc

# Check ingress
kubectl get ingress
kubectl describe ingress apps-ingress

# Check Traefik
kubectl get pods -n kube-system -l app.kubernetes.io/name=traefik
```

### Pods not starting

```bash
# Check pod details
kubectl describe pod <pod-name>

# Check logs
kubectl logs <pod-name>

# Check ConfigMaps
kubectl get configmap
```

### Ingress not routing

```bash
# Verify Traefik is running
kubectl get svc -n kube-system traefik

# Check Traefik logs
kubectl logs -n kube-system -l app.kubernetes.io/name=traefik

# Verify ingress rules
kubectl describe ingress apps-ingress
```

### DNS not resolving

```bash
# Add to /etc/hosts on host:
sudo sh -c 'echo "192.168.56.110 app1.com app2.com app3.com" >> /etc/hosts'

# Or use Host header
curl -H "Host: app1.com" http://192.168.56.110
```

## Learning Outcomes

After completing P2, you'll understand:
- Kubernetes Deployments and replicas
- Kubernetes Services (ClusterIP type)
- Kubernetes Ingress and routing
- ConfigMaps for configuration injection
- Traefik Ingress Controller
- Host-based HTTP routing
- Load balancing across pods

## Next Steps

After P2, proceed to:
- **P3**: ArgoCD for GitOps and continuous deployment
- Explore persistent volumes
- Implement HTTPS/TLS
- Add health checks and readiness probes
- Implement rolling updates

## References

- [K3s Documentation](https://docs.k3s.io/)
- [Kubernetes Ingress](https://kubernetes.io/docs/concepts/services-networking/ingress/)
- [Traefik Documentation](https://doc.traefik.io/traefik/)
- [ConfigMaps](https://kubernetes.io/docs/concepts/configuration/configmap/)
- [Services](https://kubernetes.io/docs/concepts/services-networking/service/)


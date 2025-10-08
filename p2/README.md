# Part 2 - Three Applications with K3s

This part of the Inception-of-Things project demonstrates how to deploy three web applications using K3s with host-based routing.

## Overview

Part 2 sets up:
- A single VM (agiS) with K3s server
- Three web applications (app1, app2, app3)
- Ingress controller for host-based routing
- app2 has 3 replicas as required

## Host-based Routing

The applications are accessible via different host headers:
- `app1.com` → App 1 (1 replica)
- `app2.com` → App 2 (3 replicas)
- `app3.com` → App 3 (1 replica)
- Default (no host header) → App 3

## Project Structure

```
p2/
├── Vagrantfile                    # VM configuration
├── README.md                      # This documentation
├── scripts/                       # Provisioning scripts
│   ├── install_common.sh         # Common tools installation
│   ├── fix_network.sh            # Network configuration
│   ├── install_k3s.sh            # K3s installation
│   ├── deploy_applications.sh    # Applications deployment
│   └── setup_ingress.sh          # Ingress configuration
└── k8s/                          # Kubernetes manifests
    ├── deployments/              # Application deployments
    │   ├── app1.yaml
    │   ├── app2.yaml
    │   └── app3.yaml
    ├── services/                 # Application services
    │   ├── app1-service.yaml
    │   ├── app2-service.yaml
    │   └── app3-service.yaml
    ├── configmaps/               # HTML content
    │   ├── app1-html.yaml
    │   ├── app2-html.yaml
    │   └── app3-html.yaml
    └── ingress/                  # Ingress configuration
        └── iot-apps-ingress.yaml
```

## Usage

### 1. Setup and Run Part 2
```bash
# From the project root
./scripts/run_p2.sh
```

This will:
- Create and start the agiS VM
- Install K3s server
- Deploy the three applications
- Configure Ingress for host-based routing
- Test the applications

### 2. Evaluate Part 2
```bash
# From the project root
./scripts/evaluate_p2.sh
```

This will test all requirements from the correction:
- Vagrantfile configuration
- VM setup and connectivity
- K3s cluster functionality
- Application deployment
- Host-based routing

### 3. Manual Testing

SSH into the VM:
```bash
cd p2
vagrant ssh agiS
```

Check cluster status:
```bash
export KUBECONFIG=/etc/rancher/k3s/k3s.yaml
kubectl get nodes -o wide
kubectl get all -n kube-system
kubectl get all -n iot-apps
```

Test applications:
```bash
# Get Traefik IP
TRAEFIK_IP=$(kubectl get svc -n kube-system traefik -o jsonpath='{.spec.clusterIP}')

# Test app1.com
curl -H "Host: app1.com" http://$TRAEFIK_IP

# Test app2.com
curl -H "Host: app2.com" http://$TRAEFIK_IP

# Test app3.com
curl -H "Host: app3.com" http://$TRAEFIK_IP

# Test default routing
curl http://$TRAEFIK_IP
```

## Requirements Met

### Configuration
- ✅ Vagrantfile present in p2 folder
- ✅ Single VM (agiS) with correct naming
- ✅ Latest stable Ubuntu distribution (jammy64)
- ✅ eth1 interface with IP 192.168.56.110
- ✅ VM name includes login + S (agiS)

### Usage
- ✅ SSH access to VM
- ✅ eth1 interface with correct IP
- ✅ Correct hostname (agiS)
- ✅ K3s server running
- ✅ Cluster with 1 node
- ✅ 3 applications deployed
- ✅ app2 has 3 replicas
- ✅ Ingress configured for host-based routing
- ✅ All applications accessible via correct host headers

## Architecture

```
Client Request
     ↓
Traefik Ingress Controller
     ↓
Host-based Routing:
- app1.com → app1-service → app1 pods (1 replica)
- app2.com → app2-service → app2 pods (3 replicas)
- app3.com → app3-service → app3 pods (1 replica)
- default → app3-service → app3 pods (1 replica)
```

## Provisioning Scripts

- **`install_common.sh`**: Installs basic tools and updates system
- **`fix_network.sh`**: Configures eth1 interface with static IP
- **`install_k3s.sh`**: Installs and configures K3s server
- **`deploy_applications.sh`**: Deploys the three applications
- **`setup_ingress.sh`**: Installs Traefik and configures Ingress

## Kubernetes Manifests

All Kubernetes resources are organized in separate YAML files for better maintainability:
- Deployments define the application pods
- Services expose the applications internally
- ConfigMaps contain the HTML content
- Ingress defines the host-based routing rules
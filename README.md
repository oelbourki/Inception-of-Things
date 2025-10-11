# 42 Inception of Things (IoT) - Complete Documentation

## Project Overview

The **Inception of Things (IoT)** project is a comprehensive Kubernetes learning exercise that demonstrates modern DevOps practices, container orchestration, and GitOps workflows. This project is designed to teach system administration concepts through hands-on experience with Kubernetes, containerization, and continuous deployment.

## Project Structure

```
42-me-iot/
├── README.md                 # This main documentation
├── main_project.txt          # Original project specification
├── p1/                       # Part 1: K3s and Vagrant
│   ├── README.md            # Part 1 specific documentation
│   ├── Makefile             # Build automation
│   ├── Vagrantfile          # VM configuration
│   ├── scripts/             # Provisioning scripts
│   └── shared/              # Shared resources
├── p2/                       # Part 2: K3s Applications with Ingress
│   ├── README.md            # Part 2 specific documentation
│   ├── Makefile             # Build automation
│   ├── Vagrantfile          # VM configuration
│   ├── scripts/             # Setup scripts
│   └── manifests/           # Kubernetes manifests
├── p3/                       # Part 3: K3d and ArgoCD
│   ├── README.md            # Part 3 specific documentation
│   ├── Makefile             # Build automation
│   ├── scripts/             # Setup scripts
│   └── manifests/           # Kubernetes manifests
├── bonus/                    # Bonus: GitLab Integration
│   ├── README.md            # Bonus specific documentation
│   ├── Makefile             # Build automation
│   ├── scripts/             # Setup scripts
│   └── manifests/           # Kubernetes manifests
└── docs/                     # Additional documentation
```

## Learning Objectives

This project covers the following key concepts:

### 1. **Container Orchestration**
- Understanding Kubernetes architecture
- Working with K3s (lightweight Kubernetes)
- Managing pods, services, and deployments
- Configuring ingress for external access

### 2. **Infrastructure as Code**
- Vagrant for VM management
- Kubernetes manifests (YAML)
- Automated provisioning scripts
- Environment configuration

### 3. **GitOps and CI/CD**
- ArgoCD for continuous deployment
- Git-based configuration management
- Automated application updates
- Self-healing deployments

### 4. **Development Workflows**
- Local development with K3D
- GitLab integration
- Repository management
- Version control best practices

## Technology Stack

| Component | Purpose | Part |
|-----------|---------|------|
| **Vagrant** | VM orchestration | P1, P2 |
| **VirtualBox** | Virtualization | P1, P2 |
| **K3s** | Lightweight Kubernetes | P1, P2 |
| **K3D** | Local Kubernetes | P3, Bonus |
| **Docker** | Containerization | P3, Bonus |
| **ArgoCD** | GitOps deployment | P3, Bonus |
| **GitLab** | Git repository & CI/CD | Bonus |
| **Traefik** | Ingress controller | P2, P3, Bonus |
| **Helm** | Package management | P3, Bonus |

## Project Parts

### Part 1: K3s and Vagrant
**Objective**: Set up a multi-node Kubernetes cluster using K3s and Vagrant

**Key Concepts**:
- Virtual machine provisioning
- K3s cluster setup (master + worker)
- Network configuration
- Token-based cluster joining

**Files**:
- `Vagrantfile`: Defines two VMs (server and worker)
- `scripts/server.sh`: Installs K3s in server mode
- `scripts/agent.sh`: Installs K3s in agent mode
- `Makefile`: Automation commands

### Part 2: K3s Applications with Ingress
**Objective**: Deploy multiple web applications with ingress routing

**Key Concepts**:
- Application deployment
- Service configuration
- Ingress routing
- Host-based routing

**Files**:
- `manifests/apps/`: Application deployments
- `manifests/ingress.yaml`: Ingress configuration
- `scripts/server.sh`: Enhanced server setup

### Part 3: K3d and ArgoCD
**Objective**: Implement GitOps workflow with ArgoCD

**Key Concepts**:
- K3D local development
- ArgoCD installation and configuration
- GitOps principles
- Continuous deployment

**Files**:
- `manifests/argocd/`: ArgoCD configuration
- `manifests/dev/`: Development application
- `scripts/argocd.sh`: ArgoCD setup

### Bonus: GitLab Integration
**Objective**: Complete CI/CD pipeline with GitLab

**Key Concepts**:
- GitLab installation
- Repository mirroring
- Complete GitOps workflow
- Production-like environment

**Files**:
- `manifests/gitlab/`: GitLab configuration
- `scripts/gitlab.sh`: GitLab setup
- Enhanced ArgoCD configuration

## Quick Start

### Prerequisites
- Vagrant
- VirtualBox
- Docker
- kubectl
- k3d
- curl
- git

### Running Each Part

```bash
# Part 1: K3s Cluster
cd p1
make up

# Part 2: Applications with Ingress
cd p2
make up

# Part 3: GitOps with ArgoCD
cd p3
make up

# Bonus: Complete CI/CD Pipeline
cd bonus
make up
```

## Architecture Diagrams

### Part 1: K3s Cluster
```
┌─────────────────┐    ┌─────────────────┐
│   Server Node   │    │  Worker Node    │
│   (K3s Master)  │◄──►│  (K3s Agent)    │
│   192.168.56.110│    │  192.168.56.111 │
└─────────────────┘    └─────────────────┘
```

### Part 2: Applications with Ingress
```
┌─────────────────┐
│   Ingress       │
│   (Traefik)     │
└─────────┬───────┘
          │
    ┌─────┴─────┐
    │           │
┌───▼───┐  ┌───▼───┐  ┌───▼───┐
│ App1  │  │ App2  │  │ App3  │
│(3 pods)│  │(3 pods)│  │(1 pod)│
└───────┘  └───────┘  └───────┘
```

### Part 3: GitOps with ArgoCD
```
┌─────────────────┐    ┌─────────────────┐
│   GitHub Repo   │    │   K3D Cluster   │
│   (Source)      │◄──►│   (Target)      │
└─────────┬───────┘    └─────────┬───────┘
          │                      │
          │              ┌───────▼───────┐
          └──────────────►│   ArgoCD     │
                         │  (GitOps)    │
                         └──────────────┘
```

### Bonus: Complete CI/CD Pipeline
```
┌─────────────┐    ┌─────────────┐    ┌─────────────┐
│   GitHub    │    │   GitLab    │    │   K3D       │
│  (Source)   │───►│  (Mirror)   │◄──►│  (Target)   │
└─────────────┘    └──────┬──────┘    └──────┬──────┘
                          │                  │
                          │            ┌─────▼─────┐
                          └───────────►│  ArgoCD   │
                                      │ (GitOps)  │
                                      └───────────┘
```

## Key Features

### 1. **Automated Setup**
- One-command deployment
- Environment validation
- Error handling and logging
- Cross-platform support

### 2. **Modern Practices**
- Infrastructure as Code
- GitOps workflows
- Container orchestration
- Service mesh concepts

### 3. **Educational Value**
- Progressive complexity
- Real-world scenarios
- Best practices implementation
- Comprehensive documentation

## Troubleshooting

### Common Issues

1. **VM Startup Issues**
   - Check VirtualBox installation
   - Verify sufficient RAM (4GB+)
   - Check network configuration

2. **K3s Connection Issues**
   - Verify token sharing
   - Check network connectivity
   - Validate firewall settings

3. **ArgoCD Access Issues**
   - Check port forwarding
   - Verify ingress configuration
   - Check pod status

4. **GitLab Issues**
   - Check resource requirements
   - Verify persistent storage
   - Check network policies

### Debug Commands

```bash
# Check cluster status
kubectl get nodes
kubectl get pods --all-namespaces

# Check ArgoCD status
kubectl get pods -n argocd

# Check GitLab status
kubectl get pods -n gitlab

# View logs
kubectl logs -f <pod-name> -n <namespace>
```

## Contributing

This project follows the 42 school guidelines and is designed for educational purposes. For improvements or bug reports, please follow the standard Git workflow.

## License

This project is part of the 42 school curriculum and follows the school's academic integrity guidelines.

---

**Note**: This project is designed for educational purposes and demonstrates modern DevOps practices. Each part builds upon the previous one, creating a comprehensive learning experience in container orchestration and GitOps workflows.


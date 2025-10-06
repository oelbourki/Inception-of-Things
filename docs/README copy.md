# 🚀 Inception-of-Things Project

A comprehensive Kubernetes learning project that demonstrates K3s, Vagrant, K3d, and Argo CD for continuous integration and deployment.

## 📋 Project Overview

This project consists of three mandatory parts and one bonus part:

- **Part 1**: K3s + Vagrant (Two-node cluster)
- **Part 2**: K3s + Three Applications + Ingress
- **Part 3**: K3d + Argo CD (GitOps CI/CD)
- **Bonus**: GitLab Integration

## 🏗️ Directory Structure

```
.
├── p1/                    # Part 1: K3s + Vagrant
│   ├── Vagrantfile       # Two VMs (server + worker)
│   ├── scripts/          # Installation scripts
│   └── confs/            # Configuration files
├── p2/                    # Part 2: K3s + Applications + Ingress
│   ├── Vagrantfile       # Single VM with apps
│   ├── scripts/          # Setup scripts
│   └── k8s/              # Kubernetes manifests
├── p3/                    # Part 3: K3d + Argo CD
│   ├── scripts/          # Installation scripts
│   └── confs/            # Argo CD configuration
├── bonus/                 # Bonus: GitLab Integration
│   ├── scripts/          # GitLab setup
│   └── confs/            # GitLab configuration
└── README.md              # This file
```

## 🚀 Quick Start

### Prerequisites

- Vagrant
- VirtualBox (or libvirt)
- Docker (for Part 3)
- Git

### Part 1: K3s + Vagrant

```bash
cd p1
vagrant up
vagrant ssh yourloginS
kubectl get nodes -o wide
```

### Part 2: Applications + Ingress

```bash
cd p2
vagrant up
vagrant ssh yourloginS
# Test applications
curl -H "Host: app1.com" http://192.168.56.110
curl -H "Host: app2.com" http://192.168.56.110
curl http://192.168.56.110
```

### Part 3: K3d + Argo CD

```bash
cd p3
./scripts/install_k3d_and_tools.sh
./scripts/create_k3d_cluster.sh
./scripts/setup_argocd.sh
```

## 🔧 Configuration

### Machine Names
- **Server**: `{yourlogin}S` (e.g., `johnS`)
- **Worker**: `{yourlogin}SW` (e.g., `johnSW`)

### Network Configuration
- **Server IP**: 192.168.56.110
- **Worker IP**: 192.168.56.111
- **Interface**: eth1

### Applications
- **App1**: Host `app1.com` → Single replica
- **App2**: Host `app2.com` → 3 replicas (required)
- **App3**: Default → Single replica

## 📚 Learning Objectives

- **K3s**: Lightweight Kubernetes distribution
- **Vagrant**: Infrastructure as Code
- **K3d**: Local Kubernetes development
- **Argo CD**: GitOps continuous deployment
- **Ingress**: Host-based routing
- **Replica Management**: Scaling applications

## 🎯 Evaluation Checklist

### Part 1
- [ ] Two VMs running with correct hostnames
- [ ] Network interfaces configured properly
- [ ] K3s cluster formed (server + worker)
- [ ] kubectl working and showing both nodes

### Part 2
- [ ] Single VM with K3s server mode
- [ ] Three applications deployed
- [ ] App2 has exactly 3 replicas
- [ ] Ingress routing works for all hosts

### Part 3
- [ ] K3d cluster created
- [ ] Argo CD installed and accessible
- [ ] GitHub repository integration
- [ ] Version switching (v1 → v2) working

### Bonus
- [ ] GitLab running in cluster
- [ ] Local repository integration
- [ ] CI/CD pipeline functional

## 🆘 Troubleshooting

### Common Issues

1. **K3s agent not joining cluster**
   - Check token file exists
   - Verify network connectivity
   - Check firewall settings

2. **Ingress not working**
   - Verify Traefik is running
   - Check IngressClass configuration
   - Validate host headers

3. **Argo CD sync issues**
   - Check repository access
   - Verify manifest syntax
   - Check cluster permissions

## 📖 Documentation

- [K3s Documentation](https://docs.k3s.io/)
- [Vagrant Documentation](https://www.vagrantup.com/docs)
- [K3d Documentation](https://k3d.io/)
- [Argo CD Documentation](https://argo-cd.readthedocs.io/)

## 🤝 Contributing

This is a learning project. Feel free to fork and experiment!

## 📄 License

This project is for educational purposes.
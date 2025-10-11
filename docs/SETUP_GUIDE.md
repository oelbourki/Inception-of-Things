# 🚀 Complete Setup Guide: Inception-of-Things Project

This guide provides step-by-step instructions to set up the entire Inception-of-Things project from scratch.

## 📋 Prerequisites

### System Requirements
- **OS**: Ubuntu 20.04+ or macOS 10.15+
- **RAM**: Minimum 4GB (8GB recommended for bonus)
- **Storage**: 20GB free space
- **CPU**: 2+ cores

### Software Requirements
- **Vagrant**: Latest version
- **VirtualBox**: 6.0+ (or libvirt for Linux)
- **Docker**: Latest version (for Part 3)
- **Git**: Latest version

## 🔧 Installation Steps

### 1. Install Prerequisites

#### Ubuntu/Debian
```bash
# Update system
sudo apt update && sudo apt upgrade -y

# Install Vagrant
wget -O- https://apt.releases.hashicorp.com/gpg | gpg --dearmor | sudo tee /usr/share/keyrings/hashicorp-archive-keyring.gpg
echo "deb [signed-by=/usr/share/keyrings/hashicorp-archive-keyring.gpg] https://apt.releases.hashicorp.com $(lsb_release -cs) main" | sudo tee /etc/apt/sources.list.d/hashicorp.list
sudo apt update && sudo apt install vagrant

# Install VirtualBox
sudo apt install virtualbox

# Install Docker
curl -fsSL https://get.docker.com -o get-docker.sh
sudo sh get-docker.sh
sudo usermod -aG docker $USER
```

#### macOS
```bash
# Install Homebrew (if not installed)
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"

# Install Vagrant and VirtualBox
brew install --cask vagrant
brew install --cask virtualbox

# Install Docker Desktop
brew install --cask docker
```

### 2. Clone and Setup Project

```bash
# Clone your repository
git clone <your-repo-url>
cd Inception-of-Things

# Make scripts executable
chmod +x p1/scripts/*.sh p2/scripts/*.sh p3/scripts/*.sh bonus/scripts/*.sh
```

## 🚀 Part-by-Part Execution

### Part 1: K3s + Vagrant (Two-Node Cluster)

```bash
# Navigate to Part 1
cd p1

# Edit Vagrantfile to use your login
# Replace "yourlogin" with your actual login (e.g., "agi")
sed -i 's/yourlogin/agi/g' Vagrantfile

# Start the cluster
vagrant up

# Wait for both VMs to be ready (5-10 minutes)
vagrant status

# SSH into server node
vagrant ssh johnS

# Verify cluster
kubectl get nodes -o wide
# Should show 2 nodes: johnS and johnSW

# SSH into worker node
vagrant ssh johnSW
hostname  # Should show johnSW
ip a show eth1  # Should show 192.168.56.111
```

### Part 2: K3s + Applications + Ingress

```bash
# Navigate to Part 2
cd ../p2

# Edit Vagrantfile to use your login
sed -i 's/yourlogin/john/g' Vagrantfile

# Start the VM
vagrant up

# SSH into the VM
vagrant ssh johnS

# Wait for applications to deploy (2-3 minutes)
kubectl get pods -n iot-apps

# Test applications
curl -H "Host: app1.com" http://192.168.56.110
curl -H "Host: app2.com" http://192.168.56.110
curl http://192.168.56.110

# Verify app2 has 3 replicas
kubectl get deployment app2 -n iot-apps
kubectl get pods -l app=app2 -n iot-apps
```

### Part 3: K3d + Argo CD

```bash
# Navigate to Part 3
cd ../p3

# Install tools (run as root or with sudo)
sudo ./scripts/install_k3d_and_tools.sh

# Create K3d cluster
./scripts/create_k3d_cluster.sh

# Setup Argo CD
./scripts/setup_argocd.sh

# Access Argo CD UI
# Open http://localhost:8080 in browser
# Username: admin
# Password: (check /tmp/argocd-password.txt)

# Test application deployment
kubectl get pods -n dev
curl http://localhost:8888/
```

### Bonus: GitLab Integration

```bash
# Navigate to bonus (only if mandatory parts work perfectly)
cd ../bonus

# Setup GitLab (requires significant resources)
./scripts/setup_gitlab.sh

# Wait for GitLab to be ready (10-15 minutes)
kubectl wait --for=condition=available deployment/gitlab-webservice-default -n gitlab --timeout=900s

# Access GitLab
# Open http://gitlab.local in browser
# Username: root
# Password: (check /tmp/gitlab-password.txt)
```

## 🧪 Testing and Verification

### Part 1 Verification
```bash
# On server node (johnS)
kubectl get nodes -o wide
# Expected: 2 nodes (johnS and johnSW)

# On worker node (johnSW)
systemctl status k3s-agent
# Expected: Active (running)
```

### Part 2 Verification
```bash
# On VM
kubectl get all -n iot-apps
# Expected: 3 deployments, 3 services, 1 ingress

kubectl get deployment app2 -n iot-apps
# Expected: 3 replicas

# Test routing
curl -H "Host: app1.com" http://192.168.56.110
curl -H "Host: app2.com" http://192.168.56.110
curl http://192.168.56.110
```

### Part 3 Verification
```bash
# Check namespaces
kubectl get ns
# Expected: argocd, dev

# Check Argo CD
kubectl get pods -n argocd
kubectl get application -n argocd

# Test application
curl http://localhost:8888/
# Expected: {"status":"ok","message":"v1"}
```

## 🆘 Common Issues and Solutions

### Vagrant Issues
```bash
# VM won't start
vagrant destroy -f
vagrant up

# Network issues
vagrant reload

# SSH issues
vagrant ssh-config
ssh -F vagrant-ssh-config johnS
```

### K3s Issues
```bash
# Agent not joining
# Check token file exists
ls -la /vagrant/k3s_token

# Check server logs
sudo journalctl -u k3s -f

# Check agent logs
sudo journalctl -u k3s-agent -f
```

### K3d Issues
```bash
# Cluster creation fails
k3d cluster delete iot-cluster
docker system prune -f
./scripts/create_k3d_cluster.sh

# Port forwarding issues
kubectl port-forward svc/argocd-server -n argocd 8080:443
```

### Argo CD Issues
```bash
# Application not syncing
kubectl describe application <app-name> -n argocd

# Check repository access
kubectl logs -n argocd deployment/argocd-server

# Manual sync
kubectl patch application <app-name> -n argocd -p '{"spec":{"syncPolicy":{"automated":{"prune":true,"selfHeal":true}}}}'
```

## 📚 GitHub Repository Setup

### Create Repository
1. **Name**: Must include your login (e.g., `john-iot-config`)
2. **Visibility**: Must be public
3. **Structure**:
   ```
   john-iot-config/
   ├── k8s/
   │   └── deployment.yaml
   └── README.md
   ```

### deployment.yaml Content
```yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: playground
  namespace: dev
spec:
  replicas: 1
  selector:
    matchLabels:
      app: playground
  template:
    metadata:
      labels:
        app: playground
    spec:
      containers:
      - name: playground
        image: wil42/playground:v1  # Change to v2 for testing
        ports:
        - containerPort: 8888
---
apiVersion: v1
kind: Service
metadata:
  name: playground
  namespace: dev
spec:
  selector:
    app: playground
  type: NodePort
  ports:
  - port: 8888
    targetPort: 8888
    nodePort: 30080
```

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

## 🚀 Quick Commands Reference

```bash
# Start all parts
cd p1 && vagrant up
cd ../p2 && vagrant up
cd ../p3 && ./scripts/create_k3d_cluster.sh && ./scripts/setup_argocd.sh

# Check status
vagrant status
kubectl get nodes
kubectl get pods --all-namespaces

# Clean up
vagrant destroy -f
k3d cluster delete iot-cluster
```

## 📖 Additional Resources

- [K3s Documentation](https://docs.k3s.io/)
- [Vagrant Documentation](https://www.vagrantup.com/docs)
- [K3d Documentation](https://k3d.io/)
- [Argo CD Documentation](https://argo-cd.readthedocs.io/)
- [Kubernetes Documentation](https://kubernetes.io/docs/)

## 🤝 Support

If you encounter issues:
1. Check the troubleshooting section above
2. Review logs and error messages
3. Verify all prerequisites are installed
4. Ensure sufficient system resources
5. Check network connectivity

Good luck with your Inception-of-Things project! 🎉

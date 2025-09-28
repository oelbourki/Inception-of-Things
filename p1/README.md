# Part 1: K3s + Vagrant (Two-Node Cluster)

This part sets up a **two-node K3s cluster** using Vagrant with one controller node and one worker node.

## 🚀 Quick Start

```bash
# Navigate to p1 directory
cd p1

# Start the cluster
vagrant up

# Verify both VMs are running
vagrant status

# SSH into server node
vagrant ssh yourloginS

# Check cluster status
kubectl get nodes -o wide
kubectl get pods --all-namespaces
```

## 🔧 Configuration

### Machine Names
- **Server**: `yourloginS` (e.g., `johnS`)
- **Worker**: `yourloginSW` (e.g., `johnSW`)

### Network Configuration
- **Server IP**: 192.168.56.110
- **Worker IP**: 192.168.56.111
- **Interface**: eth1

## 📋 Requirements Met

- [x] Two virtual machines using Vagrant
- [x] Latest stable Ubuntu distribution (ubuntu/focal64)
- [x] Resource limits: 1 CPU, 1GB RAM
- [x] Correct hostnames with S and SW suffixes
- [x] Dedicated IP addresses on eth1 interface
- [x] Passwordless SSH access
- [x] K3s server mode on controller
- [x] K3s agent mode on worker
- [x] kubectl installed and working
- [x] Cluster formation between server and worker

## 🧪 Testing

### Verify Network Configuration
```bash
# On both machines
ip a show eth1
# Should show correct IP addresses
```

### Verify Hostnames
```bash
# On both machines
hostname
# Should show yourloginS and yourloginSW
```

### Verify K3s Cluster
```bash
# On server node
kubectl get nodes -o wide
# Should show 2 nodes (server + worker)

kubectl get pods --all-namespaces
# Should show system pods running
```

## 🆘 Troubleshooting

### K3s Agent Not Joining
1. Check if token file exists: `ls -la /vagrant/k3s_token`
2. Verify network connectivity: `ping 192.168.56.110`
3. Check agent logs: `journalctl -u k3s-agent -f`

### kubectl Permission Issues
1. Use sudo: `sudo kubectl get nodes`
2. Check kubeconfig: `sudo cat /etc/rancher/k3s/k3s.yaml`

## 📁 Files

- `Vagrantfile` - Defines two VMs with proper configuration
- `scripts/install_common.sh` - Common packages and Docker installation
- `scripts/install_k3s_server.sh` - K3s server installation
- `scripts/install_k3s_agent.sh` - K3s agent installation
- `scripts/setup_kubeconfig.sh` - kubectl configuration setup

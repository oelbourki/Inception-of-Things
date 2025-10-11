# 🚀 GCP VM Setup Guide for Inception-of-Things Project

This guide will help you create a Google Cloud Platform (GCP) VM with nested virtualization support to test your Inception-of-Things project.

## 📋 Prerequisites

### Required Software
- **Google Cloud SDK** - [Installation Guide](https://cloud.google.com/sdk/docs/install)
- **Git** - For cloning your project
- **SSH client** - For connecting to the VM

### Required Accounts
- **Google Cloud Platform account** with billing enabled
- **Project with Compute Engine API enabled**

## 🔧 Quick Setup

### 1. Install Google Cloud SDK

#### Ubuntu/Debian
```bash
# Add the Cloud SDK distribution URI as a package source
echo "deb [signed-by=/usr/share/keyrings/cloud.google.gpg] https://packages.cloud.google.com/apt cloud-sdk main" | sudo tee -a /etc/apt/sources.list.d/google-cloud-sdk.list

# Import the Google Cloud Platform public key
curl https://packages.cloud.google.com/apt/doc/apt-key.gpg | sudo apt-key --keyring /usr/share/keyrings/cloud.google.gpg add -

# Update the package list and install the Cloud SDK
sudo apt-get update && sudo apt-get install google-cloud-cli
```

#### macOS
```bash
# Using Homebrew
brew install --cask google-cloud-sdk

# Or download from Google
curl https://sdk.cloud.google.com | bash
exec -l $SHELL
```

### 2. Authenticate with Google Cloud
```bash
# Login to your Google account
gcloud auth login

# Set your project (replace with your project ID)
gcloud config set project YOUR_PROJECT_ID

# Enable required APIs
gcloud services enable compute.googleapis.com
gcloud services enable oslogin.googleapis.com
```

### 3. Run the Setup Script
```bash
# Make the script executable
chmod +x setup_gcp_vm.sh

# Run the setup script
./setup_gcp_vm.sh
```

## 🎯 What the Script Does

### VM Configuration
- **Machine Type**: n2-standard-4 (4 vCPUs, 16GB RAM)
- **Disk**: 50GB SSD
- **OS**: Ubuntu 20.04 LTS
- **Nested Virtualization**: Enabled for running VMs inside VMs

### Installed Software
- **VirtualBox 6.1** - For running Vagrant VMs
- **Vagrant 2.4.0** - VM management
- **Docker** - Container runtime
- **K3d** - Local Kubernetes clusters
- **kubectl** - Kubernetes CLI
- **Helm** - Kubernetes package manager
- **Argo CD CLI** - GitOps tool
- **Additional tools** - Git, Python, Node.js, etc.

### Network Configuration
- **Firewall rules** for required ports (22, 80, 443, 8080, 8888, 30000-32767)
- **SSH access** enabled
- **OS Login** enabled for secure access

## 🚀 Using Your VM

### Connect to the VM
```bash
# Method 1: Using gcloud (recommended)
gcloud compute ssh inception-of-things-vm --zone=us-central1-a

# Method 2: Using the connection helper script
./connect_to_vm.sh

# Method 3: Using regular SSH
ssh -i ~/.ssh/google_compute_engine ubuntu@EXTERNAL_IP
```

### Verify Installation
```bash
# Check if all tools are installed
cd /home/inception-of-things
./check_setup.sh
```

### Clone Your Project
```bash
# Clone your Inception-of-Things repository
cd /home/inception-of-things
git clone https://github.com/yourusername/your-iot-repo.git .

# Or upload your project files
# You can use gcloud compute scp to upload files
```

## 🎮 Project Workflow

### Part 1: K3s + Vagrant (Two-Node Cluster)
```bash
# Navigate to Part 1
cd p1

# Edit Vagrantfile to use your login
sed -i 's/yourlogin/yourlogin/g' Vagrantfile

# Start the cluster
vagrant up

# Wait for both VMs to be ready (5-10 minutes)
vagrant status

# SSH into server node
vagrant ssh johnS

# Verify cluster
kubectl get nodes -o wide
```

### Part 2: K3s + Applications + Ingress
```bash
# Navigate to Part 2
cd ../p2

# Edit Vagrantfile to use your login
sed -i 's/yourlogin/yourlogin/g' Vagrantfile

# Start the VM
vagrant up

# SSH into the VM
vagrant ssh johnS

# Wait for applications to deploy
kubectl get pods -n iot-apps

# Test applications
curl -H "Host: app1.com" http://192.168.56.110
curl -H "Host: app2.com" http://192.168.56.110
```

### Part 3: K3d + Argo CD
```bash
# Navigate to Part 3
cd ../p3

# Create K3d cluster
./scripts/create_k3d_cluster.sh

# Setup Argo CD
./scripts/setup_argocd.sh

# Access Argo CD UI
# Port forwarding will be set up automatically
```

## 💰 Cost Management

### VM Costs (Approximate)
- **n2-standard-4**: ~$0.20/hour
- **50GB SSD**: ~$0.08/hour
- **Total**: ~$0.28/hour (~$6.70/day)

### Cost Optimization Tips
1. **Stop the VM when not in use**:
   ```bash
   gcloud compute instances stop inception-of-things-vm --zone=us-central1-a
   ```

2. **Start the VM when needed**:
   ```bash
   gcloud compute instances start inception-of-things-vm --zone=us-central1-a
   ```

3. **Delete the VM when done**:
   ```bash
   gcloud compute instances delete inception-of-things-vm --zone=us-central1-a
   ```

4. **Use preemptible instances** (for non-critical work):
   ```bash
   # Add --preemptible flag when creating the VM
   ```

## 🔧 Troubleshooting

### Common Issues

#### VM Won't Start
```bash
# Check VM status
gcloud compute instances describe inception-of-things-vm --zone=us-central1-a

# Check logs
gcloud compute instances get-serial-port-output inception-of-things-vm --zone=us-central1-a
```

#### SSH Connection Issues
```bash
# Reset SSH keys
gcloud compute instances reset inception-of-things-vm --zone=us-central1-a

# Check firewall rules
gcloud compute firewall-rules list --filter="name=inception-of-things-ports"
```

#### Nested Virtualization Not Working
```bash
# Check if nested virtualization is enabled
gcloud compute instances describe inception-of-things-vm --zone=us-central1-a --format="get(advancedMachineFeatures.enableNestedVirtualization)"

# Verify in the VM
grep -E "(vmx|svm)" /proc/cpuinfo
```

#### Vagrant Issues
```bash
# Check VirtualBox installation
VBoxManage --version

# Check if user is in vboxusers group
groups ubuntu

# If not, add user to group
sudo usermod -aG vboxusers ubuntu
```

### Performance Issues

#### VM Too Slow
- Increase machine type to `n2-standard-8` or `n2-standard-16`
- Use `c2-standard-4` for compute-optimized workloads
- Ensure nested virtualization is enabled

#### Memory Issues
- Increase VM memory by changing machine type
- Check available memory: `free -h`
- Monitor memory usage: `htop`

## 📚 Useful Commands

### VM Management
```bash
# List all VMs
gcloud compute instances list

# Start VM
gcloud compute instances start inception-of-things-vm --zone=us-central1-a

# Stop VM
gcloud compute instances stop inception-of-things-vm --zone=us-central1-a

# Delete VM
gcloud compute instances delete inception-of-things-vm --zone=us-central1-a

# Get VM info
gcloud compute instances describe inception-of-things-vm --zone=us-central1-a
```

### File Transfer
```bash
# Upload files to VM
gcloud compute scp local-file.txt inception-of-things-vm:~/ --zone=us-central1-a

# Download files from VM
gcloud compute scp inception-of-things-vm:~/remote-file.txt . --zone=us-central1-a

# Upload directory
gcloud compute scp --recurse ./local-dir inception-of-things-vm:~/ --zone=us-central1-a
```

### Monitoring
```bash
# Check VM metrics
gcloud compute instances describe inception-of-things-vm --zone=us-central1-a --format="get(disks[0].source)"

# View logs
gcloud logging read "resource.type=gce_instance AND resource.labels.instance_id=YOUR_INSTANCE_ID"
```

## 🎯 Best Practices

### Security
1. **Use OS Login** (enabled by default)
2. **Rotate SSH keys regularly**
3. **Use IAM roles** for fine-grained access control
4. **Enable audit logging**

### Performance
1. **Use SSD disks** for better I/O performance
2. **Choose appropriate machine types** for your workload
3. **Enable nested virtualization** for VM-in-VM scenarios
4. **Monitor resource usage** regularly

### Cost Management
1. **Stop VMs when not in use**
2. **Use preemptible instances** for non-critical work
3. **Set up billing alerts**
4. **Clean up unused resources**

## 🆘 Support

If you encounter issues:

1. **Check the troubleshooting section** above
2. **Review GCP documentation**: [Compute Engine Docs](https://cloud.google.com/compute/docs)
3. **Check project logs** in the GCP Console
4. **Verify billing** is enabled for your project
5. **Ensure APIs are enabled**

## 📄 Script Customization

You can customize the script by modifying these variables at the top:

```bash
PROJECT_ID=""                    # Your GCP project ID
ZONE="us-central1-a"            # GCP zone
MACHINE_TYPE="n2-standard-4"    # VM machine type
DISK_SIZE="50GB"                # Disk size
VM_NAME="inception-of-things-vm" # VM name
```

## 🎉 Next Steps

After setting up your VM:

1. **Connect to the VM** and verify the installation
2. **Clone your project** repository
3. **Follow the project setup guide** for each part
4. **Start working on your Inception-of-Things project!**

---

**Happy coding! Your GCP VM is ready for the Inception-of-Things project! 🚀**



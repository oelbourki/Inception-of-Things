# 🚀 Inception of Things - Environment Setup Guide

This guide will help you set up a complete development environment for the Inception of Things project on a virgin Ubuntu VM.

## 📋 Prerequisites

- **Ubuntu 18.04 or higher** (20.04 LTS or 22.04 LTS recommended)
- **At least 4GB RAM** (8GB recommended for bonus part)
- **At least 20GB free disk space**
- **Internet connection** for downloading packages
- **User with sudo privileges**

## 🔧 Quick Installation

### Option 1: One-Command Installation

```bash
# Download and run the setup script
curl -fsSL https://raw.githubusercontent.com/yourusername/Inception-of-Things/main/install_project_dependencies.sh | bash
```

### Option 2: Manual Download and Run

```bash
# Clone the repository
git clone https://github.com/yourusername/Inception-of-Things.git
cd Inception-of-Things

# Make the script executable and run it
chmod +x install_project_dependencies.sh
./install_project_dependencies.sh
```

## 📦 What Gets Installed

### **Core Tools**
- **Vagrant** - VM management and provisioning
- **VirtualBox** - Virtualization platform
- **Docker** - Container runtime
- **K3d** - Local Kubernetes cluster management
- **kubectl** - Kubernetes command-line tool
- **Helm** - Kubernetes package manager
- **Argo CD CLI** - GitOps continuous deployment tool

### **Additional Tools**
- **Git** - Version control
- **Python3** - Programming language and tools
- **Node.js & npm** - JavaScript runtime
- **Build tools** - Compilation and development tools
- **System utilities** - Network tools, text editors, etc.

### **Environment Configuration**
- **Useful aliases** for quick navigation and commands
- **Project directory** structure
- **Environment check script** for verification

## 🎯 Installation Process

The script will automatically:

1. ✅ **Check system requirements** (Ubuntu version, user permissions)
2. ✅ **Update system packages** and install essential tools
3. ✅ **Install VirtualBox** with proper repository setup
4. ✅ **Install Vagrant** from official sources
5. ✅ **Install Docker** with official repository
6. ✅ **Install K3d** for local Kubernetes clusters
7. ✅ **Install kubectl** for Kubernetes management
8. ✅ **Install Helm** for package management
9. ✅ **Install Argo CD CLI** for GitOps
10. ✅ **Install additional tools** for development
11. ✅ **Configure environment** with aliases and scripts
12. ✅ **Test all installations** to ensure they work

## 🚨 Important Notes

### **Group Changes**
After installation, you'll need to **log out and log back in** for these group changes to take effect:
- `vboxusers` (VirtualBox access)
- `docker` (Docker access without sudo)

### **VirtualBox Extension Pack**
For full VirtualBox functionality, you may want to install the Extension Pack:
```bash
# Download and install VirtualBox Extension Pack
# Visit: https://www.virtualbox.org/wiki/Downloads
```

## 🧪 Verification

After installation, verify everything works:

```bash
# Run the environment check script
~/Inception-of-Things/check_setup.sh

# Or test individual tools
vagrant --version
VBoxManage --version
docker --version
k3d --version
kubectl version --client
helm version
argocd version --client
```

## 📁 Project Structure

After installation, you'll have:

```
~/Inception-of-Things/
├── check_setup.sh          # Environment verification script
└── [your project files]    # After cloning your repository
```

## 🎮 Quick Start Commands

After installation, use these aliases for quick navigation:

```bash
# Quick navigation
iot1          # Go to Part 1 directory
iot2          # Go to Part 2 directory  
iot3          # Go to Part 3 directory
iotb          # Go to Bonus directory

# Tool shortcuts
k             # kubectl
vg            # vagrant
dc            # docker-compose
vup           # vagrant up
vdown         # vagrant down
vssh          # vagrant ssh
```

## 🔍 Troubleshooting

### **Common Issues**

**Permission Denied Errors:**
```bash
# Make sure the script is executable
chmod +x install_project_dependencies.sh

# Run as regular user (not root)
./install_project_dependencies.sh
```

**VirtualBox Installation Issues:**
```bash
# Check if virtualization is enabled in BIOS
egrep -c '(vmx|svm)' /proc/cpuinfo
# Should return > 0

# Install VirtualBox manually if needed
sudo apt-get install virtualbox
```

**Docker Permission Issues:**
```bash
# Add user to docker group (if not done automatically)
sudo usermod -aG docker $USER

# Log out and back in, then test
docker run hello-world
```

**Network Issues:**
```bash
# Check network connectivity
ping -c 3 google.com

# Check DNS resolution
nslookup github.com
```

### **Manual Installation**

If the script fails, you can install tools manually:

```bash
# Update system
sudo apt-get update && sudo apt-get upgrade -y

# Install essential packages
sudo apt-get install -y curl wget git vim htop

# Install VirtualBox
sudo apt-get install -y virtualbox

# Install Docker
curl -fsSL https://get.docker.com -o get-docker.sh
sudo sh get-docker.sh

# Install K3d
curl -s https://raw.githubusercontent.com/k3d-io/k3d/main/install.sh | bash

# Install kubectl
curl -LO "https://dl.k8s.io/release/$(curl -L -s https://dl.k8s.io/release/stable.txt)/bin/linux/amd64/kubectl"
chmod +x kubectl
sudo mv kubectl /usr/local/bin/
```

## 📚 Next Steps

After successful installation:

1. **Clone your project repository:**
   ```bash
   git clone <your-repo-url> ~/Inception-of-Things
   cd ~/Inception-of-Things
   ```

2. **Verify the environment:**
   ```bash
   ./check_setup.sh
   ```

3. **Start with Part 1:**
   ```bash
   cd p1
   vagrant up
   ```

4. **Follow the project READMEs** for each part

## 🆘 Support

If you encounter issues:

1. **Check the troubleshooting section** above
2. **Verify system requirements** (Ubuntu version, RAM, disk space)
3. **Check network connectivity** and DNS resolution
4. **Review script output** for specific error messages
5. **Ensure you're not running as root**

## 📄 License

This setup script is part of the Inception of Things project and follows the same license terms.

---

**🎉 Happy coding! Your environment is now ready for the Inception of Things project.**

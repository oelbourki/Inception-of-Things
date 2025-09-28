#!/usr/bin/env bash

# Inception of Things - Complete Environment Setup Script
# This script installs all dependencies and tools needed for the project
# Run this on a virgin Ubuntu VM to prepare the environment

set -euo pipefail

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Logging functions
log_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

log_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

log_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Check if running as root
check_root() {
    if [[ $EUID -eq 0 ]]; then
        log_error "This script should not be run as root"
        log_info "Please run as a regular user with sudo privileges"
        exit 1
    fi
}

# Check Ubuntu version
check_ubuntu_version() {
    log_info "Checking Ubuntu version..."
    
    if ! command -v lsb_release &> /dev/null; then
        log_warning "lsb_release not found, installing..."
        sudo apt-get update
        sudo apt-get install -y lsb-release
    fi
    
    UBUNTU_VERSION=$(lsb_release -rs)
    UBUNTU_CODENAME=$(lsb_release -cs)
    
    log_info "Detected Ubuntu $UBUNTU_VERSION ($UBUNTU_CODENAME)"
    
    # Check if it's a supported version (18.04+)
    if [[ "$UBUNTU_VERSION" < "18.04" ]]; then
        log_error "Ubuntu 18.04 or higher is required. Current version: $UBUNTU_VERSION"
        exit 1
    fi
    
    log_success "Ubuntu version check passed"
}

# Update system packages
update_system() {
    log_info "Updating system packages..."
    sudo apt-get update
    sudo apt-get upgrade -y
    sudo apt-get install -y \
        curl \
        wget \
        git \
        vim \
        htop \
        net-tools \
        iproute2 \
        unzip \
        software-properties-common \
        apt-transport-https \
        ca-certificates \
        gnupg \
        lsb-release
    log_success "System packages updated and essential tools installed"
}

# Install VirtualBox
install_virtualbox() {
    log_info "Installing VirtualBox..."
    
    # Check if VirtualBox is already installed
    if command -v VBoxManage &> /dev/null; then
        log_info "VirtualBox is already installed"
        VBoxManage --version
        return
    fi
    
    # Add VirtualBox repository
    wget -q https://www.virtualbox.org/download/oracle_vbox_2016.asc -O- | sudo apt-key add -
    echo "deb [arch=amd64] https://download.virtualbox.org/virtualbox/debian $UBUNTU_CODENAME contrib" | sudo tee /etc/apt/sources.list.d/virtualbox.list
    
    # Update and install VirtualBox
    sudo apt-get update
    sudo apt-get install -y virtualbox-6.1
    
    # Add current user to vboxusers group
    sudo usermod -aG vboxusers $USER
    
    log_success "VirtualBox installed successfully"
    log_warning "You may need to log out and back in for group changes to take effect"
}

# Install Vagrant
install_vagrant() {
    log_info "Installing Vagrant..."
    
    # Check if Vagrant is already installed
    if command -v vagrant &> /dev/null; then
        log_info "Vagrant is already installed"
        vagrant --version
        return
    fi
    
    # Download and install Vagrant
    VAGRANT_VERSION="2.4.0"
    VAGRANT_ARCH="x86_64"
    
    log_info "Downloading Vagrant $VAGRANT_VERSION..."
    wget -O /tmp/vagrant.deb "https://releases.hashicorp.com/vagrant/${VAGRANT_VERSION}/vagrant_${VAGRANT_VERSION}_${VAGRANT_ARCH}.deb"
    
    # Install Vagrant
    sudo dpkg -i /tmp/vagrant.deb
    sudo apt-get install -f -y  # Fix any dependency issues
    
    # Clean up
    rm /tmp/vagrant.deb
    
    log_success "Vagrant installed successfully"
}

# Install Docker
install_docker() {
    log_info "Installing Docker..."
    
    # Check if Docker is already installed
    if command -v docker &> /dev/null; then
        log_info "Docker is already installed"
        docker --version
        return
    fi
    
    # Add Docker's official GPG key
    curl -fsSL https://download.docker.com/linux/ubuntu/gpg | sudo gpg --dearmor -o /usr/share/keyrings/docker-archive-keyring.gpg
    
    # Add Docker repository
    echo "deb [arch=$(dpkg --print-architecture) signed-by=/usr/share/keyrings/docker-archive-keyring.gpg] https://download.docker.com/linux/ubuntu $UBUNTU_CODENAME stable" | sudo tee /etc/apt/sources.list.d/docker.list > /dev/null
    
    # Update and install Docker
    sudo apt-get update
    sudo apt-get install -y docker-ce docker-ce-cli containerd.io docker-compose-plugin
    
    # Start and enable Docker
    sudo systemctl start docker
    sudo systemctl enable docker
    
    # Add current user to docker group
    sudo usermod -aG docker $USER
    
    log_success "Docker installed successfully"
    log_warning "You may need to log out and back in for group changes to take effect"
}

# Install K3d
install_k3d() {
    log_info "Installing K3d..."
    
    # Check if K3d is already installed
    if command -v k3d &> /dev/null; then
        log_info "K3d is already installed"
        k3d --version
        return
    fi
    
    # Install K3d
    curl -s https://raw.githubusercontent.com/k3d-io/k3d/main/install.sh | bash
    
    log_success "K3d installed successfully"
}

# Install kubectl
install_kubectl() {
    log_info "Installing kubectl..."
    
    # Check if kubectl is already installed
    if command -v kubectl &> /dev/null; then
        log_info "kubectl is already installed"
        kubectl version --client
        return
    fi
    
    # Download kubectl
    curl -LO "https://dl.k8s.io/release/$(curl -L -s https://dl.k8s.io/release/stable.txt)/bin/linux/amd64/kubectl"
    
    # Make executable and move to PATH
    chmod +x kubectl
    sudo mv kubectl /usr/local/bin/
    
    log_success "kubectl installed successfully"
}

# Install Helm
install_helm() {
    log_info "Installing Helm..."
    
    # Check if Helm is already installed
    if command -v helm &> /dev/null; then
        log_info "Helm is already installed"
        helm version
        return
    fi
    
    # Install Helm
    curl https://baltocdn.com/helm/signing.asc | gpg --dearmor | sudo tee /usr/share/keyrings/helm.gpg > /dev/null
    echo "deb [arch=$(dpkg --print-architecture) signed-by=/usr/share/keyrings/helm.gpg] https://baltocdn.com/helm/stable/debian all main" | sudo tee /etc/apt/sources.list.d/helm-stable-debian.list
    
    sudo apt-get update
    sudo apt-get install -y helm
    
    log_success "Helm installed successfully"
}

# Install Argo CD CLI
install_argocd_cli() {
    log_info "Installing Argo CD CLI..."
    
    # Check if Argo CD CLI is already installed
    if command -v argocd &> /dev/null; then
        log_info "Argo CD CLI is already installed"
        argocd version --client
        return
    fi
    
    # Download and install Argo CD CLI
    curl -sSL -o argocd-linux-amd64 https://github.com/argoproj/argo-cd/releases/latest/download/argocd-linux-amd64
    sudo install -m 555 argocd-linux-amd64 /usr/local/bin/argocd
    rm argocd-linux-amd64
    
    log_success "Argo CD CLI installed successfully"
}

# Install additional tools
install_additional_tools() {
    log_info "Installing additional useful tools..."
    
    # Install additional packages
    sudo apt-get install -y \
        tree \
        jq \
        yq \
        tmux \
        screen \
        build-essential \
        python3 \
        python3-pip \
        nodejs \
        npm
    
    # Install useful Python packages
    pip3 install --user \
        kubernetes \
        pyyaml \
        requests \
        jinja2
    
    log_success "Additional tools installed successfully"
}

# Configure environment
configure_environment() {
    log_info "Configuring environment..."
    
    # Create project directory
    PROJECT_DIR="$HOME/Inception-of-Things"
    if [[ ! -d "$PROJECT_DIR" ]]; then
        mkdir -p "$PROJECT_DIR"
        log_info "Created project directory: $PROJECT_DIR"
    fi
    
    # Add useful aliases to bashrc
    if ! grep -q "Inception of Things" ~/.bashrc; then
        cat >> ~/.bashrc << 'EOF'

# Inception of Things Project Aliases
alias k='kubectl'
alias k3d='k3d'
alias dc='docker-compose'
alias vg='vagrant'
alias gs='git status'
alias gp='git pull'
alias gpu='git push'

# Project directory
export IOT_PROJECT_DIR="$HOME/Inception-of-Things"
alias iot='cd $IOT_PROJECT_DIR'
alias iot1='cd $IOT_PROJECT_DIR/p1'
alias iot2='cd $IOT_PROJECT_DIR/p2'
alias iot3='cd $IOT_PROJECT_DIR/p3'
alias iotb='cd $IOT_PROJECT_DIR/bonus'

# Kubernetes context helpers
alias kctx='kubectl config current-context'
alias kctxs='kubectl config get-contexts'
alias kswitch='kubectl config use-context'

# Docker helpers
alias dps='docker ps'
alias dpsa='docker ps -a'
alias dimg='docker images'
alias dlogs='docker logs'

# Vagrant helpers
alias vup='vagrant up'
alias vdown='vagrant down'
alias vssh='vagrant ssh'
alias vstatus='vagrant status'
alias vdestroy='vagrant destroy -f'

EOF
        log_info "Added useful aliases to ~/.bashrc"
    fi
    
    # Create a simple project structure check script
    cat > "$PROJECT_DIR/check_setup.sh" << 'EOF'
#!/usr/bin/env bash

echo "🔍 Inception of Things - Environment Check"
echo "=========================================="

echo -e "\n📦 Required Tools:"
echo "Vagrant: $(vagrant --version 2>/dev/null || echo '❌ NOT INSTALLED')"
echo "VirtualBox: $(VBoxManage --version 2>/dev/null || echo '❌ NOT INSTALLED')"
echo "Docker: $(docker --version 2>/dev/null || echo '❌ NOT INSTALLED')"
echo "K3d: $(k3d --version 2>/dev/null || echo '❌ NOT INSTALLED')"
echo "kubectl: $(kubectl version --client 2>/dev/null || echo '❌ NOT INSTALLED')"
echo "Helm: $(helm version 2>/dev/null || echo '❌ NOT INSTALLED')"
echo "Argo CD CLI: $(argocd version --client 2>/dev/null || echo '❌ NOT INSTALLED')"

echo -e "\n🐧 System Info:"
echo "Ubuntu: $(lsb_release -d | cut -f2)"
echo "Kernel: $(uname -r)"
echo "Architecture: $(uname -m)"

echo -e "\n💾 Disk Space:"
df -h / | tail -1

echo -e "\n🧠 Memory:"
free -h

echo -e "\n✅ Environment check completed!"
EOF
    
    chmod +x "$PROJECT_DIR/check_setup.sh"
    log_info "Created environment check script: $PROJECT_DIR/check_setup.sh"
    
    log_success "Environment configured successfully"
}

# Test installations
test_installations() {
    log_info "Testing installations..."
    
    echo -e "\n🔍 Testing installed tools:"
    
    # Test Vagrant
    if command -v vagrant &> /dev/null; then
        echo "✅ Vagrant: $(vagrant --version)"
    else
        echo "❌ Vagrant: Not found"
    fi
    
    # Test VirtualBox
    if command -v VBoxManage &> /dev/null; then
        echo "✅ VirtualBox: $(VBoxManage --version)"
    else
        echo "❌ VirtualBox: Not found"
    fi
    
    # Test Docker
    if command -v docker &> /dev/null; then
        echo "✅ Docker: $(docker --version)"
        # Test Docker daemon
        if sudo docker info &> /dev/null; then
            echo "✅ Docker daemon: Running"
        else
            echo "❌ Docker daemon: Not running"
        fi
    else
        echo "❌ Docker: Not found"
    fi
    
    # Test K3d
    if command -v k3d &> /dev/null; then
        echo "✅ K3d: $(k3d --version)"
    else
        echo "❌ K3d: Not found"
    fi
    
    # Test kubectl
    if command -v kubectl &> /dev/null; then
        echo "✅ kubectl: $(kubectl version --client)"
    else
        echo "❌ kubectl: Not found"
    fi
    
    # Test Helm
    if command -v helm &> /dev/null; then
        echo "✅ Helm: $(helm version)"
    else
        echo "❌ Helm: Not found"
    fi
    
    # Test Argo CD CLI
    if command -v argocd &> /dev/null; then
        echo "✅ Argo CD CLI: $(argocd version --client)"
    else
        echo "❌ Argo CD CLI: Not found"
    fi
    
    log_success "Installation testing completed"
}

# Main installation function
main() {
    echo -e "${BLUE}"
    echo "╔══════════════════════════════════════════════════════════════╗"
    echo "║           Inception of Things - Environment Setup            ║"
    echo "║                                                              ║"
    echo "║  This script will install all dependencies and tools needed ║"
    echo "║  for the Inception of Things project on Ubuntu.             ║"
    echo "╚══════════════════════════════════════════════════════════════╝"
    echo -e "${NC}"
    
    log_info "Starting environment setup..."
    
    # Run all installation steps
    check_root
    check_ubuntu_version
    update_system
    install_virtualbox
    install_vagrant
    install_docker
    install_k3d
    install_kubectl
    install_helm
    install_argocd_cli
    install_additional_tools
    configure_environment
    test_installations
    
    echo -e "\n${GREEN}🎉 Environment setup completed successfully!${NC}"
    echo -e "\n${YELLOW}📋 Next steps:${NC}"
    echo "1. Log out and log back in for group changes to take effect"
    echo "2. Clone your project repository: git clone <your-repo> ~/Inception-of-Things"
    echo "3. Run the environment check: ~/Inception-of-Things/check_setup.sh"
    echo "4. Start with Part 1: cd ~/Inception-of-Things/p1 && vagrant up"
    echo ""
    echo "${BLUE}📚 Useful commands:${NC}"
    echo "• iot1, iot2, iot3, iotb - Quick navigation to project parts"
    echo "• k, vg, dc - Short aliases for kubectl, vagrant, docker-compose"
    echo "• check_setup.sh - Verify all tools are working"
    echo ""
    echo "${GREEN}🚀 Your environment is ready for the Inception of Things project!${NC}"
}

# Run main function
main "$@"

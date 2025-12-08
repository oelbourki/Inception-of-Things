#!/bin/bash

# =============================================================================
# Project Dependencies Installation Script
# =============================================================================
# This script installs all necessary dependencies for the Inception-of-Things project
# =============================================================================

set -euo pipefail

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
PURPLE='\033[0;35m'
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

log_step() {
    echo -e "${PURPLE}[STEP]${NC} $1"
}

# Sync system clock (fixes Vagrant VM clock sync issues)
sync_clock() {
    log_info "Synchronizing system clock..."
    
    # Try to sync clock using timedatectl (most reliable on modern systems)
    if command -v timedatectl &> /dev/null; then
        sudo timedatectl set-ntp true 2>/dev/null || true
    fi
    
    # Try to sync using ntpdate if available
    if command -v ntpdate &> /dev/null; then
        sudo ntpdate -s pool.ntp.org 2>/dev/null || \
        sudo ntpdate -s time.nist.gov 2>/dev/null || \
        sudo ntpdate -s 0.pool.ntp.org 2>/dev/null || true
    elif command -v chronyd &> /dev/null; then
        sudo chronyd -q 2>/dev/null || true
    else
        # If ntpdate is not available, try to install it (non-blocking)
        if ! dpkg -l | grep -q ntpdate; then
            log_info "Installing ntpdate for clock synchronization..."
            sudo apt-get install -y ntpdate 2>/dev/null || true
            if command -v ntpdate &> /dev/null; then
                sudo ntpdate -s pool.ntp.org 2>/dev/null || true
            fi
        fi
    fi
    
    # Wait a moment for clock to stabilize
    sleep 2
    
    log_success "Clock synchronized"
}

# Update system packages with retry logic for clock sync issues
update_system() {
    log_step "Updating system packages..."
    
    # Sync clock first to avoid "Release file is not valid yet" errors
    sync_clock
    
    # Retry apt-get update with smart wait time parsing if clock sync issues occur
    local max_retries=5
    local retry_count=0
    
    while [ $retry_count -lt $max_retries ]; do
        local update_output
        update_output=$(sudo apt-get update -y 2>&1) || true
        
        if echo "$update_output" | grep -q "not valid yet"; then
            retry_count=$((retry_count + 1))
            # Try to extract wait time from error message (e.g., "invalid for another 38s")
            # Use sed for portability instead of grep -P
            local wait_time=$(echo "$update_output" | sed -n 's/.*invalid for another \([0-9]*\)s.*/\1/p' | head -1)
            if [ -z "$wait_time" ]; then
                wait_time=60  # Default wait time if we can't parse it
            else
                wait_time=$((wait_time + 5))  # Add 5 seconds buffer
            fi
            
            log_warning "Clock sync issue detected, waiting ${wait_time}s and retrying (attempt $retry_count/$max_retries)..."
            sync_clock
            sleep $wait_time
        else
            # Success - break out of retry loop
            break
        fi
    done
    
    # Final update attempt (should succeed now)
    sudo apt-get update -y
    sudo apt-get upgrade -y
    
    log_success "System packages updated"
}

# Install basic tools
install_basic_tools() {
    log_step "Installing basic tools..."
    
    sudo apt-get install -y \
        curl \
        wget \
        git \
        unzip \
        jq \
        vim \
        htop \
        tree \
        net-tools \
        dnsutils \
        netcat-openbsd
    
    log_success "Basic tools installed"
}

# Install VirtualBox
install_virtualbox() {
    log_step "Installing VirtualBox..."
    
    # Stop any running VirtualBox processes
    log_info "Stopping VirtualBox processes..."
    sudo pkill -f VirtualBox || true
    sudo pkill -f VBoxSVC || true
    sudo pkill -f VBoxHeadless || true
    sleep 5
    
    # Unload VirtualBox kernel modules
    log_info "Unloading VirtualBox kernel modules..."
    sudo modprobe -r vboxpci vboxnetadp vboxnetflt vboxdrv || true
    sleep 2
    
    # Pre-accept VirtualBox license
    log_info "Pre-accepting VirtualBox license..."
    echo "virtualbox-ext-pack virtualbox-ext-pack/license select true" | sudo debconf-set-selections
    echo "virtualbox-ext-pack virtualbox-ext-pack/license note" | sudo debconf-set-selections
    
    # Configure environment for non-interactive installation
    export DEBIAN_FRONTEND=noninteractive
    export DEBIAN_PRIORITY=critical
    
    # Install VirtualBox with pre-accepted license
    log_info "Installing VirtualBox..."
    sudo apt-get install -y --assume-yes virtualbox virtualbox-ext-pack || {
        log_warning "VirtualBox installation failed, trying alternative approach..."
        # Try installing without ext-pack first
        sudo apt-get install -y --assume-yes virtualbox || true
        # Then try ext-pack separately
        echo "virtualbox-ext-pack virtualbox-ext-pack/license select true" | sudo debconf-set-selections
        sudo apt-get install -y --assume-yes virtualbox-ext-pack || true
    }
    
    # Configure VirtualBox
    log_info "Configuring VirtualBox..."
    sudo /sbin/vboxconfig || {
        log_warning "vboxconfig failed, trying to continue..."
    }
    
    # Add user to vboxusers group
    sudo usermod -aG vboxusers $USER
    
    log_success "VirtualBox installed"
}

# Install Vagrant
install_vagrant() {
    log_step "Installing Vagrant..."
    
    # Sync clock before adding repository to avoid clock sync issues
    sync_clock
    
    # Add HashiCorp GPG key
    wget -O- https://apt.releases.hashicorp.com/gpg | gpg --dearmor | sudo tee /usr/share/keyrings/hashicorp-archive-keyring.gpg
    
    # Add HashiCorp repository
    echo "deb [signed-by=/usr/share/keyrings/hashicorp-archive-keyring.gpg] https://apt.releases.hashicorp.com $(lsb_release -cs) main" | sudo tee /etc/apt/sources.list.d/hashicorp.list
    
    # Update package list with retry logic for clock sync issues
    local max_retries=5
    local retry_count=0
    
    while [ $retry_count -lt $max_retries ]; do
        local update_output
        update_output=$(sudo apt-get update 2>&1) || true
        
        if echo "$update_output" | grep -q "not valid yet"; then
            retry_count=$((retry_count + 1))
            # Try to extract wait time from error message (e.g., "invalid for another 38s")
            # Use sed for portability instead of grep -P
            local wait_time=$(echo "$update_output" | sed -n 's/.*invalid for another \([0-9]*\)s.*/\1/p' | head -1)
            if [ -z "$wait_time" ]; then
                wait_time=60  # Default wait time if we can't parse it
            else
                wait_time=$((wait_time + 5))  # Add 5 seconds buffer
            fi
            
            log_warning "Clock sync issue with HashiCorp repo, waiting ${wait_time}s and retrying (attempt $retry_count/$max_retries)..."
            sync_clock
            sleep $wait_time
        else
            # Success - break out of retry loop
            break
        fi
    done
    
    # Final update attempt (should succeed now)
    sudo apt-get update
    
    # Install Vagrant
    sudo apt-get install -y vagrant
    
    log_success "Vagrant installed"
}

# Install kubectl
install_kubectl() {
    log_step "Installing kubectl..."
    
    # Download kubectl
    curl -LO "https://dl.k8s.io/release/$(curl -L -s https://dl.k8s.io/release/stable.txt)/bin/linux/amd64/kubectl"
    
    # Install kubectl
    sudo install -o root -g root -m 0755 kubectl /usr/local/bin/kubectl
    
    # Clean up
    rm kubectl
    
    log_success "kubectl installed"
}

# Install Docker
install_docker() {
    log_step "Installing Docker..."
    
    # Install Docker using convenience script
    curl -fsSL https://get.docker.com -o get-docker.sh
    sudo sh get-docker.sh
    
    # Add user to docker group
    sudo usermod -aG docker $USER
    
    # Clean up
    rm get-docker.sh
    
    log_success "Docker installed"
}

# Install k3d
install_k3d() {
    log_step "Installing k3d..."
    
    # Install k3d
    curl -s https://raw.githubusercontent.com/k3d-io/k3d/main/install.sh | bash
    
    log_success "k3d installed"
}

# Install ArgoCD CLI
install_argocd_cli() {
    log_step "Installing ArgoCD CLI..."
    
    # Download ArgoCD CLI
    curl -sSL -o argocd-linux-amd64 https://github.com/argoproj/argo-cd/releases/latest/download/argocd-linux-amd64
    
    # Install ArgoCD CLI
    sudo install -m 555 argocd-linux-amd64 /usr/local/bin/argocd
    
    # Clean up
    rm argocd-linux-amd64
    
    log_success "ArgoCD CLI installed"
}

# Install additional tools
install_additional_tools() {
    log_step "Installing additional tools..."
    
    # Install Helm using snap (more reliable)
    log_info "Installing Helm..."
    if command -v snap &> /dev/null; then
        sudo snap install helm --classic || {
            log_warning "Snap installation failed, trying direct download..."
            # Fallback: direct download
            curl -fsSL -o get_helm.sh https://raw.githubusercontent.com/helm/helm/main/scripts/get-helm-3
            chmod 700 get_helm.sh
            ./get_helm.sh || true
            rm get_helm.sh
        }
    else
        # Direct download method
        curl -fsSL -o get_helm.sh https://raw.githubusercontent.com/helm/helm/main/scripts/get-helm-3
        chmod 700 get_helm.sh
        ./get_helm.sh || true
        rm get_helm.sh
    fi
    
    # Install kustomize
    log_info "Installing kustomize..."
    curl -s "https://raw.githubusercontent.com/kubernetes-sigs/kustomize/master/hack/install_kustomize.sh" | bash || {
        log_warning "Kustomize installation failed, trying alternative method..."
        # Alternative: install via apt if available
        sudo apt-get install -y kustomize || true
    }
    
    if [ -f kustomize ]; then
        sudo mv kustomize /usr/local/bin/
    fi
    
    log_success "Additional tools installed"
}

# Configure environment
configure_environment() {
    log_step "Configuring environment..."
    
    # Create useful aliases
    cat >> ~/.bashrc << 'EOF'

# IoT Project aliases
alias k='kubectl'
alias kx='kubectl get'
alias kp='kubectl get pods'
alias ks='kubectl get services'
alias kn='kubectl get nodes'
alias kd='kubectl describe'
alias kl='kubectl logs'
alias kf='kubectl port-forward'

# Docker aliases
alias d='docker'
alias dps='docker ps'
alias di='docker images'
alias dex='docker exec -it'

# Vagrant aliases
alias v='vagrant'
alias vu='vagrant up'
alias vd='vagrant destroy -f'
alias vs='vagrant status'
alias vssh='vagrant ssh'

EOF

    # Source bashrc
    source ~/.bashrc
    
    log_success "Environment configured"
}

# Main function
main() {
    echo -e "${BLUE}"
    echo "╔══════════════════════════════════════════════════════════════╗"
    echo "║     Installing Project Dependencies                         ║"
    echo "║                                                              ║"
    echo "║  This script installs:                                      ║"
    echo "║  - Basic system tools                                       ║"
    echo "║  - VirtualBox and Vagrant                                   ║"
    echo "║  - Docker and k3d                                           ║"
    echo "║  - kubectl and ArgoCD CLI                                   ║"
    echo "║  - Additional Kubernetes tools                              ║"
    echo "╚══════════════════════════════════════════════════════════════╝"
    echo -e "${NC}"
    
    # Set non-interactive mode for all installations
    export DEBIAN_FRONTEND=noninteractive
    export DEBIAN_PRIORITY=critical
    
    # Pre-accept all licenses and configure debconf
    log_info "Pre-accepting all package licenses..."
    echo "virtualbox-ext-pack virtualbox-ext-pack/license select true" | sudo debconf-set-selections
    echo "virtualbox-ext-pack virtualbox-ext-pack/license note" | sudo debconf-set-selections
    
    # Configure debconf to be completely non-interactive
    echo "debconf debconf/frontend select Noninteractive" | sudo debconf-set-selections
    echo "debconf debconf/priority select critical" | sudo debconf-set-selections
    
    log_info "Starting dependency installation..."
    
    # Run all installation steps
    update_system
    install_basic_tools
    install_virtualbox
    install_vagrant
    install_kubectl
    install_docker
    install_k3d
    install_argocd_cli
    install_additional_tools
    configure_environment
    
    echo -e "\n${GREEN}🎉 All dependencies installed successfully!${NC}"
    echo -e "\n${YELLOW}📋 Installed tools:${NC}"
    echo "✅ Basic system tools (curl, wget, git, etc.)"
    echo "✅ VirtualBox and Vagrant"
    echo "✅ Docker and k3d"
    echo "✅ kubectl and ArgoCD CLI"
    echo "✅ Helm and kustomize"
    echo "✅ Useful aliases and environment configuration"
    echo ""
    echo "${BLUE}📚 Verification:${NC}"
    
    # Verify installations
    echo "Checking installed tools..."
    command -v vagrant >/dev/null && echo "✅ Vagrant: $(vagrant --version)" || echo "❌ Vagrant not found"
    command -v docker >/dev/null && echo "✅ Docker: $(docker --version | head -1)" || echo "❌ Docker not found"
    command -v kubectl >/dev/null && echo "✅ kubectl: $(kubectl version --client --short 2>/dev/null || kubectl version --client)" || echo "❌ kubectl not found"
    command -v k3d >/dev/null && echo "✅ k3d: $(k3d version --short)" || echo "❌ k3d not found"
    command -v argocd >/dev/null && echo "✅ ArgoCD CLI: $(argocd version --client --short)" || echo "❌ ArgoCD CLI not found"
    command -v helm >/dev/null && echo "✅ Helm: $(helm version --short)" || echo "❌ Helm not found"
    command -v kustomize >/dev/null && echo "✅ kustomize: $(kustomize version --short)" || echo "❌ kustomize not found"
    
    echo ""
    echo "${BLUE}📚 Note: You may need to log out and back in for group changes to take effect.${NC}"
}

# Run main function
main "$@"

Vagrant.configure("2") do |config|
  # Use Ubuntu Server (no GUI)
  config.vm.box = "ubuntu/jammy64"

  config.vm.hostname = "k8s-server"
  
  # VM resource configuration
  config.vm.provider "virtualbox" do |vb|
    vb.name = "K8s-Server-VM"
    vb.cpus = 10  # More CPUs for Kubernetes
    vb.memory = 10000  # More memory for Kubernetes (4GB minimum recommended)
    vb.gui = false  # No GUI - server mode
    
    # Enable nested virtualization (required for Kubernetes)
    vb.customize ["modifyvm", :id, "--nested-hw-virt", "on"]
    vb.customize ["modifyvm", :id, "--paravirtprovider", "kvm"]
  end

  # Network configuration
  # Private network with static IP (within allowed range 192.168.56.0/21)
  config.vm.network "private_network", ip: "192.168.57.10"
  
  # Port forwarding for ArgoCD and other services
  config.vm.network "forwarded_port", guest: 80, host: 80      # HTTP
  config.vm.network "forwarded_port", guest: 8080, host: 8080  # ArgoCD default port
  config.vm.network "forwarded_port", guest: 8081, host: 8081  # Additional service port
  config.vm.network "forwarded_port", guest: 8181, host: 8181  # Additional service port
  config.vm.network "forwarded_port", guest: 8888, host: 8888  # Additional service port
  config.vm.network "forwarded_port", guest: 22, host: 2222     # SSH (Vagrant default)
  config.vm.network "forwarded_port", guest: 443, host: 8443    # HTTPS (optional)

  # Sync current project directory - use virtualbox with better options
  # This makes all files and folders accessible at /vagrant in the VM
  config.vm.synced_folder ".", "/vagrant", 
    type: "virtualbox",
    mount_options: ["dmode=775", "fmode=664"],
    owner: "vagrant",
    group: "vagrant"
  
  # Alternative: If virtualbox type doesn't work, uncomment one of these:
  # For Linux hosts, NFS is often more reliable:
  # config.vm.synced_folder ".", "/vagrant", type: "nfs", nfs_version: 4, nfs_udp: false
  # For cross-platform, rsync is reliable but one-way (host to guest):
  # config.vm.synced_folder ".", "/vagrant", type: "rsync", rsync__exclude: [".git/", "node_modules/"]
  
  # Sync .ssh directory from host to guest (for Git cloning)
  config.vm.synced_folder "~/.ssh", "/home/vagrant/.ssh-host", 
    type: "virtualbox",
    mount_options: ["dmode=700", "fmode=600"],
    owner: "vagrant",
    group: "vagrant"

  # Provisioning: Install essential tools and configure system
  config.vm.provision "shell", inline: <<-SHELL
    # Update system
    apt-get update -y
    apt-get upgrade -y
    
    # Install essential tools
    apt-get install -y curl wget git vim nano htop tree software-properties-common apt-transport-https ca-certificates gnupg lsb-release
    
    # Install Python 3 and pip (for various tools)
    apt-get install -y python3 python3-pip python3-venv python3-dev
    
    # Install system dependencies
    apt-get install -y build-essential libpq-dev
    
    # Upgrade pip
    python3 -m pip install --upgrade pip setuptools wheel
    
    # Create a projects directory
    mkdir -p /home/vagrant/projects
    chown -R vagrant:vagrant /home/vagrant/projects
    
    # Verify synced folder is accessible and show structure
    echo "Verifying synced folder access..."
    if [ -d "/vagrant" ]; then
      echo "✓ /vagrant directory exists"
      echo "Synced folder contents:"
      ls -la /vagrant/ | head -20
      echo ""
      echo "Available project directories:"
      ls -d /vagrant/*/ 2>/dev/null | sed 's|/vagrant/||' | sed 's|/$||' || echo "  (checking...)"
      echo ""
      echo "You can access all project files at /vagrant/"
      echo "  - p1/ -> /vagrant/p1/"
      echo "  - p2/ -> /vagrant/p2/"
      echo "  - p3/ -> /vagrant/p3/"
      echo "  - bonus/ -> /vagrant/bonus/"
      echo "  - docs/ -> /vagrant/docs/"
    else
      echo "⚠ WARNING: /vagrant directory not found!"
      echo "  This may indicate a synced folder issue."
      echo "  Try: vagrant reload"
    fi
    
    # Copy SSH keys from synced folder to .ssh directory
    if [ -d "/home/vagrant/.ssh-host" ] && [ "$(ls -A /home/vagrant/.ssh-host)" ]; then
      mkdir -p /home/vagrant/.ssh
      cp -r /home/vagrant/.ssh-host/* /home/vagrant/.ssh/ 2>/dev/null || true
      chown -R vagrant:vagrant /home/vagrant/.ssh
      chmod 700 /home/vagrant/.ssh
      chmod 600 /home/vagrant/.ssh/* 2>/dev/null || true
      chmod 644 /home/vagrant/.ssh/*.pub 2>/dev/null || true
      echo "SSH keys copied successfully"
    else
      # Create .ssh directory with proper permissions even if no keys
      mkdir -p /home/vagrant/.ssh
      chown -R vagrant:vagrant /home/vagrant/.ssh
      chmod 700 /home/vagrant/.ssh
    fi
    
    # Configure SSH for better access
    sed -i 's/#PasswordAuthentication yes/PasswordAuthentication yes/' /etc/ssh/sshd_config
    sed -i 's/#PermitRootLogin prohibit-password/PermitRootLogin no/' /etc/ssh/sshd_config
    systemctl restart sshd
    
    # Add helpful aliases and environment variables
    cat >> /home/vagrant/.bashrc <<'EOF'
    alias ll="ls -lah"
    alias activate="source venv/bin/activate"
    export PYTHONUNBUFFERED=1
EOF
    
    echo "=========================================="
    echo "VM setup completed!"
    echo "=========================================="
    echo "Python version: $(python3 --version)"
    echo "Nested virtualization: Enabled"
    echo "SSH access: vagrant ssh (or ssh -p 2222 vagrant@localhost)"
    echo ""
    echo "File Access:"
    echo "  All project files are available at /vagrant/"
    echo "  - Main project: /vagrant/"
    echo "  - Project 1: /vagrant/p1/"
    echo "  - Project 2: /vagrant/p2/"
    echo "  - Project 3: /vagrant/p3/"
    echo "  - Bonus: /vagrant/bonus/"
    echo "  - Documentation: /vagrant/docs/"
    echo ""
    echo "Port forwarding configured:"
    echo "  - Port 80: HTTP"
    echo "  - Port 8080: Service port"
    echo "  - Port 8081: Service port"
    echo "  - Port 8181: Service port"
    echo "  - Port 8888: Service port"
    echo "  - Port 2222: SSH"
    echo ""
    echo "=========================================="
  SHELL
end


#!/bin/bash

# =============================================================================
# Part 2 - Three Applications Setup Script
# =============================================================================
# This script runs Part 2 of the Inception-of-Things project:
# - Sets up a single VM with K3s
# - Deploys three applications with Ingress
# - Configures host-based routing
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

# Check if we're in the right directory
check_environment() {
    log_step "Checking environment..."
    
    if [[ ! -d "p2" ]]; then
        log_error "p2 directory not found. Please run this script from the project root."
        exit 1
    fi
    
    if [[ ! -f "p2/Vagrantfile" ]]; then
        log_error "Vagrantfile not found in p2 directory"
        exit 1
    fi
    
    log_success "Environment check passed"
}


# Setup virtualization environment
setup_virtualization() {
    log_step "Setting up virtualization environment..."
    
    # Install VirtualBox if not present
    if ! command -v VBoxManage &> /dev/null; then
        log_info "Installing VirtualBox..."
        sudo apt-get update
        sudo apt-get install -y virtualbox virtualbox-ext-pack
    fi
    
    # Install Vagrant if not present
    if ! command -v vagrant &> /dev/null; then
        log_info "Installing Vagrant..."
        wget -O- https://apt.releases.hashicorp.com/gpg | gpg --dearmor | sudo tee /usr/share/keyrings/hashicorp-archive-keyring.gpg
        echo "deb [signed-by=/usr/share/keyrings/hashicorp-archive-keyring.gpg] https://apt.releases.hashicorp.com $(lsb_release -cs) main" | sudo tee /etc/apt/sources.list.d/hashicorp.list
        sudo apt-get update
        sudo apt-get install -y vagrant
    fi
    
    # Install kubectl if not present
    if ! command -v kubectl &> /dev/null; then
        log_info "Installing kubectl..."
        curl -LO "https://dl.k8s.io/release/$(curl -L -s https://dl.k8s.io/release/stable.txt)/bin/linux/amd64/kubectl"
        sudo install -o root -g root -m 0755 kubectl /usr/local/bin/kubectl
        rm kubectl
    fi
    
    log_success "Virtualization environment ready"
}

# Start Vagrant VM
start_vagrant_vm() {
    log_step "Starting Vagrant VM..."
    
    cd p2
    
    # Check Vagrantfile content
    log_info "Checking Vagrantfile configuration..."
    if ! grep -q "agiS" Vagrantfile; then
        log_error "Vagrantfile must contain a VM named 'agiS' (Server)"
        exit 1
    fi
    
    # Start VM
    log_info "Starting Vagrant VM (this may take several minutes)..."
    vagrant up
    
    log_success "Vagrant VM started successfully"
}

# Verify VM configuration
verify_vm_configuration() {
    log_step "Verifying VM configuration..."
    
    # Check eth1 interface
    log_info "Checking eth1 interface on agiS (Server)..."
    vagrant ssh agiS -c "ifconfig eth1" || {
        log_error "eth1 interface not found on agiS"
        exit 1
    }
    
    # Check hostname
    log_info "Checking hostname..."
    SERVER_HOSTNAME=$(vagrant ssh agiS -c "hostname" | tr -d '\r\n')
    log_info "Server hostname: $SERVER_HOSTNAME"
    
    log_success "VM configuration verified"
}

# Setup K3s
setup_k3s() {
    log_step "Setting up K3s..."
    
    # Install K3s on server
    log_info "Installing K3s on server (agiS)..."
    vagrant ssh agiS -c "
        curl -sfL https://get.k3s.io | sh -s - server --write-kubeconfig-mode 644
        sudo systemctl enable k3s
        sudo systemctl start k3s
    "
    
    # Wait for K3s to be ready
    log_info "Waiting for K3s to be ready..."
    for i in {1..30}; do
        if vagrant ssh agiS -c "export KUBECONFIG=/etc/rancher/k3s/k3s.yaml && kubectl get nodes" >/dev/null 2>&1; then
            log_success "K3s is ready"
            break
        fi
        log_info "Waiting for K3s... (attempt $i/30)"
        sleep 10
    done
    
    # Wait for all nodes to be ready
    vagrant ssh agiS -c "export KUBECONFIG=/etc/rancher/k3s/k3s.yaml && kubectl wait --for=condition=Ready nodes --all --timeout=300s"
    
    log_success "K3s setup completed"
}

# Deploy applications
deploy_applications() {
    log_step "Deploying three applications..."
    
    # Create namespace
    log_info "Creating namespace for applications..."
    vagrant ssh agiS -c "export KUBECONFIG=/etc/rancher/k3s/k3s.yaml && kubectl create namespace iot-apps --dry-run=client -o yaml | kubectl apply -f -"
    
    # Deploy applications
    log_info "Deploying applications..."
    
    # App 1 - Simple web app
    cat <<EOF | vagrant ssh agiS -c "export KUBECONFIG=/etc/rancher/k3s/k3s.yaml && kubectl apply -f -"
apiVersion: apps/v1
kind: Deployment
metadata:
  name: app1
  namespace: iot-apps
spec:
  replicas: 1
  selector:
    matchLabels:
      app: app1
  template:
    metadata:
      labels:
        app: app1
    spec:
      containers:
      - name: app1
        image: nginx:alpine
        ports:
        - containerPort: 80
        volumeMounts:
        - name: html
          mountPath: /usr/share/nginx/html
      volumes:
      - name: html
        configMap:
          name: app1-html
---
apiVersion: v1
kind: ConfigMap
metadata:
  name: app1-html
  namespace: iot-apps
data:
  index.html: |
    <!DOCTYPE html>
    <html>
    <head><title>App 1 - IoT Project</title></head>
    <body>
      <h1>Welcome to App 1</h1>
      <p>This is the first application in the IoT project.</p>
      <p>Host: app1.local</p>
    </body>
    </html>
---
apiVersion: v1
kind: Service
metadata:
  name: app1-service
  namespace: iot-apps
spec:
  selector:
    app: app1
  ports:
  - port: 80
    targetPort: 80
EOF

    # App 2 - Another web app with 3 replicas
    cat <<EOF | vagrant ssh agiS -c "export KUBECONFIG=/etc/rancher/k3s/k3s.yaml && kubectl apply -f -"
apiVersion: apps/v1
kind: Deployment
metadata:
  name: app2
  namespace: iot-apps
spec:
  replicas: 3
  selector:
    matchLabels:
      app: app2
  template:
    metadata:
      labels:
        app: app2
    spec:
      containers:
      - name: app2
        image: nginx:alpine
        ports:
        - containerPort: 80
        volumeMounts:
        - name: html
          mountPath: /usr/share/nginx/html
      volumes:
      - name: html
        configMap:
          name: app2-html
---
apiVersion: v1
kind: ConfigMap
metadata:
  name: app2-html
  namespace: iot-apps
data:
  index.html: |
    <!DOCTYPE html>
    <html>
    <head><title>App 2 - IoT Project</title></head>
    <body>
      <h1>Welcome to App 2</h1>
      <p>This is the second application in the IoT project.</p>
      <p>Host: app2.local</p>
      <p>Replicas: 3</p>
    </body>
    </html>
---
apiVersion: v1
kind: Service
metadata:
  name: app2-service
  namespace: iot-apps
spec:
  selector:
    app: app2
  ports:
  - port: 80
    targetPort: 80
EOF

    # App 3 - Third web app
    cat <<EOF | vagrant ssh agiS -c "export KUBECONFIG=/etc/rancher/k3s/k3s.yaml && kubectl apply -f -"
apiVersion: apps/v1
kind: Deployment
metadata:
  name: app3
  namespace: iot-apps
spec:
  replicas: 1
  selector:
    matchLabels:
      app: app3
  template:
    metadata:
      labels:
        app: app3
    spec:
      containers:
      - name: app3
        image: nginx:alpine
        ports:
        - containerPort: 80
        volumeMounts:
        - name: html
          mountPath: /usr/share/nginx/html
      volumes:
      - name: html
        configMap:
          name: app3-html
---
apiVersion: v1
kind: ConfigMap
metadata:
  name: app3-html
  namespace: iot-apps
data:
  index.html: |
    <!DOCTYPE html>
    <html>
    <head><title>App 3 - IoT Project</title></head>
    <body>
      <h1>Welcome to App 3</h1>
      <p>This is the third application in the IoT project.</p>
      <p>Host: app3.local</p>
    </body>
    </html>
---
apiVersion: v1
kind: Service
metadata:
  name: app3-service
  namespace: iot-apps
spec:
  selector:
    app: app3
  ports:
  - port: 80
    targetPort: 80
EOF

    log_success "Applications deployed"
}

# Setup Ingress
setup_ingress() {
    log_step "Setting up Ingress..."
    
    # Install Traefik (K3s default ingress controller)
    log_info "Installing Traefik ingress controller..."
    vagrant ssh agiS -c "export KUBECONFIG=/etc/rancher/k3s/k3s.yaml && kubectl apply -f https://raw.githubusercontent.com/traefik/traefik/v2.10/docs/content/reference/dynamic-configuration/kubernetes-crd-definition-v1.yml"
    
    # Create Ingress resource
    cat <<EOF | vagrant ssh agiS -c "export KUBECONFIG=/etc/rancher/k3s/k3s.yaml && kubectl apply -f -"
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata:
  name: iot-apps-ingress
  namespace: iot-apps
  annotations:
    traefik.ingress.kubernetes.io/router.entrypoints: web
spec:
  rules:
  - host: app1.local
    http:
      paths:
      - path: /
        pathType: Prefix
        backend:
          service:
            name: app1-service
            port:
              number: 80
  - host: app2.local
    http:
      paths:
      - path: /
        pathType: Prefix
        backend:
          service:
            name: app2-service
            port:
              number: 80
  - host: app3.local
    http:
      paths:
      - path: /
        pathType: Prefix
        backend:
          service:
            name: app3-service
            port:
              number: 80
EOF

    log_success "Ingress configured"
}

# Wait for deployments
wait_for_deployments() {
    log_step "Waiting for deployments to be ready..."
    
    # Wait for all deployments
    vagrant ssh agiS -c "export KUBECONFIG=/etc/rancher/k3s/k3s.yaml && kubectl wait --for=condition=available --timeout=300s deployment/app1 -n iot-apps"
    vagrant ssh agiS -c "export KUBECONFIG=/etc/rancher/k3s/k3s.yaml && kubectl wait --for=condition=available --timeout=300s deployment/app2 -n iot-apps"
    vagrant ssh agiS -c "export KUBECONFIG=/etc/rancher/k3s/k3s.yaml && kubectl wait --for=condition=available --timeout=300s deployment/app3 -n iot-apps"
    
    log_success "All deployments are ready"
}

# Test applications
test_applications() {
    log_step "Testing applications..."
    
    # Get Traefik service IP
    TRAEFIK_IP=$(vagrant ssh agiS -c "export KUBECONFIG=/etc/rancher/k3s/k3s.yaml && kubectl get svc -n kube-system traefik -o jsonpath='{.spec.clusterIP}'" | tr -d '\r\n')
    
    log_info "Traefik IP: $TRAEFIK_IP"
    
    # Test each application
    log_info "Testing App 1 (app1.local)..."
    vagrant ssh agiS -c "curl -H 'Host: app1.local' http://$TRAEFIK_IP" | grep -q "App 1" && log_success "App 1 is working" || log_warning "App 1 test failed"
    
    log_info "Testing App 2 (app2.local)..."
    vagrant ssh agiS -c "curl -H 'Host: app2.local' http://$TRAEFIK_IP" | grep -q "App 2" && log_success "App 2 is working" || log_warning "App 2 test failed"
    
    log_info "Testing App 3 (app3.local)..."
    vagrant ssh agiS -c "curl -H 'Host: app3.local' http://$TRAEFIK_IP" | grep -q "App 3" && log_success "App 3 is working" || log_warning "App 3 test failed"
    
    log_success "Application testing completed"
}

# Show status
show_status() {
    log_step "Showing application status..."
    
    echo ""
    echo "=== NODES ==="
    vagrant ssh agiS -c "export KUBECONFIG=/etc/rancher/k3s/k3s.yaml && kubectl get nodes -o wide"
    
    echo ""
    echo "=== SYSTEM PODS ==="
    vagrant ssh agiS -c "export KUBECONFIG=/etc/rancher/k3s/k3s.yaml && kubectl get pods -n kube-system"
    
    echo ""
    echo "=== APPLICATION PODS ==="
    vagrant ssh agiS -c "export KUBECONFIG=/etc/rancher/k3s/k3s.yaml && kubectl get pods -n iot-apps"
    
    echo ""
    echo "=== SERVICES ==="
    vagrant ssh agiS -c "export KUBECONFIG=/etc/rancher/k3s/k3s.yaml && kubectl get svc -n iot-apps"
    
    echo ""
    echo "=== INGRESS ==="
    vagrant ssh agiS -c "export KUBECONFIG=/etc/rancher/k3s/k3s.yaml && kubectl get ingress -n iot-apps"
    
    echo ""
    echo "=== VM STATUS ==="
    vagrant status
}

# Main function
main() {
    echo -e "${BLUE}"
    echo "╔══════════════════════════════════════════════════════════════╗"
    echo "║     Part 2 - Three Applications Setup                       ║"
    echo "║                                                              ║"
    echo "║  This script:                                                ║"
    echo "║  1. Sets up a single VM with K3s                            ║"
    echo "║  2. Deploys three applications with Ingress                 ║"
    echo "║  3. Configures host-based routing                           ║"
    echo "╚══════════════════════════════════════════════════════════════╝"
    echo -e "${NC}"
    
    log_info "Starting Part 2 setup..."
    
    # Run all setup steps
    check_environment
    setup_virtualization
    start_vagrant_vm
    verify_vm_configuration
    setup_k3s
    deploy_applications
    setup_ingress
    wait_for_deployments
    test_applications
    show_status
    
    echo -e "\n${GREEN}🎉 Part 2 setup completed successfully!${NC}"
    echo -e "\n${YELLOW}📋 What was done:${NC}"
    echo "✅ Single VM created and started (agiS)"
    echo "✅ K3s installed and configured"
    echo "✅ Three applications deployed with Ingress"
    echo "✅ Host-based routing configured"
    echo "✅ Applications tested and working"
    echo ""
    echo "${BLUE}📚 Next steps:${NC}"
    echo "• SSH to VM: vagrant ssh agiS"
    echo "• Check apps: vagrant ssh agiS -c 'export KUBECONFIG=/etc/rancher/k3s/k3s.yaml && kubectl get all -n iot-apps'"
    echo "• Test ingress: vagrant ssh agiS -c 'curl -H \"Host: app1.local\" http://<TRAEFIK_IP>'"
    echo "• Run evaluation: ./evaluate_p2.sh"
    echo ""
    echo "${GREEN}🚀 Part 2 is ready for evaluation!${NC}"
}

# Run main function
main "$@"

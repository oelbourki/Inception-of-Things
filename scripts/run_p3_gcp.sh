#!/bin/bash

# =============================================================================
# Part 3 - K3d and ArgoCD Setup Script for GCP VM
# =============================================================================
# This script runs Part 3 of the Inception-of-Things project on GCP VM:
# - Sets up K3d cluster
# - Installs and configures ArgoCD
# - Deploys applications with GitOps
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
    
    if [[ ! -d "p3" ]]; then
        log_error "p3 directory not found. Please run this script from the project root."
        exit 1
    fi
    
    log_success "Environment check passed"
}

# Check if running as root or with sudo privileges
check_privileges() {
    log_step "Checking privileges..."
    
    if [[ $EUID -eq 0 ]]; then
        log_info "Running as root"
        SUDO_CMD=""
    elif sudo -n true 2>/dev/null; then
        log_info "Running with sudo privileges"
        SUDO_CMD="sudo"
    else
        log_error "This script requires sudo privileges. Please run with sudo or ensure passwordless sudo is configured."
        exit 1
    fi
}

# Setup virtualization environment
setup_virtualization() {
    log_step "Setting up virtualization environment..."
    
    # Install Docker if not present
    if ! command -v docker &> /dev/null; then
        log_info "Installing Docker..."
        curl -fsSL https://get.docker.com -o get-docker.sh
        $SUDO_CMD sh get-docker.sh
        $SUDO_CMD usermod -aG docker $USER
        rm get-docker.sh
        # Start Docker service
        $SUDO_CMD systemctl start docker
        $SUDO_CMD systemctl enable docker
    else
        log_info "Docker already installed"
    fi
    
    # Install kubectl if not present
    if ! command -v kubectl &> /dev/null; then
        log_info "Installing kubectl..."
        curl -LO "https://dl.k8s.io/release/$(curl -L -s https://dl.k8s.io/release/stable.txt)/bin/linux/amd64/kubectl"
        $SUDO_CMD install -o root -g root -m 0755 kubectl /usr/local/bin/kubectl
        rm kubectl
    else
        log_info "kubectl already installed"
    fi
    
    # Install k3d if not present
    if ! command -v k3d &> /dev/null; then
        log_info "Installing k3d..."
        curl -s https://raw.githubusercontent.com/k3d-io/k3d/main/install.sh | bash
    else
        log_info "k3d already installed"
    fi
    
    # Install argocd CLI if not present
    if ! command -v argocd &> /dev/null; then
        log_info "Installing ArgoCD CLI..."
        curl -sSL -o argocd-linux-amd64 https://github.com/argoproj/argo-cd/releases/latest/download/argocd-linux-amd64
        $SUDO_CMD install -m 555 argocd-linux-amd64 /usr/local/bin/argocd
        rm argocd-linux-amd64
    else
        log_info "ArgoCD CLI already installed"
    fi
    
    log_success "Virtualization environment ready"
}

# Create K3d cluster
create_k3d_cluster() {
    log_step "Creating K3d cluster..."
    
    # Create cluster with port mappings for ArgoCD and application
    k3d cluster create iot-cluster \
        --port "8080:80@loadbalancer" \
        --port "8888:8888@loadbalancer" \
        --port "8443:443@loadbalancer" \
        --agents 2
    
    # Wait for cluster to be ready
    log_info "Waiting for cluster to be ready..."
    kubectl wait --for=condition=Ready nodes --all --timeout=300s
    
    log_success "K3d cluster created"
}

# Create namespaces
create_namespaces() {
    log_step "Creating namespaces..."
    
    # Create argocd namespace
    kubectl create namespace argocd --dry-run=client -o yaml | kubectl apply -f -
    
    # Create dev namespace
    kubectl create namespace dev --dry-run=client -o yaml | kubectl apply -f -
    
    log_success "Namespaces created"
}

# Install ArgoCD
install_argocd() {
    log_step "Installing ArgoCD..."
    
    # Install ArgoCD
    kubectl apply -n argocd -f https://raw.githubusercontent.com/argoproj/argo-cd/stable/manifests/install.yaml
    
    # Wait for ArgoCD to be ready
    log_info "Waiting for ArgoCD to be ready..."
    kubectl wait --for=condition=available --timeout=300s deployment/argocd-server -n argocd
    
    # Patch ArgoCD server to use LoadBalancer
    kubectl patch svc argocd-server -n argocd -p '{"spec": {"type": "LoadBalancer"}}'
    
    log_success "ArgoCD installed"
}

# Get ArgoCD credentials
get_argocd_credentials() {
    log_step "Getting ArgoCD credentials..."
    
    # Wait for LoadBalancer IP
    log_info "Waiting for LoadBalancer IP..."
    for i in {1..30}; do
        ARGOCD_IP=$(kubectl get svc argocd-server -n argocd -o jsonpath='{.status.loadBalancer.ingress[0].ip}' 2>/dev/null || echo "")
        if [[ -n "$ARGOCD_IP" ]]; then
            break
        fi
        log_info "Waiting for LoadBalancer IP... (attempt $i/30)"
        sleep 10
    done
    
    if [[ -z "$ARGOCD_IP" ]]; then
        log_warning "LoadBalancer IP not available, using port-forward"
        ARGOCD_IP="localhost:8080"
    fi
    
    # Get admin password
    ARGOCD_PASSWORD=$(kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath="{.data.password}" | base64 -d)
    
    log_success "ArgoCD credentials:"
    echo "  URL: http://$ARGOCD_IP"
    echo "  Username: admin"
    echo "  Password: $ARGOCD_PASSWORD"
    
    # Save credentials for later use
    echo "ARGOCD_URL=localhost:8080" > /tmp/argocd-credentials
    echo "ARGOCD_USERNAME=admin" >> /tmp/argocd-credentials
    echo "ARGOCD_PASSWORD=$ARGOCD_PASSWORD" >> /tmp/argocd-credentials
}

# Deploy sample application
deploy_sample_application() {
    log_step "Deploying sample application..."
    
    # Create Wil's playground application in dev namespace (as specified in requirements)
    cat <<EOF | kubectl apply -f -
apiVersion: apps/v1
kind: Deployment
metadata:
  name: playground
  namespace: dev
  labels:
    app: playground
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
        image: wil42/playground:v1
        ports:
        - containerPort: 8888
        resources:
          requests:
            memory: "64Mi"
            cpu: "50m"
          limits:
            memory: "128Mi"
            cpu: "100m"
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
EOF

    # Wait for deployment
    kubectl wait --for=condition=available --timeout=300s deployment/playground -n dev
    
    log_success "Sample application deployed"
}

# Setup ArgoCD application
setup_argocd_application() {
    log_step "Setting up ArgoCD application..."
    
    # Create ArgoCD application (using the existing configuration from p3/confs)
    if [[ -f "p3/confs/argocd-app.yaml" ]]; then
        log_info "Using existing ArgoCD application configuration..."
        kubectl apply -f p3/confs/argocd-app.yaml
    else
        log_info "Creating ArgoCD application configuration..."
        # Create ArgoCD application with group member login in repository name
        cat <<EOF | kubectl apply -f -
apiVersion: argoproj.io/v1alpha1
kind: Application
metadata:
  name: agi-playground
  namespace: argocd
spec:
  project: default
  source:
    repoURL: https://github.com/oelbourki/oelbourki-iot-config
    targetRevision: HEAD
    path: ./k8s
  destination:
    server: https://kubernetes.default.svc
    namespace: dev
  syncPolicy:
    automated:
      prune: true
      selfHeal: true
    syncOptions:
    - CreateNamespace=true
EOF
    fi

    log_success "ArgoCD application configured"
}

# Test ArgoCD
test_argocd() {
    log_step "Testing ArgoCD..."
    
    # Check if ArgoCD is accessible
    if [[ -f "/tmp/argocd-credentials" ]]; then
        source /tmp/argocd-credentials
        
        # Test login using K3d port mapping (8080:80)
        log_info "Testing ArgoCD login..."
        if argocd login localhost:8080 --username $ARGOCD_USERNAME --password $ARGOCD_PASSWORD --insecure; then
            log_success "ArgoCD login successful"
        else
            log_warning "ArgoCD login failed - trying alternative approach"
            # Try using kubectl to get the service directly
            log_info "Checking ArgoCD service status..."
            kubectl get svc argocd-server -n argocd
        fi
        
        # List applications
        log_info "Listing ArgoCD applications..."
        argocd app list || log_warning "Failed to list applications"
    else
        log_warning "ArgoCD credentials not found"
    fi
}

# Show status
show_status() {
    log_step "Showing cluster status..."
    
    echo ""
    echo "=== NODES ==="
    kubectl get nodes -o wide
    
    echo ""
    echo "=== NAMESPACES ==="
    kubectl get namespaces
    
    echo ""
    echo "=== ARGOCD PODS ==="
    kubectl get pods -n argocd
    
    echo ""
    echo "=== DEV NAMESPACE PODS ==="
    kubectl get pods -n dev
    
    echo ""
    echo "=== ARGOCD SERVICES ==="
    kubectl get svc -n argocd
    
    echo ""
    echo "=== ARGOCD APPLICATIONS ==="
    kubectl get applications -n argocd || echo "No applications found"
    
    if [[ -f "/tmp/argocd-credentials" ]]; then
        echo ""
        echo "=== ARGOCD ACCESS ==="
        source /tmp/argocd-credentials
        echo "URL: $ARGOCD_URL"
        echo "Username: $ARGOCD_USERNAME"
        echo "Password: $ARGOCD_PASSWORD"
    fi
}

# Main function
main() {
    echo -e "${BLUE}"
    echo "╔══════════════════════════════════════════════════════════════╗"
    echo "║     Part 3 - K3d and ArgoCD Setup (GCP VM)                 ║"
    echo "║                                                              ║"
    echo "║  This script:                                                ║"
    echo "║  1. Creates K3d cluster with port mappings                  ║"
    echo "║  2. Installs and configures ArgoCD                         ║"
    echo "║  3. Deploys applications with GitOps                        ║"
    echo "╚══════════════════════════════════════════════════════════════╝"
    echo -e "${NC}"
    
    log_info "Starting Part 3 setup..."
    
    # Run all setup steps
    check_environment
    check_privileges
    setup_virtualization
    create_k3d_cluster
    create_namespaces
    install_argocd
    get_argocd_credentials
    deploy_sample_application
    setup_argocd_application
    test_argocd
    show_status
    
    echo -e "\n${GREEN}🎉 Part 3 setup completed successfully!${NC}"
    echo -e "\n${YELLOW}📋 What was done:${NC}"
    echo "✅ K3d cluster created with port mappings"
    echo "✅ ArgoCD installed and configured"
    echo "✅ Namespaces created (argocd, dev)"
    echo "✅ Wil's playground application deployed (v1)"
    echo "✅ ArgoCD application configured with GitHub repository"
    echo ""
    echo "${BLUE}📚 Access Information:${NC}"
    echo "• ArgoCD UI: http://localhost:8080"
    echo "• Application: http://localhost:8888"
    echo "• Check pods: kubectl get pods -n dev"
    echo "• Check namespaces: kubectl get ns"
    echo ""
    echo "${BLUE}📚 Next steps:${NC}"
    echo "• Run evaluation: ./scripts/evaluate_p3.sh"
    echo "• Test version switching: Update GitHub repository (v1 -> v2)"
    echo "• Watch ArgoCD automatically sync changes"
    echo ""
    echo "${GREEN}🚀 Part 3 is ready for evaluation!${NC}"
}

# Run main function
main "$@"







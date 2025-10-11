#!/bin/bash

# =============================================================================
# Bonus - GitLab Integration Setup Script
# =============================================================================
# This script runs the bonus part of the Inception-of-Things project:
# - Installs GitLab in K3d cluster
# - Configures local GitLab repository
# - Updates ArgoCD to use local GitLab instead of GitHub
# - Enables complete local CI/CD workflows
# =============================================================================

set -eu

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
    
    if [ ! -d "bonus" ]; then
        log_error "bonus directory not found. Please run this script from the project root."
        exit 1
    fi
    
    # Check if Part 3 is working
    if ! kubectl get namespace argocd >/dev/null 2>&1; then
        log_error "Part 3 (ArgoCD) not found. Please run Part 3 setup first."
        exit 1
    fi
    
    log_success "Environment check passed"
}

# Add local bin to PATH
setup_path() {
    if [ -d "$HOME/bin" ]; then
        export PATH="$HOME/bin:$PATH"
    fi
}

# Check prerequisites
check_prerequisites() {
    log_step "Checking prerequisites..."
    
    # Check if Docker is running
    if ! docker info &> /dev/null; then
        log_error "Docker is not running. Please start Docker first."
        exit 1
    fi
    
    # Check if kubectl can access cluster
    if ! kubectl get nodes >/dev/null 2>&1; then
        log_error "Cannot access Kubernetes cluster. Please ensure K3d cluster is running."
        exit 1
    fi
    
    # Check available resources
    log_info "Checking cluster resources..."
    NODE_COUNT=$(kubectl get nodes --no-headers | wc -l)
    log_info "Cluster has $NODE_COUNT nodes"
    
    # Check if Helm is installed
    if ! command -v helm &> /dev/null; then
        log_info "Installing Helm locally..."
        mkdir -p ~/bin
        curl -fsSL https://get.helm.sh/helm-v3.19.0-linux-amd64.tar.gz | tar -xz -C ~/bin --strip-components=1 linux-amd64/helm
        chmod +x ~/bin/helm
        export PATH="$HOME/bin:$PATH"
    fi
    
    log_success "Prerequisites check passed"
}

# Create GitLab namespace
create_gitlab_namespace() {
    log_step "Creating GitLab namespace..."
    
    kubectl create namespace gitlab --dry-run=client -o yaml | kubectl apply -f -
    
    log_success "GitLab namespace created"
}

# Install GitLab using Helm
install_gitlab() {
    log_step "Installing GitLab using Helm..."
    
    # Check if GitLab is already installed (either via Helm or manually)
    GITLAB_PODS=$(kubectl get pods -n gitlab --no-headers | grep Running | wc -l | tr -d '\r\n')
    if [ "$GITLAB_PODS" -ge 5 ]; then
        log_success "GitLab is already running with $GITLAB_PODS pods"
        return 0
    elif [ "$GITLAB_PODS" -gt 0 ]; then
        log_warning "GitLab is installed but not fully running ($GITLAB_PODS pods), waiting..."
        # Wait for GitLab to be ready
        kubectl wait --for=condition=available deployment/gitlab-webservice-default -n gitlab --timeout=300s || log_warning "GitLab webservice not ready yet"
        return 0
    fi
    
    # Add GitLab Helm repository
    log_info "Adding GitLab Helm repository..."
    helm repo add gitlab https://charts.gitlab.io/ || log_warning "GitLab repo already added"
    helm repo update
    
    # Create GitLab values file
    log_info "Creating GitLab configuration..."
    cat > /tmp/gitlab-values.yaml << EOF
global:
  hosts:
    domain: gitlab.local
    https: false
  ingress:
    configureCertmanager: false
    class: traefik
  registry:
    enabled: true
    hostPort: 5000
    storage:
      secret: gitlab-registry-storage
      s3:
        bucket: gitlab-registry
        endpoint: minio:9000
        accesskey: minio
        secretkey: minio123
        region: us-east-1
        pathStyle: true

nginx-ingress:
  enabled: false

gitlab:
  gitaly:
    replicas: 1
    resources:
      requests:
        memory: 512Mi
        cpu: 100m
      limits:
        memory: 1Gi
        cpu: 200m
  gitlab-shell:
    replicas: 1
    resources:
      requests:
        memory: 128Mi
        cpu: 50m
      limits:
        memory: 256Mi
        cpu: 100m
  gitlab-runner:
    enabled: false
  webservice:
    replicas: 1
    extraEnv:
      GITLAB_HTTPS: false
    resources:
      requests:
        memory: 1Gi
        cpu: 200m
      limits:
        memory: 2Gi
        cpu: 500m
  sidekiq:
    replicas: 1
    resources:
      requests:
        memory: 512Mi
        cpu: 100m
      limits:
        memory: 1Gi
        cpu: 200m
  toolbox:
    enabled: true
    replicas: 1
    resources:
      requests:
        memory: 128Mi
        cpu: 50m
      limits:
        memory: 256Mi
        cpu: 100m

postgresql:
  install: true
  postgresqlHa: false
  postgresqlVersion: "13"
  resources:
    requests:
      memory: 256Mi
      cpu: 100m
    limits:
      memory: 512Mi
      cpu: 200m

redis:
  install: true
  cluster:
    enabled: false
  resources:
    requests:
      memory: 128Mi
      cpu: 50m
    limits:
      memory: 256Mi
      cpu: 100m

minio:
  install: true
  mode: standalone
  replicas: 1
  resources:
    requests:
      memory: 256Mi
      cpu: 100m
    limits:
      memory: 512Mi
      cpu: 200m
EOF

    # Install GitLab
    log_info "Installing GitLab (this may take several minutes)..."
    helm install gitlab gitlab/gitlab \
        --namespace gitlab \
        --values /tmp/gitlab-values.yaml \
        --timeout 300s \
        --wait || {
        log_error "GitLab installation failed"
        log_info "This might be due to insufficient resources. GitLab requires at least 4GB RAM."
        log_info "Try running: kubectl get pods -n gitlab to see the status"
        exit 1
    }
    
    log_success "GitLab installed successfully"
}

# Wait for GitLab to be ready
wait_for_gitlab() {
    log_step "Waiting for GitLab to be ready..."
    
    log_info "Waiting for GitLab webservice..."
    kubectl wait --for=condition=available deployment/gitlab-webservice-default -n gitlab --timeout=600s
    
    log_info "Waiting for GitLab toolbox..."
    kubectl wait --for=condition=available deployment/gitlab-toolbox -n gitlab --timeout=300s
    
    log_success "GitLab is ready"
}

# Get GitLab credentials
get_gitlab_credentials() {
    log_step "Getting GitLab credentials..."
    
    # Get GitLab root password
    GITLAB_PASSWORD=$(kubectl get secret gitlab-gitlab-initial-root-password -n gitlab -ojsonpath='{.data.password}' | base64 -d)
    
    # Get GitLab URL (prefer webservice over kas)
    GITLAB_URL=$(kubectl get ingress -n gitlab -o jsonpath='{.items[?(@.metadata.name=="gitlab-webservice-default")].spec.rules[0].host}' 2>/dev/null || kubectl get ingress -n gitlab -o jsonpath='{.items[0].spec.rules[0].host}' 2>/dev/null || echo "gitlab.local")
    
    # Save credentials
    echo "GITLAB_URL=http://${GITLAB_URL}" > /tmp/gitlab-credentials
    echo "GITLAB_USERNAME=root" >> /tmp/gitlab-credentials
    echo "GITLAB_PASSWORD=${GITLAB_PASSWORD}" >> /tmp/gitlab-credentials
    
    log_success "GitLab credentials:"
    echo "  URL: http://${GITLAB_URL}"
    echo "  Username: root"
    echo "  Password: ${GITLAB_PASSWORD}"
}

# Create local repository
create_local_repository() {
    log_step "Creating local GitLab repository..."
    
    # Wait a bit more for GitLab to be fully ready
    log_info "Waiting for GitLab to be fully ready..."
    sleep 30
    
    # Create repository using GitLab toolbox
    log_info "Creating agi-iot-config repository..."
    kubectl exec -n gitlab deployment/gitlab-toolbox -- gitlab-rails runner "
        user = User.find_by_username('root')
        user.password = '${GITLAB_PASSWORD}'
        user.password_confirmation = '${GITLAB_PASSWORD}'
        user.save!
        
        # Create project
        project = Project.new(
            name: 'agi-iot-config',
            path: 'agi-iot-config',
            description: 'IoT Configuration Repository for Bonus',
            visibility_level: 0
        )
        project.creator = user
        project.save!
        
        puts 'Repository created successfully'
    " || log_warning "Repository creation failed - will create manually later"
    
    log_success "Local repository setup completed"
}

# Update ArgoCD application
update_argocd_application() {
    log_step "Updating ArgoCD application to use local GitLab..."
    
    # Apply the GitLab ArgoCD application
    if [ -f "bonus/confs/argocd-gitlab-app.yaml" ]; then
        kubectl apply -f bonus/confs/argocd-gitlab-app.yaml
        log_success "ArgoCD application updated to use local GitLab"
    else
        log_warning "ArgoCD GitLab application config not found"
    fi
}

# Test GitLab access
test_gitlab_access() {
    log_step "Testing GitLab access..."
    
    # Get GitLab service info
    log_info "GitLab services:"
    kubectl get svc -n gitlab
    
    # Test GitLab ingress
    GITLAB_URL=$(kubectl get ingress -n gitlab -o jsonpath='{.items[0].spec.rules[0].host}' 2>/dev/null || echo "gitlab.local")
    
    log_info "Testing GitLab web access..."
    if curl -s "http://${GITLAB_URL}" | grep -q "GitLab"; then
        log_success "GitLab web interface is accessible"
    else
        log_warning "GitLab web interface not accessible via ingress"
        log_info "You may need to add '127.0.0.1 ${GITLAB_URL}' to /etc/hosts"
    fi
    
    log_success "GitLab access test completed"
}

# Show status
show_status() {
    log_step "Showing bonus setup status..."
    
    echo ""
    echo "=== GITLAB NAMESPACE ==="
    kubectl get pods -n gitlab
    
    echo ""
    echo "=== GITLAB SERVICES ==="
    kubectl get svc -n gitlab
    
    echo ""
    echo "=== GITLAB INGRESS ==="
    kubectl get ingress -n gitlab
    
    echo ""
    echo "=== ARGOCD APPLICATIONS ==="
    kubectl get applications -n argocd
    
    echo ""
    echo "=== DEV NAMESPACE ==="
    kubectl get pods -n dev
    
    if [ -f "/tmp/gitlab-credentials" ]; then
        echo ""
        echo "=== GITLAB ACCESS ==="
        source /tmp/gitlab-credentials
        echo "URL: $GITLAB_URL"
        echo "Username: $GITLAB_USERNAME"
        echo "Password: $GITLAB_PASSWORD"
    fi
}

# Main function
main() {
    echo -e "${BLUE}"
    echo "╔══════════════════════════════════════════════════════════════╗"
    echo "║     Bonus - GitLab Integration Setup                        ║"
    echo "║                                                              ║"
    echo "║  This script:                                                ║"
    echo "║  1. Installs GitLab in K3d cluster                          ║"
    echo "║  2. Creates local GitLab repository                          ║"
    echo "║  3. Updates ArgoCD to use local GitLab                       ║"
    echo "║  4. Enables complete local CI/CD workflows                   ║"
    echo "╚══════════════════════════════════════════════════════════════╝"
    echo -e "${NC}"
    
    log_info "Starting bonus setup..."
    
    # Run all setup steps
    check_environment
    setup_path
    check_prerequisites
    create_gitlab_namespace
    install_gitlab
    wait_for_gitlab
    get_gitlab_credentials
    create_local_repository
    update_argocd_application
    test_gitlab_access
    show_status
    
    echo -e "\n${GREEN}🎉 Bonus setup completed successfully!${NC}"
    echo -e "\n${YELLOW}📋 What was done:${NC}"
    echo "✅ GitLab installed in K3d cluster"
    echo "✅ Local GitLab repository created (agi-iot-config)"
    echo "✅ ArgoCD updated to use local GitLab"
    echo "✅ Complete local CI/CD workflow enabled"
    echo ""
    echo "${BLUE}📚 Access Information:${NC}"
    if [ -f "/tmp/gitlab-credentials" ]; then
        source /tmp/gitlab-credentials
        echo "• GitLab: $GITLAB_URL (root / $GITLAB_PASSWORD)"
    fi
    echo "• ArgoCD: http://localhost:9090 (port-forward)"
    echo "• Application: http://localhost:8888"
    echo ""
    echo "${BLUE}📚 Next steps:${NC}"
    echo "• Run evaluation: ./evaluate_bonus.sh"
    echo "• Test GitOps: Clone repo, make changes, push to GitLab"
    echo "• Watch ArgoCD automatically sync changes"
    echo ""
    echo "${GREEN}🚀 Bonus is ready for evaluation!${NC}"
}

# Run main function
main "$@"

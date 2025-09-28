#!/usr/bin/env bash
set -euxo pipefail

echo "🚀 Setting up GitLab in K3d cluster..."

# Create GitLab namespace
echo "📁 Creating GitLab namespace..."
kubectl create namespace gitlab --dry-run=client -o yaml | kubectl apply -f -

# Install GitLab using Helm
echo "📦 Installing GitLab using Helm..."

# Add GitLab Helm repository
helm repo add gitlab https://charts.gitlab.io/
helm repo update

# Create GitLab values file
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

certmanager:
  install: false

nginx-ingress:
  enabled: false

gitlab:
  gitaly:
    replicas: 1
  gitlab-shell:
    replicas: 1
  gitlab-runner:
    enabled: false
  webservice:
    replicas: 1
    extraEnv:
      GITLAB_HTTPS: false
  sidekiq:
    replicas: 1
  task-runner:
    replicas: 1
  toolbox:
    enabled: true
    replicas: 1

postgresql:
  install: true
  postgresqlHa: false
  postgresqlVersion: "13"

redis:
  install: true
  cluster:
    enabled: false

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

nginx-ingress:
  enabled: false

EOF

# Install GitLab
echo "🔧 Installing GitLab..."
helm install gitlab gitlab/gitlab \
  --namespace gitlab \
  --values /tmp/gitlab-values.yaml \
  --timeout 600s \
  --wait

# Wait for GitLab to be ready
echo "⏳ Waiting for GitLab to be ready..."
kubectl wait --for=condition=available deployment/gitlab-webservice-default -n gitlab --timeout=600s

# Get GitLab root password
echo "🔑 Getting GitLab root password..."
GITLAB_PASSWORD=$(kubectl get secret gitlab-gitlab-initial-root-password -n gitlab -ojsonpath='{.data.password}' | base64 -d)
echo "GitLab root password: ${GITLAB_PASSWORD}"

# Save password to file
echo "${GITLAB_PASSWORD}" > /tmp/gitlab-password.txt
echo "GitLab password saved to /tmp/gitlab-password.txt"

# Get GitLab URL
GITLAB_URL=$(kubectl get ingress -n gitlab -o jsonpath='{.items[0].spec.rules[0].host}')
echo "GitLab URL: http://${GITLAB_URL}"

# Create local repository
echo "📁 Setting up local repository..."
kubectl exec -n gitlab deployment/gitlab-toolbox -- gitlab-rails runner "
  user = User.find_by_username('root')
  user.password = '${GITLAB_PASSWORD}'
  user.password_confirmation = '${GITLAB_PASSWORD}'
  user.save!
  
  # Create project
  project = Project.new(
    name: 'agi-iot-config',
    path: 'agi-iot-config',
    description: 'IoT Configuration Repository',
    visibility_level: 0
  )
  project.creator = user
  project.save!
  
  puts 'Repository created successfully'
"

echo "✅ GitLab setup completed!"
echo ""
echo "📖 GitLab Information:"
echo "URL: http://${GITLAB_URL}"
echo "Username: root"
echo "Password: ${GITLAB_PASSWORD}"
echo ""
echo "📖 Next steps:"
echo "1. Access GitLab at http://${GITLAB_URL}"
echo "2. Login with root / ${GITLAB_PASSWORD}"
echo "3. Clone the agi-iot-config repository"
echo "4. Update Argo CD to use local GitLab repository"

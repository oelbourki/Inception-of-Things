# gitlab.sh Documentation

## Purpose

The `gitlab.sh` script installs and configures GitLab in the Kubernetes cluster. It deploys GitLab as a self-hosted Git repository and CI/CD platform, retrieves admin credentials, and sets up Ingress for external access.

## Overview

This script:
1. Creates GitLab namespace
2. Deploys GitLab with persistent storage
3. Waits for GitLab to be ready (up to 10 minutes)
4. Configures Ingress for access
5. Retrieves and saves admin password
6. Verifies GitLab service is responding

## Key Features

- **Persistent Storage**: Uses PersistentVolumeClaim for data
- **Long Timeout**: 600 seconds for GitLab startup
- **HTTP Check**: Verifies service responds (302 or 200)
- **Password Extraction**: Retrieves root password from pod
- **Password Storage**: Saves to `.gitlab_password` file

## Script Structure

### Configuration

```bash
GITLAB_NAMESPACE=${GITLAB_NAMESPACE:-gitlab}
```

Default namespace: `gitlab` (overridable via environment).

### Error Handling

```bash
handle_error() {
    log_error "Script failed at line $1"
    exit 1
}
trap 'handle_error $LINENO' ERR
```

Robust error handling with line number reporting.

## Operations

### 1. Create Namespace

```bash
kubectl apply -f ./manifests/gitlab/namespace.yaml
```

Creates `gitlab` namespace for GitLab resources.

### 2. Install GitLab Resources

```bash
kubectl apply -n "$GITLAB_NAMESPACE" -f ./manifests/gitlab/volume.yaml
kubectl apply -n "$GITLAB_NAMESPACE" -f ./manifests/gitlab/deployment.yaml
kubectl apply -n "$GITLAB_NAMESPACE" -f ./manifests/gitlab/service.yaml
```

**Order**:
1. **Volume** (PersistentVolumeClaim) - Must exist before Deployment
2. **Deployment** - GitLab pod with volume mount
3. **Service** - ClusterIP service to expose GitLab

**Why this order?**
- Volume must exist for Deployment to mount it
- Service can be created anytime but typically after Deployment

### 3. Wait for GitLab Pod

```bash
timeout=600  # 10 minutes
expected_pods=1

while [ $elapsed -lt $timeout ]; do
    running_pods=$(kubectl get pods -n "$GITLAB_NAMESPACE" \
        --field-selector=status.phase=Running | grep -c "gitlab" || echo "0")
    
    if [ "$running_pods" -eq "$expected_pods" ]; then
        break
    fi
    
    sleep 10
    elapsed=$((elapsed + 10))
done
```

**Timeout**: 600 seconds (10 minutes)
- GitLab is resource-intensive
- Startup includes database initialization
- Container image is large (~2GB)

**Poll interval**: 10 seconds
- Reasonable for slow startup
- Not too aggressive

**Progress messages**:
```
Waiting for GitLab pod... (0/1) - 0s
Waiting for GitLab pod... (0/1) - 10s
...
GitLab pod is running (1/1)
```

### 4. Configure Ingress

```bash
kubectl apply -n "$GITLAB_NAMESPACE" -f ./manifests/gitlab/ingress.yaml
```

**Applied after pod is running** to ensure service exists.

**Ingress path**: `/gitlab`
- Accessible at `http://localhost/gitlab`
- Path-based routing alongside ArgoCD

### 5. Wait for GitLab Service

```bash
timeout=300  # 5 minutes

while [ $elapsed -lt $timeout ]; do
    response=$(curl -s -o /dev/null -w "%{http_code}" \
        http://localhost/gitlab/ 2>/dev/null || echo "000")
    
    if [ "$response" = "302" ] || [ "$response" = "200" ]; then
        break
    fi
    
    sleep 5
done
```

**Checks**: HTTP response code
- **302**: Redirect to login (GitLab ready)
- **200**: OK (GitLab ready)
- **000**: Connection refused (not ready)

**Why check HTTP?**
- Pod running ≠ Service ready
- GitLab needs time to initialize
- Database must be ready
- Web server must start

**Timeout**: 300 seconds (5 minutes)
- Additional time for service initialization
- After pod is already running

### 6. Retrieve Admin Password

```bash
gitlab_pod=$(kubectl get pods -n "$GITLAB_NAMESPACE" \
    -l app=gitlab -o jsonpath='{.items[0].metadata.name}')

password=$(kubectl exec -n "$GITLAB_NAMESPACE" "$gitlab_pod" \
    -- cat /etc/gitlab/initial_root_password | awk '/Password:/ {print $2}')

echo "$password" > .gitlab_password
```

**Process**:
1. Get GitLab pod name by label `app=gitlab`
2. Exec into pod
3. Read `/etc/gitlab/initial_root_password` file
4. Extract password with awk
5. Save to `.gitlab_password` file

**Password file format**:
```
# WARNING: This value is valid only in the following conditions
#          1. If provided manually (either via `GITLAB_ROOT_PASSWORD` environment variable or via `gitlab_root_password` setting in `gitlab.rb`, it was provided before database was seeded for the first time (usually, the first reconfigure run).
#          2. Password hasn't been changed manually, either via UI or via command line.
#
#          If the password shown here doesn't work, you must reset the admin password following https://docs.gitlab.com/ee/security/reset_user_password.html#reset-your-root-password.

Password: <random-password-here>

# NOTE: This file will be automatically deleted in the first reconfigure run after 24 hours.
```

**Extraction**: `awk '/Password:/ {print $2}'` gets the password value.

### 7. Display Access Information

```bash
echo "=========================================="
echo "GitLab Access Information:"
echo "URL: http://localhost/gitlab"
echo "Username: root"
echo "Password: $password"
echo "=========================================="
```

Shows credentials for immediate use.

## GitLab Startup Timeline

```
t=0s:    Pod created
t=30s:   Container starting
t=60s:   GitLab initializing
t=120s:  Database seeding
t=180s:  Migrations running
t=240s:  Web server starting
t=300s:  GitLab ready (pod Running)
t=360s:  HTTP service responding (200/302)
t=420s:  Fully operational
```

**Total time**: 5-10 minutes typical
- Depends on resources
- First run slower (image pull)
- Subsequent runs faster

## Resource Requirements

### GitLab Pod

- **Memory**: ~1GB (can spike higher during startup)
- **CPU**: 1-2 cores recommended
- **Storage**: PersistentVolume (size defined in manifests)
- **Image Size**: ~2GB

### Persistent Storage

```yaml
# In volume.yaml
resources:
  requests:
    storage: 8Gi
```

Stores:
- Git repositories
- Database
- Uploads
- CI/CD artifacts

## Troubleshooting

### Pod Not Starting

```bash
# Check pod status
kubectl get pods -n gitlab

# Describe pod for events
kubectl describe pod <gitlab-pod> -n gitlab

# Check logs
kubectl logs <gitlab-pod> -n gitlab

# Common issues:
# - Insufficient memory
# - PVC not bound
# - Image pull errors
```

### Timeout Waiting for Pod

```bash
# Check pod events
kubectl describe pod <gitlab-pod> -n gitlab

# Check if stuck in Pending
kubectl get pods -n gitlab

# Check PVC status
kubectl get pvc -n gitlab

# If PVC Pending:
kubectl describe pvc gitlab-pvc -n gitlab
```

### Service Not Responding (HTTP 000)

```bash
# Check pod logs
kubectl logs <gitlab-pod> -n gitlab --tail=50

# Check if GitLab process is running
kubectl exec -n gitlab <gitlab-pod> -- ps aux | grep gitlab

# Check Ingress
kubectl get ingress -n gitlab
kubectl describe ingress gitlab-ingress -n gitlab

# Test internal service
kubectl port-forward svc/gitlab-service -n gitlab 9999:80
curl http://localhost:9999
```

### Password Not Retrieved

```bash
# Check if password file exists in pod
kubectl exec -n gitlab <gitlab-pod> -- ls -la /etc/gitlab/

# Try reading directly
kubectl exec -n gitlab <gitlab-pod> -- cat /etc/gitlab/initial_root_password

# If file doesn't exist:
# - GitLab may have deleted it (after 24 hours)
# - Need to reset password manually
```

### GitLab Not Accessible via Ingress

```bash
# Check Ingress
kubectl get ingress -n gitlab

# Check if path is correct
kubectl describe ingress gitlab-ingress -n gitlab | grep Path

# Test without Ingress
kubectl port-forward svc/gitlab-service -n gitlab 8888:80
curl http://localhost:8888
```

## GitLab Configuration

### Default Settings

- **Username**: `root` (hardcoded)
- **Password**: Random (generated on first run)
- **Base URL**: `http://localhost/gitlab`
- **HTTP Port**: 80 (inside container)
- **Storage**: Persistent (survives pod restarts)

### Initial Setup

After accessing GitLab:
1. Login with root/<password>
2. Change password (recommended)
3. Create projects/groups
4. Add users (if needed)
5. Configure CI/CD runners (if needed)

## Security Considerations

### Password Storage

```bash
echo "$password" > .gitlab_password
```

**Security**:
- Plaintext file
- Should be in `.gitignore`
- Only readable by owner
- Not suitable for production

**Better approach** (production):
- Store in Kubernetes Secret
- Use secret management tools (Vault)
- Rotate passwords regularly

### Admin Access

- Default `root` user has full admin
- Change password immediately
- Create separate admin users
- Disable root login in production

### Network Exposure

- ClusterIP service (internal only)
- Ingress for external access
- Consider adding authentication proxy
- Use TLS in production

## Best Practices

1. **Monitor startup**: Watch logs during first install
2. **Verify storage**: Ensure PVC is bound before starting
3. **Check resources**: Ensure cluster has enough memory
4. **Save password**: Back up `.gitlab_password` file
5. **Test access**: Verify HTTP response before declaring success
6. **Use TLS**: Add HTTPS in production
7. **Configure backup**: Set up GitLab backup strategy

## Integration with CI/CD

### GitLab in Pipeline

```
Developer → GitLab (git push) → GitLab CI → Docker Registry
                    ↓
          (CI updates manifests)
                    ↓
          ArgoCD (syncs) → Kubernetes
```

**GitLab's role**:
- Git repository hosting
- CI/CD pipeline execution
- Container registry
- Trigger ArgoCD sync

## Related Files

- `manifests/gitlab/namespace.yaml` - GitLab namespace
- `manifests/gitlab/volume.yaml` - PersistentVolumeClaim
- `manifests/gitlab/deployment.yaml` - GitLab deployment
- `manifests/gitlab/service.yaml` - ClusterIP service
- `manifests/gitlab/ingress.yaml` - Ingress configuration
- `.gitlab_password` - Generated password file
- `Makefile` - Calls this script via `make up`

## References

- [GitLab Docker Images](https://docs.gitlab.com/ee/install/docker.html)
- [GitLab on Kubernetes](https://docs.gitlab.com/charts/)
- [GitLab Configuration](https://docs.gitlab.com/omnibus/settings/configuration.html)
- [Reset GitLab Password](https://docs.gitlab.com/ee/security/reset_user_password.html)


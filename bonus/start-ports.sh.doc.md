# start-ports.sh Documentation

## Purpose

The `start-ports.sh` script automates port forwarding for all services in the Bonus CI/CD pipeline. It creates background `kubectl port-forward` processes to make GitLab, ArgoCD, and applications accessible on the host machine.

## Overview

This script:
- Starts port forwarding for 4+ services
- Kills existing forwards before starting new ones
- Verifies each forward is working
- Provides clear access URLs
- Runs forwards as background processes

## Why Port Forwarding?

### The Problem

In K3D, services have ClusterIP addresses only accessible within the cluster:
- GitLab: `10.43.x.x:80`
- ArgoCD: `10.43.y.y:443`
- Apps: `10.43.z.z:80`

These IPs are **not accessible** from the host machine.

### The Solution

`kubectl port-forward` creates tunnels:
```
localhost:8081 → GitLab Service (10.43.x.x:80)
localhost:8080 → ArgoCD Service (10.43.y.y:443)
localhost:8082 → Playground (10.43.z.z:80)
localhost:8084 → Simple Game (10.43.w.w:80)
```

Now accessible from host browser/CLI.

### Alternatives

**LoadBalancer** (Production):
```yaml
spec:
  type: LoadBalancer  # Cloud provider assigns external IP
```

**NodePort** (Development):
```yaml
spec:
  type: NodePort  # Exposes on each node's IP
```

**Ingress** (Production):
```yaml
kind: Ingress  # HTTP(S) routing
```

**Port Forward** (Local K3D):
- ✓ Simple
- ✓ Works anywhere
- ✓ No configuration needed
- ✗ Manual process management
- ✗ Not for production

## Script Structure

### Header

```bash
#!/bin/bash
set -e
```

- `set -e`: Exit on error
- Ensures all forwards start or script fails

### Colors

```bash
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'
```

For colored output in terminal.

### start_port_forward Function

```bash
start_port_forward() {
    local service=$1        # Service name
    local namespace=$2      # Kubernetes namespace
    local local_port=$3     # Host port
    local target_port=$4    # Service port
    local name=$5           # Display name
    
    # Implementation...
}
```

**Parameters**:
- `service`: K8s service name (e.g., `gitlab-service`)
- `namespace`: K8s namespace (e.g., `gitlab`)
- `local_port`: Port on localhost (e.g., `8081`)
- `target_port`: Port on service (e.g., `80`)
- `name`: Human-readable name (e.g., `GitLab`)

## How It Works

### Step 1: Kill Existing Forwards

```bash
pkill -f "kubectl port-forward.*${service}" || true
sleep 1
```

**Purpose**: Prevent port conflicts
- Finds processes matching the service
- Kills them
- Waits 1 second for cleanup

### Step 2: Start New Forward

```bash
kubectl port-forward svc/${service} -n ${namespace} \
  ${local_port}:${target_port} > /dev/null 2>&1 &
```

**Command breakdown**:
- `kubectl port-forward`: Start forwarding
- `svc/${service}`: Target service
- `-n ${namespace}`: In this namespace
- `${local_port}:${target_port}`: Port mapping
- `> /dev/null 2>&1`: Suppress output
- `&`: Run in background

**Example**:
```bash
kubectl port-forward svc/gitlab-service -n gitlab 8081:80 &
```

### Step 3: Verify

```bash
sleep 2
if curl -s -I http://localhost:${local_port} > /dev/null 2>&1; then
    echo "✅ ${name} port forwarding started on port ${local_port}"
else
    echo "⚠️  ${name} port forwarding started (may need a moment)"
fi
```

**Verification**:
- Waits 2 seconds for forward to establish
- Tries HTTP request to localhost
- Shows success or warning

## Port Mappings

### GitLab

```bash
start_port_forward "gitlab-service" "gitlab" "8081" "80" "GitLab"
```

**Mapping**: `localhost:8081` → `gitlab-service.gitlab:80`

**Access**: http://localhost:8081/gitlab

### ArgoCD

```bash
start_port_forward "argocd-server" "argocd" "8080" "443" "ArgoCD"
```

**Mapping**: `localhost:8080` → `argocd-server.argocd:443`

**Access**: https://localhost:8080 (HTTPS)

**Note**: ArgoCD uses HTTPS internally

### Playground App

```bash
start_port_forward "playground" "dev" "8082" "80" "Playground App"
```

**Mapping**: `localhost:8082` → `playground.dev:80`

**Access**: http://localhost:8082

### Simple Game

```bash
start_port_forward "simple-game-service" "simple-game" "8084" "80" "Simple Game"
```

**Mapping**: `localhost:8084` → `simple-game-service.simple-game:80`

**Access**: http://localhost:8084

## Usage

### Start All Forwards

```bash
./start-ports.sh
```

**Output**:
```
🚀 Starting Port Forwarding for 42 IOT Bonus
==============================================

[INFO] Starting GitLab port forwarding...
✅ GitLab port forwarding started on port 8081

[INFO] Starting ArgoCD port forwarding...
✅ ArgoCD port forwarding started on port 8080

[INFO] Starting Playground App port forwarding...
✅ Playground App port forwarding started on port 8082

[INFO] Starting Simple Game port forwarding...
✅ Simple Game port forwarding started on port 8084

🎉 All port forwarding started!

Access URLs:
  GitLab:      http://localhost:8081/gitlab
  ArgoCD:      https://localhost:8080
  Playground:  http://localhost:8082
  Simple Game: http://localhost:8084

To stop all port forwarding, run: pkill -f 'kubectl port-forward'
```

### Via Makefile

```bash
# Start
make start-ports

# Stop
make stop-ports
```

Makefile target calls this script.

## Verify Port Forwards

### Check Running Processes

```bash
ps aux | grep "kubectl port-forward"
```

**Output**:
```
user  12345  kubectl port-forward svc/gitlab-service -n gitlab 8081:80
user  12346  kubectl port-forward svc/argocd-server -n argocd 8080:443
user  12347  kubectl port-forward svc/playground -n dev 8082:80
user  12348  kubectl port-forward svc/simple-game-service -n simple-game 8084:80
```

### Check Port Usage

```bash
lsof -i :8081
lsof -i :8080
lsof -i :8082
lsof -i :8084
```

Shows which process is using each port.

### Test Connectivity

```bash
# Test each service
curl -I http://localhost:8081/gitlab
curl -Ik https://localhost:8080
curl -I http://localhost:8082
curl -I http://localhost:8084
```

Should return HTTP responses (200, 302, etc.).

## Stop Port Forwards

### Stop All

```bash
pkill -f "kubectl port-forward"
```

Kills all kubectl port-forward processes.

### Stop Specific

```bash
# Find PID
ps aux | grep "kubectl port-forward.*gitlab"
# Example: user  12345  ...

# Kill by PID
kill 12345
```

### Via Makefile

```bash
make stop-ports
```

Equivalent to `pkill -f "kubectl port-forward"`.

## Troubleshooting

### Port Already in Use

**Symptom**:
```
bind: address already in use
```

**Solution**:
```bash
# Find what's using the port
lsof -i :8081

# Kill the process
kill <PID>

# Or use the script (it kills existing)
./start-ports.sh
```

### Forward Stops Working

**Symptom**: Can't access service, was working before

**Causes**:
- Pod restarted
- Service deleted/recreated
- Network issue

**Solution**:
```bash
# Restart all forwards
pkill -f "kubectl port-forward"
./start-ports.sh

# Or via Makefile
make stop-ports
make start-ports
```

### Service Not Ready

**Symptom**: Script shows warning instead of success

**Cause**: Service hasn't fully started yet

**Solution**:
```bash
# Wait a minute, try accessing service
curl http://localhost:8081/gitlab

# Check pod status
kubectl get pods -n gitlab

# Check logs
kubectl logs -n gitlab <pod-name>
```

### Can't Connect After Start

**Symptom**: Port forward started, but can't connect

**Check**:
```bash
# Verify forward is running
ps aux | grep "kubectl port-forward.*8081"

# Try with curl
curl -v http://localhost:8081/gitlab

# Check service exists
kubectl get svc gitlab-service -n gitlab

# Check endpoints
kubectl get endpoints gitlab-service -n gitlab
```

## Best Practices

1. **Always kill existing forwards first** (script does this)
2. **Run in background** with `&` to continue using terminal
3. **Verify connectivity** after starting
4. **Stop cleanly** before shutting down cluster
5. **Restart forwards** after cluster restarts
6. **Use consistent ports** to avoid confusion

## Customization

### Add New Service

Edit `start-ports.sh`:

```bash
# Add new forward
start_port_forward "my-service" "my-namespace" "8085" "80" "My Service"
```

Add to URLs section:
```bash
echo "  My Service:  http://localhost:8085"
```

### Change Ports

Edit the script:

```bash
# Change from 8081 to 9091
start_port_forward "gitlab-service" "gitlab" "9091" "80" "GitLab"
```

Update access instructions:
```bash
echo "  GitLab:      http://localhost:9091/gitlab"
```

### Non-Background Mode

For debugging, remove `&`:

```bash
kubectl port-forward svc/gitlab-service -n gitlab 8081:80
# No & at the end - runs in foreground
```

Shows all output, blocks terminal.

## Security Considerations

### Localhost Only

Port forwards bind to `localhost` by default:
- Only accessible from the host machine
- Not accessible from network
- Safe for local development

### Expose to Network

```bash
kubectl port-forward --address 0.0.0.0 svc/gitlab-service -n gitlab 8081:80
```

**Warning**: Exposes to all network interfaces
- Anyone on your network can access
- No authentication added
- Use with caution

### Production

**Don't use port forwarding in production**:
- Use Ingress with TLS
- Implement authentication
- Use NetworkPolicies
- Configure firewall rules

## Performance

Port forwarding is **efficient**:
- Low overhead
- Direct connection to pod
- No significant latency
- Suitable for development

For production, use proper load balancers.

## Integration with Makefile

### Automatic Start

```makefile
up: check-env
	# ... setup ...
	@$(MAKE) start-ports
```

After `make up`, forwards start automatically.

### Manual Control

```makefile
start-ports:
	./start-ports.sh

stop-ports:
	pkill -f "kubectl port-forward" || true
```

Provides convenient targets.

## References

- [kubectl port-forward](https://kubernetes.io/docs/reference/kubectl/generated/kubectl_port-forward/)
- [Accessing Services](https://kubernetes.io/docs/tasks/access-application-cluster/port-forward-access-application-cluster/)
- [K3D Port Mapping](https://k3d.io/v5.0.0/usage/exposing_services/)


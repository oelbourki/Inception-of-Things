# Makefile Documentation (P2)

## Purpose

The P2 `Makefile` provides convenient commands for managing a single-node K3s cluster with deployed applications. It extends P1's Makefile with application-specific commands like `status` showing deployed apps and `logs` for viewing application output.

## Overview

This Makefile simplifies application deployment and monitoring by wrapping Vagrant and kubectl commands with user-friendly targets.

## Key Differences from P1

| Feature | P1 Makefile | P2 Makefile |
|---------|-------------|-------------|
| **Targets** | Basic cluster mgmt | + Application mgmt |
| **Status** | Shows VMs | + Shows apps, services, ingress |
| **Logs** | N/A | Shows application logs |
| **SSH Targets** | ssh-server, ssh-worker | ssh-server only |
| **Focus** | Infrastructure | Infrastructure + Apps |

## Variables

### Project Configuration

```makefile
NAME = p2
ENV_FILE = .env
```

### Default Values

```makefile
USERNAME ?= oel-bour
SERVER_IP ?= 192.168.56.110
VM_MEMORY ?= 1024
VM_CPUS ?= 2
```

**Note**: No `WORKER_IP` as P2 is single-node.

## Targets

### Setup Commands

#### make up

```bash
make up
```

**Purpose**: Start K3s cluster and automatically deploy all applications

**Actions**:
1. Runs `check-env` to validate prerequisites
2. Executes `vagrant up` (creates VM, installs K3s, deploys apps)
3. Displays success message with access URLs

**Output**:
```
[INFO] Starting K3s cluster and deploying applications...
[SUCCESS] Cluster and applications are ready!
Server: 192.168.56.110
Applications:
  - App1: http://app1.com or http://192.168.56.110
  - App2: http://app2.com or http://192.168.56.110
  - App3: http://app3.com or http://192.168.56.110
```

**What happens**:
- VM created and K3s installed
- Three ConfigMaps created from HTML files
- Three Deployments created (1, 3, 1 replicas)
- Three Services created (ClusterIP)
- One Ingress created (Traefik routing)
- Script waits for all deployments to be ready

#### make down

```bash
make down
```

**Purpose**: Stop and destroy the cluster

**Actions**:
- Executes `vagrant destroy -f`
- Removes all VM resources
- Destroys deployed applications

**Note**: Applications are stateless, so no data loss concerns

#### make clean

```bash
make clean
```

**Purpose**: Complete cleanup including shared files

**Actions**:
1. Calls `make down` to destroy VMs
2. Removes `shared/token` (if exists)
3. Removes `.vagrant/` metadata

**Use case**: Fresh start or disk space recovery

### Access Commands

#### make ssh-server

```bash
make ssh-server
```

**Purpose**: SSH into the server node

**Actions**:
- Executes `vagrant ssh $(USERNAME)S`
- Opens interactive shell

**Common uses**:
```bash
make ssh-server
# Inside VM:
kubectl get pods
kubectl describe ingress
kubectl logs app-one-deployment-xxx
```

### Status and Monitoring Commands

#### make status

```bash
make status
```

**Purpose**: Display comprehensive cluster and application status

**Output**:
```
Cluster Status:
Username: oel-bour
Server IP: 192.168.56.110

✓ Token file exists
✓ VMs are running

Application Status:
NAME                          READY   STATUS    RESTARTS   AGE
app-one-deployment-xxx        1/1     Running   0          5m
app-two-deployment-xxx        3/3     Running   0          5m
app-three-deployment-xxx      1/1     Running   0          5m

NAME                  TYPE        CLUSTER-IP      PORT(S)   AGE
app-one-service       ClusterIP   10.43.xx.xx     80/TCP    5m
app-two-service       ClusterIP   10.43.xx.xx     80/TCP    5m
app-three-service     ClusterIP   10.43.xx.xx     80/TCP    5m

NAME                  CLASS     HOSTS                   PORTS   AGE
apps-ingress          traefik   app1.com,app2.com,...   80      5m
```

**What it checks**:
- Configuration values
- Token file existence
- VM running state
- Pod status (via kubectl)
- Service status
- Ingress configuration

**Implementation**:
```makefile
@vagrant ssh $(USERNAME)S -c "kubectl get pods,svc,ingress" 2>/dev/null
```

#### make logs

```bash
make logs
```

**Purpose**: View logs from all three applications

**Output**:
```
[INFO] Fetching application logs...

# App One Logs (last 10 lines):
...

# App Two Logs (last 10 lines):
...

# App Three Logs (last 10 lines):
...
```

**Implementation**:
```makefile
@vagrant ssh $(USERNAME)S -c "kubectl logs -l app=app-one --tail=10"
@vagrant ssh $(USERNAME)S -c "kubectl logs -l app=app-two --tail=10"
@vagrant ssh $(USERNAME)S -c "kubectl logs -l app=app-three --tail=10"
```

**Uses label selectors** to fetch logs from all replicas of each app.

### Validation Commands

#### make check-env

```bash
make check-env
```

**Purpose**: Validate prerequisites

**Checks**:
1. Vagrant installed
2. VirtualBox installed

**Exit codes**:
- `0`: All checks passed
- `1`: Missing required tool

Same as P1.

### Utility Commands

#### make help

```bash
make help
```

**Purpose**: Display help menu

**Output**: ASCII art header + categorized command list

**Categories**:
- Setup: up, down, clean
- Access: ssh-server
- Status: status, logs, check-env
- Info: help

#### make all

```bash
make all
```

**Purpose**: Complete setup in one command

**Actions**:
1. Runs `check-env`
2. Displays header
3. Runs `make up`

#### print-header

```bash
make print-header
```

**Purpose**: Display project header

**Output**:
```
==================================================

       ██╗░█████╗░████████╗
       ██║██╔══██╗╚══██╔══╝
       ██║██║░░██║░░░██║░░░
       ██║██║░░██║░░░██║░░░
       ██║╚█████╔╝░░░██║░░░
       ╚═╝░╚════╝░░░░╚═╝░░░

======================> p2 <======================

Kubernetes Application Deployment
```

Uses ANSI escape codes for alignment and formatting.

## Usage Examples

### Standard Workflow

```bash
# Start everything
make up

# Check status
make status

# View logs
make logs

# Access specific app
curl -H "Host: app1.com" http://192.168.56.110

# SSH for debugging
make ssh-server

# Stop everything
make down
```

### Development Workflow

```bash
# Start cluster
make up

# Edit manifests/app1/index.html
# ...

# Restart to apply changes
make down
make up

# Verify changes
curl -H "Host: app1.com" http://192.168.56.110
```

### Troubleshooting Workflow

```bash
# Check overall status
make status

# Check detailed logs
make logs

# SSH for deep dive
make ssh-server

# Inside VM:
kubectl describe pod app-one-deployment-xxx
kubectl describe ingress apps-ingress
kubectl get events
```

## Advanced Features

### Application-Aware Status

Unlike P1, the status command shows Kubernetes resources:

```makefile
status:
	@if vagrant status | grep -q "running"; then \
		echo "Application Status:"; \
		vagrant ssh $(USERNAME)S -c "kubectl get pods,svc,ingress"; \
	fi
```

### Log Aggregation

The logs command uses label selectors:

```makefile
@vagrant ssh $(USERNAME)S -c "kubectl logs -l app=app-one --tail=10"
```

**Benefits**:
- Works with multiple replicas (app2 has 3)
- Filters by application
- Shows recent entries only (--tail=10)

### Error Handling

```makefile
2>/dev/null || echo "$(RED)✗ Cannot fetch logs$(RST)"
```

Gracefully handles:
- VM not running
- kubectl not available
- Connection failures

## Customization

### Add Custom Log Target

```makefile
.PHONY: logs-app1
logs-app1:
	@vagrant ssh $(USERNAME)S -c "kubectl logs -l app=app-one --tail=50"
```

### Add Port Forward Target

```makefile
.PHONY: forward
forward:
	@vagrant ssh $(USERNAME)S -c "kubectl port-forward svc/app-one-service 8080:80"
```

### Add Describe Target

```makefile
.PHONY: describe
describe:
	@vagrant ssh $(USERNAME)S -c "kubectl describe ingress apps-ingress"
```

## Phony Targets

```makefile
.PHONY: help all up down clean ssh-server status check-env print-header logs
```

Added `logs` compared to P1.

## Dependencies

- GNU Make (3.81+)
- Vagrant
- VirtualBox
- Bash shell

## Best Practices

1. **Use `make status` frequently** to monitor applications
2. **Check `make logs`** when troubleshooting
3. **Use `make clean`** to ensure fresh starts
4. **SSH only when needed** for detailed debugging
5. **Don't modify Makefile** - use `.env` for configuration

## Common Patterns

### Check Before Action

```bash
make status
# Verify everything is running
make logs
# Check for errors
```

### Quick Restart

```bash
make down && make up
```

### Status Loop

```bash
watch -n 5 make status
```

## Troubleshooting

### "Cannot check application status"

**Cause**: VM not running or kubectl issue

**Solution**:
```bash
make check-env
vagrant status
make ssh-server
# Inside: which kubectl
```

### "Cannot fetch logs"

**Cause**: Pods not running or labels incorrect

**Solution**:
```bash
make status  # Check pod status
make ssh-server
# Inside: kubectl get pods -l app=app-one
```

### No Output from `make status`

**Cause**: Vagrant not responding

**Solution**:
```bash
vagrant global-status
# Check for stale VMs
vagrant destroy -f
make up
```

## Related Files

- `Vagrantfile` - VM configuration
- `scripts/server.sh` - Deploys applications
- `.env` - Configuration variables
- `manifests/*` - Application definitions

## References

- [GNU Make Manual](https://www.gnu.org/software/make/manual/)
- [Vagrant CLI](https://www.vagrantup.com/docs/cli)
- [Kubectl Cheat Sheet](https://kubernetes.io/docs/reference/kubectl/cheatsheet/)
- [Kubernetes Labels and Selectors](https://kubernetes.io/docs/concepts/overview/working-with-objects/labels/)


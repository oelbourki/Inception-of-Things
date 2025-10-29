# Makefile Documentation (Bonus)

## Purpose

The Bonus `Makefile` orchestrates a complete CI/CD pipeline with GitLab, ArgoCD, and K3D. It extends P3's Makefile with GitLab management, port forwarding automation, and credential retrieval for multiple services.

## Key Additions Over P3

| Feature | P3 Makefile | Bonus Makefile |
|---------|-------------|----------------|
| **Services** | ArgoCD only | **+ GitLab** |
| **Credentials** | ArgoCD admin | **+ GitLab root** |
| **Port Forwarding** | Manual | **Automated (start-ports)** |
| **Status** | ArgoCD + App | **+ GitLab status** |
| **Logs** | ArgoCD + App | **+ GitLab logs** |
| **Targets** | 8 targets | **12+ targets** |
| **Complexity** | Medium | **High** |

## New Configuration Variables

```makefile
GITLAB_NAMESPACE ?= gitlab
GITLAB_URL ?= http://localhost/gitlab/
REPO_NAME ?= oelbourki
GITHUB_USERNAME ?= oelbourki
```

**New in Bonus**:
- `GITLAB_NAMESPACE`: GitLab installation namespace
- `GITLAB_URL`: GitLab access URL
- `REPO_NAME`, `GITHUB_USERNAME`: For Git operations

## New Targets

### make start-ports

```bash
make start-ports
```

**Purpose**: Start port forwarding for all services

**Actions**:
```makefile
./start-ports.sh
```

**Forwards**:
- Port 8081 → GitLab
- Port 8080 → ArgoCD
- Port 8082 → Playground app
- Port 8084 → Simple game

**When to use**:
- After `make up` completes
- When port forwards are stopped
- To restore access after system restart

### make stop-ports

```bash
make stop-ports
```

**Purpose**: Stop all port forwarding

**Actions**:
```makefile
pkill -f "kubectl port-forward" || true
```

Kills all `kubectl port-forward` processes.

### make up-no-sudo

```bash
make up-no-sudo
```

**Purpose**: Setup without prerequisites installation (no sudo)

**Use case**:
- Prerequisites already installed
- Testing/development
- macOS (no sudo needed)

**Actions**:
```makefile
./scripts/k3d.sh && ./scripts/argocd.sh && ./scripts/gitlab.sh && ./scripts/dev.sh
```

**Automatically calls**: `make start-ports` at the end

### make services-info

```bash
make services-info
```

**Purpose**: Display access information for all services

**Output**:
```
Service Access Information:

ArgoCD:
  URL: http://localhost/argocd
  Username: admin
  Password: <random-password>

GitLab:
  URL: http://localhost/gitlab
  Username: root
  Password: <random-password>

Development App:
  URL: http://localhost (via ArgoCD)
  Managed by: ArgoCD GitOps
```

**Implementation**:
- Retrieves ArgoCD password from secret
- Reads GitLab password from `.gitlab_password` file
- Shows access URLs for all services

## Enhanced Targets

### make up (Enhanced)

```bash
make up
```

**Additions**:
1. Installs prerequisites (includes Git now)
2. Runs `./scripts/gitlab.sh` (new)
3. Calls `make start-ports` automatically
4. Shows GitLab URL in output

**Complete flow**:
```makefile
prerequisities.sh → k3d.sh → argocd.sh → gitlab.sh → dev.sh → start-ports
```

**Output**:
```
[SUCCESS] Complete CI/CD pipeline is ready!
ArgoCD UI: http://localhost/argocd
GitLab: http://localhost/gitlab
Run 'make services-info' for credentials
```

### make status (Enhanced)

```bash
make status
```

**Additions**:
- Shows GitLab namespace in config
- Checks GitLab pods status
- Verifies GitLab is running

**Output includes**:
```
CI/CD Pipeline Status:
Username: oel-bour
Cluster: oel-bour
ArgoCD Namespace: argocd
GitLab Namespace: gitlab    ← New
Dev Namespace: dev

✓ K3D cluster is running

Cluster Status:
(nodes...)

ArgoCD Status:
(pods...)

GitLab Status:              ← New section
(pods...)

Dev App Status:
(pods...)
```

### make logs (Enhanced)

```bash
make logs
```

**Additions**:
- Fetches GitLab logs
- Shows logs from all three services

**Output**:
```
[INFO] Fetching application logs...

ArgoCD Logs:
(last 10 lines)

GitLab Logs:                ← New section
(last 10 lines)

Dev App Logs:
(last 10 lines)
```

### make clean (Enhanced)

```bash
make clean
```

**Additions**:
- Removes `.gitlab_password` file
- Removes temporary GitLab data
- Cleans up Git clones

**Actions**:
```makefile
rm -f .gitlab_password
rm -rf /tmp/$(REPO_NAME)
```

### make check-env (Enhanced)

```bash
make check-env
```

**Additions**:
- Checks for `git` installation

**Checks**:
- Docker ✓
- kubectl ✓
- k3d ✓
- curl ✓
- **git** ✓ (new)

## Port Forwarding Integration

### Automatic Start

```makefile
up: check-env
	# ... setup commands ...
	@$(MAKE) start-ports
```

After successful setup, automatically starts port forwarding.

### Manual Management

```bash
# Start forwarding
make start-ports

# Stop forwarding
make stop-ports

# Restart forwarding
make stop-ports
make start-ports
```

## Credential Management

### GitLab Password Storage

```makefile
# Stored in .gitlab_password file
@cat .gitlab_password 2>/dev/null
```

**Creation**: `gitlab.sh` script creates this file during setup

**Contents**: GitLab root password (plaintext)

**Security**: Local file, should be in `.gitignore`

### ArgoCD Password Retrieval

```makefile
kubectl -n argocd get secret argocd-initial-admin-secret \
  -o jsonpath="{.data.password}" | base64 -d
```

Same as P3, but integrated with `services-info` target.

## Usage Examples

### Complete Setup

```bash
# Initial setup
./setup.sh

# Start everything (full automation)
make up

# Automatically port forwards and shows URLs
# Get all credentials
make services-info

# Access services via browser
```

### Development Workflow

```bash
# Start pipeline
make up

# Check status
make status

# Access GitLab
# http://localhost:8081/gitlab

# Push code to GitLab
git push origin main

# Watch ArgoCD sync
# https://localhost:8080

# Check application logs
make logs
```

### Troubleshooting Workflow

```bash
# Full status check
make status

# Check logs from all services
make logs

# Get service credentials
make services-info

# Restart port forwarding
make stop-ports
make start-ports

# Nuclear option: full restart
make fclean
make up
```

## Platform-Specific Behavior

### Linux

```makefile
ifeq ($(UNAME_S),Linux)
    sudo ./scripts/prerequisities.sh && ...
```

**Installs**:
- Docker
- kubectl
- k3d
- curl
- git

**Requires sudo**.

### macOS

```makefile
else ifeq ($(UNAME_S),Darwin)
    ./scripts/k3d.sh && ...
```

**Assumes** tools pre-installed via Homebrew.

**No sudo** needed.

## Error Handling

### Service Not Ready

```makefile
@if [ -f .gitlab_password ]; then
    # Show credentials
else
    echo "Password: Not available (run 'make up' first)"
fi
```

Gracefully handles missing credentials.

### Port Forwarding Failures

```makefile
pkill -f "kubectl port-forward" || true
```

`|| true` prevents errors if no processes found.

## Best Practices

1. **Always run `check-env`** before troubleshooting
2. **Use `services-info`** to get credentials (don't search manually)
3. **Check `status` regularly** to monitor health
4. **Use `start-ports`** after cluster restarts
5. **Run `stop-ports`** before `down` to clean up processes
6. **Use `fclean` for complete reset**

## Advanced Usage

### Custom Port Configuration

Edit `.env`:
```bash
K3D_PORT=8080:80  # Change host port
```

Then modify `start-ports.sh` to match.

### Skip Prerequisites

```bash
# If tools already installed
make up-no-sudo
```

### Monitor Port Forwards

```bash
# List active port forwards
ps aux | grep "kubectl port-forward"

# Or
lsof -i :8081
lsof -i :8080
```

## Troubleshooting with Makefile

### GitLab not accessible

```bash
make status              # Check if pod is running
make logs                # Check for errors
make services-info       # Verify URL
make stop-ports
make start-ports         # Restart forwarding
```

### Can't login to GitLab

```bash
make services-info       # Get password
cat .gitlab_password     # Direct file access
# If missing:
make fclean
make up
```

### ArgoCD not syncing from GitLab

```bash
make status              # Verify both services running
make logs                # Check both logs
# Check ArgoCD application in UI
```

## Differences from P3 Makefile

**Added**:
- `start-ports`, `stop-ports` targets
- `up-no-sudo` target
- `services-info` target
- GitLab namespace handling
- GitLab logs in `logs` target
- GitLab status in `status` target
- Git in `check-env`
- `.gitlab_password` cleanup

**Enhanced**:
- `up` now starts port forwarding automatically
- `status` shows GitLab
- `logs` includes GitLab
- `clean` removes GitLab artifacts

## References

- [GitLab on Kubernetes](https://docs.gitlab.com/charts/)
- [Port Forwarding](https://kubernetes.io/docs/tasks/access-application-cluster/port-forward-access-application-cluster/)
- [GNU Make Conditionals](https://www.gnu.org/software/make/manual/html_node/Conditional-Syntax.html)


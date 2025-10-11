# Makefile Documentation

## Purpose

The `Makefile` provides a convenient command-line interface for managing the K3s cluster. It wraps Vagrant commands and adds helpful features like colored output, environment validation, and status checking.

## Overview

This Makefile simplifies cluster operations by providing intuitive commands like `make up`, `make down`, and `make status` instead of requiring users to remember complex Vagrant commands.

## Variables

### Color Codes

```makefile
BBLU    = \033[1;34m   # Bold Blue
BGREEN  = \033[1;32m   # Bold Green
BRED    = \033[1;31m   # Bold Red
BYELLOW = \033[1;33m   # Bold Yellow
BLU     = \033[0;34m   # Blue
GRN     = \033[0;32m   # Green
RED     = \033[0;31m   # Red
YELLOW  = \033[0;33m   # Yellow
RST     = \033[0m      # Reset
```

These ANSI color codes enhance terminal output readability.

### Configuration Variables

```makefile
NAME = p1
ENV_FILE = .env
USERNAME ?= oel-bour
SERVER_IP ?= 192.168.56.110
WORKER_IP ?= 192.168.56.111
VM_MEMORY ?= 1024
VM_CPUS ?= 2
```

- **NAME**: Project identifier
- **ENV_FILE**: Environment file path
- Variables can be overridden by `.env` or command-line arguments
- `?=` operator only sets if not already defined

## Targets

### Help Target (Default)

```bash
make help
```

**Purpose**: Display available commands and usage information

**Output**: Formatted help menu with color-coded sections:
- Setup commands (up, down, clean)
- Access commands (ssh-server, ssh-worker)
- Status commands (status, check-env)
- Info commands (help)

### Setup Commands

#### make up

```bash
make up
```

**Purpose**: Start the K3s cluster

**Actions**:
1. Runs `check-env` to validate prerequisites
2. Executes `vagrant up` to create and provision VMs
3. Displays success message with IP addresses

**Output**:
```
[INFO] Starting K3s cluster...
[SUCCESS] Cluster is ready!
Server: 192.168.56.110
Worker: 192.168.56.111
```

#### make down

```bash
make down
```

**Purpose**: Stop and destroy the cluster

**Actions**:
1. Executes `vagrant destroy -f` (force flag skips confirmation)
2. Removes all VM resources

**Note**: Does not clean shared files (use `make clean` for that)

#### make clean

```bash
make clean
```

**Purpose**: Complete cleanup of all resources

**Actions**:
1. Calls `make down` to destroy VMs
2. Removes token file: `shared/token`
3. Removes Vagrant metadata: `.vagrant/`

**Use case**: Fresh start or freeing disk space

### Access Commands

#### make ssh-server

```bash
make ssh-server
```

**Purpose**: SSH into the server node

**Actions**:
- Executes `vagrant ssh $(USERNAME)S`
- Opens interactive shell on server VM

**Example session**:
```bash
make ssh-server
# Now inside server VM
vagrant@oel-bour-S:~$ kubectl get nodes
```

#### make ssh-worker

```bash
make ssh-worker
```

**Purpose**: SSH into the worker node

**Actions**:
- Executes `vagrant ssh $(USERNAME)SW`
- Opens interactive shell on worker VM

### Status Commands

#### make status

```bash
make status
```

**Purpose**: Display cluster status and health

**Checks**:
1. Configuration values (USERNAME, IPs)
2. Token file existence
3. VM running state

**Example output**:
```
Cluster Status:
Username: oel-bour
Server IP: 192.168.56.110
Worker IP: 192.168.56.111

✓ Token file exists
✓ VMs are running
```

#### make check-env

```bash
make check-env
```

**Purpose**: Validate prerequisites

**Checks**:
1. Vagrant installation (`command -v vagrant`)
2. VirtualBox installation (`command -v vboxmanage`)

**Exit codes**:
- `0`: All checks passed
- `1`: Missing required tool

### Utility Targets

#### print-header

```bash
make print-header
```

**Purpose**: Display project header (called by other targets)

**Output**:
```
████████████████████████
█4██2██ ██I██O██T█
████████████████████████

K3s Cluster for IoT Development
```

#### all

```bash
make all
```

**Purpose**: Complete setup in one command

**Actions**:
1. Runs `check-env`
2. Displays header
3. Starts cluster with `make up`

## Phony Targets

```makefile
.PHONY: help all up down clean ssh-server ssh-worker status check-env print-header
```

Declares targets that don't create files, preventing conflicts with files of the same name.

## Environment Loading

```makefile
ifneq (,$(wildcard $(ENV_FILE)))
    include $(ENV_FILE)
    export
endif
```

- Checks if `.env` exists
- Includes variables from `.env`
- Exports them for use in shell commands

## Usage Examples

### Quick Start

```bash
# Complete setup
make all
```

### Standard Workflow

```bash
# Start cluster
make up

# Check status
make status

# Access server
make ssh-server

# Inside server: check cluster
kubectl get nodes
exit

# Stop cluster
make down
```

### Development Workflow

```bash
# Start cluster
make up

# Make changes...

# Restart cluster
make down
make up

# When done
make clean
```

### Troubleshooting

```bash
# Verify prerequisites
make check-env

# Check cluster status
make status

# Access server for debugging
make ssh-server
systemctl status k3s
journalctl -u k3s
```

## Advanced Features

### Conditional Execution

The Makefile uses shell conditionals for smart checking:

```makefile
@if [ -f shared/token ]; then \
    echo "✓ Token file exists"; \
else \
    echo "✗ Token file missing"; \
fi
```

### Silent Commands

`@` prefix suppresses command echo:
```makefile
@echo "Message"  # Shows only message
echo "Message"   # Shows command and message
```

### Error Handling

Exit codes propagate from commands:
```makefile
@command -v vagrant >/dev/null 2>&1 || { echo "ERROR"; exit 1; }
```

## Customization

### Override Variables

Via command line:
```bash
make up VM_MEMORY=2048 VM_CPUS=4
```

Via `.env`:
```bash
echo "VM_MEMORY=2048" >> .env
make up
```

### Add Custom Targets

```makefile
# Add to Makefile
.PHONY: logs
logs:
	@vagrant ssh $(USERNAME)S -c "kubectl logs -l app=myapp"
```

## Best Practices

1. **Use make commands** instead of direct vagrant commands
2. **Always run check-env** before troubleshooting
3. **Check status** before and after operations
4. **Use clean regularly** to free resources
5. **Customize via .env** not by modifying Makefile

## Dependencies

This Makefile requires:
- GNU Make (version 3.81+)
- Vagrant
- VirtualBox
- Bash shell

## Related Files

- `Vagrantfile` - VM configuration
- `.env` - Environment variables
- `setup.sh` - Initial setup
- `scripts/server.sh` - Server provisioning
- `scripts/agent.sh` - Agent provisioning

## Common Issues

### "vagrant: command not found"
```bash
make check-env  # Will show error
# Install Vagrant, then try again
```

### VMs already running
```bash
make down
make up
```

### Token file missing
```bash
# Check server started successfully
make ssh-server
ls -la /var/lib/rancher/k3s/server/node-token
```

### Colorized output not working
Terminal may not support ANSI colors. This is cosmetic only and doesn't affect functionality.

## References

- [GNU Make Manual](https://www.gnu.org/software/make/manual/)
- [Vagrant CLI](https://www.vagrantup.com/docs/cli)
- [Shell Script Best Practices](https://google.github.io/styleguide/shellguide.html)


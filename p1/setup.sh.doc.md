# setup.sh Documentation

## Purpose

The `setup.sh` script initializes the P1 project environment by creating necessary files and directories. It's designed to be run once before starting the cluster for the first time.

## Overview

This is a one-time setup script that prepares the project directory structure and creates default configuration files. It ensures all prerequisites are in place before running `make up`.

## Script Header

```bash
#!/bin/bash
set -euo pipefail
```

**Flags**:
- `-e`: Exit on error
- `-u`: Exit on undefined variable
- `-o pipefail`: Fail if any command in pipeline fails

## Color Definitions

```bash
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'  # No Color
```

ANSI escape codes for terminal output formatting.

## Operations

### 1. Display Header

```bash
echo -e "${BLUE}42 IOT - Project Setup${NC}"
echo "=========================="
```

Prints formatted project title to identify the script.

### 2. Create .env File

```bash
if [ ! -f .env ]; then
    cat > .env << 'EOF'
# 42 IOT Project Configuration
USERNAME=oel-bour
SERVER_IP=192.168.56.110
WORKER_IP=192.168.56.111
NETWORK_CIDR=192.168.56.0/24
VM_MEMORY=1024
VM_CPUS=2
EOF
fi
```

**Purpose**: Create default configuration file

**Checks**:
- Only creates if `.env` doesn't exist
- Preserves existing configuration if present

**Default values**:
- `USERNAME=oel-bour` - 42 username
- `SERVER_IP=192.168.56.110` - Server node IP
- `WORKER_IP=192.168.56.111` - Worker node IP
- `NETWORK_CIDR=192.168.56.0/24` - Private network range
- `VM_MEMORY=1024` - 1GB RAM per VM
- `VM_CPUS=2` - 2 CPU cores per VM

### 3. Create Shared Directory

```bash
mkdir -p shared
```

**Purpose**: Create directory for token exchange between VMs

**Details**:
- `-p` flag creates parent directories if needed
- Doesn't fail if directory already exists
- This directory is mounted in VMs as `/vagrant_shared`

### 4. Make Scripts Executable

```bash
chmod +x scripts/*.sh
```

**Purpose**: Set execute permissions on provisioning scripts

**Affects**:
- `scripts/server.sh`
- `scripts/agent.sh`
- Any other `.sh` files in scripts directory

### 5. Display Next Steps

```bash
echo ""
echo -e "${GREEN}Setup complete!${NC}"
echo ""
echo "Next steps:"
echo "1. Edit .env file if needed"
echo "2. Run 'make help' to see available commands"
echo "3. Run 'make up' to start the cluster"
```

Provides clear guidance on what to do next.

## Usage

### First Time Setup

```bash
# Make setup.sh executable
chmod +x setup.sh

# Run setup
./setup.sh
```

**Output**:
```
42 IOT - Project Setup
==========================

Creating .env file...
✓ .env file created
✓ shared directory ready
✓ Scripts made executable

Setup complete!

Next steps:
1. Edit .env file if needed
2. Run 'make help' to see available commands
3. Run 'make up' to start the cluster
```

### Subsequent Runs

If you run `setup.sh` again after initial setup:

```bash
./setup.sh
```

**Output**:
```
42 IOT - Project Setup
==========================

✓ .env file already exists
✓ shared directory ready
✓ Scripts made executable

Setup complete!

Next steps:
1. Edit .env file if needed
2. Run 'make help' to see available commands
3. Run 'make up' to start the cluster
```

Note: `.env` is preserved, not overwritten.

## What Gets Created

### File Structure

```
p1/
├── .env                 # Created by setup.sh
├── shared/              # Created by setup.sh
│   └── (token will be placed here by server)
└── scripts/
    ├── server.sh        # Made executable by setup.sh
    └── agent.sh         # Made executable by setup.sh
```

### .env Content

```bash
# 42 IOT Project Configuration
USERNAME=oel-bour
SERVER_IP=192.168.56.110
WORKER_IP=192.168.56.111
NETWORK_CIDR=192.168.56.0/24
VM_MEMORY=1024
VM_CPUS=2
```

## Customization

### Custom Configuration

After running `setup.sh`, edit `.env` to customize:

```bash
# Edit .env
vi .env

# Example customizations:
USERNAME=myuser
SERVER_IP=192.168.56.120
WORKER_IP=192.168.56.121
VM_MEMORY=2048
VM_CPUS=4
```

### Reset Configuration

To reset to defaults:

```bash
# Remove existing .env
rm .env

# Run setup again
./setup.sh
```

## Error Handling

The script uses `set -euo pipefail`, so it will:
- **Exit immediately** on any command failure
- **Exit on undefined variables** (prevents typos)
- **Catch pipeline errors** (not just last command)

### Common Errors

#### Permission Denied

```bash
bash: ./setup.sh: Permission denied
```

**Solution**:
```bash
chmod +x setup.sh
./setup.sh
```

#### Cannot Create Directory

```bash
mkdir: cannot create directory 'shared': Permission denied
```

**Solution**:
```bash
# Check parent directory permissions
ls -la

# Run with proper permissions
sudo chown $USER:$USER .
./setup.sh
```

## Best Practices

1. **Run setup.sh first** before any other operations
2. **Don't commit .env** to version control (add to .gitignore)
3. **Review .env contents** after running setup
4. **Keep shared/ directory clean** (only for token exchange)
5. **Re-run if directory structure corrupted**

## Integration with Other Scripts

### Workflow

```
setup.sh → make up → Vagrantfile → server.sh & agent.sh
                                        ↓
                                   shared/token
```

1. `setup.sh` creates infrastructure
2. `make up` starts Vagrant
3. `Vagrantfile` provisions VMs
4. `server.sh` writes token to `shared/`
5. `agent.sh` reads token from `shared/`

### Dependency Chain

```
setup.sh (creates .env and shared/)
    ↓
Makefile (uses .env variables)
    ↓
Vagrantfile (uses .env variables)
    ↓
server.sh & agent.sh (use shared/ directory)
```

## Security Considerations

### .env File

Contains configuration but no secrets:
- IP addresses (local network only)
- Resource allocation
- Usernames (non-sensitive)

Still recommended to exclude from git:
```bash
# .gitignore
.env
```

### Shared Directory

- Only accessible from host and VMs
- Temporary token storage
- Cleared on `make clean`

## Idempotency

The script is **idempotent** - safe to run multiple times:
- Checks before creating `.env`
- `mkdir -p` doesn't fail if directory exists
- `chmod` can be applied repeatedly

## When to Re-run

Re-run `setup.sh` if:
- You've deleted `.env` or `shared/` directory
- You want to reset to default configuration
- You've cloned the repository fresh
- File permissions are incorrect

## Output Messages

### Success Indicators

- ✓ `.env file created`
- ✓ `.env file already exists`
- ✓ `shared directory ready`
- ✓ `Scripts made executable`
- `Setup complete!`

### No Failure Messages

The script doesn't output specific error messages because `set -e` causes immediate exit. Check bash error output for failure reasons.

## Related Files

- `.env` - Created by this script
- `Makefile` - Uses environment from this script
- `Vagrantfile` - Reads .env created by this script
- `scripts/server.sh` - Made executable by this script
- `scripts/agent.sh` - Made executable by this script

## References

- [Bash Error Handling](https://www.gnu.org/software/bash/manual/html_node/The-Set-Builtin.html)
- [Here Documents](https://tldp.org/LDP/abs/html/here-docs.html)
- [File Permissions](https://www.gnu.org/software/coreutils/manual/html_node/chmod-invocation.html)


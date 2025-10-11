# setup.sh Documentation (P2)

## Purpose

The P2 `setup.sh` script initializes the project environment by creating configuration files, directories, and validating the manifests structure needed for application deployment.

## Overview

This script prepares P2 for deployment by:
- Creating `.env` configuration file
- Setting up shared directory
- Making scripts executable
- Verifying manifests directory structure exists

## Key Differences from P1

| Feature | P1 setup.sh | P2 setup.sh |
|---------|-------------|-------------|
| **Focus** | Token exchange setup | Manifests structure |
| **Validation** | Basic directories | + Manifests verification |
| **Output** | Next steps for cluster | + Application URLs |
| **Complexity** | Simpler | + Directory structure check |

## Script Content

### Header and Configuration

```bash
#!/bin/bash
set -euo pipefail
```

Standard error handling flags (same as P1).

### Colors

```bash
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'
```

ANSI color codes for formatted output.

## Operations

### 1. Display Header

```bash
echo -e "${BLUE}42 IOT - Project 2 Setup${NC}"
echo "============================="
```

Identifies this as P2 setup (different from P1).

### 2. Create .env File

```bash
if [ ! -f .env ]; then
    cat > .env << 'EOF'
# 42 IOT Project 2 Configuration
USERNAME=oel-bour
SERVER_IP=192.168.56.110
NETWORK_CIDR=192.168.56.0/24
VM_MEMORY=1024
VM_CPUS=2
EOF
fi
```

**Default Configuration**:
- `USERNAME=oel-bour` - VM name prefix
- `SERVER_IP=192.168.56.110` - Single server IP
- `NETWORK_CIDR=192.168.56.0/24` - Network range
- `VM_MEMORY=1024` - 1GB RAM
- `VM_CPUS=2` - 2 CPU cores

**Note**: No `WORKER_IP` as P2 is single-node.

### 3. Create Shared Directory

```bash
mkdir -p shared
echo -e "${GREEN}✓ shared directory ready${NC}"
```

Creates directory for token storage (though less critical in P2 single-node setup).

### 4. Make Scripts Executable

```bash
chmod +x scripts/*.sh
echo -e "${GREEN}✓ Scripts made executable${NC}"
```

Ensures `scripts/server.sh` can be executed.

### 5. Verify Manifests Directory (New in P2)

```bash
if [ -d "manifests" ]; then
    echo -e "${GREEN}✓ Manifests directory structure ready${NC}"
else
    echo -e "${YELLOW}Creating manifests directory structure...${NC}"
    mkdir -p manifests/apps/{app1,app2,app3}
    echo -e "${GREEN}✓ Manifests directory created${NC}"
fi
```

**Purpose**: Ensure manifests directory exists

**Structure Created**:
```
manifests/
└── apps/
    ├── app1/
    ├── app2/
    └── app3/
```

**Why?**
- Vagrantfile shares `./manifests` → `/vagrant_shared`
- Provisioning script expects files at `/vagrant_shared/app1/`, etc.
- Missing directory causes provisioning failure

### 6. Display Next Steps

```bash
echo ""
echo -e "${GREEN}Setup complete!${NC}"
echo ""
echo "Next steps:"
echo "1. Edit .env file if needed"
echo "2. Run 'make help' to see available commands"
echo "3. Run 'make up' to start the cluster and deploy applications"
echo ""
echo "Applications will be available at:"
echo "  - App1: http://app1.com"
echo "  - App2: http://app2.com"
echo "  - App3: http://app3.com"
```

**Enhanced from P1**: Shows application URLs to help users understand what will be deployed.

## Usage

### First Time Setup

```bash
# Make executable
chmod +x setup.sh

# Run setup
./setup.sh
```

**Expected Output**:
```
42 IOT - Project 2 Setup
=============================

Creating .env file...
✓ .env file created
✓ shared directory ready
✓ Scripts made executable
✓ Manifests directory structure ready

Setup complete!

Next steps:
1. Edit .env file if needed
2. Run 'make help' to see available commands
3. Run 'make up' to start the cluster and deploy applications

Applications will be available at:
  - App1: http://app1.com
  - App2: http://app2.com
  - App3: http://app3.com
```

### Subsequent Runs

Running again preserves existing `.env`:

```bash
./setup.sh
```

**Output**:
```
✓ .env file already exists
✓ shared directory ready
✓ Scripts made executable
✓ Manifests directory structure ready
```

## What Gets Created

### File Structure After Setup

```
p2/
├── .env                    # Created
├── shared/                 # Created
│   └── (empty initially)
└── manifests/             # Verified/Created
    ├── app1/
    │   ├── deployment.yaml    # Must exist (not created)
    │   ├── service.yaml       # Must exist
    │   └── index.html         # Must exist
    ├── app2/
    │   └── (similar)
    ├── app3/
    │   └── (similar)
    └── ingress.yaml       # Must exist
```

**Important**: Script verifies/creates directories but **does not create** YAML/HTML files. Those must exist in the repository.

### .env Content

```bash
# 42 IOT Project 2 Configuration
USERNAME=oel-bour
SERVER_IP=192.168.56.110
NETWORK_CIDR=192.168.56.0/24
VM_MEMORY=1024
VM_CPUS=2
```

## Manifest Directory Validation

### Why Validate?

The manifests directory is **critical** for P2:
- Shared to VM via Vagrantfile
- Used by `server.sh` for deployment
- Contains application definitions and HTML content

### What's Checked?

```bash
if [ -d "manifests" ]; then
    # Directory exists
else
    # Create basic structure
fi
```

Only checks if `manifests/` exists, doesn't validate:
- YAML file presence
- YAML syntax
- HTML file existence

### Expected Structure

After setup, you should have:

```
manifests/
├── app1/
│   ├── deployment.yaml  ← Required for deployment
│   ├── service.yaml     ← Required for service
│   └── index.html       ← Required for ConfigMap
├── app2/
│   ├── deployment.yaml
│   ├── service.yaml
│   └── index.html
├── app3/
│   ├── deployment.yaml
│   ├── service.yaml
│   └── index.html
└── ingress.yaml         ← Required for routing
```

**If missing**: Provisioning will fail when `server.sh` tries to apply them.

## Customization

### Custom Configuration

After running `setup.sh`, edit `.env`:

```bash
vi .env

# Example changes:
SERVER_IP=192.168.56.120
VM_MEMORY=2048
VM_CPUS=4
```

### Reset to Defaults

```bash
rm .env
./setup.sh
```

## Error Handling

Uses `set -euo pipefail` for strict error handling:
- Exits on any command failure
- Exits on undefined variables
- Catches pipeline errors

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
sudo chown $USER:$USER .
./setup.sh
```

## Idempotency

The script is **idempotent** - safe to run multiple times:
- Checks before creating `.env`
- `mkdir -p` doesn't fail if directory exists
- `chmod` can be applied repeatedly
- Manifests check handles existing directories

## When to Re-run

Re-run `setup.sh` if:
- Fresh clone of repository
- Deleted `.env` or `shared/` directory
- Want to reset to default configuration
- Unsure about directory structure

## Integration with Workflow

### Complete Setup Flow

```
setup.sh
    ↓
Creates .env, shared/, verifies manifests/
    ↓
make up
    ↓
Vagrantfile (uses .env, shares manifests/)
    ↓
server.sh (deploys from /vagrant_shared)
    ↓
Applications running
```

### Dependency Chain

```
setup.sh → .env → Makefile & Vagrantfile
setup.sh → shared/ → (token storage if needed)
setup.sh → manifests/ → Vagrant synced folder → server.sh
```

## Best Practices

1. **Run setup.sh first** on fresh clones
2. **Don't commit .env** (add to .gitignore)
3. **Verify manifests exist** before running
4. **Review output** for any issues
5. **Edit .env** for customization, not Makefile/Vagrantfile

## Validation Checklist

After running `setup.sh`, verify:

```bash
# Check .env exists and is correct
cat .env

# Check shared directory
ls -la shared/

# Check manifests structure
tree manifests/
# or
find manifests/ -type f

# Verify all required files exist
ls manifests/app1/{deployment,service}.yaml manifests/app1/index.html
ls manifests/app2/{deployment,service}.yaml manifests/app2/index.html
ls manifests/app3/{deployment,service}.yaml manifests/app3/index.html
ls manifests/ingress.yaml

# Check script is executable
ls -la scripts/server.sh
```

## Differences from P1 Setup

**P1**:
- Simpler directory structure
- Only creates `shared/` for token
- No manifest validation
- Focus on cluster communication

**P2**:
- Validates manifest structure
- More informative output
- Application-centric messaging
- Prepares for complex deployment

## Security Considerations

### .env File

Contains configuration but no secrets:
- IP addresses (local only)
- Resource allocation
- Usernames (non-sensitive)

Still recommended for .gitignore:
```bash
# .gitignore
.env
```

### Shared Directory

- Local access only
- No sensitive data stored
- Cleaned on `make clean`

## Troubleshooting

### Manifests Directory Warning

If you see:
```
Creating manifests directory structure...
```

**Action**: Ensure application YAML and HTML files exist:
```bash
ls manifests/app1/
# Should show: deployment.yaml, service.yaml, index.html
```

### Setup Fails Silently

**Cause**: Error in script execution

**Debug**:
```bash
bash -x setup.sh
# Shows each command as executed
```

### Environment Not Loading

**Cause**: `.env` not sourced by Make/Vagrant

**Verify**:
```bash
# Make should load it
make status

# Vagrant should load it (in Vagrantfile)
vagrant status
```

## Related Files

- `.env` - Created by this script
- `Makefile` - Uses .env variables
- `Vagrantfile` - Uses .env variables, shares manifests/
- `scripts/server.sh` - Uses manifests from shared folder
- `manifests/*` - Validated by this script

## Output Messages

### Success Indicators

- ✓ `.env file created` or `.env file already exists`
- ✓ `shared directory ready`
- ✓ `Scripts made executable`
- ✓ `Manifests directory structure ready` or created
- `Setup complete!`

### Informational

- `Creating .env file...`
- `Creating manifests directory structure...`
- `Next steps:` (actionable guidance)
- Application URLs (for user reference)

## References

- [Bash Error Handling](https://www.gnu.org/software/bash/manual/html_node/The-Set-Builtin.html)
- [File Permissions](https://www.gnu.org/software/coreutils/manual/html_node/chmod-invocation.html)
- [Directory Creation](https://www.gnu.org/software/coreutils/manual/html_node/mkdir-invocation.html)


# Part 1 - K3s and Vagrant Setup

This directory contains the Part 1 implementation of the Inception-of-Things project.

## Requirements (from correction.txt)

- ✅ Vagrantfile with 2 VMs (agiS and agiSW)
- ✅ Latest stable Ubuntu distribution
- ✅ eth1 interface with required IP addresses
- ✅ VM names include login + S/SW
- ✅ K3s cluster with both nodes connected
- ✅ `kubectl get nodes -o wide` shows both nodes

## Files

- `Vagrantfile` - Simple, clean Vagrant configuration
- `k3s_token` - Generated token file for cluster communication

## Usage

From the project root:

```bash
# Run Part 1 setup
./scripts/run_p1.sh

# Evaluate Part 1
./scripts/evaluate_p1.sh
```

## VM Configuration

- **agiS (Server)**: 192.168.56.110, 2GB RAM, 2 CPUs
- **agiSW (Worker)**: 192.168.56.111, 1.5GB RAM, 1 CPU

## Features

- Clean, simple Vagrantfile with inline provisioning
- Automatic K3s installation and configuration
- Token-based cluster joining
- Comprehensive verification and status reporting
- Meets all correction requirements
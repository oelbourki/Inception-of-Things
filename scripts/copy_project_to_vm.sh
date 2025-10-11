#!/bin/bash

# =============================================================================
# Copy Project to VM Script
# =============================================================================
# This script copies only the project files to the VM, replacing the old one
# =============================================================================

set -euo pipefail

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
PURPLE='\033[0;35m'
NC='\033[0m' # No Color

# Configuration
VM_NAME="inception-of-things-vm"
ZONE="us-central1-a"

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

# Check if VM exists and is running
check_vm_status() {
    log_step "Checking VM status..."
    
    if ! gcloud compute instances describe "$VM_NAME" --zone="$ZONE" >/dev/null 2>&1; then
        log_error "VM $VM_NAME not found in zone $ZONE"
        exit 1
    fi
    
    local status=$(gcloud compute instances describe "$VM_NAME" --zone="$ZONE" --format="value(status)")
    if [[ "$status" != "RUNNING" ]]; then
        log_error "VM $VM_NAME is not running (status: $status)"
        exit 1
    fi
    
    log_success "VM is running"
}

# Clean up old project on VM
cleanup_old_project() {
    log_step "Cleaning up old project on VM..."
    
    # Remove old project directory
    gcloud compute ssh "$VM_NAME" --zone="$ZONE" --command="
        cd ~
        if [ -d 'Inception-of-Things' ]; then
            echo 'Removing old project directory...'
            rm -rf Inception-of-Things
        fi
        if [ -f 'Inception-of-Things.tar.gz' ]; then
            echo 'Removing old project archive...'
            rm -f Inception-of-Things.tar.gz
        fi
        echo 'Cleanup completed'
    " --quiet
    
    log_success "Old project cleaned up"
}

# Create project archive (same method as setup_vm.sh)
create_project_archive() {
    log_step "Creating project archive..."
    
    # Create tar archive of project (excluding .git, .vagrant, and other unnecessary files)
    log_info "Creating project archive (excluding unnecessary files)..."
    tar --exclude='.git' \
        --exclude='.vagrant' \
        --exclude='*.log' \
        --exclude='__pycache__' \
        --exclude='node_modules' \
        --exclude='*.tmp' \
        --exclude='.DS_Store' \
        --exclude='Thumbs.db' \
        --exclude='*.swp' \
        --exclude='*.swo' \
        --exclude='*~' \
        --exclude='.vscode' \
        --exclude='.idea' \
        --exclude='k3s_token' \
        --exclude='Inception-of-Things.tar.gz' \
        -czf /tmp/inception-project.tar.gz .
    
    log_success "Project archive created: /tmp/inception-project.tar.gz"
}

# Copy project to VM (same method as setup_vm.sh)
copy_project_to_vm() {
    log_step "Copying project to VM..."
    
    # Create project directory on VM
    gcloud compute ssh "$VM_NAME" --zone="$ZONE" --command="mkdir -p ~/Inception-of-Things" --quiet
    
    # Copy project to VM
    log_info "Copying project to VM..."
    gcloud compute scp /tmp/inception-project.tar.gz "$VM_NAME:~/inception-project.tar.gz" --zone="$ZONE" --quiet
    
    # Extract project on VM
    log_info "Extracting project on VM..."
    gcloud compute ssh "$VM_NAME" --zone="$ZONE" --command="
        cd ~/Inception-of-Things && 
        tar -xzf ~/inception-project.tar.gz && 
        rm ~/inception-project.tar.gz && 
        chmod +x scripts/*.sh 2>/dev/null || true &&
        chmod +x */scripts/*.sh 2>/dev/null || true
    " --quiet
    
    log_success "Project copied to VM"
}

# Verify project on VM
verify_project() {
    log_step "Verifying project on VM..."
    
    # Check if project directory exists
    gcloud compute ssh "$VM_NAME" --zone="$ZONE" --command="
        cd ~
        if [ -d 'Inception-of-Things' ]; then
            echo '✅ Project directory exists'
            ls -la Inception-of-Things/
        else
            echo '❌ Project directory not found'
            exit 1
        fi
        
        if [ -f 'Inception-of-Things/scripts/run_p1.sh' ]; then
            echo '✅ Scripts found'
        else
            echo '❌ Scripts not found'
            exit 1
        fi
    " --quiet
    
    log_success "Project verification completed"
}

# Clean up local archive
cleanup_local() {
    log_step "Cleaning up local archive..."
    
    rm -f /tmp/inception-project.tar.gz
    log_success "Local archive cleaned up"
}

# Main function
main() {
    echo -e "${BLUE}"
    echo "╔══════════════════════════════════════════════════════════════╗"
    echo "║     Copy Project to VM                                      ║"
    echo "║                                                              ║"
    echo "║  This script:                                                ║"
    echo "║  1. Checks VM status                                         ║"
    echo "║  2. Cleans up old project on VM                             ║"
    echo "║  3. Creates project archive                                  ║"
    echo "║  4. Copies project to VM                                     ║"
    echo "║  5. Verifies project on VM                                   ║"
    echo "╚══════════════════════════════════════════════════════════════╝"
    echo -e "${NC}"
    
    log_info "Starting project copy to VM..."
    
    # Run all steps
    check_vm_status
    cleanup_old_project
    create_project_archive
    copy_project_to_vm
    verify_project
    cleanup_local
    
    echo -e "\n${GREEN}🎉 Project copied to VM successfully!${NC}"
    echo -e "\n${YELLOW}📋 What was done:${NC}"
    echo "✅ VM status verified"
    echo "✅ Old project cleaned up"
    echo "✅ Project archive created"
    echo "✅ Project copied to VM"
    echo "✅ Project verified on VM"
    echo "✅ Local archive cleaned up"
    echo ""
    echo "${BLUE}📚 Next steps:${NC}"
    echo "• SSH to VM: gcloud compute ssh $VM_NAME --zone=$ZONE"
    echo "• Run Part 1: cd Inception-of-Things && ./scripts/run_p1.sh"
    echo "• Run Part 2: cd Inception-of-Things && ./scripts/run_p2.sh"
    echo "• Run Part 3: cd Inception-of-Things && ./scripts/run_p3.sh"
    echo ""
    echo "${GREEN}🚀 Project is ready on VM!${NC}"
}

# Run main function
main "$@"
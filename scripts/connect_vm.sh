#!/bin/bash

# =============================================================================
# VM Connection Script for Inception-of-Things Project
# =============================================================================
# This script provides easy ways to connect to the GCP VM
# =============================================================================

set -euo pipefail

# Configuration
VM_NAME="inception-of-things-vm"
ZONE="us-central1-a"

# Colors
GREEN='\033[0;32m'
RED='\033[0;31m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
PURPLE='\033[0;35m'
NC='\033[0m'

# Logging functions
log_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

log_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

log_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

# Check if VM exists and is running
check_vm_status() {
    log_info "Checking VM status..."
    
    if ! gcloud compute instances describe "$VM_NAME" --zone="$ZONE" &>/dev/null; then
        log_error "VM $VM_NAME does not exist in zone $ZONE"
        log_info "Please run the complete_vm_setup.sh script first"
        exit 1
    fi
    
    VM_STATUS=$(gcloud compute instances describe "$VM_NAME" --zone="$ZONE" --format="get(status)")
    
    if [[ "$VM_STATUS" == "RUNNING" ]]; then
        log_success "VM is running"
        return 0
    elif [[ "$VM_STATUS" == "STOPPED" ]]; then
        log_warning "VM is stopped. Starting VM..."
        gcloud compute instances start "$VM_NAME" --zone="$ZONE"
        
        # Wait for VM to start
        log_info "Waiting for VM to start..."
        for i in {1..20}; do
            if gcloud compute instances describe "$VM_NAME" --zone="$ZONE" --format="get(status)" | grep -q "RUNNING"; then
                log_success "VM started successfully"
                break
            fi
            echo "Waiting... ($i/20)"
            sleep 10
        done
        return 0
    else
        log_error "VM is in state: $VM_STATUS"
        exit 1
    fi
}

# Get VM information
get_vm_info() {
    log_info "Getting VM information..."
    
    # Get external IP
    EXTERNAL_IP=$(gcloud compute instances describe "$VM_NAME" --zone="$ZONE" --format="get(networkInterfaces[0].accessConfigs[0].natIP)" 2>/dev/null || echo "Not available")
    
    # Get internal IP
    INTERNAL_IP=$(gcloud compute instances describe "$VM_NAME" --zone="$ZONE" --format="get(networkInterfaces[0].networkIP)" 2>/dev/null || echo "Not available")
    
    echo ""
    echo -e "${PURPLE}╔══════════════════════════════════════════════════════════════╗${NC}"
    echo -e "${PURPLE}║                    VM CONNECTION INFO                       ║${NC}"
    echo -e "${PURPLE}╚══════════════════════════════════════════════════════════════╝${NC}"
    echo ""
    echo -e "${BLUE}VM Name:${NC} $VM_NAME"
    echo -e "${BLUE}Zone:${NC} $ZONE"
    echo -e "${BLUE}External IP:${NC} $EXTERNAL_IP"
    echo -e "${BLUE}Internal IP:${NC} $INTERNAL_IP"
    echo ""
}

# Connect via gcloud
connect_gcloud() {
    log_info "Connecting to VM via gcloud..."
    log_info "Command: gcloud compute ssh $VM_NAME --zone=$ZONE"
    echo ""
    
    gcloud compute ssh "$VM_NAME" --zone="$ZONE"
}

# Connect via regular SSH (if SSH keys are set up)
connect_ssh() {
    log_info "Connecting to VM via regular SSH..."
    
    # Get external IP
    EXTERNAL_IP=$(gcloud compute instances describe "$VM_NAME" --zone="$ZONE" --format="get(networkInterfaces[0].accessConfigs[0].natIP)" 2>/dev/null || echo "")
    
    if [[ -z "$EXTERNAL_IP" || "$EXTERNAL_IP" == "None" ]]; then
        log_error "External IP not available"
        return 1
    fi
    
    log_info "Command: ssh ubuntu@$EXTERNAL_IP"
    echo ""
    
    ssh ubuntu@"$EXTERNAL_IP"
}

# Run command on VM
run_command() {
    local command="$1"
    log_info "Running command on VM: $command"
    echo ""
    
    gcloud compute ssh "$VM_NAME" --zone="$ZONE" --command="$command"
}

# Copy files to VM
copy_to_vm() {
    local source="$1"
    local destination="$2"
    
    if [[ -z "$destination" ]]; then
        destination="~"
    fi
    
    log_info "Copying $source to VM:$destination"
    echo ""
    
    gcloud compute scp "$source" "$VM_NAME:$destination" --zone="$ZONE"
}

# Copy files from VM
copy_from_vm() {
    local source="$1"
    local destination="$2"
    
    if [[ -z "$destination" ]]; then
        destination="."
    fi
    
    log_info "Copying from VM:$source to $destination"
    echo ""
    
    gcloud compute scp "$VM_NAME:$source" "$destination" --zone="$ZONE"
}

# Show project status
show_project_status() {
    log_info "Checking project status on VM..."
    echo ""
    
    gcloud compute ssh "$VM_NAME" --zone="$ZONE" --command="
        echo '=== PROJECT STATUS ==='
        echo 'Project location: ~/Inception-of-Things'
        echo ''
        echo '=== PART 2 STATUS ==='
        kubectl get deployments -n iot-apps 2>/dev/null || echo 'Part 2 not available'
        echo ''
        echo '=== PART 3 STATUS ==='
        kubectl get pods -n argocd 2>/dev/null | grep Running | wc -l | xargs -I {} echo 'ArgoCD pods running: {}'
        echo ''
        echo '=== BONUS STATUS ==='
        kubectl get pods -n gitlab 2>/dev/null | grep Running | wc -l | xargs -I {} echo 'GitLab pods running: {}'
        echo ''
        echo '=== DISK USAGE ==='
        df -h / | tail -1
        echo ''
        echo '=== MEMORY USAGE ==='
        free -h
    "
}

# Run tests
run_tests() {
    log_info "Running tests on VM..."
    echo ""
    
    gcloud compute ssh "$VM_NAME" --zone="$ZONE" --command="
        cd ~/Inception-of-Things
        echo 'Running quick tests...'
        ./scripts/quick_test.sh
    "
}

# Show help
show_help() {
    echo -e "${PURPLE}╔══════════════════════════════════════════════════════════════╗${NC}"
    echo -e "${PURPLE}║              VM CONNECTION SCRIPT HELP                      ║${NC}"
    echo -e "${PURPLE}╚══════════════════════════════════════════════════════════════╝${NC}"
    echo ""
    echo -e "${BLUE}Usage:${NC} $0 [OPTION]"
    echo ""
    echo -e "${YELLOW}Options:${NC}"
    echo "  connect, c          Connect to VM via gcloud (default)"
    echo "  ssh, s              Connect to VM via regular SSH"
    echo "  status              Show VM and project status"
    echo "  test, t             Run tests on VM"
    echo "  cmd <command>       Run command on VM"
    echo "  copy <file> [dest]  Copy file to VM"
    echo "  get <file> [dest]   Copy file from VM"
    echo "  info, i             Show VM information"
    echo "  help, h             Show this help"
    echo ""
    echo -e "${YELLOW}Examples:${NC}"
    echo "  $0                  # Connect to VM"
    echo "  $0 connect          # Connect to VM"
    echo "  $0 ssh              # Connect via SSH"
    echo "  $0 status           # Show project status"
    echo "  $0 test             # Run tests"
    echo "  $0 cmd 'ls -la'     # Run command on VM"
    echo "  $0 copy file.txt    # Copy file to VM"
    echo "  $0 get ~/file.txt   # Copy file from VM"
    echo ""
}

# Main function
main() {
    # Check if gcloud is available
    if ! command -v gcloud &> /dev/null; then
        log_error "Google Cloud SDK is not installed"
        exit 1
    fi
    
    # Check VM status
    check_vm_status
    
    # Get VM info
    get_vm_info
    
    # Handle command line arguments
    case "${1:-connect}" in
        "connect"|"c"|"")
            connect_gcloud
            ;;
        "ssh"|"s")
            connect_ssh
            ;;
        "status")
            show_project_status
            ;;
        "test"|"t")
            run_tests
            ;;
        "cmd")
            if [[ -z "${2:-}" ]]; then
                log_error "Please provide a command to run"
                exit 1
            fi
            run_command "${2}"
            ;;
        "copy")
            if [[ -z "${2:-}" ]]; then
                log_error "Please provide a file to copy"
                exit 1
            fi
            copy_to_vm "${2}" "${3:-}"
            ;;
        "get")
            if [[ -z "${2:-}" ]]; then
                log_error "Please provide a file to copy from VM"
                exit 1
            fi
            copy_from_vm "${2}" "${3:-}"
            ;;
        "info"|"i")
            # VM info already shown above
            ;;
        "help"|"h")
            show_help
            ;;
        *)
            log_error "Unknown option: $1"
            show_help
            exit 1
            ;;
    esac
}

# Run main function
main "$@"

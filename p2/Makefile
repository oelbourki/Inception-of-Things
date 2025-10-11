# 42 IOT - Project 2 Makefile
# ============================

# Colors for output
BBLU		=	\033[1;34m
BGREEN		=	\033[1;32m
BRED		=	\033[1;31m
BYELLOW		=	\033[1;33m
BLU			=	\033[0;34m
GRN			=	\033[0;32m
RED			=	\033[0;31m
YELLOW		=	\033[0;33m
RST			=	\033[0m

# Project configuration
NAME = p2
ENV_FILE = .env

# Load environment variables
ifneq (,$(wildcard $(ENV_FILE)))
    include $(ENV_FILE)
    export
endif

# Default values
USERNAME ?= oel-bour
SERVER_IP ?= 192.168.56.110
VM_MEMORY ?= 1024
VM_CPUS ?= 2

# Phony targets
.PHONY: help all up down clean ssh-server status check-env print-header logs

# Default target
.DEFAULT_GOAL := help

# Help target
help: print-header
	@echo "$(YELLOW)Available commands:$(RST)"
	@echo ""
	@echo "$(GRN)  Setup:$(RST)"
	@echo "    $(BLU)up$(RST)           Start K3s cluster and deploy applications"
	@echo "    $(BLU)down$(RST)         Stop and destroy the cluster"
	@echo "    $(BLU)clean$(RST)        Clean up resources and tokens"
	@echo ""
	@echo "$(GRN)  Access:$(RST)"
	@echo "    $(BLU)ssh-server$(RST)   SSH to server node ($(USERNAME)S)"
	@echo ""
	@echo "$(GRN)  Status:$(RST)"
	@echo "    $(BLU)status$(RST)       Show cluster and application status"
	@echo "    $(BLU)logs$(RST)         View application logs"
	@echo "    $(BLU)check-env$(RST)    Validate environment and prerequisites"
	@echo ""
	@echo "$(GRN)  Info:$(RST)"
	@echo "    $(BLU)help$(RST)         Show this help message"
	@echo ""

# Print project header
print-header:
	@echo "$(BBLU)===================================================="
	@echo "$(BBLU)"
	@echo "$(BBLU)\033[17G██╗░█████╗░████████╗"
	@echo "$(BBLU)\033[17G██║██╔══██╗╚══██╔══╝"
	@echo "$(BBLU)\033[17G██║██║░░██║░░░██║░░░"
	@echo "$(BBLU)\033[17G██║██║░░██║░░░██║░░░"
	@echo "$(BBLU)\033[17G██║╚█████╔╝░░░██║░░░"
	@echo "$(BBLU)\033[17G╚═╝░╚════╝░░░░╚═╝░░░"
	@echo "$(BBLU)"
	@echo "$(BBLU)=======================> p2 <======================="
	@echo "$(RST)"
	@echo "$(YELLOW)Kubernetes Application Deployment$(RST)"
	@echo ""

# Main targets
all: check-env print-header up

# Start the cluster and deploy applications
up: check-env
	@echo "$(GRN)[INFO] Starting K3s cluster and deploying applications...$(RST)"
	@vagrant up
	@echo "$(BGREEN)[SUCCESS] Cluster and applications are ready!$(RST)"
	@echo "$(YELLOW)Server: $(SERVER_IP)$(RST)"
	@echo "$(YELLOW)Applications:$(RST)"
	@echo "  - App1: http://app1.com or http://$(SERVER_IP)"
	@echo "  - App2: http://app2.com or http://$(SERVER_IP)"
	@echo "  - App3: http://app3.com or http://$(SERVER_IP)"

# Stop the cluster
down:
	@echo "$(YELLOW)[INFO] Stopping K3s cluster...$(RST)"
	@vagrant destroy -f
	@echo "$(GRN)[SUCCESS] Cluster stopped$(RST)"

# Clean up resources
clean: down
	@echo "$(YELLOW)[INFO] Cleaning up resources...$(RST)"
	@rm -f shared/token
	@rm -rf .vagrant
	@echo "$(GRN)[SUCCESS] Cleanup complete$(RST)"

# SSH to server node
ssh-server:
	@echo "$(YELLOW)[INFO] Connecting to server node...$(RST)"
	@vagrant ssh $(USERNAME)S

# Show cluster and application status
status:
	@echo "$(YELLOW)Cluster Status:$(RST)"
	@echo "Username: $(USERNAME)"
	@echo "Server IP: $(SERVER_IP)"
	@echo ""
	@if [ -f shared/token ]; then \
		echo "$(GRN)✓ Token file exists$(RST)"; \
	else \
		echo "$(RED)✗ Token file missing$(RST)"; \
	fi
	@if vagrant status 2>/dev/null | grep -q "running"; then \
		echo "$(GRN)✓ VMs are running$(RST)"; \
		echo ""; \
		echo "$(YELLOW)Application Status:$(RST)"; \
		@vagrant ssh $(USERNAME)S -c "kubectl get pods,svc,ingress" 2>/dev/null || echo "$(RED)✗ Cannot check application status$(RST)"; \
	else \
		echo "$(RED)✗ VMs are not running$(RST)"; \
	fi

# View application logs
logs:
	@echo "$(YELLOW)[INFO] Fetching application logs...$(RST)"
	@vagrant ssh $(USERNAME)S -c "kubectl logs -l app=app-one --tail=10" 2>/dev/null || echo "$(RED)✗ Cannot fetch logs$(RST)"
	@echo ""
	@vagrant ssh $(USERNAME)S -c "kubectl logs -l app=app-two --tail=10" 2>/dev/null || echo "$(RED)✗ Cannot fetch logs$(RST)"
	@echo ""
	@vagrant ssh $(USERNAME)S -c "kubectl logs -l app=app-three --tail=10" 2>/dev/null || echo "$(RED)✗ Cannot fetch logs$(RST)"

# Check environment and prerequisites
check-env:
	@echo "$(YELLOW)[INFO] Checking prerequisites...$(RST)"
	@command -v vagrant >/dev/null 2>&1 || { echo "$(RED)[ERROR] Vagrant is not installed$(RST)"; exit 1; }
	@command -v vboxmanage >/dev/null 2>&1 || { echo "$(RED)[ERROR] VirtualBox is not installed$(RST)"; exit 1; }
	@echo "$(GRN)[SUCCESS] Prerequisites check passed$(RST)"
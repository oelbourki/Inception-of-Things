# 42 IOT - Project 1 Makefile
# ================================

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
NAME = p1
ENV_FILE = .env

# Load environment variables
ifneq (,$(wildcard $(ENV_FILE)))
    include $(ENV_FILE)
    export
endif

# Default values
USERNAME ?= oel-bour
SERVER_IP ?= 192.168.56.110
WORKER_IP ?= 192.168.56.111
VM_MEMORY ?= 1024
VM_CPUS ?= 2

# Phony targets
.PHONY: help all up down clean ssh-server ssh-worker status check-env print-header

# Default target
.DEFAULT_GOAL := help

# Help target
help: print-header
	@echo "$(YELLOW)Available commands:$(RST)"
	@echo ""
	@echo "$(GRN)  Setup:$(RST)"
	@echo "    $(BLU)up$(RST)           Start the K3s cluster"
	@echo "    $(BLU)down$(RST)         Stop and destroy the cluster"
	@echo "    $(BLU)clean$(RST)        Clean up resources and tokens"
	@echo ""
	@echo "$(GRN)  Access:$(RST)"
	@echo "    $(BLU)ssh-server$(RST)   SSH to server node ($(USERNAME)S)"
	@echo "    $(BLU)ssh-worker$(RST)   SSH to worker node ($(USERNAME)SW)"
	@echo ""
	@echo "$(GRN)  Status:$(RST)"
	@echo "    $(BLU)status$(RST)       Show cluster status"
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
	@echo "$(BBLU)=======================> p1 <======================="
	@echo "$(RST)"
	@echo "$(YELLOW)K3s Cluster Setup$(RST)"
	@echo ""

# Main targets
all: check-env print-header up

# Start the cluster
up: check-env
	@echo "$(GRN)[INFO] Starting K3s cluster...$(RST)"
	@vagrant up
	@echo "$(BGREEN)[SUCCESS] Cluster is ready!$(RST)"
	@echo "$(YELLOW)Server: $(SERVER_IP)$(RST)"
	@echo "$(YELLOW)Worker: $(WORKER_IP)$(RST)"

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

# SSH to worker node
ssh-worker:
	@echo "$(YELLOW)[INFO] Connecting to worker node...$(RST)"
	@vagrant ssh $(USERNAME)SW

# Show cluster status
status:
	@echo "$(YELLOW)Cluster Status:$(RST)"
	@echo "Username: $(USERNAME)"
	@echo "Server IP: $(SERVER_IP)"
	@echo "Worker IP: $(WORKER_IP)"
	@echo ""
	@if [ -f shared/token ]; then \
		echo "$(GRN)✓ Token file exists$(RST)"; \
	else \
		echo "$(RED)✗ Token file missing$(RST)"; \
	fi
	@if vagrant status 2>/dev/null | grep -q "running"; then \
		echo "$(GRN)✓ VMs are running$(RST)"; \
	else \
		echo "$(RED)✗ VMs are not running$(RST)"; \
	fi

# Check environment and prerequisites
check-env:
	@echo "$(YELLOW)[INFO] Checking prerequisites...$(RST)"
	@command -v vagrant >/dev/null 2>&1 || { echo "$(RED)[ERROR] Vagrant is not installed$(RST)"; exit 1; }
	@command -v vboxmanage >/dev/null 2>&1 || { echo "$(RED)[ERROR] VirtualBox is not installed$(RST)"; exit 1; }
	@echo "$(GRN)[SUCCESS] Prerequisites check passed$(RST)"
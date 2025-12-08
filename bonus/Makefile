# 42 IOT - Bonus CLI Makefile (VM GitLab Installation)
# =====================================================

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
NAME = bonus-cli
ENV_FILE = .env

# Load environment variables
ifneq (,$(wildcard $(ENV_FILE)))
    include $(ENV_FILE)
    export
endif

# Default values
GITLAB_VM_IP ?= 192.168.57.10
GITLAB_PORT ?= 8885
CLUSTER_NAME ?= $(shell whoami)
ARGOCD_NAMESPACE ?= argocd

# Detect the OS
UNAME_S := $(shell uname -s)

# Phony targets
.PHONY: help all up down clean fclean status gitlab-info gitlab-status logs check-env check-p3 print-header migrate-repo configure-argocd-repo reconfigure-port

# Default target
.DEFAULT_GOAL := help

# Help target
help: print-header
	@echo "$(YELLOW)Available commands:$(RST)"
	@echo ""
	@echo "$(GRN)  Setup:$(RST)"
	@echo "    $(BLU)up$(RST)                     Install GitLab CE in VM"
	@echo "    $(BLU)down$(RST)                   Uninstall GitLab CE"
	@echo "    $(BLU)clean$(RST)                  Clean GitLab resources"
	@echo "    $(BLU)fclean$(RST)                 Full cleanup"
	@echo ""
	@echo "$(GRN)  GitLab:$(RST)"
	@echo "    $(BLU)gitlab-info$(RST)           Show GitLab access information"
	@echo "    $(BLU)gitlab-status$(RST)         Check GitLab service status"
	@echo "    $(BLU)reconfigure-port$(RST)     Reconfigure GitLab to use port 8885"
	@echo "    $(BLU)migrate-repo$(RST)          Migrate repository from GitHub to GitLab"
	@echo "    $(BLU)configure-argocd-repo$(RST) Configure ArgoCD access to GitLab"
	@echo ""
	@echo "$(GRN)  Status:$(RST)"
	@echo "    $(BLU)status$(RST)                Show GitLab and ArgoCD status"
	@echo "    $(BLU)logs$(RST)                  View GitLab logs"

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
	@echo "$(BBLU)=======================> bonus <======================="
	@echo "$(RST)"
	@echo "$(YELLOW)GitLab, ArgoCD and K3D Integration$(RST)"
	@echo ""

# Check environment
check-env:
	@if [ ! -f "$(ENV_FILE)" ]; then \
		echo "$(YELLOW)[INFO] Creating .env file...$(RST)"; \
		echo "GITLAB_VM_IP=$(GITLAB_VM_IP)" > $(ENV_FILE); \
		echo "GITLAB_PORT=$(GITLAB_PORT)" >> $(ENV_FILE); \
		echo "CLUSTER_NAME=$(CLUSTER_NAME)" >> $(ENV_FILE); \
		echo "ARGOCD_NAMESPACE=$(ARGOCD_NAMESPACE)" >> $(ENV_FILE); \
		echo "$(GRN)[SUCCESS] .env file created$(RST)"; \
	fi

# Check if p3 is ready
check-p3:
	@echo "$(YELLOW)[INFO] Checking Part 3 (ArgoCD)...$(RST)"
	@if k3d cluster list 2>/dev/null | grep -q "$(CLUSTER_NAME)"; then \
		echo "$(GRN)[SUCCESS] Part 3 is ready$(RST)"; \
	else \
		echo "$(RED)[ERROR] Part 3 (K3D cluster) is not running$(RST)"; \
		echo "$(YELLOW)Please run 'cd ../p3 && make up' first$(RST)"; \
		exit 1; \
	fi

# Install GitLab CE in VM
up: check-env check-p3
	@echo "$(YELLOW)[INFO] Setting up GitLab CE in VM...$(RST)"
	@echo "$(YELLOW)[INFO] This installs GitLab CE directly in the VM (faster, simpler)$(RST)"
ifeq ($(UNAME_S),Linux)
	@echo "$(YELLOW)[INFO] Running on Linux...$(RST)"
	@./scripts/prerequisites.sh && ./scripts/gitlab-vm-install.sh
else ifeq ($(UNAME_S),Darwin)
	@echo "$(RED)[ERROR] Unsupported operating system for VM installation$(RST)"
	@exit 1
else
	@echo "$(RED)[ERROR] Unsupported operating system$(RST)"
	@exit 1
endif
	@echo "$(BGREEN)[SUCCESS] GitLab CE integration is ready!$(RST)"
	@echo "$(YELLOW)Deployment: VM Installation (systemd service)$(RST)"
	@echo ""
	@echo "$(YELLOW)━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━$(RST)"
	@echo "$(YELLOW)To access GitLab:$(RST)"
	@echo "$(BLU)  Run 'make gitlab-info' to get access information$(RST)"
	@echo "$(BLU)  From host: http://localhost:8885$(RST)"
	@echo "$(BLU)  From VM: http://localhost:8885$(RST)"
	@echo "$(BLU)  Via IP: http://$(GITLAB_VM_IP):8885$(RST)"
	@echo "$(YELLOW)━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━$(RST)"

# Stop and uninstall GitLab CE
down:
	@echo "$(YELLOW)[INFO] Uninstalling GitLab CE from VM...$(RST)"
	@sudo gitlab-ctl stop 2>/dev/null || true
	@sudo apt-get remove --purge -y gitlab-ce 2>/dev/null || true
	@sudo rm -rf /etc/gitlab /var/opt/gitlab /var/log/gitlab 2>/dev/null || true
	@echo "$(GRN)[SUCCESS] GitLab CE uninstalled$(RST)"

# Clean GitLab resources
clean: down
	@echo "$(YELLOW)[INFO] Cleaning GitLab resources...$(RST)"
	@echo "$(GRN)[SUCCESS] Cleanup completed$(RST)"

# Full cleanup
fclean: clean
	@echo "$(YELLOW)[INFO] Full cleanup...$(RST)"
	@echo "$(GRN)[SUCCESS] Full cleanup completed$(RST)"

# Show status
status:
	@echo "$(YELLOW)[INFO] GitLab and ArgoCD Status:$(RST)"
	@echo ""
	@if k3d cluster list 2>/dev/null | grep -q "$(CLUSTER_NAME)"; then \
		export KUBECONFIG=$$(k3d kubeconfig write $(CLUSTER_NAME) 2>/dev/null); \
		echo "$(YELLOW)GitLab Status (VM):$(RST)"; \
		sudo gitlab-ctl status 2>/dev/null || echo "$(RED)✗ GitLab not installed$(RST)"; \
		echo ""; \
		echo "$(YELLOW)ArgoCD Applications:$(RST)"; \
		kubectl get application -n $(ARGOCD_NAMESPACE) 2>/dev/null || echo "$(RED)✗ ArgoCD namespace not found$(RST)"; \
	else \
		echo "$(RED)✗ Cluster not running$(RST)"; \
	fi

# Show GitLab access information
gitlab-info:
	@echo "$(YELLOW)GitLab Access Information:$(RST)"
	@echo ""
	@echo "Open: http://localhost:8885 (from host)"; \
	echo "      http://$(GITLAB_VM_IP):8885 (via IP)"; \
	echo ""; \
	echo "Login: root"; \
	password=$$(sudo cat /etc/gitlab/initial_root_password 2>/dev/null | grep 'Password:' | cut -d' ' -f2 2>/dev/null || echo ""); \
	if [ -n "$$password" ]; then \
		echo "Password: $$password"; \
	else \
		echo "$(RED)✗ Could not retrieve password$(RST)"; \
		echo "Run: sudo cat /etc/gitlab/initial_root_password"; \
	fi
	@echo ""
	@echo "SSH Access:"
	@echo "  ssh://git@$(GITLAB_VM_IP):2222/root/repo.git"

# Check GitLab service status
gitlab-status:
	@echo "$(YELLOW)[INFO] Checking GitLab service status...$(RST)"
	@sudo gitlab-ctl status 2>/dev/null || echo "$(RED)✗ GitLab not installed$(RST)"

# Migrate repository from GitHub to GitLab
migrate-repo: check-p3
	@echo "$(YELLOW)[INFO] Migrating repository from GitHub to GitLab...$(RST)"
	@./scripts/migrate-repo.sh

# Configure ArgoCD repository credentials for GitLab
configure-argocd-repo: check-p3
	@echo "$(YELLOW)[INFO] Configuring ArgoCD repository credentials for GitLab...$(RST)"
	@export KUBECONFIG=$$(k3d kubeconfig write $(CLUSTER_NAME) 2>/dev/null); \
	PASS=$$(sudo cat /etc/gitlab/initial_root_password 2>/dev/null | grep 'Password:' | cut -d' ' -f2 2>/dev/null || echo ""); \
	if [ -z "$$PASS" ]; then \
		echo "$(RED)[ERROR] Could not retrieve GitLab root password$(RST)"; exit 1; \
	fi; \
	kubectl -n $(ARGOCD_NAMESPACE) delete secret gitlab-repo-credentials --ignore-not-found; \
	kubectl create secret generic gitlab-repo-credentials \
	  --from-literal=type=git \
	  --from-literal=url=http://$(GITLAB_VM_IP):8885/root/oel-bour-playground-argocd.git \
	  --from-literal=username=root \
	  --from-literal=password="$$PASS" \
	  --dry-run=client -o yaml \
	| kubectl label --local -f - argocd.argoproj.io/secret-type=repository -o yaml \
	| kubectl apply -n $(ARGOCD_NAMESPACE) -f -; \
	kubectl -n $(ARGOCD_NAMESPACE) annotate application oel-bour-playground-app argocd.argoproj.io/refresh=hard --overwrite || true; \
	echo "$(GRN)[SUCCESS] ArgoCD repo credential updated$(RST)"

# View GitLab logs
logs:
	@echo "$(YELLOW)[INFO] Fetching GitLab logs...$(RST)"
	@sudo tail -50 /var/log/gitlab/gitlab-rails/production.log 2>/dev/null || echo "$(RED)✗ Cannot fetch GitLab logs$(RST)"

# Reconfigure GitLab to use port 8885
reconfigure-port:
	@echo "$(YELLOW)[INFO] Reconfiguring GitLab to use port 8885...$(RST)"
	@./scripts/reconfigure-gitlab-port.sh

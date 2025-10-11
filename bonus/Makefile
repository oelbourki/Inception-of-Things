# 42 IOT - Bonus Project Makefile
# =================================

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
NAME = bonus
ENV_FILE = .env

# Load environment variables
ifneq (,$(wildcard $(ENV_FILE)))
    include $(ENV_FILE)
    export
endif

# Default values
USERNAME ?= oel-bour
CLUSTER_NAME ?= oel-bour
K3D_PORT ?= 80:80
K3D_SERVERS ?= 1
K3D_AGENTS ?= 3
ARGOCD_NAMESPACE ?= argocd
GITLAB_NAMESPACE ?= gitlab
DEV_NAMESPACE ?= dev
REPO_NAME ?= oelbourki
GITHUB_USERNAME ?= oelbourki
GITLAB_URL ?= http://localhost/gitlab/

# Detect the OS
UNAME_S := $(shell uname -s)

# Phony targets
.PHONY: help all up down clean fclean status services-info logs check-env print-header

# Default target
.DEFAULT_GOAL := help

# Help target
help: print-header
	@echo "$(YELLOW)Available commands:$(RST)"
	@echo ""
	@echo "$(GRN)  Setup:$(RST)"
	@echo "    $(BLU)up$(RST)           Setup complete CI/CD pipeline"
	@echo "    $(BLU)down$(RST)         Stop and clean up"
	@echo "    $(BLU)clean$(RST)        Clean up resources"
	@echo "    $(BLU)fclean$(RST)       Full cleanup including cluster deletion"
	@echo ""
	@echo "$(GRN)  Status:$(RST)"
	@echo "    $(BLU)status$(RST)       Show pipeline status"
	@echo "    $(BLU)services-info$(RST) Show service access information"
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
	@echo "$(BBLU)=====================> bonus <======================"
	@echo "$(RST)"
	@echo "$(YELLOW)Complete GitOps CI/CD Pipeline$(RST)"
	@echo ""

# Main targets
all: check-env print-header up

# Quick start - just port forwarding (if everything is already deployed)
start-ports:
	@echo "$(YELLOW)[INFO] Starting port forwarding...$(RST)"
	@./start-ports.sh

# Setup without sudo (for testing when prerequisites are already installed)
up-no-sudo: check-env
	@echo "$(GRN)[INFO] Setting up CI/CD pipeline (no sudo)...$(RST)"
	@echo "$(YELLOW)[INFO] Running on Linux...$(RST)"
	@./scripts/k3d.sh && ./scripts/argocd.sh && ./scripts/gitlab.sh && ./scripts/dev.sh
	@echo "$(BGREEN)[SUCCESS] CI/CD pipeline is ready!$(RST)"
	@echo "$(YELLOW)[INFO] Starting port forwarding...$(RST)"
	@$(MAKE) start-ports

# Stop port forwarding
stop-ports:
	@echo "$(YELLOW)[INFO] Stopping port forwarding...$(RST)"
	@pkill -f "kubectl port-forward" || true
	@echo "$(GRN)[SUCCESS] Port forwarding stopped$(RST)"


# Setup complete CI/CD pipeline
up: check-env
	@echo "$(GRN)[INFO] Setting up complete CI/CD pipeline...$(RST)"
ifeq ($(UNAME_S),Linux)
	@echo "$(YELLOW)[INFO] Running on Linux...$(RST)"
	@sudo ./scripts/prerequisities.sh && ./scripts/k3d.sh && ./scripts/argocd.sh && ./scripts/gitlab.sh && ./scripts/dev.sh
else ifeq ($(UNAME_S),Darwin)
	@echo "$(YELLOW)[INFO] Running on macOS...$(RST)"
	@./scripts/k3d.sh && ./scripts/argocd.sh && ./scripts/gitlab.sh && ./scripts/dev.sh
else
	@echo "$(RED)[ERROR] Unsupported operating system$(RST)"
	@exit 1
endif
	@echo "$(BGREEN)[SUCCESS] Complete CI/CD pipeline is ready!$(RST)"
	@echo "$(YELLOW)[INFO] Starting port forwarding...$(RST)"
	@$(MAKE) start-ports
	@echo "$(YELLOW)ArgoCD UI: http://localhost/argocd$(RST)"
	@echo "$(YELLOW)GitLab: http://localhost/gitlab$(RST)"
	@echo "$(YELLOW)Run 'make services-info' for credentials$(RST)"

# Stop and clean up
down:
	@echo "$(YELLOW)[INFO] Stopping CI/CD pipeline...$(RST)"
	@k3d cluster delete $(CLUSTER_NAME) 2>/dev/null || true
	@echo "$(GRN)[SUCCESS] Pipeline stopped$(RST)"

# Clean up resources
clean: down
	@echo "$(YELLOW)[INFO] Cleaning up resources...$(RST)"
	@rm -f shared/kubeconfig
	@rm -f .gitlab_password
	@rm -f confs/kubectl confs/kubectl.sha256
	@rm -rf /tmp/$(REPO_NAME)
	@echo "$(GRN)[SUCCESS] Cleanup complete$(RST)"

# Full cleanup including cluster deletion
fclean: clean
	@echo "$(YELLOW)[INFO] Performing full cleanup...$(RST)"
	@sudo k3d cluster delete $(CLUSTER_NAME) 2>/dev/null || true
	@echo "$(GRN)[SUCCESS] Full cleanup complete$(RST)"

# Show pipeline status
status:
	@echo "$(YELLOW)CI/CD Pipeline Status:$(RST)"
	@echo "Username: $(USERNAME)"
	@echo "Cluster: $(CLUSTER_NAME)"
	@echo "ArgoCD Namespace: $(ARGOCD_NAMESPACE)"
	@echo "GitLab Namespace: $(GITLAB_NAMESPACE)"
	@echo "Dev Namespace: $(DEV_NAMESPACE)"
	@echo ""
	@if k3d cluster list 2>/dev/null | grep -q "$(CLUSTER_NAME)"; then \
		echo "$(GRN)✓ K3D cluster is running$(RST)"; \
		echo ""; \
		echo "$(YELLOW)Cluster Status:$(RST)"; \
		kubectl get nodes 2>/dev/null || echo "$(RED)✗ Cannot connect to cluster$(RST)"; \
		echo ""; \
		echo "$(YELLOW)ArgoCD Status:$(RST)"; \
		kubectl get pods -n $(ARGOCD_NAMESPACE) 2>/dev/null || echo "$(RED)✗ ArgoCD not found$(RST)"; \
		echo ""; \
		echo "$(YELLOW)GitLab Status:$(RST)"; \
		kubectl get pods -n $(GITLAB_NAMESPACE) 2>/dev/null || echo "$(RED)✗ GitLab not found$(RST)"; \
		echo ""; \
		echo "$(YELLOW)Dev App Status:$(RST)"; \
		kubectl get pods -n $(DEV_NAMESPACE) 2>/dev/null || echo "$(RED)✗ Dev app not found$(RST)"; \
	else \
		echo "$(RED)✗ K3D cluster is not running$(RST)"; \
	fi

# Show service access information
services-info:
	@echo "$(YELLOW)Service Access Information:$(RST)"
	@echo ""
	@echo "$(BLU)ArgoCD:$(RST)"
	@echo "  URL: http://localhost/argocd"
	@echo "  Username: admin"
	@if [ -f .gitlab_password ]; then \
		argocd_password=$$(kubectl -n $(ARGOCD_NAMESPACE) get secret argocd-initial-admin-secret -o jsonpath="{.data.password}" 2>/dev/null | base64 -d 2>/dev/null || echo ""); \
		if [ -n "$$argocd_password" ]; then \
			echo "  Password: $$argocd_password"; \
		else \
			echo "  Password: Check with 'kubectl -n $(ARGOCD_NAMESPACE) get secret argocd-initial-admin-secret -o jsonpath=\"{.data.password}\" | base64 -d'"; \
		fi; \
	else \
		echo "  Password: Not available (run 'make up' first)"; \
	fi
	@echo ""
	@echo "$(BLU)GitLab:$(RST)"
	@echo "  URL: http://localhost/gitlab"
	@echo "  Username: root"
	@if [ -f .gitlab_password ]; then \
		gitlab_password=$$(cat .gitlab_password 2>/dev/null || echo ""); \
		if [ -n "$$gitlab_password" ]; then \
			echo "  Password: $$gitlab_password"; \
		else \
			echo "  Password: Not available"; \
		fi; \
	else \
		echo "  Password: Not available (run 'make up' first)"; \
	fi
	@echo ""
	@echo "$(BLU)Development App:$(RST)"
	@echo "  URL: http://localhost (via ArgoCD)"
	@echo "  Managed by: ArgoCD GitOps"

# View application logs
logs:
	@echo "$(YELLOW)[INFO] Fetching application logs...$(RST)"
	@if k3d cluster list 2>/dev/null | grep -q "$(CLUSTER_NAME)"; then \
		echo "$(YELLOW)ArgoCD Logs:$(RST)"; \
		kubectl logs -n $(ARGOCD_NAMESPACE) -l app.kubernetes.io/name=argocd-server --tail=10 2>/dev/null || echo "$(RED)✗ Cannot fetch ArgoCD logs$(RST)"; \
		echo ""; \
		echo "$(YELLOW)GitLab Logs:$(RST)"; \
		kubectl logs -n $(GITLAB_NAMESPACE) -l app=gitlab --tail=10 2>/dev/null || echo "$(RED)✗ Cannot fetch GitLab logs$(RST)"; \
		echo ""; \
		echo "$(YELLOW)Dev App Logs:$(RST)"; \
		kubectl logs -n $(DEV_NAMESPACE) --all-containers=true --tail=10 2>/dev/null || echo "$(RED)✗ Cannot fetch dev app logs$(RST)"; \
	else \
		echo "$(RED)✗ Cluster not running$(RST)"; \
	fi

# Check environment and prerequisites
check-env:
	@echo "$(YELLOW)[INFO] Checking prerequisites...$(RST)"
	@command -v docker >/dev/null 2>&1 || { echo "$(RED)[ERROR] Docker is not installed$(RST)"; exit 1; }
	@command -v kubectl >/dev/null 2>&1 || { echo "$(RED)[ERROR] kubectl is not installed$(RST)"; exit 1; }
	@command -v k3d >/dev/null 2>&1 || { echo "$(RED)[ERROR] k3d is not installed$(RST)"; exit 1; }
	@command -v curl >/dev/null 2>&1 || { echo "$(RED)[ERROR] curl is not installed$(RST)"; exit 1; }
	@command -v git >/dev/null 2>&1 || { echo "$(RED)[ERROR] git is not installed$(RST)"; exit 1; }
	@echo "$(GRN)[SUCCESS] Prerequisites check passed$(RST)"
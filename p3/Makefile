# 42 IOT - Project 3 Makefile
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
NAME = p3
ENV_FILE = .env

# Load environment variables
ifneq (,$(wildcard $(ENV_FILE)))
    include $(ENV_FILE)
    export
endif

# Default values - use current user if not set in .env
USERNAME ?= $(shell whoami)
CLUSTER_NAME ?= $(shell whoami)
K3D_PORT ?= 80:80@loadbalancer 8081:443@loadbalancer 8888:8888@loadbalancer
K3D_SERVERS ?= 1
K3D_AGENTS ?= 3
ARGOCD_NAMESPACE ?= argocd
DEV_NAMESPACE ?= dev

# Detect the OS
UNAME_S := $(shell uname -s)

# Phony targets
.PHONY: help all up down clean fclean cleanup-full cleanup-ns-nodes status argocd-info argocd-port-forward argocd-port-forward-bg patch-wil-service logs check-env print-header

# Default target
.DEFAULT_GOAL := help

# Help target
help: print-header
	@echo "$(YELLOW)Available commands:$(RST)"
	@echo ""
	@echo "$(GRN)  Setup:$(RST)"
	@echo "    $(BLU)up$(RST)           Setup and start GitOps environment"
	@echo "    $(BLU)down$(RST)         Stop and clean up"
	@echo "    $(BLU)clean$(RST)        Clean up resources"
	@echo "    $(BLU)fclean$(RST)       Full cleanup including cluster deletion"
	@echo ""
	@echo "$(GRN)  Cleanup:$(RST)"
	@echo "    $(BLU)cleanup-full$(RST)      Complete system cleanup (all clusters, Docker, kubectl config)"
	@echo "    $(BLU)cleanup-ns-nodes$(RST)  Clean namespaces and nodes only"
	@echo ""
	@echo "$(GRN)  Access:$(RST)"
	@echo "    $(BLU)argocd-info$(RST)          Show ArgoCD access information"
	@echo "    $(BLU)argocd-port-forward$(RST)  Start ArgoCD port-forward (8081:443) - foreground"
	@echo "    $(BLU)argocd-port-forward-bg$(RST)  Start ArgoCD port-forward in background"
	@echo "    $(BLU)patch-wil-service$(RST)    Patch Wil app service to LoadBalancer (for http://localhost:8888)"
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
	@echo "$(BBLU)=======================> p3 <======================="
	@echo "$(RST)"
	@echo "$(YELLOW)GitOps with ArgoCD and K3D$(RST)"
	@echo ""

# Main targets
all: check-env print-header up

# Setup and start GitOps environment
up: check-env
	@echo "$(GRN)[INFO] Setting up GitOps environment...$(RST)"
ifeq ($(UNAME_S),Linux)
	@echo "$(YELLOW)[INFO] Running on Linux...$(RST)"
	@sudo ./scripts/prerequisites.sh && ./scripts/k3d.sh && ./scripts/argocd.sh && ./scripts/dev.sh
else ifeq ($(UNAME_S),Darwin)
	@echo "$(YELLOW)[INFO] Running on macOS...$(RST)"
	@./scripts/k3d.sh && ./scripts/argocd.sh && ./scripts/dev.sh
else
	@echo "$(RED)[ERROR] Unsupported operating system$(RST)"
	@exit 1
endif
	@echo "$(BGREEN)[SUCCESS] GitOps environment is ready!$(RST)"
	@echo "$(YELLOW)Cluster: $(CLUSTER_NAME)$(RST)"
	@echo "$(YELLOW)Wil App: http://localhost:8888/$(RST)"
	@echo ""
	@echo "$(YELLOW)━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━$(RST)"
	@echo "$(YELLOW)To access ArgoCD:$(RST)"
	@echo "$(BLU)  Direct access: http://localhost:8081/$(RST)"
	@echo "$(BLU)  (No port-forward needed! Configured via Ingress/Traefik)$(RST)"
	@echo "$(BLU)  Run 'make argocd-info' to get credentials$(RST)"
	@echo "$(YELLOW)━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━$(RST)"

# Stop and clean up
down:
	@echo "$(YELLOW)[INFO] Stopping GitOps environment...$(RST)"
	@echo "$(YELLOW)Cluster name: $(CLUSTER_NAME)$(RST)"
	@k3d cluster delete $(CLUSTER_NAME) 2>/dev/null || true
	@echo "$(GRN)[SUCCESS] Environment stopped$(RST)"

# Clean up resources
clean: down
	@echo "$(YELLOW)[INFO] Cleaning up resources...$(RST)"
	@rm -f shared/kubeconfig
	@echo "$(GRN)[SUCCESS] Cleanup complete$(RST)"

# Full cleanup including cluster deletion
fclean: clean
	@echo "$(YELLOW)[INFO] Performing full cleanup...$(RST)"
	@echo "$(YELLOW)Cluster name: $(CLUSTER_NAME)$(RST)"
	@k3d cluster delete $(CLUSTER_NAME) 2>/dev/null || true
	@echo "$(GRN)[SUCCESS] Full cleanup complete$(RST)"

# Complete system cleanup using cleanup.sh script
cleanup-full:
	@echo "$(YELLOW)[INFO] Running complete system cleanup...$(RST)"
	@echo "$(RED)[WARNING] This will clean ALL clusters, Docker resources, and kubectl config$(RST)"
	@./scripts/cleanup.sh

# Clean namespaces and nodes only
cleanup-ns-nodes:
	@echo "$(YELLOW)[INFO] Cleaning namespaces and nodes...$(RST)"
	@./scripts/cleanup-ns-nodes.sh

# Show cluster and application status
status:
	@echo "$(YELLOW)GitOps Environment Status:$(RST)"
	@echo "Username: $(USERNAME)"
	@echo "Cluster: $(CLUSTER_NAME)"
	@echo "ArgoCD Namespace: $(ARGOCD_NAMESPACE)"
	@echo "Dev Namespace: $(DEV_NAMESPACE)"
	@echo ""
	@if k3d cluster list 2>/dev/null | grep -q "$(CLUSTER_NAME)"; then \
		echo "$(GRN)✓ K3D cluster is running$(RST)"; \
		echo ""; \
		export KUBECONFIG=$$(k3d kubeconfig write $(CLUSTER_NAME) 2>/dev/null); \
		echo "$(YELLOW)Cluster Status:$(RST)"; \
		kubectl get nodes 2>/dev/null || echo "$(RED)✗ Cannot connect to cluster$(RST)"; \
		echo ""; \
		echo "$(YELLOW)ArgoCD Status:$(RST)"; \
		export KUBECONFIG=$$(k3d kubeconfig write $(CLUSTER_NAME) 2>/dev/null); \
		kubectl get pods -n $(ARGOCD_NAMESPACE) 2>/dev/null || echo "$(RED)✗ ArgoCD not found$(RST)"; \
		echo ""; \
		echo "$(YELLOW)Dev App Status:$(RST)"; \
		export KUBECONFIG=$$(k3d kubeconfig write $(CLUSTER_NAME) 2>/dev/null); \
		kubectl get pods -n $(DEV_NAMESPACE) 2>/dev/null || echo "$(RED)✗ Dev app not found$(RST)"; \
	else \
		echo "$(RED)✗ K3D cluster is not running$(RST)"; \
	fi

# Show ArgoCD access information
argocd-info:
	@echo "$(YELLOW)ArgoCD Access Information:$(RST)"
	@echo ""
	@echo "To access ArgoCD UI:"
	@echo "  kubectl port-forward service/argocd-server -n $(ARGOCD_NAMESPACE) 8081:80"
	@echo ""
	@echo "Then open browser: http://localhost:8081/ (HTTP - insecure mode enabled)"
	@echo ""
	@echo "Login: admin"
	@if k3d cluster list 2>/dev/null | grep -q "$(CLUSTER_NAME)"; then \
		export KUBECONFIG=$$(k3d kubeconfig write $(CLUSTER_NAME) 2>/dev/null); \
		password=$$(kubectl -n $(ARGOCD_NAMESPACE) get secret argocd-initial-admin-secret -o jsonpath="{.data.password}" 2>/dev/null | base64 -d 2>/dev/null || echo ""); \
		if [ -n "$$password" ]; then \
			echo "Password: $$password"; \
		else \
			echo "$(RED)✗ Password not available$(RST)"; \
		fi; \
	else \
		echo "$(RED)✗ Cluster not running$(RST)"; \
	fi

# Start ArgoCD port-forward
argocd-port-forward:
	@echo "$(YELLOW)[INFO] Starting ArgoCD port-forward...$(RST)"
	@./scripts/argocd-port-forward.sh

# Start ArgoCD port-forward in background
argocd-port-forward-bg:
	@echo "$(YELLOW)[INFO] Starting ArgoCD port-forward in background...$(RST)"
	@if k3d cluster list 2>/dev/null | grep -q "$(CLUSTER_NAME)"; then \
		export KUBECONFIG=$$(k3d kubeconfig write $(CLUSTER_NAME) 2>/dev/null); \
		if pgrep -f "kubectl.*port-forward.*argocd-server.*8081" > /dev/null; then \
			echo "$(GRN)Port-forward is already running$(RST)"; \
		else \
			nohup kubectl port-forward service/argocd-server -n $(ARGOCD_NAMESPACE) 8081:443 > /dev/null 2>&1 & \
			sleep 2; \
			if pgrep -f "kubectl.*port-forward.*argocd-server.*8081" > /dev/null; then \
				echo "$(GRN)✓ Port-forward started in background$(RST)"; \
				echo "$(YELLOW)Access ArgoCD at: https://localhost:8081$(RST)"; \
				echo "$(YELLOW)To stop: pkill -f 'kubectl.*port-forward.*argocd-server.*8081'$(RST)"; \
			else \
				echo "$(RED)✗ Failed to start port-forward$(RST)"; \
			fi; \
		fi; \
	else \
		echo "$(RED)✗ Cluster not running$(RST)"; \
	fi

# Patch Wil app service to LoadBalancer for direct access
patch-wil-service:
	@echo "$(YELLOW)[INFO] Patching Wil app service to LoadBalancer...$(RST)"
	@./scripts/patch-wil-service.sh

# View application logs
logs:
	@echo "$(YELLOW)[INFO] Fetching application logs...$(RST)"
	@if k3d cluster list 2>/dev/null | grep -q "$(CLUSTER_NAME)"; then \
		export KUBECONFIG=$$(k3d kubeconfig write $(CLUSTER_NAME) 2>/dev/null); \
		echo "$(YELLOW)ArgoCD Logs:$(RST)"; \
		kubectl logs -n $(ARGOCD_NAMESPACE) -l app.kubernetes.io/name=argocd-server --tail=10 2>/dev/null || echo "$(RED)✗ Cannot fetch ArgoCD logs$(RST)"; \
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
	@echo "$(GRN)[SUCCESS] Prerequisites check passed$(RST)"


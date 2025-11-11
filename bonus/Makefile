# 42 IOT - Bonus (GitLab Integration) Makefile
# ===============================================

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

# Default values - use current user if not set in .env
USERNAME ?= $(shell whoami)
CLUSTER_NAME ?= $(shell whoami)
GITLAB_NAMESPACE ?= gitlab
ARGOCD_NAMESPACE ?= argocd
DEV_NAMESPACE ?= dev
GITLAB_DOMAIN ?= gitlab.k3d.gitlab.com

# Detect the OS
UNAME_S := $(shell uname -s)

# Phony targets
.PHONY: help all up up-full down clean fclean status gitlab-info logs check-env check-p3 print-header gitlab-port-forward migrate-repo configure-argocd-repo

# Default target
.DEFAULT_GOAL := help

# Help target
help: print-header
	@echo "$(YELLOW)Available commands:$(RST)"
	@echo ""
	@echo "$(GRN)  Setup:$(RST)"
	@echo "    $(BLU)up$(RST)                    Setup and install GitLab (Simplified - faster)"
	@echo "    $(BLU)up-full$(RST)               Setup and install GitLab (Full - all features)"
	@echo "    $(BLU)down$(RST)                  Uninstall GitLab (keeps Part 3)"
	@echo "    $(BLU)clean$(RST)                 Clean GitLab resources"
	@echo "    $(BLU)fclean$(RST)                Full cleanup including GitLab removal"
	@echo ""
	@echo "$(GRN)  GitLab:$(RST)"
	@echo "    $(BLU)gitlab-info$(RST)           Show GitLab access information"
	@echo "    $(BLU)gitlab-port-forward$(RST)   Start GitLab port-forward (optional)"
	@echo "    $(BLU)migrate-repo$(RST)          Migrate repository from GitHub to GitLab"
	@echo "    $(BLU)configure-argocd-repo$(RST) Configure ArgoCD access to private GitLab repos"
	@echo ""
	@echo "$(GRN)  Status:$(RST)"
	@echo "    $(BLU)status$(RST)                Show GitLab and ArgoCD status"
	@echo "    $(BLU)logs$(RST)                  View GitLab logs"
	@echo "    $(BLU)check-env$(RST)             Validate environment and prerequisites"
	@echo "    $(BLU)check-p3$(RST)              Check if Part 3 (ArgoCD) is running"
	@echo ""
	@echo "$(GRN)  Info:$(RST)"
	@echo "    $(BLU)help$(RST)                  Show this help message"
	@echo ""

# Print project header
print-header:
	@echo "$(BBLU)===================================================="
	@echo "$(BBLU)"
	@echo "$(BBLU)\033[17G██████╗░███████╗███╗░░██╗██╗░░░██╗"
	@echo "$(BBLU)\033[17G██╔══██╗██╔════╝████╗░██║██║░░░██║"
	@echo "$(BBLU)\033[17G██████╦╝█████╗░░██╔██╗██║██║░░░██║"
	@echo "$(BBLU)\033[17G██╔══██╗██╔══╝░░██║╚████║██║░░░██║"
	@echo "$(BBLU)\033[17G██████╦╝███████╗██║░╚███║╚██████╔╝"
	@echo "$(BBLU)\033[17G╚═════╝░╚══════╝╚═╝░░╚══╝░╚═════╝░"
	@echo "$(BBLU)"
	@echo "$(BBLU)         GitLab Integration Setup"
	@echo "$(BBLU)====================================================$(RST)"
	@echo ""

# Check environment and prerequisites
check-env:
	@echo "$(YELLOW)[INFO] Checking prerequisites...$(RST)"
	@command -v docker >/dev/null 2>&1 || { echo "$(RED)[ERROR] Docker is not installed$(RST)"; exit 1; }
	@command -v kubectl >/dev/null 2>&1 || { echo "$(RED)[ERROR] kubectl is not installed$(RST)"; exit 1; }
	@command -v k3d >/dev/null 2>&1 || { echo "$(RED)[ERROR] k3d is not installed$(RST)"; exit 1; }
	@command -v helm >/dev/null 2>&1 || { echo "$(RED)[ERROR] helm is not installed$(RST)"; exit 1; }
	@command -v git >/dev/null 2>&1 || { echo "$(RED)[ERROR] git is not installed$(RST)"; exit 1; }
	@if ! kubectl get namespace $(ARGOCD_NAMESPACE) >/dev/null 2>&1; then \
		echo "$(RED)[ERROR] Part 3 (ArgoCD) not found. Please run Part 3 setup first.$(RST)"; \
		exit 1; \
	fi
	@echo "$(GRN)[SUCCESS] Prerequisites check passed$(RST)"

# Check if Part 3 is running
check-p3:
	@echo "$(YELLOW)[INFO] Checking Part 3 (ArgoCD)...$(RST)"
	@if ! k3d cluster list 2>/dev/null | grep -q "$(CLUSTER_NAME)"; then \
		echo "$(RED)[ERROR] K3D cluster '$(CLUSTER_NAME)' not found$(RST)"; \
		echo "$(YELLOW)Please run Part 3 setup first: cd p3 && make up$(RST) CLUSTER_NAME: $(CLUSTER_NAME)"; \
		exit 1; \
	fi
	@if ! kubectl get namespace $(ARGOCD_NAMESPACE) >/dev/null 2>&1; then \
		echo "$(RED)[ERROR] ArgoCD namespace not found$(RST)"; \
		echo "$(YELLOW)Please run Part 3 setup first: cd p3 && make up$(RST) NAMESPACE: $(ARGOCD_NAMESPACE)"; \
		exit 1; \
	fi
	@echo "$(GRN)[SUCCESS] Part 3 is ready$(RST)"

# Setup and install GitLab (Simplified - faster, lighter)
up: check-env check-p3
	@echo "$(YELLOW)[INFO] Setting up GitLab integration (Simplified deployment)...$(RST)"
	@echo "$(YELLOW)[INFO] Using simplified configuration (30-40% faster, 50% less resources)$(RST)"
ifeq ($(UNAME_S),Linux)
	@echo "$(YELLOW)[INFO] Running on Linux...$(RST)"
	@./scripts/prerequisites.sh && ./scripts/gitlab-simplified.sh
else ifeq ($(UNAME_S),Darwin)
	@echo "$(YELLOW)[INFO] Running on macOS...$(RST)"
	@./scripts/prerequisites.sh && ./scripts/gitlab-simplified.sh
else
	@echo "$(RED)[ERROR] Unsupported operating system$(RST)"
	@exit 1
endif
	@echo "$(BGREEN)[SUCCESS] GitLab integration is ready!$(RST)"
	@echo "$(YELLOW)Cluster: $(CLUSTER_NAME)$(RST)"
	@echo "$(YELLOW)Deployment: Simplified (Registry, KAS, MinIO disabled)$(RST)"
	@echo ""
	@echo "$(YELLOW)━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━$(RST)"
	@echo "$(YELLOW)To access GitLab:$(RST)"
	@echo "$(BLU)  Run 'make gitlab-info' to get access information$(RST)"
	@echo "$(BLU)  Direct access via Ingress: http://$(GITLAB_DOMAIN):8181$(RST)"
	@echo "$(YELLOW)━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━$(RST)"

# Stop and clean up GitLab
down:
	@echo "$(YELLOW)[INFO] Uninstalling GitLab...$(RST)"
	@if [ -n "$$ (helm list -n $(GITLAB_NAMESPACE) 2>/dev/null | grep gitlab)" ]; then \
		helm uninstall gitlab -n $(GITLAB_NAMESPACE) 2>/dev/null || true; \
		echo "$(GRN)[SUCCESS] GitLab uninstalled$(RST)"; \
	else \
		echo "$(YELLOW)[INFO] GitLab not installed$(RST)"; \
	fi

# Clean GitLab resources
clean: down
	@echo "$(YELLOW)[INFO] Cleaning GitLab namespace...$(RST)"
	@kubectl delete namespace $(GITLAB_NAMESPACE) 2>/dev/null || true
	@echo "$(GRN)[SUCCESS] Cleanup completed$(RST)"

# Full cleanup
fclean: clean
	@echo "$(YELLOW)[INFO] Full cleanup...$(RST)"
	@echo "$(GRN)[SUCCESS] Full cleanup completed$(RST)"

# Setup and install GitLab (Full - all features)
up-full: check-env check-p3
	@echo "$(YELLOW)[INFO] Setting up GitLab integration (Full deployment)...$(RST)"
	@echo "$(YELLOW)[INFO] This includes all features: Registry, KAS, MinIO, Exporter$(RST)"
ifeq ($(UNAME_S),Linux)
	@echo "$(YELLOW)[INFO] Running on Linux...$(RST)"
	@./scripts/prerequisites.sh && ./scripts/gitlab.sh
else ifeq ($(UNAME_S),Darwin)
	@echo "$(YELLOW)[INFO] Running on macOS...$(RST)"
	@./scripts/prerequisites.sh && ./scripts/gitlab.sh
else
	@echo "$(RED)[ERROR] Unsupported operating system$(RST)"
	@exit 1
endif
	@echo "$(BGREEN)[SUCCESS] GitLab integration is ready!$(RST)"
	@echo "$(YELLOW)Cluster: $(CLUSTER_NAME)$(RST)"
	@echo "$(YELLOW)Deployment: Full (all features enabled)$(RST)"
	@echo ""
	@echo "$(YELLOW)━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━$(RST)"
	@echo "$(YELLOW)To access GitLab:$(RST)"
	@echo "$(BLU)  Run 'make gitlab-info' to get access information$(RST)"
	@echo "$(BLU)  Direct access via Ingress: http://$(GITLAB_DOMAIN):8181$(RST)"
	@echo "$(YELLOW)━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━$(RST)"

# Show status
status:
	@echo "$(YELLOW)[INFO] GitLab and ArgoCD Status:$(RST)"
	@echo ""
	@if k3d cluster list 2>/dev/null | grep -q "$(CLUSTER_NAME)"; then \
		export KUBECONFIG=$$(k3d kubeconfig write $(CLUSTER_NAME) 2>/dev/null); \
		echo "$(YELLOW)GitLab Namespace:$(RST)"; \
		kubectl get pods -n $(GITLAB_NAMESPACE) 2>/dev/null || echo "$(RED)✗ GitLab namespace not found$(RST)"; \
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
	@if k3d cluster list 2>/dev/null | grep -q "$(CLUSTER_NAME)"; then \
		export KUBECONFIG=$$(k3d kubeconfig write $(CLUSTER_NAME) 2>/dev/null); \
		if kubectl get namespace $(GITLAB_NAMESPACE) >/dev/null 2>&1; then \
			echo "Open: http://$(GITLAB_DOMAIN):8181"; \
			echo "(ensure /etc/hosts has '127.0.0.1 $(GITLAB_DOMAIN)')"; \
			echo ""; \
			echo "Login: root"; \
			password=$$(kubectl get secret gitlab-gitlab-initial-root-password -n $(GITLAB_NAMESPACE) -o jsonpath="{.data.password}" 2>/dev/null | base64 -d 2>/dev/null || echo ""); \
			if [ -n "$$password" ]; then \
				echo "Password: $$password"; \
			else \
				echo "$(RED)✗ Password not available$(RST)"; \
			fi; \
			echo ""; \
			echo "To get password manually:"; \
			echo "  kubectl get secret gitlab-gitlab-initial-root-password -n $(GITLAB_NAMESPACE) -o jsonpath='{.data.password}' | base64 -d"; \
		else \
			echo "$(RED)✗ GitLab not installed$(RST)"; \
			echo "Run 'make up' to install GitLab"; \
		fi; \
	else \
		echo "$(RED)✗ Cluster not running$(RST)"; \
	fi

# Start GitLab port-forward
gitlab-port-forward:
	@echo "$(YELLOW)[INFO] Starting GitLab port-forward...$(RST)"
	@if k3d cluster list 2>/dev/null | grep -q "$(CLUSTER_NAME)"; then \
		export KUBECONFIG=$$(k3d kubeconfig write $(CLUSTER_NAME) 2>/dev/null); \
		if pgrep -f "kubectl.*port-forward.*gitlab-webservice.*80:8181" > /dev/null; then \
			echo "$(GRN)Port-forward is already running$(RST)"; \
		else \
			nohup kubectl port-forward svc/gitlab-webservice-default -n $(GITLAB_NAMESPACE) 80:8181 > /dev/null 2>&1 & \
			sleep 2; \
			if pgrep -f "kubectl.*port-forward.*gitlab-webservice.*80:8181" > /dev/null; then \
				echo "$(GRN)✓ Port-forward started in background$(RST)"; \
				echo "$(YELLOW)Access GitLab at: http://localhost (port-forward)$(RST)"; \
				echo "$(YELLOW)Note: http://$(GITLAB_DOMAIN) requires Ingress + k3d port mapping$(RST)"; \
				echo "$(YELLOW)To stop: pkill -f 'kubectl.*port-forward.*gitlab-webservice.*80:8181'$(RST)"; \
			else \
				echo "$(RED)✗ Failed to start port-forward$(RST)"; \
			fi; \
		fi; \
	else \
		echo "$(RED)✗ Cluster not running$(RST)"; \
	fi

# Migrate repository from GitHub to GitLab
migrate-repo: check-p3
	@echo "$(YELLOW)[INFO] Migrating repository from GitHub to GitLab...$(RST)"
	@./scripts/migrate-repo.sh

# Configure ArgoCD to authenticate against the in-cluster GitLab (for private repos)
configure-argocd-repo: check-p3
	@echo "$(YELLOW)[INFO] Configuring ArgoCD repository credentials for GitLab (repo-specific)...$(RST)"
	@export KUBECONFIG=$$(k3d kubeconfig write $(CLUSTER_NAME) 2>/dev/null); \
	if ! kubectl get namespace $(GITLAB_NAMESPACE) >/dev/null 2>&1; then \
		echo "$(RED)[ERROR] GitLab namespace '$(GITLAB_NAMESPACE)' not found$(RST)"; exit 1; \
	fi; \
	PASS=$$(kubectl -n $(GITLAB_NAMESPACE) get secret gitlab-gitlab-initial-root-password -o jsonpath='{.data.password}' 2>/dev/null | base64 -d 2>/dev/null || echo ""); \
	if [ -z "$$PASS" ]; then \
		echo "$(RED)[ERROR] Could not retrieve GitLab root password$(RST)"; exit 1; \
	fi; \
	kubectl -n $(ARGOCD_NAMESPACE) delete secret gitlab-repo-credentials --ignore-not-found; \
	kubectl create secret generic gitlab-repo-credentials \
	  --from-literal=type=git \
	  --from-literal=url=http://gitlab-webservice-default.gitlab.svc:8181/root/wil-playground-argocd.git \
	  --from-literal=username=root \
	  --from-literal=password="$$PASS" \
	  --dry-run=client -o yaml \
	| kubectl label --local -f - argocd.argoproj.io/secret-type=repository -o yaml \
	| kubectl apply -n $(ARGOCD_NAMESPACE) -f -; \
	kubectl -n $(ARGOCD_NAMESPACE) annotate application wil-playground-app argocd.argoproj.io/refresh=hard --overwrite || true; \
	echo "$(GRN)[SUCCESS] ArgoCD repo credential updated for private repo$(RST)"

# View GitLab logs
logs:
	@echo "$(YELLOW)[INFO] Fetching GitLab logs...$(RST)"
	@if k3d cluster list 2>/dev/null | grep -q "$(CLUSTER_NAME)"; then \
		export KUBECONFIG=$$(k3d kubeconfig write $(CLUSTER_NAME) 2>/dev/null); \
		kubectl logs -n $(GITLAB_NAMESPACE) -l app=webservice --tail=20 2>/dev/null || echo "$(RED)✗ Cannot fetch GitLab logs$(RST)"; \
	else \
		echo "$(RED)✗ Cluster not running$(RST)"; \
	fi


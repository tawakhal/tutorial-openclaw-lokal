.PHONY: help install up down logs status shell config doctor health update backup test clean clean-data report test-telegram nas-report cctv-report plts-report install-demo-cron

# Load environment variables if .env exists
ifneq (,$(wildcard .env))
include .env
export
endif

# Colors for output
RED=\033[0;31m
GREEN=\033[0;32m
YELLOW=\033[1;33m
BLUE=\033[0;34m
NC=\033[0m # No Color

help: ## Show this help message
	@echo "$(BLUE)OpenClaw Production Management Commands$(NC)"
	@echo ""
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | sort | awk 'BEGIN {FS = ":.*?## "}; {printf "  $(GREEN)%-15s$(NC) %s\n", $$1, $$2}'
	@echo ""

install: ## Full installation (pipx, podman-compose, setup)
	@echo "$(BLUE)[INFO]$(NC) Starting OpenClaw installation..."
	@bash scripts/install.sh

up: ## Start OpenClaw services
	@echo "$(BLUE)[INFO]$(NC) Starting OpenClaw..."
	@podman-compose up -d
	@echo "$(GREEN)[SUCCESS]$(NC) OpenClaw started"
	@echo "$(YELLOW)[INFO]$(NC) Access Control UI on local network: http://<server-ip>:${OPENCLAW_PORT}"

down: ## Stop OpenClaw services
	@echo "$(BLUE)[INFO]$(NC) Stopping OpenClaw..."
	@podman-compose down
	@echo "$(GREEN)[SUCCESS]$(NC) OpenClaw stopped"

logs: ## View live logs (Ctrl+C to exit)
	@echo "$(BLUE)[INFO]$(NC) Showing OpenClaw logs (Ctrl+C to exit)..."
	@podman-compose logs -f

status: ## Check container status and health
	@echo "$(BLUE)[INFO]$(NC) Container Status:"
	@podman-compose ps
	@echo ""
	@echo "$(BLUE)[INFO]$(NC) Health Check:"
	@bash scripts/health-check.sh

shell: ## Open shell inside OpenClaw container
	@echo "$(BLUE)[INFO]$(NC) Opening shell in OpenClaw container..."
	@podman exec -it openclaw /bin/sh

config: ## Edit configuration files
	@echo "$(BLUE)[INFO]$(NC) Configuration files:"
	@echo "  1. .env (environment variables)"
	@echo "  2. podman-compose.yml (compose configuration)"
	@echo "  3. ./data/ (OpenClaw data directory)"
	@echo ""
	@read -p "Edit .env file? (y/N): " edit; \
	if [ "$$edit" = "y" ] || [ "$$edit" = "Y" ]; then \
		$${EDITOR:-nano} .env; \
	fi

doctor: ## Run OpenClaw doctor (diagnostics)
	@echo "$(BLUE)[INFO]$(NC) Running OpenClaw doctor..."
	@podman exec openclaw openclaw doctor || echo "$(YELLOW)[WARN]$(NC) Make sure OpenClaw is running (make up)"

health: ## Run health check
	@echo "$(BLUE)[INFO]$(NC) Running health check..."
	@bash scripts/health-check.sh

update: ## Update OpenClaw to latest version
	@echo "$(BLUE)[INFO]$(NC) Updating OpenClaw..."
	@echo "$(YELLOW)[WARN]$(NC) This will pull the latest image and restart the container"
	@read -p "Continue? (y/N): " confirm; \
	if [ "$$confirm" = "y" ] || [ "$$confirm" = "Y" ]; then \
		podman pull ghcr.io/openclaw/openclaw:latest; \
		podman-compose down; \
		podman-compose up -d; \
		echo "$(GREEN)[SUCCESS]$(NC) OpenClaw updated"; \
	else \
		echo "$(YELLOW)[INFO]$(NC) Update cancelled"; \
	fi

backup: ## Create backup of data directory
	@echo "$(BLUE)[INFO]$(NC) Creating backup..."
	@tar -czf backup-$$(date +%Y%m%d-%H%M%S).tar.gz ./data
	@echo "$(GREEN)[SUCCESS]$(NC) Backup created: backup-$$(date +%Y%m%d-%H%M%S).tar.gz"

test: ## Validate setup and configuration
	@echo "$(BLUE)[INFO]$(NC) Running validation tests..."
	@bash scripts/test-setup.sh

report: ## Send daily server report to Telegram
	@echo "$(BLUE)[INFO]$(NC) Sending daily report to Telegram..."
	@bash scripts/daily-report.sh | bash scripts/send-telegram.sh

test-telegram: ## Send test message to Telegram
	@echo "$(BLUE)[INFO]$(NC) Sending Telegram test message..."
	@bash scripts/send-telegram.sh "Test message from OpenClaw setup on $$(hostname)"

nas-report: ## Send NAS capacity report to Telegram
	@echo "$(BLUE)[INFO]$(NC) Sending NAS report to Telegram..."
	@bash scripts/nas-report.sh | bash scripts/send-telegram.sh

cctv-report: ## Send CCTV storage report to Telegram
	@echo "$(BLUE)[INFO]$(NC) Sending CCTV report to Telegram..."
	@bash scripts/cctv-report.sh | bash scripts/send-telegram.sh

plts-report: ## Send PLTS battery report to Telegram
	@echo "$(BLUE)[INFO]$(NC) Sending PLTS report to Telegram..."
	@bash scripts/plts-report.sh | bash scripts/send-telegram.sh

install-demo-cron: ## Install NAS/CCTV/PLTS Telegram schedules
	@echo "$(BLUE)[INFO]$(NC) Installing demo telemetry schedules..."
	@bash scripts/install-demo-cron.sh

clean: ## Stop and remove containers (keeps data)
	@echo "$(RED)[WARN]$(NC) This will stop and remove OpenClaw containers"
	@read -p "Continue? (y/N): " confirm; \
	if [ "$$confirm" = "y" ] || [ "$$confirm" = "Y" ]; then \
		podman-compose down; \
		podman secret rm gateway_token model_api_key 2>/dev/null || true; \
		echo "$(GREEN)[SUCCESS]$(NC) Containers removed"; \
	else \
		echo "$(YELLOW)[INFO]$(NC) Cancelled"; \
	fi

clean-data: ## Remove all data (DANGEROUS!)
	@echo "$(RED)[DANGER]$(NC) This will DELETE ALL DATA in ./data directory"
	@echo "$(RED)[DANGER]$(NC) This action CANNOT be undone!"
	@read -p "Type 'yes' to confirm: " confirm; \
	if [ "$$confirm" = "yes" ]; then \
		rm -rf ./data/*; \
		touch ./data/.gitkeep; \
		echo "$(GREEN)[SUCCESS]$(NC) Data directory cleaned"; \
	else \
		echo "$(YELLOW)[INFO]$(NC) Cancelled"; \
	fi

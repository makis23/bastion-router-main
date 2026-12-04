# Bastion Router Makefile
# Essential commands for SSH tunnel management

# Project configuration
PROJECT_NAME := bastion-router
CONTAINER_NAME := bastion-router
DOCKER_COMPOSE := docker-compose

# Colors for output
BLUE := \033[0;34m
GREEN := \033[0;32m
YELLOW := \033[1;33m
RED := \033[0;31m
NC := \033[0m # No Color

.PHONY: help setup build start stop status list logs clean connect stop-tunnels

# Default target - runs when you just type 'make'
.DEFAULT_GOAL := setup

setup: ## Complete setup - build, start, and connect to all services
	@echo "$(BLUE)🚀 Setting up Bastion Router$(NC)"
	@echo "=================================="
	@$(MAKE) build
	@$(MAKE) fix-permissions
	@$(MAKE) start
	@echo "$(YELLOW)Connecting to all services...$(NC)"
	@docker exec -it $(CONTAINER_NAME) /app/scripts/start.sh connect redis
	@docker exec -it $(CONTAINER_NAME) /app/scripts/start.sh connect postgresql
	@docker exec -it $(CONTAINER_NAME) /app/scripts/start.sh connect clickhouse
	@echo "$(GREEN)✅ Setup complete! All tunnels active.$(NC)"
	@$(MAKE) status

help: ## Show available commands
	@echo "$(BLUE)Bastion Router - SSH Tunnel Manager$(NC)"
	@echo "====================================="
	@echo ""
	@awk 'BEGIN {FS = ":.*?## "} /^[a-zA-Z_-]+:.*?## / {printf "  $(GREEN)%-15s$(NC) %s\n", $$1, $$2}' $(MAKEFILE_LIST)
	@echo ""
	@echo "$(YELLOW)Quick start: make setup$(NC)"

build: ## Build the Docker image
	@echo "$(BLUE)🔨 Building Docker image...$(NC)"
	@docker version > /dev/null 2>&1 || (echo "$(RED)❌ Docker not running$(NC)" && exit 1)
	@$(DOCKER_COMPOSE) build
	@echo "$(GREEN)✅ Build complete$(NC)"

fix-permissions: ## Fix log directory permissions for container user
	@echo "$(YELLOW)🔧 Fixing log directory permissions...$(NC)"
	@mkdir -p logs
	@chown -R 1001:1001 logs/ 2>/dev/null || chmod -R 777 logs/ 2>/dev/null || echo "$(YELLOW)⚠️  Run: sudo chown -R 1001:1001 logs/$(NC)"

start: ## Start the container
	@echo "$(BLUE)🚀 Starting container...$(NC)"
	@mkdir -p logs
	@$(DOCKER_COMPOSE) up -d
	@sleep 2
	@docker ps --format "table {{.Names}}" | grep -q "^$(CONTAINER_NAME)$$" && echo "$(GREEN)✅ Container started$(NC)" || (echo "$(RED)❌ Start failed$(NC)" && exit 1)

stop: ## Stop the container
	@echo "$(YELLOW)🛑 Stopping container...$(NC)"
	@$(DOCKER_COMPOSE) down
	@echo "$(GREEN)✅ Container stopped$(NC)"

status: ## Show status of active tunnels
	@echo "$(BLUE)📊 Tunnel Status:$(NC)"
	@if docker ps --format "table {{.Names}}" | grep -q "^$(CONTAINER_NAME)$$"; then \
		docker exec -it $(CONTAINER_NAME) /app/scripts/start.sh status; \
	else \
		echo "$(YELLOW)⚠️  Container not running$(NC)"; \
	fi

list: ## List all available connections
	@echo "$(BLUE)📋 Available Connections:$(NC)"
	@if ! docker ps --format "table {{.Names}}" | grep -q "^$(CONTAINER_NAME)$$"; then \
		$(MAKE) start; \
	fi
	@docker exec -it $(CONTAINER_NAME) /app/scripts/start.sh list

logs: ## Show container logs
	@if docker ps -a --format "table {{.Names}}" | grep -q "^$(CONTAINER_NAME)$$"; then \
		docker logs -f $(CONTAINER_NAME); \
	else \
		echo "$(RED)❌ Container not found$(NC)"; \
	fi

connect: ## Connect to specific service (use: make connect SERVICE=service-name)
	@if [ -z "$(SERVICE)" ]; then \
		echo "$(RED)❌ Specify SERVICE. Example: make connect SERVICE=redis-ca-redis$(NC)"; \
		exit 1; \
	fi
	@if ! docker ps --format "table {{.Names}}" | grep -q "^$(CONTAINER_NAME)$$"; then \
		$(MAKE) start; \
	fi
	@docker exec -it $(CONTAINER_NAME) /app/scripts/start.sh connect $(SERVICE)

stop-tunnels: ## Stop all tunnels (or specific: make stop-tunnels SERVICE=service-name)
	@if [ -z "$(SERVICE)" ]; then \
		echo "$(YELLOW)🛑 Stopping all tunnels...$(NC)"; \
		docker exec -it $(CONTAINER_NAME) /app/scripts/start.sh stop; \
	else \
		echo "$(YELLOW)🛑 Stopping $(SERVICE)...$(NC)"; \
		docker exec -it $(CONTAINER_NAME) /app/scripts/start.sh stop $(SERVICE); \
	fi

clean: ## Clean up containers and images
	@echo "$(YELLOW)🧹 Cleaning up...$(NC)"
	@$(DOCKER_COMPOSE) down -v
	@docker rmi $(PROJECT_NAME)_bastion-router 2>/dev/null || true
	@echo "$(GREEN)✅ Cleanup complete$(NC)"

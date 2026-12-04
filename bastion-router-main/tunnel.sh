#!/bin/bash

# Bastion Router - Developer Convenience Script
# This script provides easy access to the bastion tunnel manager

set -e

CONTAINER_NAME="bastion-router"
PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Check if Docker is running
check_docker() {
    if ! docker info > /dev/null 2>&1; then
        echo -e "${RED}❌ Docker is not running. Please start Docker first.${NC}"
        exit 1
    fi
}

# Check if container exists
container_exists() {
    docker ps -a --format "table {{.Names}}" | grep -q "^${CONTAINER_NAME}$"
}

# Check if container is running
container_running() {
    docker ps --format "table {{.Names}}" | grep -q "^${CONTAINER_NAME}$"
}

# Build the Docker image
build_image() {
    echo -e "${BLUE}🔨 Building bastion-router Docker image...${NC}"
    cd "$PROJECT_DIR"
    docker-compose build
    echo -e "${GREEN}✅ Image built successfully!${NC}"
}

# Start the container
start_container() {
    echo -e "${BLUE}🚀 Starting bastion-router container...${NC}"
    cd "$PROJECT_DIR"
    
    # Create logs directory if it doesn't exist
    mkdir -p logs
    
    docker-compose up -d
    
    # Wait a moment for container to start
    sleep 2
    
    if container_running; then
        echo -e "${GREEN}✅ Container started successfully!${NC}"
    else
        echo -e "${RED}❌ Failed to start container. Check logs with: docker logs ${CONTAINER_NAME}${NC}"
        exit 1
    fi
}

# Stop the container
stop_container() {
    echo -e "${YELLOW}🛑 Stopping bastion-router container...${NC}"
    cd "$PROJECT_DIR"
    docker-compose down
    echo -e "${GREEN}✅ Container stopped.${NC}"
}

# Execute command in container
exec_in_container() {
    if ! container_running; then
        echo -e "${YELLOW}⚠️  Container is not running. Starting it now...${NC}"
        start_container
    fi
    
    docker exec -it "$CONTAINER_NAME" /app/scripts/start.sh "$@"
}

# Show container logs
show_logs() {
    if container_exists; then
        docker logs -f "$CONTAINER_NAME"
    else
        echo -e "${RED}❌ Container doesn't exist. Run './tunnel.sh build' first.${NC}"
    fi
}

# Show help
show_help() {
    echo -e "${BLUE}Bastion Router - SSH Tunnel Manager${NC}"
    echo "================================================"
    echo
    echo "Setup commands:"
    echo "  build                   - Build the Docker image"
    echo "  start                   - Start the container"
    echo "  stop                    - Stop the container"
    echo "  logs                    - Show container logs"
    echo "  shell                   - Open shell in container"
    echo
    echo "Tunnel commands:"
    echo "  list                    - List all available connections"
    echo "  connect <preset>        - Connect to a preset group"
    echo "  connect <service>       - Connect to a specific service"
    echo "  custom                  - Connect to custom hosts"
    echo "  status                  - Show status of active tunnels"
    echo "  stop-tunnels [service]  - Stop specific tunnel or all tunnels"
    echo "  tunnel-logs [service]   - Show tunnel logs"
    echo
    echo "Examples:"
    echo "  ./tunnel.sh build"
    echo "  ./tunnel.sh list"
    echo "  ./tunnel.sh connect database"
    echo "  ./tunnel.sh connect postgres-main"
    echo "  ./tunnel.sh status"
    echo "  ./tunnel.sh stop-tunnels"
    echo
    echo -e "${YELLOW}First time setup:${NC}"
    echo "1. Single command setup: make setup"
    echo "   OR"
    echo "2. Manual steps:"
    echo "   a. Edit config/custom-hosts.json with your custom services (optional)"
    echo "   b. Run: ./tunnel.sh build"
    echo "   c. Run: ./tunnel.sh list"
}

# Check prerequisites
check_prerequisites() {
    # Check if bastion config is set up
    if [ -f "$PROJECT_DIR/config/bastion.conf" ]; then
        echo -e "${GREEN}✅ Bastion configuration found: bastion.infra.searchatlas.com${NC}"
    fi
    
    # Check if SSH key is included
    if [ -f "$PROJECT_DIR/config/ssh_key" ]; then
        echo -e "${GREEN}✅ SSH private key included in repository${NC}"
    else
        echo -e "${RED}❌ SSH private key not found at config/ssh_key${NC}"
    fi
}

# Main command handler
case "${1:-help}" in
    build)
        check_docker
        build_image
        check_prerequisites
        ;;
    start)
        check_docker
        start_container
        ;;
    stop)
        check_docker
        stop_container
        ;;
    logs)
        check_docker
        show_logs
        ;;
    shell)
        check_docker
        if ! container_running; then
            start_container
        fi
        docker exec -it "$CONTAINER_NAME" /bin/bash
        ;;
    list|connect|custom|status)
        check_docker
        exec_in_container "$@"
        ;;
    stop-tunnels)
        check_docker
        exec_in_container "stop" "$2"
        ;;
    tunnel-logs)
        check_docker
        exec_in_container "logs" "$2"
        ;;
    help|--help|-h)
        show_help
        ;;
    *)
        echo -e "${RED}❌ Unknown command: $1${NC}"
        echo
        show_help
        exit 1
        ;;
esac

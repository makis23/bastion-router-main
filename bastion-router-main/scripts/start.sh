#!/bin/bash

# SSH Tunnel Manager - Main Entry Point
set -e

source /app/scripts/common.sh

# Display banner
echo "=================================================="
echo "         SSH Bastion Tunnel Manager"
echo "=================================================="
echo

# Check if bastion configuration is set up
if ! check_bastion_config; then
    echo "❌ Bastion configuration not found or incomplete!"
    echo "Please update /app/config/bastion.conf with your bastion details."
    exit 1
fi

# Check for SSH key
if ! check_ssh_key; then
    echo "❌ SSH key not found!"
    echo "Please mount your SSH private key to /home/sshuser/.ssh/${SSH_KEY_FILE}"
    exit 1
fi

# Show available options
show_help() {
    echo "Available commands:"
    echo "  list                    - List all available connections"
    echo "  connect <preset>        - Connect to a preset group (e.g., database, services)"
    echo "  connect <service-name>  - Connect to a specific service"
    echo "  custom                  - Connect to custom hosts"
    echo "  status                  - Show status of active tunnels"
    echo "  stop [service-name]     - Stop specific tunnel or all tunnels"
    echo "  logs [service-name]     - Show tunnel logs"
    echo
    echo "Examples:"
    echo "  $0 list"
    echo "  $0 connect database"
    echo "  $0 connect postgres-main"
    echo "  $0 custom"
    echo "  $0 status"
    echo "  $0 stop postgres-main"
}

# Parse command line arguments
case "${1:-help}" in
    list)
        echo "📋 Available Connections:"
        echo
        /app/scripts/list-connections.sh
        ;;
    connect)
        if [ -z "$2" ]; then
            echo "❌ Please specify a preset or service name to connect to."
            echo "Use '$0 list' to see available options."
            exit 1
        fi
        /app/scripts/tunnel-manager.sh connect "$2"
        ;;
    custom)
        /app/scripts/tunnel-manager.sh custom
        ;;
    status)
        /app/scripts/tunnel-manager.sh status
        ;;
    stop)
        /app/scripts/tunnel-manager.sh stop "$2"
        ;;
    logs)
        /app/scripts/tunnel-manager.sh logs "$2"
        ;;
    help|--help|-h)
        show_help
        ;;
    *)
        echo "❌ Unknown command: $1"
        echo
        show_help
        exit 1
        ;;
esac

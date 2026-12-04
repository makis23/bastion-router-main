#!/bin/bash

# SSH Tunnel Manager - Core functionality
source /app/scripts/common.sh

# Connect to a preset group or specific service
connect_service() {
    local target="$1"
    
    # First, check if it's a preset group
    presets=$(load_presets)
    if [ "$presets" != "null" ]; then
        preset_exists=$(echo "$presets" | jq -r "has(\"$target\")")
        if [ "$preset_exists" = "true" ]; then
            connect_preset_group "$target"
            return
        fi
    fi
    
    # Check if it's a specific service in presets
    if [ "$presets" != "null" ]; then
        for preset in $(echo "$presets" | jq -r 'keys[]'); do
            connections=$(echo "$presets" | jq -r ".\"${preset}\".connections")
            service_exists=$(echo "$connections" | jq -r "has(\"$target\")")
            if [ "$service_exists" = "true" ]; then
                connect_specific_service "$target" "$connections"
                return
            fi
        done
    fi
    
    # Check if it's a custom host
    custom_hosts=$(load_custom_hosts)
    if [ "$custom_hosts" != "null" ]; then
        service_exists=$(echo "$custom_hosts" | jq -r "has(\"$target\")")
        if [ "$service_exists" = "true" ]; then
            connect_specific_service "$target" "$custom_hosts"
            return
        fi
    fi
    
    echo "❌ Service or preset not found: $target"
    echo "Use 'list' command to see available options."
    exit 1
}

# Connect to all services in a preset group
connect_preset_group() {
    local preset="$1"
    
    presets=$(load_presets)
    description=$(echo "$presets" | jq -r ".\"${preset}\".description")
    connections=$(echo "$presets" | jq -r ".\"${preset}\".connections")
    
    echo "🔗 Connecting to preset group: $preset ($description)"
    echo
    
    for conn in $(echo "$connections" | jq -r 'keys[]'); do
        local_port=$(echo "$connections" | jq -r ".\"${conn}\".local_port")
        remote_host=$(echo "$connections" | jq -r ".\"${conn}\".remote_host")
        remote_port=$(echo "$connections" | jq -r ".\"${conn}\".remote_port")
        conn_desc=$(echo "$connections" | jq -r ".\"${conn}\".description")
        
        start_tunnel "$conn" "$local_port" "$remote_host" "$remote_port" "$conn_desc"
        echo
    done
    
    echo "🎉 All tunnels for '$preset' group have been started!"
    show_running_tunnels
}

# Connect to a specific service
connect_specific_service() {
    local service="$1"
    local connections="$2"
    
    local_port=$(echo "$connections" | jq -r ".\"${service}\".local_port")
    remote_host=$(echo "$connections" | jq -r ".\"${service}\".remote_host")
    remote_port=$(echo "$connections" | jq -r ".\"${service}\".remote_port")
    description=$(echo "$connections" | jq -r ".\"${service}\".description")
    
    start_tunnel "$service" "$local_port" "$remote_host" "$remote_port" "$description"
    echo
    echo "🎉 Tunnel for '$service' has been started!"
    show_running_tunnels
}

# Connect to custom hosts
connect_custom() {
    custom_hosts=$(load_custom_hosts)
    if [ "$custom_hosts" = "null" ]; then
        echo "❌ No custom hosts configured."
        echo "Please update /app/config/custom-hosts.json with your custom hosts."
        exit 1
    fi
    
    echo "🔗 Connecting to custom hosts:"
    echo
    
    for conn in $(echo "$custom_hosts" | jq -r 'keys[]'); do
        # Skip the instructions object
        if [ "$conn" = "instructions" ]; then
            continue
        fi
        
        local_port=$(echo "$custom_hosts" | jq -r ".\"${conn}\".local_port")
        remote_host=$(echo "$custom_hosts" | jq -r ".\"${conn}\".remote_host")
        remote_port=$(echo "$custom_hosts" | jq -r ".\"${conn}\".remote_port")
        description=$(echo "$custom_hosts" | jq -r ".\"${conn}\".description")
        
        start_tunnel "$conn" "$local_port" "$remote_host" "$remote_port" "$description"
        echo
    done
    
    echo "🎉 All custom tunnels have been started!"
    show_running_tunnels
}

# Show status of all tunnels
show_status() {
    echo "📊 Tunnel Status:"
    echo "================="
    
    local has_running=false
    
    # Check preset connections
    presets=$(load_presets)
    if [ "$presets" != "null" ]; then
        for preset in $(echo "$presets" | jq -r 'keys[]'); do
            connections=$(echo "$presets" | jq -r ".\"${preset}\".connections")
            for conn in $(echo "$connections" | jq -r 'keys[]'); do
                if is_tunnel_running "$conn"; then
                    local_port=$(echo "$connections" | jq -r ".\"${conn}\".local_port")
                    description=$(echo "$connections" | jq -r ".\"${conn}\".description")
                    pid=$(cat $(get_pid_file "$conn"))
                    echo "✅ $conn (PID: $pid) - localhost:$local_port - $description"
                    has_running=true
                fi
            done
        done
    fi
    
    # Check custom connections
    custom_hosts=$(load_custom_hosts)
    if [ "$custom_hosts" != "null" ]; then
        for conn in $(echo "$custom_hosts" | jq -r 'keys[]'); do
            if [ "$conn" = "instructions" ]; then
                continue
            fi
            
            if is_tunnel_running "$conn"; then
                local_port=$(echo "$custom_hosts" | jq -r ".\"${conn}\".local_port")
                description=$(echo "$custom_hosts" | jq -r ".\"${conn}\".description")
                pid=$(cat $(get_pid_file "$conn"))
                echo "✅ $conn (PID: $pid) - localhost:$local_port - $description"
                has_running=true
            fi
        done
    fi
    
    if [ "$has_running" = false ]; then
        echo "No active tunnels found."
    fi
}

# Show running tunnels (helper function)
show_running_tunnels() {
    echo "🔍 Currently running tunnels:"
    show_status
}

# Stop tunnels
stop_tunnels() {
    local target="$1"
    
    if [ -z "$target" ]; then
        # Stop all tunnels
        echo "🛑 Stopping all tunnels..."
        
        for pid_file in /app/logs/*.pid; do
            if [ -f "$pid_file" ]; then
                service_name=$(basename "$pid_file" .pid)
                stop_tunnel "$service_name"
            fi
        done
        echo "✅ All tunnels stopped."
    else
        # Stop specific tunnel
        stop_tunnel "$target"
    fi
}

# Show logs
show_logs() {
    local target="$1"
    
    if [ -z "$target" ]; then
        echo "📋 Available log files:"
        for log_file in /app/logs/*.log; do
            if [ -f "$log_file" ]; then
                service_name=$(basename "$log_file" .log)
                echo "  • $service_name"
            fi
        done
        echo
        echo "Use 'logs <service-name>' to view specific logs."
    else
        log_file=$(get_log_file "$target")
        if [ -f "$log_file" ]; then
            echo "📄 Logs for $target:"
            echo "===================="
            tail -50 "$log_file"
        else
            echo "❌ No logs found for: $target"
        fi
    fi
}

# Main command handler
case "$1" in
    connect)
        connect_service "$2"
        ;;
    custom)
        connect_custom
        ;;
    status)
        show_status
        ;;
    stop)
        stop_tunnels "$2"
        ;;
    logs)
        show_logs "$2"
        ;;
    *)
        echo "❌ Unknown command: $1"
        exit 1
        ;;
esac

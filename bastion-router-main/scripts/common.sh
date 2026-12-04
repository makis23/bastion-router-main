#!/bin/bash

# Common functions and variables for SSH tunnel manager

# Load configuration
load_config() {
    if [ -f "/app/config/bastion.conf" ]; then
        source /app/config/bastion.conf
    else
        echo "❌ Configuration file not found: /app/config/bastion.conf"
        exit 1
    fi
}

# Check if bastion configuration is properly set
check_bastion_config() {
    load_config
    
    if [ -z "$BASTION_HOST" ]; then
        return 1
    fi
    
    if [ -z "$BASTION_USER" ]; then
        return 1
    fi
    
    if [ -z "$BASTION_PORT" ]; then
        return 1
    fi
    
    return 0
}

# Check if SSH key exists
check_ssh_key() {
    load_config
    if [ -f "/home/sshuser/.ssh/${SSH_KEY_FILE}" ]; then
        return 0
    else
        return 1
    fi
}

# Get tunnel PID file path
get_pid_file() {
    local service_name="$1"
    echo "/app/logs/${service_name}.pid"
}

# Get tunnel log file path
get_log_file() {
    local service_name="$1"
    echo "/app/logs/${service_name}.log"
}

# Check if tunnel is running
is_tunnel_running() {
    local service_name="$1"
    local pid_file=$(get_pid_file "$service_name")
    
    if [ -f "$pid_file" ]; then
        local pid=$(cat "$pid_file")
        if kill -0 "$pid" 2>/dev/null; then
            return 0
        else
            # Clean up stale PID file
            rm -f "$pid_file"
            return 1
        fi
    fi
    return 1
}

# Start SSH tunnel
start_tunnel() {
    local service_name="$1"
    local local_port="$2"
    local remote_host="$3"
    local remote_port="$4"
    local description="$5"
    
    load_config
    
    local pid_file=$(get_pid_file "$service_name")
    local log_file=$(get_log_file "$service_name")
    
    # Check if tunnel is already running
    if is_tunnel_running "$service_name"; then
        echo "⚠️  Tunnel for $service_name is already running"
        return 0
    fi
    
    echo "🚀 Starting tunnel: $description"
    echo "   Local:  localhost:$local_port"
    echo "   Remote: $remote_host:$remote_port"
    echo "   Via:    $BASTION_HOST"
    
    # Create log directory if it doesn't exist
    mkdir -p /app/logs
    
    # Check if we can write to log file
    if ! touch "$log_file" 2>/dev/null; then
        echo "⚠️  Cannot write to log file: $log_file"
        echo "   This is likely a permission issue with the mounted logs directory."
        echo "   On the host, run: sudo chown -R 1001:1001 logs/"
        echo "   Continuing without logging..."
        log_file="/dev/null"
    fi
    
    # Start SSH tunnel in background with proper daemonization
    # Bind to all interfaces (0.0.0.0) to make it accessible from host in network_mode: host
    nohup ssh ${SSH_OPTIONS} \
        -i "/home/sshuser/.ssh/${SSH_KEY_FILE}" \
        -L "0.0.0.0:${local_port}:${remote_host}:${remote_port}" \
        -N \
        -f \
        -p "${BASTION_PORT}" \
        "${BASTION_USER}@${BASTION_HOST}" \
        > "$log_file" 2>&1
    
    # Get the SSH process PID (for -f flag, SSH forks itself)
    sleep 2
    local ssh_pid=$(pgrep -f "ssh.*${local_port}:${remote_host}:${remote_port}" | head -1)
    
    if [ -n "$ssh_pid" ]; then
        echo $ssh_pid > "$pid_file"
        
        # Test actual connectivity instead of just PID
        if timeout 5 bash -c "</dev/tcp/localhost/${local_port}" 2>/dev/null; then
            echo "✅ Tunnel started successfully (PID: $ssh_pid)"
            return 0
        else
            echo "⚠️ SSH process running but port not reachable yet (PID: $ssh_pid)"
            # Give it another moment for port binding
            sleep 3
            if timeout 5 bash -c "</dev/tcp/localhost/${local_port}" 2>/dev/null; then
                echo "✅ Tunnel now ready (PID: $ssh_pid)"
                return 0
            else
                echo "❌ Failed to establish connection. Check logs: $log_file"
                return 1
            fi
        fi
    else
        echo "❌ Failed to start SSH process. Check logs: $log_file"
        return 1
    fi
}

# Stop SSH tunnel
stop_tunnel() {
    local service_name="$1"
    local pid_file=$(get_pid_file "$service_name")
    
    if is_tunnel_running "$service_name"; then
        local pid=$(cat "$pid_file")
        echo "🛑 Stopping tunnel: $service_name (PID: $pid)"
        kill "$pid"
        rm -f "$pid_file"
        echo "✅ Tunnel stopped"
        return 0
    else
        echo "⚠️  Tunnel $service_name is not running"
        return 1
    fi
}

# Parse JSON configuration file
parse_json_config() {
    local config_file="$1"
    local jq_filter="$2"
    
    if [ -f "$config_file" ]; then
        jq -r "$jq_filter" "$config_file" 2>/dev/null
    else
        echo "null"
    fi
}

# Load preset connections
load_presets() {
    parse_json_config "/app/config/presets.json" '.presets'
}

# Load custom hosts
load_custom_hosts() {
    parse_json_config "/app/config/custom-hosts.json" '.custom_hosts'
}

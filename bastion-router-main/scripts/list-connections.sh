#!/bin/bash

# List all available connections
source /app/scripts/common.sh

echo "🔗 Preset Connections:"
echo "====================="

# Load and display presets
presets=$(load_presets)
if [ "$presets" != "null" ]; then
    for preset in $(echo "$presets" | jq -r 'keys[]'); do
        description=$(echo "$presets" | jq -r ".\"${preset}\".description")
        echo
        echo "📁 $preset - $description"
        echo "   Connections:"
        
        connections=$(echo "$presets" | jq -r ".\"${preset}\".connections")
        for conn in $(echo "$connections" | jq -r 'keys[]'); do
            local_port=$(echo "$connections" | jq -r ".\"${conn}\".local_port")
            remote_host=$(echo "$connections" | jq -r ".\"${conn}\".remote_host")
            remote_port=$(echo "$connections" | jq -r ".\"${conn}\".remote_port")
            conn_desc=$(echo "$connections" | jq -r ".\"${conn}\".description")
            
            # Check if tunnel is running
            status=""
            if is_tunnel_running "$conn"; then
                status=" ✅"
            else
                status=" ⭕"
            fi
            
            echo "   • $conn$status - $conn_desc"
            echo "     localhost:$local_port → $remote_host:$remote_port"
        done
    done
else
    echo "No preset connections found."
fi

echo
echo "🔧 Custom Connections:"
echo "======================"

# Load and display custom hosts
custom_hosts=$(load_custom_hosts)
if [ "$custom_hosts" != "null" ]; then
    for conn in $(echo "$custom_hosts" | jq -r 'keys[]'); do
        # Skip the instructions object
        if [ "$conn" = "instructions" ]; then
            continue
        fi
        
        local_port=$(echo "$custom_hosts" | jq -r ".\"${conn}\".local_port")
        remote_host=$(echo "$custom_hosts" | jq -r ".\"${conn}\".remote_host")
        remote_port=$(echo "$custom_hosts" | jq -r ".\"${conn}\".remote_port")
        description=$(echo "$custom_hosts" | jq -r ".\"${conn}\".description")
        
        # Check if tunnel is running
        status=""
        if is_tunnel_running "$conn"; then
            status=" ✅"
        else
            status=" ⭕"
        fi
        
        echo "• $conn$status - $description"
        echo "  localhost:$local_port → $remote_host:$remote_port"
    done
else
    echo "No custom connections found."
fi

echo
echo "Legend: ✅ Running | ⭕ Stopped"
echo
echo "Usage examples:"
echo "  Connect to preset group:     docker run ... connect database"
echo "  Connect to specific service: docker run ... connect postgres-main"
echo "  Connect to custom hosts:     docker run ... custom"

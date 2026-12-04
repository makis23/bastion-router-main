FROM redis:7-alpine

# Install SSH client and other necessary tools
# Note: Using redis:7-alpine as base since it's already available locally
RUN apk add --no-cache \
    openssh-client \
    bash \
    curl \
    jq \
    netcat-openbsd \
    procps \
    && rm -rf /var/cache/apk/*

# Create a non-root user for SSH operations
RUN adduser -D -s /bin/bash sshuser

# Create directories for SSH config and keys
RUN mkdir -p /home/sshuser/.ssh /app/config /app/scripts /app/logs \
    && chown -R sshuser:sshuser /home/sshuser/.ssh /app \
    && chmod 755 /app/logs

# Set proper permissions for SSH directory
RUN chmod 700 /home/sshuser/.ssh

# Copy configuration and scripts
COPY config/ /app/config/
COPY scripts/ /app/scripts/
RUN chmod +x /app/scripts/*.sh

# Copy SSH key and set permissions
COPY config/ssh_key /home/sshuser/.ssh/ssh_key
RUN chmod 600 /home/sshuser/.ssh/ssh_key && chown sshuser:sshuser /home/sshuser/.ssh/ssh_key

# Ensure sshuser owns everything in /app
RUN chown -R sshuser:sshuser /app

# Switch to non-root user
USER sshuser
WORKDIR /app

# Set default command to show available tunnels
CMD ["/app/scripts/start.sh"]

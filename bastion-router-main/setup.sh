#!/bin/bash

# Bastion Router - One-Command Setup Script
# Alternative to 'make setup' for environments without make

set -e

# Colors for output
BLUE='\033[0;34m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m' # No Color

echo -e "${BLUE}🚀 Setting up Bastion Router - Complete Installation${NC}"
echo "================================================"
echo ""

# Check for Docker
if ! command -v docker &> /dev/null; then
    echo -e "${RED}❌ Docker is not installed or not in PATH${NC}"
    exit 1
fi

if ! command -v docker-compose &> /dev/null; then
    echo -e "${RED}❌ Docker Compose is not installed or not in PATH${NC}"
    exit 1
fi

echo -e "${YELLOW}Step 1: Building Docker image...${NC}"
echo "Checking Docker connectivity..."
if ! docker version > /dev/null 2>&1; then
    echo -e "${RED}❌ Docker is not running${NC}"
    exit 1
fi

echo "Checking for local base image..."
if ! docker images redis:7-alpine -q > /dev/null; then
    echo -e "${YELLOW}⚠️  Base image redis:7-alpine not found locally, build may fail due to network issues...${NC}"
fi

docker-compose build
if [ $? -eq 0 ]; then
    echo -e "${GREEN}✅ Build completed successfully!${NC}"
else
    echo -e "${RED}❌ Build failed${NC}"
    exit 1
fi
echo ""

echo -e "${YELLOW}Step 2: Starting container...${NC}"
mkdir -p logs

# Fix permissions for container user (UID 1001)
echo "Fixing log directory permissions..."
if command -v chown >/dev/null 2>&1; then
    # Try to set ownership to UID 1001 (container sshuser)
    chown -R 1001:1001 logs/ 2>/dev/null || {
        echo -e "${YELLOW}⚠️  Could not set ownership. Trying chmod instead...${NC}"
        chmod -R 777 logs/ 2>/dev/null || {
            echo -e "${YELLOW}⚠️  Permission fix failed. You may need to run: sudo chown -R 1001:1001 logs/${NC}"
        }
    }
else
    # Fallback to permissive permissions
    chmod -R 777 logs/ 2>/dev/null || true
fi

docker-compose up -d
sleep 2

if docker ps --format "table {{.Names}}" | grep -q "^bastion-router$"; then
    echo -e "${GREEN}✅ Container started successfully!${NC}"
else
    echo -e "${RED}❌ Failed to start container${NC}"
    exit 1
fi
echo ""

echo -e "${YELLOW}Step 3: Connecting to all services...${NC}"

# Connect to Redis services
echo -e "${BLUE}🔗 Connecting to Redis services...${NC}"
docker exec -it bastion-router /app/scripts/start.sh connect redis

# Connect to PostgreSQL services  
echo -e "${BLUE}🔗 Connecting to PostgreSQL services...${NC}"
docker exec -it bastion-router /app/scripts/start.sh connect postgresql

# Connect to ClickHouse services
echo -e "${BLUE}🔗 Connecting to ClickHouse services...${NC}"
docker exec -it bastion-router /app/scripts/start.sh connect clickhouse

echo ""
echo -e "${GREEN}✅ Setup complete! All 19 services are now accessible on localhost${NC}"
echo ""
echo -e "${BLUE}Available services:${NC}"
echo "  Redis:      localhost:16379-16384"
echo "  PostgreSQL: localhost:15432-15439"  
echo "  ClickHouse: localhost:19000-19004"
echo ""
echo -e "${BLUE}Commands:${NC}"
echo "  make status       - Check tunnel status"
echo "  make list         - List all services"
echo "  make logs         - View container logs" 
echo "  make stop         - Stop all services"

echo ""
echo -e "${GREEN}🌐 All service connections established!${NC}"
echo -e "${BLUE}📊 Connection Summary:${NC}"
echo "  • Redis services: 6 connections (ports 6379-6384)"
echo "  • PostgreSQL: 9 connections (ports 5432, 5434-5441)"
echo "  • Application services: 3 connections (ports 8080-8082, 9090)"
echo "  • Development: 2 connections"
echo "  • Custom hosts: As configured"
echo ""

echo -e "${GREEN}🎉 Setup Complete!${NC}"
echo ""
echo -e "${BLUE}📋 What's running:${NC}"
docker exec -it bastion-router /app/scripts/start.sh status
echo ""

echo -e "${YELLOW}💡 Quick commands:${NC}"
echo "  ./tunnel.sh status           # Check active tunnels"
echo "  ./tunnel.sh logs             # View logs"
echo "  ./tunnel.sh stop-tunnels     # Stop all tunnels"
echo "  docker exec -it bastion-router /app/scripts/start.sh status  # Direct status"
echo ""
echo -e "${GREEN}🚀 Ready to use! All tunnels are active.${NC}"

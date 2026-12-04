# Bastion Router - PowerShell Setup Script
# One-command setup for Windows PowerShell environments

param(
    [switch]$Help
)

if ($Help) {
    Write-Host @"
Bastion Router - SSH Tunnel Manager

Usage: .\setup.ps1

This script will:
1. Build the Docker image
2. Start the container  
3. Connect to all services (Redis, PostgreSQL, ClickHouse)

Requirements:
- Docker Desktop for Windows
- PowerShell 5.0+ or PowerShell Core

After setup, services will be available on:
- Redis:      localhost:6379-6384
- PostgreSQL: localhost:5432, 5434-5440
- ClickHouse: localhost:9000-9004
"@
    exit 0
}

$ErrorActionPreference = "Stop"

Write-Host "🚀 Setting up Bastion Router - Complete Installation" -ForegroundColor Blue
Write-Host "================================================"
Write-Host ""

# Check for Docker
try {
    $null = Get-Command docker -ErrorAction Stop
    Write-Host "✅ Docker found" -ForegroundColor Green
} catch {
    Write-Host "❌ Docker is not installed or not in PATH" -ForegroundColor Red
    exit 1
}

try {
    $null = Get-Command docker-compose -ErrorAction Stop
    Write-Host "✅ Docker Compose found" -ForegroundColor Green
} catch {
    Write-Host "❌ Docker Compose is not installed or not in PATH" -ForegroundColor Red
    exit 1
}

Write-Host ""
Write-Host "Step 1: Building Docker image..." -ForegroundColor Yellow
Write-Host "Checking Docker connectivity..."

try {
    $null = docker version 2>$null
    Write-Host "✅ Docker is running" -ForegroundColor Green
} catch {
    Write-Host "❌ Docker is not running" -ForegroundColor Red
    exit 1
}

Write-Host "Checking for local base image..."
$imageCheck = docker images redis:7-alpine -q 2>$null
if (-not $imageCheck) {
    Write-Host "⚠️  Base image redis:7-alpine not found locally, build may fail due to network issues..." -ForegroundColor Yellow
}

try {
    docker-compose build
    Write-Host "✅ Build completed successfully!" -ForegroundColor Green
} catch {
    Write-Host "❌ Build failed" -ForegroundColor Red
    exit 1
}

Write-Host ""
Write-Host "Step 2: Starting container..." -ForegroundColor Yellow

if (-not (Test-Path "logs")) {
    New-Item -ItemType Directory -Path "logs" | Out-Null
}

Write-Host "Fixing log directory permissions..."
try {
    # Set permissions for container user (UID 1001)  
    $acl = Get-Acl "logs"
    $accessRule = New-Object System.Security.AccessControl.FileSystemAccessRule("Everyone", "FullControl", "ContainerInherit,ObjectInherit", "None", "Allow")
    $acl.SetAccessRule($accessRule)
    Set-Acl "logs" $acl
    Write-Host "✅ Permissions set successfully" -ForegroundColor Green
} catch {
    Write-Host "⚠️  Could not set permissions. You may need to run as Administrator" -ForegroundColor Yellow
}

docker-compose up -d
Start-Sleep -Seconds 2

$containerCheck = docker ps --format "table {{.Names}}" | Select-String "bastion-router"
if (-not $containerCheck) {
    Write-Host "❌ Failed to start container" -ForegroundColor Red
    exit 1
}
Write-Host "✅ Container started successfully!" -ForegroundColor Green

Write-Host ""
Write-Host "Step 3: Connecting to all services..." -ForegroundColor Yellow

Write-Host "🔗 Connecting to Redis services..." -ForegroundColor Blue
docker exec -it bastion-router /app/scripts/start.sh connect redis

Write-Host "🔗 Connecting to PostgreSQL services..." -ForegroundColor Blue  
docker exec -it bastion-router /app/scripts/start.sh connect postgresql

Write-Host "🔗 Connecting to ClickHouse services..." -ForegroundColor Blue
docker exec -it bastion-router /app/scripts/start.sh connect clickhouse

Write-Host ""
Write-Host "✅ Setup complete! All 19 services are now accessible on localhost" -ForegroundColor Green
Write-Host ""
Write-Host "Available services:" -ForegroundColor Cyan
Write-Host "  Redis:      localhost:16379-16384"
Write-Host "  PostgreSQL: localhost:15432-15439"  
Write-Host "  ClickHouse: localhost:19000-19004"
Write-Host ""
Write-Host "Commands:" -ForegroundColor Cyan
Write-Host "  npm run status    - Check tunnel status"
Write-Host "  npm run list      - List all services"
Write-Host "  npm run logs      - View container logs"
Write-Host "  npm run stop      - Stop all services"
Write-Host ""

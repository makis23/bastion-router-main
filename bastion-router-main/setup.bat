@echo off
REM Bastion Router - Windows Setup Script
REM One-command setup for Windows environments

setlocal enabledelayedexpansion

echo 🚀 Setting up Bastion Router - Complete Installation
echo ================================================
echo.

REM Check for Docker
where docker >nul 2>nul
if %errorlevel% neq 0 (
    echo ❌ Docker is not installed or not in PATH
    exit /b 1
)

where docker-compose >nul 2>nul
if %errorlevel% neq 0 (
    echo ❌ Docker Compose is not installed or not in PATH
    exit /b 1
)

echo Step 1: Building Docker image...
echo Checking Docker connectivity...
docker version >nul 2>nul
if %errorlevel% neq 0 (
    echo ❌ Docker is not running
    exit /b 1
)

echo Checking for local base image...
docker images redis:7-alpine -q >nul 2>nul
if %errorlevel% neq 0 (
    echo ⚠️  Base image redis:7-alpine not found locally, build may fail due to network issues...
)

docker-compose build
if %errorlevel% neq 0 (
    echo ❌ Build failed
    exit /b 1
)
echo ✅ Build completed successfully!
echo.

echo Step 2: Starting container...
if not exist logs mkdir logs

echo Fixing log directory permissions...
REM Set permissions for container user (UID 1001)
icacls logs /grant Everyone:F /T >nul 2>nul || (
    echo ⚠️  Could not set permissions. You may need to run as Administrator
)

docker-compose up -d
timeout /t 2 /nobreak >nul

docker ps --format "table {{.Names}}" | findstr /c:"bastion-router" >nul
if %errorlevel% neq 0 (
    echo ❌ Failed to start container
    exit /b 1
)
echo ✅ Container started successfully!
echo.

echo Step 3: Connecting to all services...

echo 🔗 Connecting to Redis services...
docker exec -it bastion-router /app/scripts/start.sh connect redis

echo 🔗 Connecting to PostgreSQL services...
docker exec -it bastion-router /app/scripts/start.sh connect postgresql

echo 🔗 Connecting to ClickHouse services...
docker exec -it bastion-router /app/scripts/start.sh connect clickhouse

echo.
echo ✅ Setup complete! All 19 services are now accessible on localhost
echo.
echo Available services:
echo   Redis:      localhost:16379-16384
echo   PostgreSQL: localhost:15432-15439  
echo   ClickHouse: localhost:19000-19004
echo.
echo Commands:
echo   npm run status    - Check tunnel status
echo   npm run list      - List all services
echo   npm run logs      - View container logs
echo   npm run stop      - Stop all services
echo.

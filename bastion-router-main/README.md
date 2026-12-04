# Bastion Router - SSH Tunnel Manager

Docker-based SSH tunnel manager for secure connections to internal services through a bastion host.

## ⚡ Quick Start

```bash
git clone <repo>
cd bastion-router
make        # Complete setup - builds, starts, connects to all services
```

**Done!** You now have SSH tunnels to all 19 services (6 Redis + 8 PostgreSQL + 5 ClickHouse) running on localhost.

## 📋 Platform Requirements

**All Platforms:**
- Docker Desktop (or Docker + Docker Compose)
- 19 available ports (16379-16384, 15432-15439, 19000-19004)

**Linux:**
- Docker CE + Docker Compose
- bash, make (optional)

**Mac:**
- Docker Desktop for Mac
- make (included in Xcode tools)

**Windows:**
- Docker Desktop for Windows
- PowerShell 5.0+ or PowerShell Core
- Node.js (for npm scripts, optional)

## 🔗 Available Services

### Redis Services (16379-16384)
- **redis-ca-redis** → 10.11.241.52:6379 (localhost:16379)
- **redis-gsc-redis** → 10.11.241.12:6379 (localhost:16380)
- **redis-ke-redis** → 10.11.241.20:6379 (localhost:16381)
- **redis-linkgraph** → 10.11.241.4:6379 (localhost:16382)
- **redis-otto-ppc-redis** → 10.11.241.28:6379 (localhost:16383)
- **redis-staging** → 10.11.241.59:6379 (localhost:16384)

### PostgreSQL Services (15432-15439)
- **postgre-ai-agent** → 10.11.240.9:5432 (localhost:15432)
- **postgre-ca-prod** → 10.11.240.16:5432 (localhost:15433)
- **postgre-gsc-prod-db** → 10.11.240.25:5432 (localhost:15434)
- **postgre-ke-prod-v3** → 10.11.240.6:5432 (localhost:15435)
- **postgre-linkgraph-prod** → 10.11.240.207:5432 (localhost:15436)
- **postgre-otto-ppc-prod** → 10.11.240.2:5432 (localhost:15437)
- **postgre-staging-db** → 10.11.243.3:5432 (localhost:15438)
- **postgre-star-destroyer-prod** → 10.11.240.5:5432 (localhost:15439)

### ClickHouse Services (19000-19004)
- **clickhouse-ca** → 10.27.242.74:9000 (localhost:19000)
- **clickhouse-ke** → 10.27.241.203:9000 (localhost:19001)
- **clickhouse-staging** → 10.27.247.253:9000 (localhost:19002)
- **clickhouse-gsc** → 10.27.247.138:9000 (localhost:19003)
- **clickhouse-main** → 10.27.248.182:9000 (localhost:19004)



## 📋 Commands

### Essential Commands
```bash
make                            # Complete setup (build + start + connect all)
make status                     # Show active tunnels
make stop-tunnels               # Stop all tunnels
make list                       # List all available services
```

### Individual Services
```bash
make connect SERVICE=redis-ca-redis        # Connect to specific service
make stop-tunnels SERVICE=redis-ca-redis  # Stop specific tunnel
```

### Container Management
```bash
make build                      # Build Docker image
make start                      # Start container
make stop                       # Stop container
make logs                       # View container logs
make clean                      # Clean up everything
```

## 🛠️ Configuration

### Connection Details
- **Bastion Host:** `bastion.infra.searchatlas.com:22`
- **Username:** `developers`
- **SSH Key:** Included in repository (`config/ssh_key`)

### Custom Services
Edit `config/custom-hosts.json` to add your own services:
```json
{
  "custom_hosts": {
    "my-service": {
      "local_port": 8000,
      "remote_host": "my-internal-host",
      "remote_port": 80,
      "description": "My custom service"
    }
  }
}
```

## 🔧 Cross-Platform Setup Options

### Option 1: Make (Linux/Mac)
```bash
make setup    # Complete setup
make status   # Check status
make list     # List services
make stop     # Stop all
```

### Option 2: NPM Scripts (All Platforms)
```bash
npm run setup    # Complete setup
npm run status   # Check status  
npm run list     # List services
npm run stop     # Stop all
```

### Option 3: Shell Scripts (Linux/Mac/WSL)
```bash
./setup.sh       # Complete setup
./tunnel.sh list # List services
```

### Option 4: Windows Scripts
```powershell
# PowerShell
.\setup.ps1

# Command Prompt  
setup.bat
```

### Option 5: Docker Compose (Manual)
```bash
docker-compose build
docker-compose up -d
docker exec -it bastion-router /app/scripts/start.sh connect redis
docker exec -it bastion-router /app/scripts/start.sh connect postgresql
docker exec -it bastion-router /app/scripts/start.sh connect clickhouse
```

## 🐛 Troubleshooting

### Platform-Specific Issues

**Windows:**
- Use PowerShell as Administrator if needed
- Ensure Docker Desktop is running
- Use `.\setup.ps1` instead of `./setup.sh`

**Mac:**
- Install Docker Desktop for Mac
- Use `brew install make` if make is missing

**Linux:**
- Ensure Docker and Docker Compose are installed
- Check user permissions for Docker group

### Common Issues

**Container Issues:**
```bash
# Linux/Mac/WSL
make logs                       # View container logs
make stop && make start         # Restart container

# Windows PowerShell
npm run logs                    # View container logs  
npm run restart                 # Restart container

# Universal
docker-compose logs -f          # View container logs
docker-compose restart          # Restart container
```

**Connection Issues:**
- Ensure Docker is running
- Check bastion host connectivity  
- Verify SSH key permissions
- Test individual services: `npm run test`

**Permission Issues:**

*Most common issue: container can't write log files*

```bash
# Quick Fix - Linux/Mac/WSL
sudo chown -R 1001:1001 logs/

# Alternative - Linux/Mac/WSL  
chmod -R 777 logs/

# Windows (run as Administrator)
icacls logs /grant Everyone:F /T

# Or use the built-in fix commands:
make fix-permissions     # Linux/Mac
npm run fix-permissions  # All platforms
```

**Log Permission Errors:**
If you see `/app/logs/*.log: Permission denied`:
1. The container user (UID 1001) can't write to host-mounted `logs/` directory
2. Run: `sudo chown -R 1001:1001 logs/` (Linux/Mac)  
3. Or: `chmod -R 777 logs/` for quick fix
4. Restart setup: `make setup` or `npm run setup`

## 📁 Project Structure

```
bastion-router/
├── config/
│   ├── bastion.conf         # Bastion configuration
│   ├── presets.json         # Service mappings
│   ├── custom-hosts.json    # Your custom services
│   └── ssh_key              # SSH private key
├── scripts/
│   ├── start.sh             # Main tunnel manager
│   ├── common.sh            # Shared functions
│   └── tunnel-manager.sh    # Tunnel operations
├── Makefile                 # Linux/Mac commands
├── package.json             # Cross-platform npm scripts
├── setup.sh                 # Linux/Mac/WSL setup script
├── setup.ps1                # Windows PowerShell setup
├── setup.bat                # Windows Command Prompt setup
└── docker-compose.yml       # Container configuration
```

## 🔒 Security Note

The SSH private key is included in this repository for simplified deployment. Ensure proper repository access controls are in place.
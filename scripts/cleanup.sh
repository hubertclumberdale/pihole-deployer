#!/bin/bash
set -e

# Source utilities
source "$(dirname "$0")/utils.sh"

print_banner "Pi-hole Cleanup"

# Load .env variables
load_env

warn "This will completely remove all Pi-hole data and containers on $PI_HOST"
if ! confirm "Are you sure you want to proceed?"; then
    info "Cleanup cancelled"
    exit 0
fi

step "Connecting to $PI_USER@$PI_HOST for cleanup"

ssh $PI_USER@$PI_HOST << 'EOF'
    set -e
    
    echo "[*] Stopping all running containers..."
    docker ps -q | xargs -r docker stop

    echo "[*] Removing all containers..."
    docker ps -aq | xargs -r docker rm -f

    echo "[*] Removing all images..."
    docker images -q | xargs -r docker rmi -f

    echo "[*] Removing all volumes..."
    docker volume ls -q | xargs -r docker volume rm -f

    echo "[*] Removing all custom networks..."
    docker network ls --filter "type=custom" -q | xargs -r docker network rm

    echo "[*] Pruning Docker system..."
    docker system prune -af --volumes

    echo "[*] Removing project directories..."
    # Fix permissions before removing
    sudo chown -R $(whoami):$(whoami) ~/pihole 2>/dev/null || true
    sudo chown -R $(whoami):$(whoami) ~/smart-home 2>/dev/null || true
    sudo chown -R $(whoami):$(whoami) ~/pi-hole-stack 2>/dev/null || true
    
    # Force remove directories
    rm -rf ~/pihole
    rm -rf ~/smart-home
    rm -rf ~/pi-hole-stack
    rm -rf ~/dozzle
    
    echo "[*] Removing any stray files..."
    rm -f ~/blocklists.txt
    rm -f ~/.env
    rm -f ~/setup.sh
    rm -f ~/remote-setup.sh
    rm -f ~/docker-compose.yml
    rm -f ~/utils.sh

    echo "[✓] Cleanup completed on Raspberry Pi."
EOF

success "Cleanup completed successfully on $PI_HOST"
info "You can now run 'make bootstrap' to start fresh"
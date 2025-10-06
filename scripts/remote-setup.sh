#!/bin/bash
set -e

# Source utilities
source "$(dirname "$0")/utils.sh"

print_banner "Pi-hole Remote Setup"

# Load .env variables
load_env

step "Updating system and installing dependencies"
sudo apt-get update -y
sudo apt-get install -y docker.io docker-compose

# Add user to docker group if not already
if ! groups | grep -q docker; then
    info "Adding user to docker group"
    sudo usermod -aG docker $USER
    warn "You may need to log out and back in for docker group changes to take effect"
fi

# Start Docker service
step "Starting Docker service"
sudo systemctl enable docker
sudo systemctl start docker

# Wait a moment for Docker to be ready
sleep 2

# Start the stack with appropriate profiles
info "Starting Pi-hole stack..."
if [ -n "$COMPOSE_PROFILES" ]; then
    info "Starting Docker Compose with profiles: $COMPOSE_PROFILES"
    docker compose --profile $(echo $COMPOSE_PROFILES | tr ',' ' --profile ') up -d
else
    info "Starting Docker Compose with default configuration"
    docker compose up -d
fi

# Wait for Pi-hole to be fully ready
info "Waiting for Pi-hole to initialize..."
sleep 10

# Check if container is running
if ! docker ps | grep -q pihole; then
    error "Pi-hole container is not running!"
    exit 1
fi

# Wait a bit more for Pi-hole to be fully ready
info "Waiting for Pi-hole services to be ready..."
sleep 5

# Install sqlite3 in the container for database operations
step "Installing sqlite3 in Pi-hole container"
docker exec $PIHOLE_CONTAINER_NAME sh -c "command -v sqlite3 >/dev/null 2>&1 || apk add --no-cache sqlite" || warn "Could not install sqlite3"

# === Add blocklists automatically from file ===
if [ -f blocklists.txt ]; then
    step "Adding custom blocklists"
    
    # First, clear any existing adlists and remove default ones
    info "Clearing default adlists to use only custom ones..."
    docker exec $PIHOLE_CONTAINER_NAME sqlite3 /etc/pihole/gravity.db "DELETE FROM adlist;" 2>/dev/null || warn "Could not clear existing adlists"
    docker exec $PIHOLE_CONTAINER_NAME sh -c "> /etc/pihole/adlists.list" 2>/dev/null || warn "Could not clear adlists.list"
    
    # Show what's in the file
    debug "Contents of blocklists.txt:"
    debug "$(cat blocklists.txt)"
    
    # Count total blocklists
    total_lists=$(grep -v '^#\|^$\|^//' blocklists.txt | wc -l)
    info "Found $total_lists blocklists to add"
    
    # Debug: Show file contents with line numbers
    debug "File contents with line numbers:"
    debug "$(cat -n blocklists.txt)"
    
    # Read all URLs into an array (more reliable than while loop)
    mapfile -t urls < <(grep -v '^[[:space:]]*$\|^[[:space:]]*[#/]' blocklists.txt)
    
    debug "URLs array contains ${#urls[@]} entries:"
    for i in "${!urls[@]}"; do
        debug "  [$i]: '${urls[i]}'"
    done
    
    # Process each URL
    counter=1
    for url in "${urls[@]}"; do
        if [[ -n "$url" ]]; then
            info "[$counter/$total_lists] Adding: $url"
            
            # Add blocklist to Pi-hole v6 database
            debug "Adding blocklist to gravity database: $url"
            if docker exec $PIHOLE_CONTAINER_NAME sqlite3 /etc/pihole/gravity.db "INSERT OR IGNORE INTO adlist (address, enabled, comment) VALUES ('$url', 1, 'Added by bootstrap script');" 2>/dev/null; then
                success "Added to database: $url"
            else
                # Fallback: add to adlists.list file
                debug "Database method failed, adding to adlists.list file"
                if docker exec $PIHOLE_CONTAINER_NAME sh -c "echo '$url' >> /etc/pihole/adlists.list" 2>/dev/null; then
                    success "Added to file: $url"
                else
                    warn "Failed to add: $url"
                fi
            fi
            
            ((counter++))
        fi
    done
    
    step "Updating Pi-hole gravity database"
    info "This may take a few minutes..."
    
    if docker exec $PIHOLE_CONTAINER_NAME pihole -g; then
        success "Gravity updated successfully"
        
        # Show final stats
        info "Getting final blocklist statistics..."
        docker exec $PIHOLE_CONTAINER_NAME pihole status
        
        # Check what's actually in the database
        info "Checking configured adlists..."
        docker exec $PIHOLE_CONTAINER_NAME sqlite3 /etc/pihole/gravity.db "SELECT address, enabled, comment FROM adlist;" 2>/dev/null || warn "Could not query adlist table"
        
        # Check adlists.list file if it exists
        debug "Checking adlists.list file..."
        docker exec $PIHOLE_CONTAINER_NAME cat /etc/pihole/adlists.list 2>/dev/null || debug "No adlists.list file found"
        
        # Show gravity statistics
        info "Gravity statistics:"
        docker exec $PIHOLE_CONTAINER_NAME sqlite3 /etc/pihole/gravity.db "SELECT COUNT(*) as 'Total Domains' FROM gravity;" 2>/dev/null || warn "Could not get gravity stats"
    else
        error "Failed to update gravity"
        exit 1
    fi
else
    warn "No blocklists.txt file found, skipping blocklist setup"
fi

step "Pi-hole setup completed"
success "Pi-hole is now running and configured!"
info "Access the web interface at: http://$(hostname -I | awk '{print $1}')"
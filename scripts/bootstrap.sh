#!/bin/bash
set -e

# Load utility functions
source "$(dirname "$0")/utils.sh"

print_banner "Pi-hole Bootstrap Setup"

# Load .env variables
load_env

info "Target: $PI_USER@$PI_HOST"
info "Remote path: $PROJECT_PATH"
info "Pi-hole container name: $PIHOLE_CONTAINER_NAME"
info "Docker Compose profiles: ${COMPOSE_PROFILES:-none}"

# Check SSH key authentication
step "Checking SSH authentication"
if ! ssh -o BatchMode=yes -o ConnectTimeout=5 $PI_USER@$PI_HOST "echo 'SSH key works'" &>/dev/null; then
    warn "SSH key authentication not configured. Setting up SSH key..."
    
    # Generate SSH key if it doesn't exist
    if [ ! -f ~/.ssh/id_ed25519 ]; then
        info "Generating SSH key..."
        ssh-keygen -t ed25519 -f ~/.ssh/id_ed25519 -N ""
    fi
    
    info "Copying SSH key to $PI_HOST (you'll need to enter password once)..."
    ssh-copy-id -i ~/.ssh/id_ed25519.pub $PI_USER@$PI_HOST
    
    success "SSH key authentication configured!"
else
    success "SSH key authentication already configured"
fi

# Copy necessary files to Raspberry Pi
step "Copying project files to Raspberry Pi"
ssh $PI_USER@$PI_HOST "mkdir -p $PROJECT_PATH"

info "Copying configuration files..."
scp .env docker-compose.yml scripts/remote-setup.sh $PI_USER@$PI_HOST:$PROJECT_PATH/

# Copy blocklists.txt if it exists
if [ -f blocklists.txt ]; then
    info "Copying blocklists.txt..."
    scp blocklists.txt $PI_USER@$PI_HOST:$PROJECT_PATH/
    success "Blocklists file copied"
else
    warn "No blocklists.txt file found in current directory"
fi


# Copy utils.sh for remote execution
info "Copying utilities script..."
scp scripts/utils.sh $PI_USER@$PI_HOST:$PROJECT_PATH/

# Setup and run on Raspberry Pi
step "Running remote setup on Pi"
if [ -n "$COMPOSE_PROFILES" ]; then
    info "Passing profiles to remote setup: $COMPOSE_PROFILES"
    ssh $PI_USER@$PI_HOST "cd $PROJECT_PATH && chmod +x remote-setup.sh && COMPOSE_PROFILES='$COMPOSE_PROFILES' ./remote-setup.sh"
else
    ssh $PI_USER@$PI_HOST "cd $PROJECT_PATH && chmod +x remote-setup.sh && ./remote-setup.sh"
fi

print_banner "Setup Complete"
success "Setup completed successfully on $PI_HOST"
info "Pi-hole should be accessible at: http://$PI_HOST"
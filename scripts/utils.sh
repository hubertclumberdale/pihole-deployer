#!/bin/bash

# === Colors ===
export RED='\033[0;31m'
export GREEN='\033[0;32m'
export YELLOW='\033[1;33m'
export BLUE='\033[0;34m'
export CYAN='\033[0;36m'
export PURPLE='\033[0;35m'
export WHITE='\033[1;37m'
export NC='\033[0m' # No Color

# === Logging functions ===
info() { 
    echo -e "${PURPLE}ℹ ${1}${NC}" 
}

success() { 
    echo -e "${GREEN}✅ ${1}${NC}" 
}

warn() { 
    echo -e "${YELLOW}⚠️  ${1}${NC}" 
}

error() { 
    echo -e "${RED}❌ ${1}${NC}" >&2
}

debug() {
    if [[ "${DEBUG:-0}" == "1" ]]; then
        echo -e "${PURPLE}🐛 DEBUG: ${1}${NC}" >&2
    fi
}

step() {
    echo
    echo -e "${CYAN}🔄 === ${1} ===${NC}"
    echo
}

print_banner() {
    echo
    echo -e "${WHITE}╔══════════════════════════════════════╗${NC}"
    echo -e "${WHITE}║${NC} ${CYAN}$1${NC}${WHITE}$(printf "%*s" $((36 - ${#1})) "")║${NC}"
    echo -e "${WHITE}╚══════════════════════════════════════╝${NC}"
    echo
}

# === Utility functions ===
load_env() {
    if [ ! -f .env ]; then
        error ".env file is missing in the current directory."
        exit 1
    fi
    
    debug "Loading environment variables from .env"
    set -a  # Automatically export all variables
    source .env
    set +a  # Turn off auto-export
    
    # Validate required variables
    local required_vars=("PI_HOST" "PI_USER" "PROJECT_PATH" "PIHOLE_CONTAINER_NAME")
    for var in "${required_vars[@]}"; do
        if [[ -z "${!var}" ]]; then
            error "Required environment variable $var is not set in .env"
            exit 1
        fi
    done
    
    debug "Environment variables loaded successfully"
}

check_file_exists() {
    local file="$1"
    local description="${2:-File}"
    
    if [[ ! -f "$file" ]]; then
        error "$description not found: $file"
        return 1
    fi
    
    debug "$description found: $file"
    return 0
}

confirm() {
    local message="${1:-Are you sure?}"
    echo -e "${YELLOW}❓ ${message} [y/N]${NC}"
    read -r response
    case "$response" in
        [yY][eE][sS]|[yY]) 
            return 0
            ;;
        *)
            return 1
            ;;
    esac
}

# Spinner function for long-running tasks
spinner() {
    local pid=$1
    local message="${2:-Processing...}"
    local spin='⠋⠙⠹⠸⠼⠴⠦⠧⠇⠏'
    local i=0
    
    echo -ne "${BLUE}${message}${NC} "
    
    while kill -0 $pid 2>/dev/null; do
        printf "\b${spin:$i:1}"
        ((i=(i+1)%10))
        sleep 0.1
    done
    
    printf "\b✅\n"
}

# Execute command with spinner
execute_with_spinner() {
    local command="$1"
    local message="${2:-Executing command...}"
    
    $command &
    local pid=$!
    spinner $pid "$message"
    wait $pid
    return $?
}

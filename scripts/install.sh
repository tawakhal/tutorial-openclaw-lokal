#!/bin/bash
set -euo pipefail

# OpenClaw Debian Podman Compose Setup Script
# Production-ready installation with pipx and podman-compose

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

log() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

warn() {
    echo -e "${YELLOW}[WARN]${NC} $1"
}

error() {
    echo -e "${RED}[ERROR]${NC} $1"
    exit 1
}

success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

check_prerequisites() {
    log "Checking prerequisites..."
    
    # Check Debian/Ubuntu
    if [[ ! -f /etc/debian_version ]]; then
        warn "This script is designed for Debian/Ubuntu systems"
        read -p "Continue anyway? (y/N): " -n 1 -r
        echo
        if [[ ! $REPLY =~ ^[Yy]$ ]]; then
            exit 1
        fi
    fi
    
    # Check if running as root
    if [[ $EUID -eq 0 ]]; then
        error "This script should NOT be run as root (for rootless Podman)"
    fi
    
    # Check internet connection
    if ! ping -c 1 8.8.8.8 &> /dev/null; then
        error "No internet connection detected"
    fi
    
    success "Prerequisites check passed"
}

install_podman() {
    log "Checking Podman installation..."
    
    if command -v podman &> /dev/null; then
        PODMAN_VERSION=$(podman --version | awk '{print $3}')
        log "Podman already installed: version ${PODMAN_VERSION}"
        return 0
    fi
    
    log "Installing Podman..."
    
    # Update package list
    sudo apt-get update
    
    # Install Podman
    sudo apt-get install -y podman
    
    # Verify installation
    if command -v podman &> /dev/null; then
        PODMAN_VERSION=$(podman --version | awk '{print $3}')
        success "Podman installed successfully: version ${PODMAN_VERSION}"
    else
        error "Podman installation failed"
    fi
    
    # Configure rootless Podman
    log "Configuring rootless Podman..."
    
    # Enable lingering (allows user services to run without login)
    sudo loginctl enable-linger $(whoami)
    
    # Configure subuid/subgid if not already configured
    if ! grep -q "^$(whoami):" /etc/subuid; then
        warn "Configuring subordinate UIDs..."
        echo "$(whoami):100000:65536" | sudo tee -a /etc/subuid
    fi
    
    if ! grep -q "^$(whoami):" /etc/subgid; then
        warn "Configuring subordinate GIDs..."
        echo "$(whoami):100000:65536" | sudo tee -a /etc/subgid
    fi
    
    # Initialize Podman for rootless
    podman info > /dev/null 2>&1 || true
    
    success "Rootless Podman configured"
}

install_pipx() {
    log "Checking pipx installation..."
    
    if command -v pipx &> /dev/null; then
        log "pipx already installed"
        return 0
    fi
    
    log "Installing pipx..."
    
    # Install pipx
    sudo apt-get install -y pipx
    
    # Ensure pipx is in PATH
    pipx ensurepath
    
    # Source the updated PATH
    export PATH="$HOME/.local/bin:$PATH"
    
    # Verify installation
    if command -v pipx &> /dev/null; then
        success "pipx installed successfully"
    else
        error "pipx installation failed"
    fi
}

install_podman_compose() {
    log "Checking podman-compose installation..."
    
    if command -v podman-compose &> /dev/null; then
        COMPOSE_VERSION=$(podman-compose --version 2>&1 | head -n1)
        log "podman-compose already installed: ${COMPOSE_VERSION}"
        return 0
    fi
    
    log "Installing podman-compose via pipx..."
    
    # Install podman-compose using pipx
    pipx install podman-compose
    
    # Verify installation
    if command -v podman-compose &> /dev/null; then
        COMPOSE_VERSION=$(podman-compose --version 2>&1 | head -n1)
        success "podman-compose installed successfully: ${COMPOSE_VERSION}"
    else
        error "podman-compose installation failed"
    fi
}

install_dependencies() {
    log "Installing additional dependencies..."
    
    sudo apt-get install -y \
        curl \
        wget \
        git \
        openssl \
        ca-certificates \
        gnupg \
        lsb-release
    
    success "Dependencies installed"
}

setup_data_directory() {
    log "Setting up data directory..."
    
    cd "${PROJECT_ROOT}"
    
    # Create data directory if it doesn't exist
    if [[ ! -d "./data" ]]; then
        mkdir -p ./data
        touch ./data/.gitkeep
    fi
    
    # Get current user UID/GID
    USER_UID=$(id -u)
    USER_GID=$(id -g)
    
    # Set ownership
    chown -R ${USER_UID}:${USER_GID} ./data
    chmod 755 ./data
    
    log "Data directory created with ownership ${USER_UID}:${USER_GID}"
    success "Data directory ready"
}

setup_environment() {
    log "Setting up environment configuration..."
    
    cd "${PROJECT_ROOT}"
    
    # Check if .env already exists
    if [[ -f ".env" ]]; then
        warn ".env file already exists"
        read -p "Overwrite? (y/N): " -n 1 -r
        echo
        if [[ ! $REPLY =~ ^[Yy]$ ]]; then
            log "Keeping existing .env file"
            return 0
        fi
    fi
    
    # Copy .env.example to .env
    cp .env.example .env
    
    # Get current user UID/GID
    USER_UID=$(id -u)
    USER_GID=$(id -g)
    
    # Update UID/GID in .env
    sed -i "s/USER_UID=1000/USER_UID=${USER_UID}/" .env
    sed -i "s/USER_GID=1000/USER_GID=${USER_GID}/" .env
    
    # Generate secure gateway token
    GATEWAY_TOKEN=$(openssl rand -hex 32)
    sed -i "s/OPENCLAW_GATEWAY_TOKEN=your_secure_token_here/OPENCLAW_GATEWAY_TOKEN=${GATEWAY_TOKEN}/" .env
    
    warn "IMPORTANT: Edit .env file to add your API key"
    warn "Run: nano .env"
    warn "Set OPENCLAW_MODEL_API_KEY to your API key"
    
    success "Environment configuration created"
}

setup_secrets() {
    log "Setting up Podman secrets..."
    
    cd "${PROJECT_ROOT}"
    
    # Source .env file
    if [[ ! -f ".env" ]]; then
        error ".env file not found. Run setup_environment first."
    fi
    
    source .env
    
    # Check if secrets already exist
    if podman secret exists gateway_token 2>/dev/null; then
        warn "Secret 'gateway_token' already exists"
        read -p "Recreate? (y/N): " -n 1 -r
        echo
        if [[ $REPLY =~ ^[Yy]$ ]]; then
            podman secret rm gateway_token
        else
            log "Keeping existing secret"
            return 0
        fi
    fi
    
    # Create secrets
    echo -n "${OPENCLAW_GATEWAY_TOKEN}" | podman secret create gateway_token -
    echo -n "${OPENCLAW_MODEL_API_KEY}" | podman secret create model_api_key -
    
    success "Podman secrets created"
}

pull_image() {
    log "Pulling OpenClaw container image..."
    
    podman pull ghcr.io/openclaw/openclaw:latest
    
    success "OpenClaw image pulled successfully"
}

print_summary() {
    echo ""
    echo "=========================================="
    echo -e "${GREEN}OpenClaw Installation Complete!${NC}"
    echo "=========================================="
    echo ""
    echo "Next steps:"
    echo ""
    echo "1. Edit .env file to add your API key:"
    echo "   nano .env"
    echo ""
    echo "2. Create Podman secrets:"
    echo "   bash scripts/setup-secrets.sh"
    echo ""
    echo "3. Start OpenClaw:"
    echo "   make up"
    echo ""
    echo "4. View logs:"
    echo "   make logs"
    echo ""
    echo "5. Check status:"
    echo "   make status"
    echo ""
    echo "For all available commands, run:"
    echo "   make help"
    echo ""
    echo "=========================================="
}

main() {
    log "Starting OpenClaw installation..."
    echo ""
    
    check_prerequisites
    install_dependencies
    install_podman
    install_pipx
    install_podman_compose
    setup_data_directory
    setup_environment
    pull_image
    
    print_summary
}

# Run main function
main

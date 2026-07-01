#!/bin/bash
set -euo pipefail

# OpenClaw Stop Script
# Stops the OpenClaw gateway container

CONTAINER_NAME="${OPENCLAW_PODMAN_CONTAINER:-openclaw}"

# Colors
BLUE='\033[0;34m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

log() { echo -e "${BLUE}[INFO]${NC} $1"; }
success() { echo -e "${GREEN}[SUCCESS]${NC} $1"; }
warn() { echo -e "${YELLOW}[WARN]${NC} $1"; }

stop_container() {
    log "Stopping OpenClaw container..."
    
    if podman ps --format '{{.Names}}' | grep -q "^${CONTAINER_NAME}$"; then
        podman stop -t 30 "${CONTAINER_NAME}"
        success "Container stopped"
    else
        warn "Container '${CONTAINER_NAME}' is not running"
    fi
    
    # Clean up if container still exists
    if podman ps -a --format '{{.Names}}' | grep -q "^${CONTAINER_NAME}$"; then
        podman rm -f "${CONTAINER_NAME}" > /dev/null 2>&1 || true
        log "Container removed"
    fi
}

stop_container

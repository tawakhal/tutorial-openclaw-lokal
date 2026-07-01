#!/bin/bash
set -euo pipefail

# OpenClaw Start Script
# Starts the OpenClaw gateway container using Podman

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
OPENCLAW_HOME="${HOME}/.openclaw"
CONFIG_DIR="${OPENCLAW_HOME}"
WORKSPACE_DIR="${OPENCLAW_HOME}/workspace"

# Colors
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'

log() { echo -e "${BLUE}[INFO]${NC} $1"; }
warn() { echo -e "${YELLOW}[WARN]${NC} $1"; }
error() { echo -e "${RED}[ERROR]${NC} $1"; exit 1; }
success() { echo -e "${GREEN}[SUCCESS]${NC} $1"; }

# Load environment variables
if [[ -f "${CONFIG_DIR}/.env" ]]; then
    set -a
    source "${CONFIG_DIR}/.env"
    set +a
fi

# Default values
CONTAINER_NAME="${OPENCLAW_PODMAN_CONTAINER:-openclaw}"
IMAGE="${OPENCLAW_PODMAN_IMAGE:-ghcr.io/openclaw/openclaw:latest}"
HOST_PORT="${OPENCLAW_PODMAN_GATEWAY_HOST_PORT:-18789}"
BRIDGE_PORT="${OPENCLAW_PODMAN_BRIDGE_HOST_PORT:-18790}"
PUBLISH_HOST="${OPENCLAW_PODMAN_PUBLISH_HOST:-127.0.0.1}"
BIND_MODE="${OPENCLAW_GATEWAY_BIND:-lan}"

start_container() {
    log "Starting OpenClaw container..."
    
    # Check if container already running
    if podman ps --format '{{.Names}}' | grep -q "^${CONTAINER_NAME}$"; then
        warn "Container '${CONTAINER_NAME}' is already running"
        log "Access dashboard at: http://${PUBLISH_HOST}:${HOST_PORT}"
        exit 0
    fi
    
    # Remove old container if exists
    if podman ps -a --format '{{.Names}}' | grep -q "^${CONTAINER_NAME}$"; then
        log "Removing existing container..."
        podman rm -f "${CONTAINER_NAME}" >/dev/null 2>&1 || true
    fi
    
    # Run container
    log "Launching OpenClaw container..."
    podman run -d \
        --name "${CONTAINER_NAME}" \
        --rm \
        --userns=keep-id \
        --user "$(id -u):$(id -g)" \
        -p "${PUBLISH_HOST}:${HOST_PORT}:18789" \
        -p "${PUBLISH_HOST}:${BRIDGE_PORT}:18790" \
        -v "${CONFIG_DIR}:/home/node/.openclaw:Z" \
        -v "${WORKSPACE_DIR}:/home/node/.openclaw/workspace:Z" \
        -e "OPENCLAW_GATEWAY_TOKEN=${OPENCLAW_GATEWAY_TOKEN}" \
        -e "OPENCLAW_CONFIG_DIR=/home/node/.openclaw" \
        -e "OPENCLAW_WORKSPACE_DIR=/home/node/.openclaw/workspace" \
        -e "OPENCLAW_NO_RESPAWN=1" \
        -e "OPENCLAW_DISABLE_BONJOUR=1" \
        "${IMAGE}"
    
    success "Container started successfully"
    
    # Wait for health check
    log "Waiting for gateway to be ready..."
    for i in {1..30}; do
        if curl -fsS "http://${PUBLISH_HOST}:${HOST_PORT}/healthz" >/dev/null 2>&1; then
            success "Gateway is healthy and ready!"
            break
        fi
        sleep 2
    done
    
    echo ""
    success "OpenClaw is running!"
    log "Dashboard URL: http://${PUBLISH_HOST}:${HOST_PORT}"
    log "Container name: ${CONTAINER_NAME}"
    echo ""
    log "Useful commands:"
    echo "  - View logs:    podman logs -f ${CONTAINER_NAME}"
    echo "  - Stop:         ./stop.sh"
    echo "  - Status:       podman ps | grep ${CONTAINER_NAME}"
    echo "  - Dashboard:    openclaw dashboard"
}

# Main
start_container

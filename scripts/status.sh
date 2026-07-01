#!/bin/bash
set -euo pipefail

# OpenClaw Status Script
# Shows comprehensive status of OpenClaw installation

OPENCLAW_HOME="${HOME}/.openclaw"
CONFIG_DIR="${OPENCLAW_HOME}"

# Colors
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'

log() { echo -e "${BLUE}[INFO]${NC} $1"; }
warn() { echo -e "${YELLOW}[WARN]${NC} $1"; }
error() { echo -e "${RED}[ERROR]${NC} $1"; }
success() { echo -e "${GREEN}[SUCCESS]${NC} $1"; }

echo "=========================================="
echo "  OpenClaw Status Report"
echo "=========================================="
echo ""

# Check if installed
if [[ ! -d "${OPENCLAW_HOME}" ]]; then
    error "OpenClaw not installed. Run install.sh first."
    exit 1
fi

# Check Podman
log "Checking Podman..."
if command -v podman &> /dev/null; then
    success "Podman: $(podman --version)"
else
    error "Podman not found"
fi

# Check Node.js
log "Checking Node.js..."
if command -v node &> /dev/null; then
    success "Node.js: $(node --version)"
else
    error "Node.js not found"
fi

# Check OpenClaw CLI
log "Checking OpenClaw CLI..."
if command -v openclaw &> /dev/null; then
    success "OpenClaw: $(openclaw --version)"
else
    error "OpenClaw CLI not found"
fi

# Check container
echo ""
log "Checking Container..."
if podman ps --format '{{.Names}}' | grep -q "^openclaw$"; then
    success "Container is RUNNING"
    podman ps --filter name=openclaw --format "table {{.Names}}\t{{.Status}}\t{{.Ports}}"
else
    if podman ps -a --format '{{.Names}}' | grep -q "^openclaw$"; then
        warn "Container exists but STOPPED"
    else
        warn "Container not found"
    fi
fi

# Check health endpoint
echo ""
log "Checking Health Endpoint..."
if [[ -f "${CONFIG_DIR}/.env" ]]; then
    TOKEN=$(grep OPENCLAW_GATEWAY_TOKEN "${CONFIG_DIR}/.env" | cut -d= -f2 || true)
    if [[ -n "$TOKEN" ]]; then
        HEALTH_STATUS=$(curl -s -o /dev/null -w "%{http_code}" \
            -H "Authorization: Bearer ${TOKEN}" \
            "http://127.0.0.1:18789/healthz" 2>/dev/null || echo "000")
        if [[ "$HEALTH_STATUS" == "200" ]]; then
            success "Health check: OK (HTTP 200)"
        else
            error "Health check: FAILED (HTTP ${HEALTH_STATUS})"
        fi
    else
        warn "Token not found in .env file"
    fi
else
    warn "Environment file not found"
fi

# Check systemd service
echo ""
log "Checking systemd Service..."
if systemctl --user is-active openclaw.service &>/dev/null; then
    success "Service: ACTIVE"
elif systemctl --user is-enabled openclaw.service &>/dev/null; then
    warn "Service: ENABLED but not running"
else
    warn "Service: Not configured"
fi

# Check configuration files
echo ""
log "Checking Configuration..."
if [[ -f "${CONFIG_DIR}/openclaw.json" ]]; then
    success "Config file: EXISTS"
else
    warn "Config file: MISSING"
fi

if [[ -f "${CONFIG_DIR}/.env" ]]; then
    success "Env file: EXISTS"
else
    warn "Env file: MISSING"
fi

# Check permissions
echo ""
log "Checking Permissions..."
PERM=$(stat -c %a "${CONFIG_DIR}/.env" 2>/dev/null || echo "000")
if [[ "$PERM" == "600" ]]; then
    success "Env file permissions: OK (600)"
else
    warn "Env file permissions: ${PERM} (should be 600)"
fi

# Summary
echo ""
echo "=========================================="
echo "  Status Check Complete"
echo "=========================================="

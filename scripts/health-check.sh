#!/bin/bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

log() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

error() {
    echo -e "${RED}[ERROR]${NC} $1"
    exit 1
}

success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

cd "${PROJECT_ROOT}"

PORT=18789
if [[ -f ".env" ]]; then
    source .env
    PORT="${OPENCLAW_PORT:-18789}"
fi

log "Checking OpenClaw health endpoint on port ${PORT}..."

if curl -fsS "http://127.0.0.1:${PORT}/healthz" > /dev/null 2>&1; then
    success "OpenClaw is healthy"
else
    error "OpenClaw health check failed"
fi

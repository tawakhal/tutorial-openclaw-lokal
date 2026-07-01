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

cd "${PROJECT_ROOT}"

if [[ ! -f ".env" ]]; then
    error ".env file not found. Copy .env.example to .env first."
fi

source .env

if [[ -z "${OPENCLAW_GATEWAY_TOKEN:-}" ]] || [[ "${OPENCLAW_GATEWAY_TOKEN}" == "your_secure_token_here" ]]; then
    error "OPENCLAW_GATEWAY_TOKEN is not set properly in .env"
fi

if [[ -z "${OPENCLAW_MODEL_API_KEY:-}" ]] || [[ "${OPENCLAW_MODEL_API_KEY}" == "your_api_key_here" ]]; then
    error "OPENCLAW_MODEL_API_KEY is not set properly in .env. OpenClaw will not start until the AI provider is configured. You can still test host-side Telegram scripts first."
fi

if [[ -z "${TELEGRAM_BOT_TOKEN:-}" ]] || [[ "${TELEGRAM_BOT_TOKEN}" == "your_telegram_bot_token_here" ]]; then
    warn "TELEGRAM_BOT_TOKEN is not set yet. Telegram channel will not work until you update .env."
fi

log "Creating Podman secrets from .env..."

if podman secret exists gateway_token 2>/dev/null; then
    warn "Removing existing secret: gateway_token"
    podman secret rm gateway_token
fi

if podman secret exists model_api_key 2>/dev/null; then
    warn "Removing existing secret: model_api_key"
    podman secret rm model_api_key
fi

echo -n "${OPENCLAW_GATEWAY_TOKEN}" | podman secret create gateway_token - > /dev/null
echo -n "${OPENCLAW_MODEL_API_KEY}" | podman secret create model_api_key - > /dev/null

success "Podman secrets created successfully"
log "Created secrets: gateway_token, model_api_key"

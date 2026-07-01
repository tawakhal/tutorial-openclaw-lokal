#!/bin/bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

pass() {
    echo -e "${GREEN}[PASS]${NC} $1"
}

fail() {
    echo -e "${RED}[FAIL]${NC} $1"
    FAILED=1
}

info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

FAILED=0
cd "${PROJECT_ROOT}"

info "Validating OpenClaw setup..."

if command -v podman > /dev/null 2>&1; then
    pass "Podman is installed"
else
    fail "Podman is not installed"
fi

if command -v podman-compose > /dev/null 2>&1; then
    pass "podman-compose is installed"
else
    fail "podman-compose is not installed"
fi

if [[ -f ".env" ]]; then
    pass ".env file exists"
else
    fail ".env file is missing"
fi

if [[ -f "podman-compose.yml" ]]; then
    pass "podman-compose.yml exists"
else
    fail "podman-compose.yml is missing"
fi

if [[ -d "data" ]]; then
    pass "data directory exists"
else
    fail "data directory is missing"
fi

if [[ -f "data/.gitkeep" ]]; then
    pass "data/.gitkeep exists"
else
    fail "data/.gitkeep is missing"
fi

if podman secret exists gateway_token 2>/dev/null; then
    pass "gateway_token secret exists"
else
    fail "gateway_token secret is missing"
fi

if podman secret exists model_api_key 2>/dev/null; then
    pass "model_api_key secret exists"
else
    fail "model_api_key secret is missing"
fi

if podman network exists openclaw-debian-setup_openclaw_net 2>/dev/null || podman network exists openclaw_net 2>/dev/null; then
    pass "OpenClaw network exists"
else
    info "OpenClaw network not found yet (normal if container not started)"
fi

if podman image exists ghcr.io/openclaw/openclaw:latest 2>/dev/null; then
    pass "OpenClaw image exists"
else
    fail "OpenClaw image is missing"
fi

if podman container exists openclaw 2>/dev/null; then
    pass "OpenClaw container exists"
    if podman inspect --format '{{.State.Running}}' openclaw 2>/dev/null | grep -q true; then
        pass "OpenClaw container is running"
        if bash scripts/health-check.sh > /dev/null 2>&1; then
            pass "OpenClaw health check passed"
        else
            fail "OpenClaw health check failed"
        fi
    else
        info "OpenClaw container exists but is not running"
    fi
else
    info "OpenClaw container not created yet (run 'make up')"
fi

if [[ ${FAILED} -eq 0 ]]; then
    echo -e "${GREEN}All validation checks passed${NC}"
    exit 0
else
    echo -e "${RED}Some validation checks failed${NC}"
    exit 1
fi

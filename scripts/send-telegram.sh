#!/bin/bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"

cd "${PROJECT_ROOT}"

if [[ ! -f ".env" ]]; then
    echo ".env file not found" >&2
    exit 1
fi

source .env

if [[ -z "${TELEGRAM_BOT_TOKEN:-}" ]] || [[ "${TELEGRAM_BOT_TOKEN}" == "your_telegram_bot_token_here" ]]; then
    echo "TELEGRAM_BOT_TOKEN is not configured in .env" >&2
    exit 1
fi

if [[ -z "${TELEGRAM_CHAT_ID:-}" ]] || [[ "${TELEGRAM_CHAT_ID}" == "your_telegram_chat_id_here" ]]; then
    echo "TELEGRAM_CHAT_ID is not configured in .env" >&2
    exit 1
fi

if [[ $# -gt 0 ]]; then
    MESSAGE="$*"
else
    MESSAGE="$(cat)"
fi

if [[ -z "${MESSAGE}" ]]; then
    echo "No message to send" >&2
    exit 1
fi

curl -fsS -X POST "https://api.telegram.org/bot${TELEGRAM_BOT_TOKEN}/sendMessage" \
    -d "chat_id=${TELEGRAM_CHAT_ID}" \
    --data-urlencode "text=${MESSAGE}" > /dev/null

echo "Telegram message sent"

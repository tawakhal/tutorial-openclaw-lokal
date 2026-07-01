#!/bin/bash
# Example: Health Check Cron Job
# Add to crontab with: crontab -e
# */5 * * * * /path/to/this/script

GATEWAY_URL="http://127.0.0.1:18789"
TOKEN_FILE="${HOME}/.openclaw/.env"
LOG_FILE="${HOME}/.openclaw/logs/health-check.log"

# Extract token from env file
if [[ -f "$TOKEN_FILE" ]]; then
    TOKEN=$(grep OPENCLAW_GATEWAY_TOKEN "$TOKEN_FILE" | cut -d= -f2)
else
    echo "$(date): ERROR - Token file not found" >> "$LOG_FILE"
    exit 1
fi

# Check health endpoint
HEALTH_STATUS=$(curl -s -o /dev/null -w "%{http_code}" \
    -H "Authorization: Bearer ${TOKEN}" \
    "${GATEWAY_URL}/healthz" 2>/dev/null || echo "000")

if [[ "$HEALTH_STATUS" == "200" ]]; then
    echo "$(date): OK - Gateway healthy" >> "$LOG_FILE"
    exit 0
else
    echo "$(date): ERROR - Gateway not responding (HTTP ${HEALTH_STATUS})" >> "$LOG_FILE"
    
    # Send notification (configure your channel)
    # openclaw message send --target "YOUR_CHAT_ID" --message "OpenClaw is down! HTTP ${HEALTH_STATUS}"
    
    # Or use systemd to restart
    # systemctl --user restart openclaw
    
    exit 1
fi

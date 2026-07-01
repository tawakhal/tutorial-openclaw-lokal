#!/bin/bash
set -euo pipefail

HOSTNAME_VALUE="$(hostname)"
DATE_VALUE="$(date '+%Y-%m-%d %H:%M:%S %Z')"

if uptime -p > /dev/null 2>&1; then
    UPTIME_VALUE="$(uptime -p)"
else
    UPTIME_VALUE="$(uptime | awk -F'up ' '{print $2}' | awk -F', *[0-9]+ user' '{print $1}')"
fi

LOAD_VALUE="$(uptime | awk -F'load averages?: ' '{print $2}')"

if command -v free > /dev/null 2>&1; then
    MEMORY_VALUE="$(free -h | awk '/^Mem:/ {print $3 " / " $2}')"
else
    MEMORY_VALUE="N/A"
fi

DISK_VALUE="$(df -h / | awk 'NR==2 {print $3 " / " $2 " (" $5 ")"}')"

if top -bn1 > /dev/null 2>&1; then
    CPU_VALUE="$(top -bn1 | awk -F'[:, ]+' '/Cpu\(s\)|%Cpu\(s\)/ {for (i = 1; i <= NF; i++) if ($i ~ /id/) idle=$(i-1)} END {if (idle != "") printf "%.1f", 100-idle}' 2>/dev/null || true)"
elif top -l 2 -n 0 > /dev/null 2>&1; then
    CPU_VALUE="$(top -l 2 -n 0 | awk -F'[:, ]+' '/CPU usage/ {idle=$8} END {if (idle != "") printf "%.1f", 100-idle}' 2>/dev/null || true)"
else
    CPU_VALUE=""
fi

if [[ -z "${CPU_VALUE}" ]]; then
    CPU_VALUE="N/A"
fi

cat <<EOF
Daily Server Report
Host: ${HOSTNAME_VALUE}
Time: ${DATE_VALUE}
Uptime: ${UPTIME_VALUE}
CPU Usage: ${CPU_VALUE}%
Memory: ${MEMORY_VALUE}
Disk /: ${DISK_VALUE}
Load Average: ${LOAD_VALUE}
EOF

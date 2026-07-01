# OpenClaw Debian Podman Compose Setup

Production-ready OpenClaw setup for Debian/Ubuntu using rootless Podman, podman-compose, `.env`, Podman secrets, and a bind-mounted `./data` directory for persistence.

## Quick Start

```bash
bash scripts/install.sh
nano .env
bash scripts/setup-secrets.sh
make up
```

`scripts/install.sh` already creates `.env` if it does not exist.

## What This Repository Provides

- Rootless Podman setup for Debian/Ubuntu
- `podman-compose.yml` for production-style container management
- `.env` based configuration
- Podman secrets created from `.env`
- Persistent bind mount at `./data`
- Makefile commands for operations, logs, doctor, health, update, and test
- Telegram example hooks for remote management and daily reports
- Mini-series documentation in Indonesian

## Architecture

```text
┌──────────────────────────────────────────────┐
│ Debian Server                                │
│                                              │
│  ┌────────────────────────────────────────┐  │
│  │ Podman Compose (rootless)             │  │
│  │                                        │  │
│  │  ┌──────────────────────────────────┐  │  │
│  │  │ OpenClaw Container               │  │  │
│  │  │ - ghcr.io/openclaw/openclaw      │  │  │
│  │  │ - Port 18789                     │  │  │
│  │  │ - Token auth                     │  │  │
│  │  │ - Bridge network                 │  │  │
│  │  └──────────────────────────────────┘  │  │
│  │                                        │  │
│  │  Bind Mount: ./data -> /home/node/.openclaw │
│  └────────────────────────────────────────┘  │
│                                              │
│  Secrets: gateway_token, model_api_key       │
└──────────────────────────────────────────────┘
```

## Directory Layout

```text
openclaw-debian-setup/
├── Makefile
├── podman-compose.yml
├── .env.example
├── openclaw.json
├── data/
│   └── .gitkeep
├── scripts/
│   ├── install.sh
│   ├── setup-secrets.sh
│   ├── health-check.sh
│   └── test-setup.sh
├── docs/
│   ├── part1-installation.md
│   ├── part2-configuration.md
│   ├── part3-production.md
│   ├── BACKUP.md
│   └── UPDATE.md
└── assets/
    └── ascii/
```

## Requirements

- Debian 11+ or Ubuntu 22.04+
- Non-root user
- `sudo` access if you want to run `scripts/install.sh` directly
- Internet access
- Podman-compatible kernel features
- API key for your chosen model provider

## Fresh Server Bootstrap

If your first login is `root` on a fresh server, create a regular user first and continue from that user for rootless Podman:

```bash
adduser user_test
loginctl enable-linger user_test
echo 'user_test:100000:65536' >> /etc/subuid
echo 'user_test:100000:65536' >> /etc/subgid
su - user_test
```

The installer is designed for a non-root user. It will stop if you run it as `root`.

## Persistent Data

This setup uses a bind mount:

```text
./data:/home/node/.openclaw:Z
```

Notes:
- `./data` starts empty
- OpenClaw creates files and folders inside it on first run
- ownership is set to your current host UID/GID during install
- `.gitkeep` keeps the empty directory tracked in git

## Main Commands

```bash
make help
make install
make up
make down
make logs
make status
make shell
make doctor
make health
make report
make test-telegram
make update
make test
```

## Standard Workflow

### 1. Install dependencies

```bash
bash scripts/install.sh
```

### 2. Edit environment

```bash
nano .env
```

Set at minimum:
- `USER_UID`
- `USER_GID`
- `OPENCLAW_GATEWAY_TOKEN`
- `OPENCLAW_MODEL_PROVIDER`
- `OPENCLAW_MODEL_API_KEY`

Optional but recommended for Telegram remote management:
- `TELEGRAM_BOT_TOKEN`
- `TELEGRAM_CHAT_ID`

### 3. Create Podman secrets

```bash
bash scripts/setup-secrets.sh
```

`bash scripts/setup-secrets.sh` requires a real `OPENCLAW_MODEL_API_KEY`. If you have not chosen your AI provider yet, you can still test Telegram delivery first with `make test-telegram` and `make report` because those scripts run on the host, not inside the container.

### 4. Start OpenClaw

```bash
make up
```

### 5. Watch live logs

```bash
make logs
```

### 6. Validate setup

```bash
make test
```

## Logs

Live logs only:

```bash
podman logs -f openclaw
```

or:

```bash
make logs
```

## Health Check

```bash
make health
curl http://localhost:18789/healthz
```

## Telegram Remote Management

Fill these values in `.env` if you want to use Telegram as the remote channel:

```bash
TELEGRAM_BOT_TOKEN=your_telegram_bot_token_here
TELEGRAM_CHAT_ID=your_telegram_chat_id_here
```

Test the connection:

```bash
make test-telegram
make report
```

If you want the daily report to run automatically every morning on minimal Debian images, make sure the `cron` package exists first:

```bash
sudo apt-get install -y cron
crontab -e
```

Example cron entry:

```cron
0 8 * * * cd /path/to/openclaw-debian-setup && PATH=$HOME/.local/bin:/usr/local/bin:/usr/bin:/bin make report >> $HOME/openclaw-report.log 2>&1
```

## Update Procedure

Manual update pulls the latest image and restarts the service:

```bash
make update
```

Detailed steps are in `docs/UPDATE.md`.

## Permission Troubleshooting

If OpenClaw cannot write to `./data`:

```bash
chown -R $(id -u):$(id -g) ./data
chmod 755 ./data
```

Check current ownership:

```bash
ls -ln ./data
```

## Security Defaults

- Rootless Podman
- Bridge network with outbound internet access for Telegram and AI providers
- LAN access to the Control UI by default
- Podman secrets for sensitive values
- SELinux relabel with `:Z`
- No direct log file export by default

If you want stricter host-only access, change the port publish line in `podman-compose.yml` back to `127.0.0.1:${OPENCLAW_PORT:-18789}:18789` and use SSH tunneling for web access.

## Documentation

- `docs/part1-installation.md`
- `docs/part2-configuration.md`
- `docs/part3-production.md`
- `docs/BACKUP.md`
- `docs/UPDATE.md`

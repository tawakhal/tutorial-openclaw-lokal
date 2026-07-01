# Part 1: Instalasi OpenClaw di Debian dengan Podman Compose

### 3.1 Arsitektur Instalasi
```text
┌──────────────────────────────────────────────┐
│ Debian / Ubuntu Server                       │
│                                              │
│  User non-root                               │
│     │                                        │
│     ├── Podman                               │
│     ├── pipx                                 │
│     ├── podman-compose                       │
│     └── OpenClaw container                   │
└──────────────────────────────────────────────┘
```

### 3.2 Prasyarat

- Debian 11+ atau Ubuntu 22.04+
- User non-root
- Internet aktif
- Akses `sudo`
- API key model provider

### 3.3 Struktur Repository

```text
openclaw-debian-setup/
├── Makefile
├── podman-compose.yml
├── .env.example
├── openclaw.json
├── data/
│   └── .gitkeep
└── scripts/
```

### 3.4 Langkah Instalasi

#### Langkah 1: Jalankan installer

```bash
bash scripts/install.sh
```

Installer melakukan:
- install dependency dasar
- install Podman
- konfigurasi rootless Podman
- install `pipx`
- install `podman-compose`
- membuat folder `./data`
- menyesuaikan ownership `./data` berdasarkan UID/GID user host
- membuat file `.env`
- pull image `ghcr.io/openclaw/openclaw:latest`

#### Langkah 2: Cek hasil instalasi

```bash
podman --version
pipx --version
podman-compose --version
```

#### Langkah 3: Validasi folder persistence

```bash
ls -la ./data
ls -ln ./data
```

Folder `./data` sengaja dibiarkan kosong. OpenClaw akan mengisi sendiri file/folder di dalamnya saat container pertama kali berjalan.

Lanjut ke: `docs/part2-configuration.md`

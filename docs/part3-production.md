# Part 3: Menjalankan OpenClaw untuk Operasional Production Sederhana

### 3.1 Menjalankan layanan

```bash
make up
```

### 3.2 Mengecek status

```bash
make status
```

### 3.3 Melihat live log

```bash
make logs
```

atau langsung:

```bash
podman logs -f openclaw
```

### 3.4 Health check HTTP

```bash
make health
curl http://localhost:18789/healthz
```

### 3.5 Menjalankan doctor

```bash
make doctor
```

### 3.6 Masuk ke shell container

```bash
make shell
```

### 3.7 Validasi setup

```bash
make test
```

Validasi mencakup:
- Podman tersedia
- podman-compose tersedia
- `.env` ada
- `podman-compose.yml` ada
- folder `data/` ada
- Podman secret ada
- image OpenClaw sudah tersedia
- health check berjalan jika container aktif

### 3.8 Test jalur Telegram lebih awal

Sebelum provider AI diisi, Anda tetap bisa menguji jalur notifikasi Telegram dari host:

```bash
make test-telegram
make report
```

Ini berguna untuk memastikan bot token dan chat ID sudah benar sebelum container OpenClaw dijalankan.

### 3.9 Daily report via cron

Jika server Debian Anda minimal dan belum punya `crontab`, install lebih dulu:

```bash
sudo apt-get install -y cron
```

Contoh jadwal jam 8 pagi:

```cron
0 8 * * * cd /path/to/openclaw-debian-setup && PATH=$HOME/.local/bin:/usr/local/bin:/usr/bin:/bin make report >> $HOME/openclaw-report.log 2>&1
```

### 3.10 Update manual

```bash
make update
```

Prosedur ini akan:
- pull image terbaru
- stop container lama
- start ulang container

### 3.11 Alur komunikasi

```text
Telegram User
   │
   ▼
OpenClaw Gateway
   │
   ▼
Model Provider API
```

Dengan pola ini, server tidak perlu membuka akses publik penuh ke dashboard. Komunikasi keluar tetap dapat berjalan untuk integrasi seperti Telegram.

Catatan operasional:
- `make up` baru bisa berhasil jika provider AI sudah diisi dan secret berhasil dibuat
- `make test-telegram` dan `make report` tidak menunggu provider AI karena berjalan di host

Untuk referensi tambahan, baca:
- `docs/UPDATE.md`
- `docs/BACKUP.md`

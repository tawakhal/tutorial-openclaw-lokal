# Part 2: Konfigurasi OpenClaw dengan .env, Secret, dan Persistence

### 3.1 File `.env`

Jika Anda sudah menjalankan `bash scripts/install.sh`, file `.env` biasanya sudah dibuat otomatis. Jika belum, salin template secara manual:

```bash
cp .env.example .env
nano .env
```

Isi minimal berikut:

```bash
USER_UID=1000
USER_GID=1000
OPENCLAW_GATEWAY_TOKEN=replace_with_secure_token
OPENCLAW_PORT=18789
OPENCLAW_MODEL_PROVIDER=anthropic
OPENCLAW_MODEL_API_KEY=replace_with_real_api_key
TELEGRAM_BOT_TOKEN=replace_with_real_bot_token
TELEGRAM_CHAT_ID=replace_with_numeric_chat_id
NODE_ENV=production
```

Catatan penting:
- `USER_UID` dan `USER_GID` harus mengikuti user host
- token gateway sebaiknya dibuat dengan `openssl rand -hex 32`
- file `.env` tidak boleh di-commit ke git
- `TELEGRAM_CHAT_ID` dipakai oleh script host-side untuk daily report

### 3.2 Podman Secret

Secret dibuat dari `.env` agar nilai sensitif tidak hanya dikelola manual di compose file.

```bash
bash scripts/setup-secrets.sh
```

Script tersebut akan membuat:
- `gateway_token`
- `model_api_key`

Catatan penting:
- `bash scripts/setup-secrets.sh` akan gagal jika `OPENCLAW_MODEL_API_KEY` masih placeholder
- ini normal, karena container OpenClaw memang membutuhkan provider AI yang valid untuk start
- script Telegram seperti `make test-telegram` dan `make report` tetap bisa dites lebih dulu karena berjalan di host

Verifikasi:

```bash
podman secret ls
```

### 3.3 Compose File

File `podman-compose.yml` menggunakan pola berikut:

- image `ghcr.io/openclaw/openclaw:latest`
- port publish default ke `0.0.0.0` agar bisa diakses dari LAN yang sama
- bridge network biasa agar container tetap punya akses keluar ke Telegram API dan provider AI
- volume bind mount `./data:/home/node/.openclaw:Z`
- user container mengikuti `USER_UID:USER_GID`

Contoh inti konfigurasi:

```yaml
services:
  openclaw:
    user: "${USER_UID}:${USER_GID}"
    ports:
      - "0.0.0.0:${OPENCLAW_PORT:-18789}:18789"
    volumes:
      - ./data:/home/node/.openclaw:Z
```

Jika Anda ingin mode yang lebih ketat, ubah kembali publish host ke `127.0.0.1` dan gunakan SSH tunneling untuk akses web.

### 3.4 File `openclaw.json`

File `openclaw.json` dipakai untuk struktur konfigurasi non-secret seperti mode gateway, pairing policy Telegram, dan profile tools. Nilai secret utama tetap lebih aman jika dikelola lewat environment variable dan Podman secret.

Contoh bagian penting:

```json
{
  "channels": {
    "telegram": {
      "enabled": true,
      "dmPolicy": "pairing"
    }
  }
}
```

### 3.5 Troubleshooting Permission

Karena menggunakan bind mount `./data`, permission adalah hal yang paling sering menjadi sumber kendala.

Cek ownership:

```bash
ls -ln ./data
id -u
id -g
```

Perbaiki ownership:

```bash
chown -R $(id -u):$(id -g) ./data
chmod 755 ./data
```

Jika container gagal menulis ke `./data`, biasanya UID/GID pada `.env` tidak cocok dengan user host.

Lanjut ke: `docs/part3-production.md`

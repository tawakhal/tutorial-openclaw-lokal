# Backup Documentation

Dokumentasi ini hanya menjelaskan backup manual dalam bentuk Markdown.

## Direktori yang Perlu Diperhatikan

Persistence utama ada di:

```bash
./data
```

OpenClaw akan mengisi folder ini saat container berjalan.

## Backup Manual

```bash
tar -czf backup-openclaw-$(date +%Y%m%d-%H%M%S).tar.gz ./data
```

## Restore Manual

Pastikan container dihentikan dulu:

```bash
make down
```

Kemudian restore:

```bash
tar -xzf backup-openclaw-YYYYMMDD-HHMMSS.tar.gz
```

## Verifikasi Ownership

Setelah restore, cek ownership:

```bash
ls -ln ./data
```

Jika perlu, sesuaikan kembali:

```bash
chown -R $(id -u):$(id -g) ./data
chmod 755 ./data
```

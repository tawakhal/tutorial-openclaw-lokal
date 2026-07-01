# Update Documentation

## Tujuan

Dokumentasi ini menjelaskan update manual image OpenClaw pada setup Podman Compose.

## Langkah Cepat

```bash
make update
```

## Langkah Manual

### 1. Pull image terbaru

```bash
podman pull ghcr.io/openclaw/openclaw:latest
```

### 2. Stop container lama

```bash
podman-compose down
```

### 3. Start ulang dengan image terbaru

```bash
podman-compose up -d
```

### 4. Cek status

```bash
make status
```

### 5. Cek log

```bash
make logs
```

## Verifikasi versi image

```bash
podman images | grep openclaw
```

## Catatan

Karena menggunakan tag `latest`, lakukan update dengan hati-hati dan cek health endpoint setelah restart.

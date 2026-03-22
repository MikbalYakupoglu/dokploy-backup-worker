# Backup Worker - Otomatik Yedekleme Sistemi

## 📋 Özellikler

- ✅ **Otomatik Yedekleme**: Grafana ve LLDAP veritabanlarını her gece 03:00'te yedekler
- ☁️ **Cloud Sync**: MinIO'daki tüm yedekleri her 3 saatte bir Google Drive'a senkronize eder
- 🗑️ **Otomatik Temizlik**: 7 günden eski yedekleri siler (MinIO ve Google Drive)
- 📱 **Telegram Bildirimleri**: Başarılı/hatalı işlemler için anlık bildirim
- 📝 **Log Yönetimi**: Tüm işlem logları `logs/` klasöründe saklanır

## 🗂️ Dosya Yapısı

```
backup-worker/
├── scripts/
│   ├── job-nightly-backup.sh          # Gece 03:00 - DB yedekleme
│   ├── job-cloud-sync.sh              # Her 3 saatte - MinIO → Drive sync
│   ├── job-cleanup-old-backups.sh     # Her gün 04:00 - Eski dosyaları sil
│   └── utils.sh                        # Telegram fonksiyonları
├── logs/
│   ├── backup.log                      # Gece yedekleme logları
│   ├── sync.log                        # Cloud sync logları
│   └── cleanup.log                     # Temizlik logları
└── backups/                            # (İsteğe bağlı yerel cache)
```

## ⏰ Cron Programı

| Zaman | Job | Açıklama |
|-------|-----|----------|
| **03:00** | `job-nightly-backup.sh` | Grafana + LLDAP → MinIO |
| **04:00** | `job-cleanup-old-backups.sh` | 7+ günlük dosyaları sil |
| **00:30, 03:30, 06:30, ...** | `job-cloud-sync.sh` | MinIO → Google Drive |

## 🚀 Kurulum

### 1. Docker Compose Dosyası

```yaml
services:
  backup-worker:
    image: alpine:latest
    container_name: backup-worker
    restart: unless-stopped
    command: >
      sh -c "apk add --no-cache rclone sqlite curl zip tzdata &&
      echo '0 3 * * * /scripts/job-nightly-backup.sh >> /logs/backup.log 2>&1' > /etc/crontabs/root &&
      echo '0 4 * * * /scripts/job-cleanup-old-backups.sh >> /logs/cleanup.log 2>&1' >> /etc/crontabs/root &&
      echo '30 */3 * * * /scripts/job-cloud-sync.sh >> /logs/sync.log 2>&1' >> /etc/crontabs/root &&
      crond -f"
    volumes:
      - /home/your-user/backup-worker/scripts:/scripts
      - /home/your-user/backup-worker/logs:/logs
      - /home/your-user/.config/rclone:/root/.config/rclone
      - /var/lib/docker/volumes/yourproject_grafana-storage/_data:/data/grafana:ro
      - /var/lib/docker/volumes/yourproject_lldap_data/_data:/data/lldap:ro
    environment:
      - TZ=Europe/Istanbul
    networks:
      - dokploy-network

networks:
  dokploy-network:
    external: true
```

### 2. Container'ı Başlat

```bash
docker-compose up -d
```

### 3. Logları İzle

```bash
# Canlı log takibi
docker logs -f backup-worker

# Yedekleme logları
tail -f /home/your-user/backup-worker/logs/backup.log

# Sync logları
tail -f /home/your-user/backup-worker/logs/sync.log

# Temizlik logları
tail -f /home/your-user/backup-worker/logs/cleanup.log
```

## 🧪 Manuel Test

```bash
# Yedekleme testi
docker exec backup-worker /scripts/job-nightly-backup.sh

# Sync testi
docker exec backup-worker /scripts/job-cloud-sync.sh

# Temizlik testi (DRY-RUN)
docker exec backup-worker sh -c "cd /scripts && rclone delete minio_source:dokploy-backups/grafana --min-age 7d --dry-run"

# Temizlik testi (GERÇEK)
docker exec backup-worker /scripts/job-cleanup-old-backups.sh
```

## 📊 Durum Kontrolü

```bash
# Cron job'ları kontrol et
docker exec backup-worker crontab -l

# MinIO içeriği
docker exec backup-worker rclone tree minio_source:dokploy-backups --max-depth 2

# Google Drive içeriği
docker exec backup-worker rclone tree your-google-drive-remote:YourOrg/Backups --max-depth 2

# Dosya sayısı ve boyut
docker exec backup-worker rclone size minio_source:dokploy-backups
docker exec backup-worker rclone size your-google-drive-remote:YourOrg/Backups
```

## 🔧 Ayarlar

### Retention Süresini Değiştirme

`job-cleanup-old-backups.sh` içinde:
```bash
RETENTION_DAYS=7  # İstediğiniz gün sayısı
```

### Telegram Bildirimleri

`utils.sh` içinde:
```bash
TELEGRAM_TOKEN="your_bot_token"
CHAT_ID="your_chat_id"
```

### Yedekleme Saati

Docker Compose içinde cron zamanlarını değiştirin:
```
0 3 * * *   → Gece 03:00
0 4 * * *   → Sabah 04:00
30 */3 * * * → Her 3 saatte (00:30, 03:30, ...)
```

## 🛠️ Troubleshooting

### Cron job çalışmıyor
```bash
# Container içinde crond çalışıyor mu?
docker exec backup-worker ps | grep crond

# Script izinlerini kontrol et
docker exec backup-worker ls -la /scripts/
```

### MinIO bağlantı hatası
```bash
# Rclone config'i test et
docker exec backup-worker rclone lsd minio_source:
```

### Google Drive bağlantı hatası
```bash
# Token durumunu kontrol et
docker exec backup-worker rclone about your-google-drive-remote:
```

## 📈 İzleme ve Metrikler

### Log Boyutları
```bash
du -sh /home/your-user/backup-worker/logs/*
```

### Son Yedekleme Zamanı
```bash
docker exec backup-worker rclone lsl minio_source:dokploy-backups/grafana | tail -1
```

### Backup İstatistikleri
```bash
# Son 24 saatteki backup sayısı
docker exec backup-worker rclone ls minio_source:dokploy-backups/grafana --max-age 24h | wc -l
```

## 🔐 Güvenlik Notları

- Rclone config dosyası (`~/.config/rclone/rclone.conf`) hassas bilgiler içerir
- Telegram token'ı ve chat ID'yi environment variable ile yönetmeyi düşünün
- MinIO access key'lerini düzenli olarak rotate edin
- Google Drive token'ının süresini kontrol edin (90 gün)

## 📞 Destek

Sorun yaşarsanız log dosyalarını kontrol edin:
```bash
tail -100 /home/your-user/backup-worker/logs/*.log
```
# dokploy-backup-worker

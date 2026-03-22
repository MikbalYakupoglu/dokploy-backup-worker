#!/bin/sh
. /scripts/utils.sh

LOG_TYPE="cleanup"

trap 'send_error "$LOG_TYPE" "Eski Yedekleri Temizleme Hatası"' ERR

echo "--- Eski Yedekleri Temizleme Başladı: $(date) ---"
log_to_file "$LOG_TYPE" "Eski Yedekleri Temizleme Başladı"

# --- AYARLAR ---
MINIO_ALIAS="minio_source"
RETENTION_DAYS=7

# MinIO'da 7 günden eski dosyaları sil
echo "🗑️  MinIO'da $RETENTION_DAYS günden eski dosyalar temizleniyor..."
log_to_file "$LOG_TYPE" "MinIO'da $RETENTION_DAYS günden eski dosyalar temizleniyor..."

# Grafana klasöründeki eski dosyaları sil
rclone delete "$MINIO_ALIAS:dokploy-backups/grafana" --min-age ${RETENTION_DAYS}d

# LDAP klasöründeki eski dosyaları sil
rclone delete "$MINIO_ALIAS:dokploy-backups/ldap" --min-age ${RETENTION_DAYS}d

echo "✅ MinIO temizleme tamamlandı."
log_to_file "$LOG_TYPE" "MinIO temizleme tamamlandı"

# Google Drive'da da aynı temizliği yap (sync edildikten sonra)
echo "🗑️  Google Drive'da $RETENTION_DAYS günden eski dosyalar temizleniyor..."
log_to_file "$LOG_TYPE" "Google Drive'da $RETENTION_DAYS günden eski dosyalar temizleniyor..."

rclone delete "your-google-drive-remote:YourOrg/Backups/grafana" --min-age ${RETENTION_DAYS}d
rclone delete "your-google-drive-remote:YourOrg/Backups/ldap" --min-age ${RETENTION_DAYS}d

echo "✅ Google Drive temizleme tamamlandı."
log_to_file "$LOG_TYPE" "Google Drive temizleme tamamlandı"

log_success "$LOG_TYPE" "Eski Yedekleri Temizleme (${RETENTION_DAYS} gün üzeri)"

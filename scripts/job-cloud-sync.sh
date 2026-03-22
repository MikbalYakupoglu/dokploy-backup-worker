#!/bin/sh
. /scripts/utils.sh

LOG_TYPE="sync"

trap 'send_error "$LOG_TYPE" "Rclone Cloud Sync Hatası!"' ERR

echo "--- Cloud Sync Başladı: $(date) ---"
log_to_file "$LOG_TYPE" "Cloud Sync Başladı"

# --- AYARLAR ---
# Kaynak: MinIO dokploy-backups bucket'ı
MINIO_SOURCE="minio_source:dokploy-backups"
# Hedef: Google Drive
REMOTE_DEST="your-google-drive-remote:YourOrg/Backups"

# Rclone Sync Başlat
# MinIO'daki TÜM dokploy-backups içeriğini Google Drive'a sync et
rclone sync "$MINIO_SOURCE" "$REMOTE_DEST" \
    --transfers 4 \
    --ignore-errors \
    --min-age 1m

log_to_file "$LOG_TYPE" "Rclone sync tamamlandı ($MINIO_SOURCE -> $REMOTE_DEST)"
log_success "$LOG_TYPE" "Google Drive Eşitlemesi (MinIO -> Drive)"
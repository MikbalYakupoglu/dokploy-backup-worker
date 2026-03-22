#!/bin/sh
. /scripts/utils.sh

LOG_TYPE="backup"

trap 'send_error "$LOG_TYPE" "Gece Yedeklemesi (MinIO Upload Hatası)"' ERR

echo "--- Gece Yedeklemesi Başladı: $(date) ---"
log_to_file "$LOG_TYPE" "Gece Yedeklemesi Başladı"

DATE=$(date +%F_%H-%M)

# --- AYARLAR ---
MINIO_ALIAS="minio_source"
BUCKET_GRAFANA="dokploy-backups/grafana"
BUCKET_LLDAP="dokploy-backups/ldap"

# 1. GRAFANA YEDEKLEME
# ---------------------
GRAFANA_SRC="/data/grafana/grafana.db"

if [ -f "$GRAFANA_SRC" ]; then
    # Sıkıştır ve doğrudan MinIO'ya gönder (geçici dosya kullanmadan)
    cat "$GRAFANA_SRC" | gzip | rclone rcat "$MINIO_ALIAS:$BUCKET_GRAFANA/grafana-$DATE.db.gz"
    echo "✅ Grafana: MinIO'ya yüklendi."
    log_to_file "$LOG_TYPE" "Grafana: MinIO'ya yüklendi (grafana-$DATE.db.gz)"
else
    echo "⚠️ UYARI: Grafana DB bulunamadı."
    log_to_file "$LOG_TYPE" "⚠️ UYARI: Grafana DB bulunamadı ($GRAFANA_SRC)"
fi

# 2. LLDAP YEDEKLEME
# -------------------
LLDAP_SRC="/data/lldap/users.db"

if [ -f "$LLDAP_SRC" ]; then
    # SQLite backup al ve doğrudan MinIO'ya gönder
    sqlite3 "$LLDAP_SRC" ".backup /tmp/lldap_temp.db"
    cat /tmp/lldap_temp.db | gzip | rclone rcat "$MINIO_ALIAS:$BUCKET_LLDAP/lldap-$DATE.db.gz"
    rm /tmp/lldap_temp.db
    echo "✅ LLDAP: MinIO'ya yüklendi."
    log_to_file "$LOG_TYPE" "LLDAP: MinIO'ya yüklendi (lldap-$DATE.db.gz)"
else
    echo "⚠️ UYARI: LLDAP DB bulunamadı."
    log_to_file "$LOG_TYPE" "⚠️ UYARI: LLDAP DB bulunamadı ($LLDAP_SRC)"
fi

log_success "$LOG_TYPE" "Gece Yedeklemesi (MinIO'ya Direkt Upload)"
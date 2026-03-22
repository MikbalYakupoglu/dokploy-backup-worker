#!/bin/sh

# --- TELEGRAM AYARLARI ---
TELEGRAM_TOKEN="DUMMY_TELEGRAM_BOT_TOKEN"
CHAT_ID="DUMMY_CHAT_ID"

# Saat Dilimi Ayarı (Global Değişken)
export TZ="Europe/Istanbul"

# Log dizini
LOG_DIR="/logs"
LOG_RETENTION_DAYS=7

# --- FONKSİYONLAR ---

# Log dosyası yolu oluştur (yyyy-MM-dd-xxx.log formatında)
get_log_file() {
    LOG_TYPE=$1  # backup, sync, cleanup
    DATE=$(date '+%Y-%m-%d')
    echo "$LOG_DIR/${DATE}-${LOG_TYPE}.log"
}

# Eski logları temizle (7 günden eski)
cleanup_old_logs() {
    find "$LOG_DIR" -name "*.log" -type f -mtime +$LOG_RETENTION_DAYS -delete 2>/dev/null || true
}

# Log dosyasına yaz
log_to_file() {
    LOG_TYPE=$1
    MESSAGE=$2
    LOG_FILE=$(get_log_file "$LOG_TYPE")
    TIMESTAMP=$(date '+%Y-%m-%d %H:%M:%S')
    
    # Log dizinini oluştur (yoksa)
    mkdir -p "$LOG_DIR"
    
    # Log dosyasına yaz
    echo "[$TIMESTAMP] $MESSAGE" >> "$LOG_FILE"
}

send_telegram() {
    MESSAGE=$1
    curl -s -X POST "https://api.telegram.org/bot$TELEGRAM_TOKEN/sendMessage" \
        -d chat_id="$CHAT_ID" \
        -d text="$MESSAGE" \
        -d parse_mode="HTML" > /dev/null
}

# Başarılı işlemler sadece log dosyasına yazılır
log_success() {
    LOG_TYPE=$1
    OPERATION=$2
    DATE_TR=$(date '+%d-%m-%Y %H:%M')
    
    MESSAGE="✅ BAŞARILI: $OPERATION ($DATE_TR)"
    
    echo "$MESSAGE"
    log_to_file "$LOG_TYPE" "$MESSAGE"
    
    # Eski logları temizle
    cleanup_old_logs
}

# Hata durumunda hem log hem Telegram
send_error() {
    LOG_TYPE=$1
    OPERATION=$2
    SCRIPT_NAME=$0
    DATE_TR=$(date '+%d-%m-%Y %H:%M:%S')
    
    ERROR_MSG="❌ HATA: $OPERATION ($DATE_TR)"
    
    echo "$ERROR_MSG"
    log_to_file "$LOG_TYPE" "$ERROR_MSG"
    
    # Telegram mesajı gönder
    TELEGRAM_MSG="🚨 <b>HATA OLUŞTU!</b>%0A%0A<b>İşlem:</b> $OPERATION%0A<b>Script:</b> $SCRIPT_NAME%0A<b>Zaman:</b> $DATE_TR"
    send_telegram "$TELEGRAM_MSG"
    
    # Eski logları temizle
    cleanup_old_logs
}
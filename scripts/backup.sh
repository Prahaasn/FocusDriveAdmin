#!/bin/bash

# FocusDrive Database Backup Script
# Add to crontab: 0 2 * * * /path/to/backup.sh

set -e

# Configuration
BACKUP_DIR="/home/ubuntu/backups/focusdrive"
DB_NAME="focusdrive"
DB_USER="focusdrive_user"
DB_HOST="localhost"
RETENTION_DAYS=30

# Date for backup filename
DATE=$(date +%Y%m%d_%H%M%S)
BACKUP_FILE="$BACKUP_DIR/focusdrive_$DATE.sql.gz"

# Log file
LOG_FILE="$BACKUP_DIR/backup.log"

# Function to log messages
log() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] $1" | tee -a "$LOG_FILE"
}

# Create backup directory if it doesn't exist
mkdir -p "$BACKUP_DIR"

log "Starting database backup..."

# Perform backup
if pg_dump -h "$DB_HOST" -U "$DB_USER" "$DB_NAME" | gzip > "$BACKUP_FILE"; then
    log "Backup completed successfully: $BACKUP_FILE"

    # Get backup size
    BACKUP_SIZE=$(du -h "$BACKUP_FILE" | cut -f1)
    log "Backup size: $BACKUP_SIZE"
else
    log "ERROR: Backup failed!"
    exit 1
fi

# Remove old backups
log "Cleaning up old backups (older than $RETENTION_DAYS days)..."
find "$BACKUP_DIR" -name "focusdrive_*.sql.gz" -type f -mtime +$RETENTION_DAYS -delete

# Count remaining backups
BACKUP_COUNT=$(find "$BACKUP_DIR" -name "focusdrive_*.sql.gz" -type f | wc -l)
log "Total backups retained: $BACKUP_COUNT"

# Optional: Upload to S3 (uncomment if using AWS)
# if command -v aws &> /dev/null; then
#     log "Uploading backup to S3..."
#     aws s3 cp "$BACKUP_FILE" s3://your-bucket-name/backups/
#     log "Upload completed"
# fi

# Optional: Send notification (uncomment if using Slack)
# if [ -n "$SLACK_WEBHOOK_URL" ]; then
#     curl -X POST -H 'Content-type: application/json' \
#         --data "{\"text\":\"Database backup completed: $BACKUP_FILE ($BACKUP_SIZE)\"}" \
#         "$SLACK_WEBHOOK_URL"
# fi

log "Backup process completed"

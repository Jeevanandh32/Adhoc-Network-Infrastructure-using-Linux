#!/bin/bash

# Create a backup, or install its daily schedule with --install-cron.
set -euo pipefail

# Variables
SOURCE_DIR="${BACKUP_SOURCE_DIR:-/var/www/html}"
BACKUP_DIR="${BACKUP_OUTPUT_DIR:-/backup}"
REMOTE_SERVER="${BACKUP_REMOTE_SERVER:-user@192.168.1.100}"
REMOTE_DIR="${BACKUP_REMOTE_DIR:-/remote_backup}"
LOG_FILE="${BACKUP_LOG_FILE:-/var/log/backup.log}"

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
SCRIPT_PATH="${SCRIPT_DIR}/$(basename -- "${BASH_SOURCE[0]}")"

if [[ "${1:-}" == "--install-cron" ]]; then
    # Use the actual script path, independently of the caller's working directory.
    # Cron interprets percent signs and newlines before invoking the shell.
    if [[ "$SCRIPT_PATH" == *%* || "$SCRIPT_PATH" == *$'\n'* ]]; then
        echo "Move the script to a path without percent signs or newlines before scheduling." >&2
        exit 1
    fi
    printf -v QUOTED_SCRIPT '%q' "$SCRIPT_PATH"
    CRON_ENTRY="0 2 * * * /bin/bash ${QUOTED_SCRIPT}"
    CURRENT_CRON="$(crontab -l 2>/dev/null || true)"
    if printf '%s\n' "$CURRENT_CRON" | grep -Fxq -- "$CRON_ENTRY"; then
        echo "Daily backup schedule already installed."
    else
        {
            if [[ -n "$CURRENT_CRON" ]]; then
                printf '%s\n' "$CURRENT_CRON"
            fi
            printf '%s\n' "$CRON_ENTRY"
        } | crontab -
        echo "Daily backup scheduled for 02:00 in the cron host's timezone."
    fi
    exit 0
fi

if [[ $# -ne 0 ]]; then
    echo "Usage: $0 [--install-cron]" >&2
    exit 2
fi

# Create backup directory if not exists
echo "Ensuring backup directory exists..."
mkdir -p -- "$BACKUP_DIR" "$(dirname -- "$LOG_FILE")"

# Perform backup
echo "Creating a tar archive of ${SOURCE_DIR}..."
ARCHIVE="${BACKUP_DIR}/backup_$(date +%Y%m%d).tar.gz"
tar -czf "$ARCHIVE" -C "$SOURCE_DIR" .

# Securely transfer to remote server
echo "Transferring backup to remote server..."
scp "$ARCHIVE" "${REMOTE_SERVER}:${REMOTE_DIR}"

# Log the operation
echo "$(date): Backup completed and transferred to ${REMOTE_SERVER}" >> "$LOG_FILE"

echo "Backup completed."

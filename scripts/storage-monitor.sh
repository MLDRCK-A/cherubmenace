#!/bin/bash

set -euo pipefail
umask 027

STORAGE="/mnt/storage"
EXPECTED_UUID="REPLACE_WITH_STORAGE_UUID"
LOG_DIR="$STORAGE/storage-monitor"

# Verify the destination before writing anything.
ACTUAL_UUID=$(findmnt -n -M "$STORAGE" -o UUID)

if [[ "$ACTUAL_UUID" != "$EXPECTED_UUID" ]]; then
    echo "ERROR: Storage HDD missing or UUID mismatch" >&2
    exit 1
fi

# Prevent overlapping executions.
exec 9>"$LOG_DIR/monitor.lock"
flock -n 9 || exit 0

TIMESTAMP=$(date --iso-8601=seconds)
BOOT_ID=$(cat /proc/sys/kernel/random/boot_id)

# Identify the root disk dynamically.
ROOT_PART=$(findmnt -n -o SOURCE /)
ROOT_DISK=$(lsblk -ndo PKNAME "$ROOT_PART")

if [[ -z "$ROOT_DISK" ]]; then
    echo "ERROR: Unable to identify root disk" >&2
    exit 1
fi

SYS="/sys/block/$ROOT_DISK/device"

QUEUE_DEPTH=$(cat "$SYS/queue_depth")
DEVICE_STATE=$(cat "$SYS/state")
ROOT_OPTIONS=$(findmnt -n -o OPTIONS /)

ROOT_USAGE=$(df --output=pcent / | tail -1 | tr -d ' ')
STORAGE_USAGE=$(df --output=pcent "$STORAGE" | tail -1 | tr -d ' ')

SURVEILLANCE_USAGE="unmounted"

if mountpoint -q /mnt/surveillance; then
    SURVEILLANCE_USAGE=$(df --output=pcent /mnt/surveillance | tail -1 | tr -d ' ')
fi

ROOT_MODE="rw"

if [[ ",$ROOT_OPTIONS," == *,ro,* ]]; then
    ROOT_MODE="ro"
fi

# Record the current storage state.
HEALTH_LOG="$LOG_DIR/health.csv"

if [[ ! -s "$HEALTH_LOG" ]]; then
    echo "timestamp,boot_id,root_disk,queue_depth,device_state,root_mode,root_usage,storage_usage,surveillance_usage" > "$HEALTH_LOG"
fi

echo "$TIMESTAMP,$BOOT_ID,$ROOT_DISK,$QUEUE_DEPTH,$DEVICE_STATE,$ROOT_MODE,$ROOT_USAGE,$STORAGE_USAGE,$SURVEILLANCE_USAGE" >> "$HEALTH_LOG"

# Retrieve new kernel messages using a persistent cursor.
CURSOR_FILE="$LOG_DIR/journal.cursor"
TEMP_FILE=$(mktemp "$LOG_DIR/.journal.XXXXXX")

trap 'rm -f "$TEMP_FILE"' EXIT

JOURNAL_ARGS=(
    --no-pager
    --quiet
    --output=short-iso
    --show-cursor
    _TRANSPORT=kernel
)

if [[ -s "$CURSOR_FILE" ]]; then
    CURSOR=$(cat "$CURSOR_FILE")
    JOURNAL_ARGS+=(--after-cursor="$CURSOR")
else
    JOURNAL_ARGS+=(--boot=0)
fi

journalctl "${JOURNAL_ARGS[@]}" > "$TEMP_FILE"

# Record storage-related kernel errors.
PATTERN='I/O error|DID_TIME_OUT|failed command|resetting link|EXT4-fs.*(error|warning|potential data loss)|Buffer I/O|Read-error on swap|exception Emask|disabling NCQ|limiting SATA link|remounting filesystem read-only'

if grep -Ei "$PATTERN" "$TEMP_FILE" >> "$LOG_DIR/errors.log"; then
    echo "Storage-related kernel messages detected."
else
    STATUS=$?
    if [[ "$STATUS" -ne 1 ]]; then
        exit "$STATUS"
    fi
fi

# Save cursor only after processing the messages.
NEW_CURSOR=$(sed -n 's/^-- cursor: //p' "$TEMP_FILE" | tail -1)

if [[ -n "$NEW_CURSOR" ]]; then
    printf '%s\n' "$NEW_CURSOR" > "$CURSOR_FILE.tmp"
    mv "$CURSOR_FILE.tmp" "$CURSOR_FILE"
fi

echo "Storage monitoring completed: $TIMESTAMP"

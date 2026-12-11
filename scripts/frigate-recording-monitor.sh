#!/bin/bash

RECORDINGS="/mnt/surveillance/recordings"
CAMERAS=("front" "garage")
MAX_AGE=5

# Only monitor when Frigate is supposed to be running.
systemctl is-active --quiet frigate-compose.service || exit 0

# Never inspect storage unless the surveillance HDD is mounted.
mountpoint -q /mnt/surveillance || exit 0
systemctl is-active --quiet mnt-surveillance.mount || exit 0

# Container failures are handled by the separate crash watchdog.
running=$(docker inspect -f '{{.State.Running}}' frigate 2>/dev/null)
[ "$running" = "true" ] || exit 0

# Frigate uses UTC dates for its recording directories.
TODAY=$(date -u +%Y-%m-%d)
YESTERDAY=$(date -u -d 'yesterday' +%Y-%m-%d)

for camera in "${CAMERAS[@]}"; do
    found=false

    for day in "$TODAY" "$YESTERDAY"; do
        directory="$RECORDINGS/$day"

        [ -d "$directory" ] || continue

        if find "$directory" \
            -type f \
            -path "*/$camera/*.mp4" \
            -mmin -"$MAX_AGE" \
            -print -quit | grep -q .; then
            found=true
            break
        fi
    done

    if [ "$found" = false ]; then
        logger -p daemon.warning -t frigate-recording-monitor \
            "WARNING: No recent recordings detected for camera: $camera"
    fi
done

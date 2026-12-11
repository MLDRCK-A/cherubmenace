#!/bin/bash

# Only supervise Frigate when its systemd service is enabled and active.
systemctl is-enabled --quiet frigate-compose.service || exit 0
systemctl is-active --quiet frigate-compose.service || exit 0

# Never start Frigate without its surveillance storage.
mountpoint -q /mnt/surveillance || exit 0
systemctl is-active --quiet mnt-surveillance.mount || exit 0

# Check whether the container is actually running.
running=$(docker inspect -f '{{.State.Running}}' frigate 2>/dev/null)

if [ "$running" != "true" ]; then
    logger -t frigate-watchdog "Frigate stopped unexpectedly; attempting recovery"
    systemctl restart frigate-compose.service
fi

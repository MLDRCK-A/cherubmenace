#!/bin/bash

LOG="/var/log/frigate-monitor/memory.csv"

# Create CSV header if the file is new.
if [ ! -s "$LOG" ]; then
    echo "timestamp,container_memory_bytes,system_available_kb,swap_free_kb" > "$LOG"
fi

# Get Frigate memory usage.
MEMORY=$(docker stats --no-stream --format '{{.MemUsage}}' frigate 2>/dev/null)

# Get system memory information.
AVAILABLE=$(awk '/MemAvailable:/ {print $2}' /proc/meminfo)
SWAP_FREE=$(awk '/SwapFree:/ {print $2}' /proc/meminfo)

# Extract the container's memory usage in bytes.

# Log the actual Docker memory measurement in its original units.
echo "$(date --iso-8601=seconds),\"$MEMORY\",$AVAILABLE,$SWAP_FREE" >> "$LOG"

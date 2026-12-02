#!/usr/bin/env bash

ATTEMPTS=50
SLEEP_TIME=0.2

TRAY_SERVICE="org.kde.StatusNotifierWatcher"

for ((i=1; i<=ATTEMPTS; i++)); do
    if busctl --user status "$TRAY_SERVICE" >/dev/null 2>&1; then
        exec "$@"
    fi
    sleep "$SLEEP_TIME"
done

echo "Warning: Timeout waiting for System Tray ($TRAY_SERVICE). Starting application..." >&2
exec "$@"

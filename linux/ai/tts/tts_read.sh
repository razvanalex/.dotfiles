#!/usr/bin/env bash

LOG="${XDG_DATA_HOME:-$HOME/.local/share}/tts-read/tts_read.log"
mkdir -p "$(dirname "$LOG")"
log() { echo "$(date '+%Y-%m-%d %H:%M:%S') $*" >> "$LOG"; }

log "=== INVOKED ==="

export WAYLAND_DISPLAY="${WAYLAND_DISPLAY:-wayland-1}"
export XDG_RUNTIME_DIR="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}"
export HYPRLAND_INSTANCE_SIGNATURE="${HYPRLAND_INSTANCE_SIGNATURE:-}"

PYTHON="python3"
SOCK_CLIENT="$(dirname "$0")/tts_sock.py"
TMP_TEXT="/tmp/tts_read_selection.txt"

daemon_cmd() {
    local err
    err=$(timeout 5 "$PYTHON" "$SOCK_CLIENT" "$@" 2>&1)
    local ret=$?
    if [ $ret -ne 0 ]; then
        if [ $ret -eq 3 ] || [ $ret -eq 4 ]; then
            log "daemon_cmd rejected ($ret): $err"
            notify-send "TTS Read" "$err" -u normal -t 5000
            return $ret
        fi
        log "daemon_cmd failed ($ret): $err — attempting systemctl --user start tts-read.service"
        systemctl --user start tts-read.service 2>> "$LOG"
        for _ in {1..20}; do
            if [ -S "/tmp/tts-read.sock" ]; then
                break
            fi
            sleep 0.1
        done
        err=$(timeout 5 "$PYTHON" "$SOCK_CLIENT" "$@" 2>&1)
        ret=$?
        if [ $ret -ne 0 ]; then
            log "daemon_cmd retry failed ($ret): $err"
            notify-send "TTS Read" "TTS daemon failed to connect: $err" -u normal -t 3000
            return $ret
        fi
    fi
    return 0
}

WIN_CLASS=$(hyprctl activewindow -j 2>/dev/null | "$PYTHON" -c "import sys,json; d=json.load(sys.stdin); print(d.get('class','').lower())" 2>/dev/null)
log "Active window class: $WIN_CLASS"

TERM_CLASSES="kitty alacritty foot wezterm konsole xterm urxvt rxvt termite gnome-terminal xfce4-terminal ghostty"
IS_TERMINAL=0
for t in $TERM_CLASSES; do
    if [[ "$WIN_CLASS" == *"$t"* ]]; then IS_TERMINAL=1; break; fi
done

if [ "$IS_TERMINAL" -eq 1 ]; then
    log "Terminal - stop/no-op only."
    daemon_cmd stop
    exit 0
fi

SELECTED=""

PRIMARY_SEL="$(timeout 2 wl-paste --no-newline --primary 2>/dev/null)"
if [ -n "$PRIMARY_SEL" ] && [ "${#PRIMARY_SEL}" -ge 2 ]; then
    SELECTED="$PRIMARY_SEL"
    log "Selection via primary: ${SELECTED:0:80}"
fi

if [ -z "$SELECTED" ]; then
    XWAYLAND=$(hyprctl activewindow -j 2>/dev/null | "$PYTHON" -c "import sys,json; d=json.load(sys.stdin); print(d.get('xwayland', False))" 2>/dev/null)
    if [ "$XWAYLAND" = "True" ] || [ "$XWAYLAND" = "true" ]; then
        export DISPLAY="${DISPLAY:-:0}"
        SELECTED="$(timeout 2 xclip -o -selection primary 2>/dev/null)"
        log "Selection via XWayland xclip: ${SELECTED:0:80}"
    fi
fi

if [ -z "$SELECTED" ]; then
    SNAPSHOT="$(timeout 2 wl-paste --no-newline 2>/dev/null)"
    log "GUI: snapshot: ${SNAPSHOT:0:80}"

    WATCH_SCRIPT="/tmp/tts_watch_flag.sh"
    EVT_FIFO="/tmp/tts_read_evt.fifo"
    printf '#!/bin/sh\necho x > %s\n' "$EVT_FIFO" > "$WATCH_SCRIPT"
    chmod +x "$WATCH_SCRIPT"
    rm -f "$EVT_FIFO"
    mkfifo "$EVT_FIFO"

    timeout 3 wl-paste --watch "$WATCH_SCRIPT" >/dev/null 2>&1 &
    WATCH_PID=$!

    sleep 0.15
    timeout 2 wtype -M ctrl -k c -m ctrl >> "$LOG" 2>&1
    log "GUI: injected Ctrl+C via wtype"

    timeout 2 cat "$EVT_FIFO" >/dev/null 2>&1
    CHANGED=$?
    kill "$WATCH_PID" 2>/dev/null
    rm -f "$EVT_FIFO"

    if [ "$CHANGED" -ne 124 ]; then
        SELECTED="$(timeout 2 wl-paste --no-newline 2>/dev/null)"
        log "GUI: owner changed -> ${SELECTED:0:80}"
    else
        log "GUI: no owner change (nothing selected)"
    fi

    printf '%s' "$SNAPSHOT" | timeout 2 wl-copy
    log "GUI: clipboard restored."
fi

if [ -z "$SELECTED" ] || [ "${#SELECTED}" -lt 2 ]; then
    log "No selection - stopping playback."
    daemon_cmd stop
    exit 0
fi

printf '%s' "$SELECTED" > "$TMP_TEXT"
log "Speaking: ${SELECTED:0:80}..."
daemon_cmd speak_file "$TMP_TEXT"

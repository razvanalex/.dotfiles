#!/usr/bin/env bash
# Cliphist clipboard history watchers (text & image).
# Run as a systemd user service bound to hyprland.target so the watchers
# survive compositor crashes/restarts (exec-once in autostart.lua did not).
set -u
export XDG_RUNTIME_DIR="/run/user/${UID:-1000}"
export WAYLAND_DISPLAY="${WAYLAND_DISPLAY:-wayland-1}"
# Both watchers daemonize their own wl-paste connection; if either exits the
# service's Restart=on-failure respawns the whole set.
wl-paste --type text --watch cliphist store &
wl-paste --type image --watch cliphist store &
wait

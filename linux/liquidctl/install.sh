#!/bin/bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PATCH_DIR="$SCRIPT_DIR/patches"
DRIVER_DIR="/usr/lib/python3/dist-packages/liquidctl/driver"

if [ ! -f "$DRIVER_DIR/commander_core.py" ]; then
    echo "[!] liquidctl driver not found at $DRIVER_DIR - install liquidctl first"
    exit 1
fi

shopt -s nullglob
PATCHES=("$PATCH_DIR"/[0-9]*.patch)
if [ ${#PATCHES[@]} -eq 0 ]; then
    echo "[!] no patches found in $PATCH_DIR"
    exit 1
fi

for P in "${PATCHES[@]}"; do
    NAME="$(basename "$P")"
    if patch -d "$DRIVER_DIR" -p1 -N -s --dry-run < "$P" >/dev/null 2>&1; then
        echo "[+] Applying $NAME"
        sudo patch -d "$DRIVER_DIR" -p1 < "$P" >/dev/null
    else
        echo "[=] $NAME already applied, or upstream changed - skipping"
    fi
done

DRIVER="$DRIVER_DIR/commander_core.py"
FAIL=0
grep -q "_HANDLE_ID = 0xFC" "$DRIVER" || { echo "[!] 0001 missing: software-mode handle not found"; FAIL=1; }
grep -q "transport_retries"  "$DRIVER" || { echo "[!] 0002 missing: transport retry not found"; FAIL=1; }
[ "$FAIL" -eq 0 ] || exit 1
echo "[+] driver verified: software-mode speed writes + transport retry present"

sudo apt-mark hold liquidctl >/dev/null
echo "[+] liquidctl held at $(dpkg-query -W -f '${Version}' liquidctl)"

sudo find "$DRIVER_DIR" -name __pycache__ -type d -exec rm -rf {} + 2>/dev/null || true
sudo systemctl restart coolercontrol-liqctld.service
echo "[+] coolercontrol-liqctld restarted"

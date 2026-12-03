#!/bin/zsh
# Starts Anno 117 through Ubisoft Connect, after clearing leftover launcher processes
# (a stale upc.exe can silently swallow the launch request).
#   ./launch.sh        launch
#   ./launch.sh kill   only stop everything in the bottle
set -euo pipefail
source "${0:A:h}/common.sh"
pkill -9 -f "upc.exe|UplayWebCore|UplayService|UbisoftGameLauncher|UbisoftConnect|Anno117" 2>/dev/null || true
[[ "${1:-}" == kill ]] && { echo "stopped"; exit 0; }
sleep 2
nohup "$WINE" --bottle "$BOTTLE" "$UBI\\UbisoftConnect.exe" "uplay://launch/921/0" >/dev/null 2>&1 &
echo "launching Anno 117 via Ubisoft Connect…"

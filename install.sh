#!/bin/zsh
# Installs the Anno 117 AGS proxy + bottle env vars. Safe to rerun (e.g. after game updates).
set -euo pipefail
HERE="${0:A:h}"
BOTTLE="${1:-Ubisoft Connect-2}"
B="$HOME/Library/Application Support/CrossOver/Bottles/$BOTTLE"
W="$B/drive_c/Program Files (x86)/Ubisoft/Ubisoft Game Launcher/games/Anno 117 - Pax Romana/Bin/Win64"
SYS="$B/drive_c/windows/system32"
BK="$HOME/anno117-shim-backup"
CONF="$B/cxbottle.conf"

[[ -f "$W/amd_ags_x64.dll" ]] || { echo "Game not found at $W"; exit 1; }
mkdir -p "$BK"

# 1. AGS proxy
if grep -q "ags_shim_own" "$W/amd_ags_x64.dll"; then
  echo "proxy already installed; refreshing it"
else
  # current file is the game's original (fresh install or after an update)
  cp -f "$W/amd_ags_x64.dll" "$BK/amd_ags_x64.original.$(date +%Y%m%d-%H%M%S).dll"
  cp -f "$W/amd_ags_x64.dll" "$W/amd_ags_orig.dll"
  echo "original AGS saved as amd_ags_orig.dll (+ backup in $BK)"
fi
cp -f "$HERE/amd_ags_x64.dll" "$W/amd_ags_x64.dll"

# 2. GameInput.dll (game imports it; the bundled redist only installs GameInputRedist.dll)
if [[ ! -f "$SYS/GameInput.dll" && -f "$SYS/GameInputRedist.dll" ]]; then
  cp "$SYS/GameInputRedist.dll" "$SYS/GameInput.dll"; echo "added system32/GameInput.dll"
fi

# 3. Env vars in cxbottle.conf [EnvironmentVariables]
if pgrep -f "wineserver.*$BOTTLE" >/dev/null 2>&1; then echo "NOTE: bottle running; env changes apply on next start"; fi
cp -n "$CONF" "$BK/cxbottle.conf.orig" 2>/dev/null || true
for kv in 'ROSETTA_ADVERTISE_AVX=1' 'D3DM_ENABLE_METALFX=1'; do
  k="${kv%%=*}"; v="${kv#*=}"
  if ! grep -q "^\"$k\"" "$CONF"; then
    perl -i -pe 's/^\[EnvironmentVariables\]\n/$&"'"$k"'" = "'"$v"'"\n/' "$CONF"
    echo "set $k=$v"
  fi
done
echo "done."

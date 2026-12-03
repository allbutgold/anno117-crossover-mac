#!/bin/zsh
# Installs everything Anno 117 needs in the bottle. Safe to rerun, e.g. after a game update.
#   1. AGS proxy DLL (builds it first if needed)
#   2. GameInput.dll in system32
#   3. Environment variables in cxbottle.conf
#   4. Retina mode in the Wine Mac driver
set -euo pipefail
HERE="${0:A:h}"; source "$HERE/common.sh"

[[ -f "$GAME/amd_ags_x64.dll" ]] || { echo "Game not found at: $GAME"; exit 1; }
if game_running; then echo "Close Anno 117 first."; exit 1; fi
mkdir -p "$BK"

# 1. AGS proxy
if [[ ! -f "$HERE/amd_ags_x64.dll" || "$HERE/ags_proxy.c" -nt "$HERE/amd_ags_x64.dll" || "$HERE/ags_proxy.def" -nt "$HERE/amd_ags_x64.dll" ]]; then
  "$HERE/build.sh"
fi
if is_proxy "$GAME/amd_ags_x64.dll"; then
  echo "proxy already installed; refreshing it"
else
  # the file is the game's own AGS (fresh install, or a game update replaced the proxy)
  cp -f "$GAME/amd_ags_x64.dll" "$BK/amd_ags_x64.original.$(date +%Y%m%d-%H%M%S).dll"
  cp -f "$GAME/amd_ags_x64.dll" "$GAME/amd_ags_orig.dll"
  echo "original AGS saved as amd_ags_orig.dll (backup in $BK)"
fi
cp -f "$HERE/amd_ags_x64.dll" "$GAME/amd_ags_x64.dll"

# 2. GameInput.dll: the game imports it, but the redist only installs GameInputRedist.dll
if [[ ! -f "$SYS/GameInput.dll" ]]; then
  if [[ -f "$SYS/GameInputRedist.dll" ]]; then
    cp "$SYS/GameInputRedist.dll" "$SYS/GameInput.dll"; echo "added system32/GameInput.dll"
  else
    echo "WARNING: GameInputRedist.dll missing. Install GameInputRedist.msi from the game folder into the bottle, then rerun."
  fi
fi

# 3. Environment variables
grep -q '^\[EnvironmentVariables\]' "$CONF" || printf '\n[EnvironmentVariables]\n' >> "$CONF"
cp -n "$CONF" "$BK/cxbottle.conf.orig" 2>/dev/null || true
for kv in "${BOTTLE_ENV[@]}"; do
  k="${kv%%=*}"; v="${kv#*=}"
  if grep -q "^\"$k\"" "$CONF"; then
    perl -i -pe 's/^"'"$k"'" = ".*"$/"'"$k"'" = "'"$v"'"/' "$CONF"
  else
    perl -i -pe 's/^\[EnvironmentVariables\]\n/$&"'"$k"'" = "'"$v"'"\n/' "$CONF"
    echo "set $k=$v"
  fi
done

# 4. Retina mode: full 3024x1964 resolution instead of the scaled 1512x982
wine_bottle reg add 'HKCU\Software\Wine\Mac Driver' /v RetinaMode /d y /f >/dev/null 2>&1 \
  && echo "Retina mode on" || echo "WARNING: could not set RetinaMode"

echo "done. D3DMetal in CrossOver: $(d3dmetal_version) (needs 4.x; run ./swap-d3dmetal.sh if not)"

#!/bin/zsh
# Read-only health check: shows whether every piece of the setup is in place.
# Run it after a game or CrossOver update to see what needs reinstalling.
source "${0:A:h}/common.sh"
ok()  { print -P "%F{green}OK%f    $1"; }
bad() { print -P "%F{red}FIX%f   $1"; }

[[ -d "$B" ]] && ok "bottle: $BOTTLE" || { bad "bottle not found: $B"; exit 1; }
v=$(d3dmetal_version)
[[ "$v" == 4.* ]] && ok "D3DMetal $v" || bad "D3DMetal $v in CrossOver (needs 4.x) -> ./swap-d3dmetal.sh"
[[ -f "$GPTK/wine/x86_64-windows/nvngx.dll" && -f "$SYS/nvngx.dll" && -f "$SYS/nvapi64.dll" ]] \
  && ok "nvngx/nvapi64 bridge" || bad "nvngx/nvapi64 missing -> ./swap-d3dmetal.sh"
is_proxy "$GAME/amd_ags_x64.dll" && ok "AGS proxy installed" || bad "AGS proxy missing (game update?) -> ./install.sh"
[[ -f "$GAME/amd_ags_orig.dll" ]] && ok "original AGS present" || bad "amd_ags_orig.dll missing -> ./install.sh"
[[ -f "$SYS/GameInput.dll" ]] && ok "GameInput.dll" || bad "GameInput.dll missing -> ./install.sh"
for kv in "${BOTTLE_ENV[@]}"; do
  grep -qF "\"${kv%%=*}\" = \"${kv#*=}\"" "$CONF" && ok "env ${kv%%=*}=${kv#*=}" || bad "env ${kv%%=*} not set -> ./install.sh"
done
grep -A3 -F '[Software\\Wine\\Mac Driver]' "$B/user.reg" 2>/dev/null | grep -qi '"RetinaMode"="y"' \
  && ok "Retina mode" || bad "Retina mode off -> ./install.sh"
if [[ -f "$ENGINE_INI" ]]; then
  python3 -c 'import json,sys; w=json.load(open(sys.argv[1]))["Window"]; print("      window: %sx%s at y=%s, max %s fps" % (w["ScreenXSize"], w["ScreenYSize"], w["ScreenYPos"], w["MaxFPS"]))' "$ENGINE_INI"
fi
game_running && echo "      game is running"
true

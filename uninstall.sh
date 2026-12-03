#!/bin/zsh
# Puts the game's original amd_ags_x64.dll back.
# Leaves GameInput.dll, env vars, Retina mode and D3DMetal alone (use ./swap-d3dmetal.sh restore for that).
set -euo pipefail
source "${0:A:h}/common.sh"
if game_running; then echo "Close Anno 117 first."; exit 1; fi
if [[ -f "$GAME/amd_ags_orig.dll" ]] && is_proxy "$GAME/amd_ags_x64.dll"; then
  mv -f "$GAME/amd_ags_orig.dll" "$GAME/amd_ags_x64.dll"; echo "original AGS restored"
else
  echo "proxy not installed; nothing to do"
fi

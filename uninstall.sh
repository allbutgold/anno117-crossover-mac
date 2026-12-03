#!/bin/zsh
# Restores the game's original amd_ags_x64.dll. Leaves GameInput.dll and env vars (harmless) in place.
set -euo pipefail
BOTTLE="${1:-Ubisoft Connect-2}"
W="$HOME/Library/Application Support/CrossOver/Bottles/$BOTTLE/drive_c/Program Files (x86)/Ubisoft/Ubisoft Game Launcher/games/Anno 117 - Pax Romana/Bin/Win64"
if [[ -f "$W/amd_ags_orig.dll" ]] && grep -q "ags_shim_own" "$W/amd_ags_x64.dll"; then
  mv -f "$W/amd_ags_orig.dll" "$W/amd_ags_x64.dll"; echo "original AGS restored"
else
  echo "proxy not installed; nothing to do"
fi

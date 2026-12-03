#!/bin/zsh
# Puts Apple's D3DMetal 4 (Game Porting Toolkit 4.0 beta 3) into CrossOver. Rerun after every CrossOver update.
#   ./swap-d3dmetal.sh            install from ~/Downloads/Game_Porting_Toolkit_4.0_beta_3.dmg (or $GPTK_DMG)
#   ./swap-d3dmetal.sh restore    put CrossOver's own D3DMetal back
set -euo pipefail
source "${0:A:h}/common.sh"
BKD="$BK/d3dmetal-crossover"
[[ -d "$BKD" || ! -d "$BK/d3dmetal-2.1" ]] || mv "$BK/d3dmetal-2.1" "$BKD"   # old backup name
DMG="${GPTK_DMG:-$HOME/Downloads/Game_Porting_Toolkit_4.0_beta_3.dmg}"

if pgrep -f "wineserver" >/dev/null 2>&1; then echo "Quit Ubisoft Connect, the game and CrossOver first."; exit 1; fi

if [[ "${1:-}" == restore ]]; then
  [[ -d "$BKD/wine" ]] || { echo "no backup in $BKD"; exit 1; }
  rm -rf "$GPTK/external/D3DMetal.framework" "$GPTK/external/libd3dshared.dylib" "$GPTK/wine"
  cp -Rp "$BKD/D3DMetal.framework" "$BKD/libd3dshared.dylib" "$GPTK/external/"
  cp -Rp "$BKD/wine" "$GPTK/wine"
  rm -f "$SYS/nvngx.dll" "$SYS/nvapi64.dll"
  echo "restored CrossOver's D3DMetal $(d3dmetal_version)"; exit 0
fi

[[ -f "$DMG" ]] || { echo "Download the Game Porting Toolkit 4.0 beta 3 .dmg from developer.apple.com into ~/Downloads first (or set GPTK_DMG)."; exit 1; }
M1=$(mktemp -d); M2=$(mktemp -d)
cleanup() { hdiutil detach "$M2" -quiet 2>/dev/null || true; hdiutil detach "$M1" -quiet 2>/dev/null || true; rmdir "$M1" "$M2" 2>/dev/null || true; }
trap cleanup EXIT

hdiutil attach -nobrowse -readonly -mountpoint "$M1" "$DMG" >/dev/null
INNER=$(ls "$M1" | grep -i "^Evaluation environment.*\.dmg$" | head -1)
[[ -n "$INNER" ]] || { echo "unexpected .dmg layout: no 'Evaluation environment…dmg' inside"; exit 1; }
hdiutil attach -nobrowse -readonly -mountpoint "$M2" "$M1/$INNER" >/dev/null
R="$M2/redist/lib"
NEW=$(defaults read "$R/external/D3DMetal.framework/Versions/A/Resources/Info.plist" CFBundleShortVersionString)
CUR=$(d3dmetal_version)
if [[ "$CUR" == "$NEW" ]]; then echo "D3DMetal $NEW already installed"; exit 0; fi

# What's there now is CrossOver's own copy (first run, or a CrossOver update put it back): back it up.
rm -rf "$BKD"; mkdir -p "$BKD"
cp -Rp "$GPTK/external/D3DMetal.framework" "$GPTK/external/libd3dshared.dylib" "$GPTK/wine" "$BKD/"
echo "backed up CrossOver's D3DMetal $CUR to $BKD"

rm -rf "$GPTK/external/D3DMetal.framework" "$GPTK/external/libd3dshared.dylib" "$GPTK/wine/x86_64-unix" "$GPTK/wine/x86_64-windows"
cp -Rp "$R/external/D3DMetal.framework" "$R/external/libd3dshared.dylib" "$GPTK/external/"
cp -Rp "$R/wine/x86_64-unix" "$R/wine/x86_64-windows" "$GPTK/wine/"
# MetalFX/DLSS bridge per Apple's README: nvngx naming + copies in the bottle's system32
if [[ -f "$GPTK/wine/x86_64-unix/nvngx-on-metalfx.so" ]]; then
  cp -p "$GPTK/wine/x86_64-unix/nvngx-on-metalfx.so" "$GPTK/wine/x86_64-unix/nvngx.so"
  cp -p "$GPTK/wine/x86_64-windows/nvngx-on-metalfx.dll" "$GPTK/wine/x86_64-windows/nvngx.dll"
  cp -p "$GPTK/wine/x86_64-windows/nvngx.dll" "$GPTK/wine/x86_64-windows/nvapi64.dll" "$SYS/"
fi
xattr -dr com.apple.quarantine "$GPTK" 2>/dev/null || true
echo "D3DMetal now: $(d3dmetal_version)"

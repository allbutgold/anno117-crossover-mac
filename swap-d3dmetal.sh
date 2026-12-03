#!/bin/zsh
# Puts Apple's D3DMetal (Game Porting Toolkit) into CrossOver. Rerun after any CrossOver update.
#   ./swap-d3dmetal.sh            install from ~/Downloads/Game_Porting_Toolkit_3.0.dmg
#   ./swap-d3dmetal.sh restore    put CrossOver's original D3DMetal 2.1 back
set -euo pipefail
G=/Applications/CrossOver.app/Contents/SharedSupport/CrossOver/lib64/apple_gptk
BK="$HOME/anno117-shim-backup/d3dmetal-2.1"
DMG="${GPTK_DMG:-$HOME/Downloads/Game_Porting_Toolkit_4.0_beta_3.dmg}"
M1=$(mktemp -d); M2=$(mktemp -d)

if [[ "${1:-}" == restore ]]; then
  rm -rf "$G/external/D3DMetal.framework" "$G/external/libd3dshared.dylib"
  cp -Rp "$BK/D3DMetal.framework" "$BK/libd3dshared.dylib" "$G/external/"
  rm -rf "$G/wine" && cp -Rp "$BK/wine" "$G/wine"
  echo "restored D3DMetal 2.1"; exit 0
fi

mkdir -p "$BK"
[[ -e "$BK/D3DMetal.framework" ]] || cp -Rp "$G/external/D3DMetal.framework" "$G/external/libd3dshared.dylib" "$BK/"
[[ -e "$BK/wine" ]] || cp -Rp "$G/wine" "$BK/wine"

hdiutil attach -nobrowse -readonly -mountpoint "$M1" "$DMG" >/dev/null
INNER=$(ls "$M1" | grep -i "^Evaluation environment.*\.dmg$" | head -1)
hdiutil attach -nobrowse -readonly -mountpoint "$M2" "$M1/$INNER" >/dev/null
R="$M2/redist/lib"
rm -rf "$G/external/D3DMetal.framework" "$G/external/libd3dshared.dylib" "$G/wine/x86_64-unix" "$G/wine/x86_64-windows"
cp -Rp "$R/external/D3DMetal.framework" "$R/external/libd3dshared.dylib" "$G/external/"
cp -Rp "$R/wine/x86_64-unix" "$R/wine/x86_64-windows" "$G/wine/"
# GPTK 4: MetalFX/DLSS bridge per Apple's README (nvngx naming + copies in the bottle's system32)
if [[ -f "$G/wine/x86_64-unix/nvngx-on-metalfx.so" ]]; then
  cp -p "$G/wine/x86_64-unix/nvngx-on-metalfx.so" "$G/wine/x86_64-unix/nvngx.so"
  cp -p "$G/wine/x86_64-windows/nvngx-on-metalfx.dll" "$G/wine/x86_64-windows/nvngx.dll"
  S="$HOME/Library/Application Support/CrossOver/Bottles/${BOTTLE:-Ubisoft Connect-2}/drive_c/windows/system32"
  cp -p "$G/wine/x86_64-windows/nvngx.dll" "$G/wine/x86_64-windows/nvapi64.dll" "$S/"
fi
xattr -dr com.apple.quarantine "$G" 2>/dev/null || true
hdiutil detach "$M2" -quiet; hdiutil detach "$M1" -quiet
echo "D3DMetal now: $(defaults read "$G/external/D3DMetal.framework/Versions/A/Resources/Info.plist" CFBundleShortVersionString)"

# Shared paths for the Anno 117 scripts. Source this file; don't run it.
# Override the bottle name with: BOTTLE="My Bottle" ./install.sh
BOTTLE="${BOTTLE:-Ubisoft Connect-2}"
CX=/Applications/CrossOver.app/Contents/SharedSupport/CrossOver
WINE="$CX/bin/wine"
GPTK="$CX/lib64/apple_gptk"
B="$HOME/Library/Application Support/CrossOver/Bottles/$BOTTLE"
CONF="$B/cxbottle.conf"
SYS="$B/drive_c/windows/system32"
UBI='C:\Program Files (x86)\Ubisoft\Ubisoft Game Launcher'
GAME="$B/drive_c/Program Files (x86)/Ubisoft/Ubisoft Game Launcher/games/Anno 117 - Pax Romana/Bin/Win64"
BK="$HOME/anno117-shim-backup"
LOG="$B/drive_c/windows/temp/ags_shim_own.log"
ENGINE_INI="$HOME/Documents/Anno 117 - Pax Romana/config/engine.ini"

# Environment variables the game needs in the bottle
BOTTLE_ENV=(
  'ROSETTA_ADVERTISE_AVX=1'   # game crashes (c0000409) without AVX
  'D3DM_VENDOR_ID=0x10DE'     # report an NVIDIA GPU so Streamline loads (game requires it since update 3.0)
  'D3DM_ENABLE_METALFX=1'     # GPTK 4 MetalFX bridge
)

wine_bottle() { "$WINE" --bottle "$BOTTLE" "$@"; }
game_running() { pgrep -f "Anno117" >/dev/null 2>&1; }
d3dmetal_version() {
  defaults read "$GPTK/external/D3DMetal.framework/Versions/A/Resources/Info.plist" CFBundleShortVersionString 2>/dev/null || echo "?"
}
is_proxy() { [[ -f "$1" ]] && grep -q "ags_shim_own" "$1"; }

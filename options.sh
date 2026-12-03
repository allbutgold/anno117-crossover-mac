#!/bin/zsh
# Turn optional settings on or off. Changes apply the next time the game starts.
#   ./options.sh              list the options and their current state
#   ./options.sh msync off    turn an option off (or on)
set -euo pipefail
source "${0:A:h}/common.sh"

typeset -A VAR DESC DEF
ORDER=(msync metal4 noclip keepdialog debug)
VAR[msync]=WINEMSYNC;              DEF[msync]=off   # CrossOver's default; install.sh turns it on
DESC[msync]="MSync: cheaper thread synchronisation in Wine. Can raise the game's logic speed."
VAR[metal4]=D3DM_MTL4;             DEF[metal4]=off
(( $(major "$(sw_vers -productVersion)") >= 27 )) && DEF[metal4]=on   # D3DMetal's own default
DESC[metal4]="Experimental: D3DMetal's Metal 4 backend (default only from macOS 27). May be faster, may crash."
VAR[noclip]=ANNO_SHIM_NOCLIP;      DEF[noclip]=off
DESC[noclip]="Let the mouse pointer leave the game window (it can then reach the menu bar)."
VAR[keepdialog]=ANNO_SHIM_KEEPDIALOG; DEF[keepdialog]=off
DESC[keepdialog]="Show the 'Outdated graphics driver' dialog instead of clicking OK automatically."
VAR[debug]=ANNO_SHIM_DEBUG;        DEF[debug]=off
DESC[debug]="Log every frame the game shows (troubleshooting only; slightly slower)."

state() {
  local v; v=$(env_get "${VAR[$1]}")
  if [[ -z "$v" ]]; then print -r -- "${DEF[$1]} (default)"; elif [[ "$v" == 1 ]]; then print on; else print off; fi
}

if (( $# == 0 )); then
  for o in $ORDER; do printf "%-11s %-14s %s\n" "$o" "$(state $o)" "${DESC[$o]}"; done
  echo; echo "Change one with: ./options.sh NAME on|off"
  exit 0
fi

o="${1:-}"; want="${2:-}"
[[ -n "${VAR[$o]-}" && "$want" == (on|off) ]] || { echo "usage: ./options.sh [${(j:|:)ORDER} on|off]"; exit 1; }
if game_running; then echo "Close Anno 117 first."; exit 1; fi
backup_conf
env_set "${VAR[$o]}" "$([[ $want == on ]] && echo 1 || echo 0)"
# MSync is decided when the bottle's Wine server starts, so a running one has to stop.
if [[ $o == msync ]] && bottle_running; then stop_bottle; echo "(closed Ubisoft Connect so the change takes effect)"; fi
echo "$o is now $want."

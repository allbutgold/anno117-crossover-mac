#!/bin/zsh
# Rebuild amd_ags_x64.dll from ags_proxy.c (needs: brew install mingw-w64)
set -euo pipefail; cd "${0:A:h}"
x86_64-w64-mingw32-gcc -O2 -Wall -Wextra -Wno-unused-parameter -Wno-cast-function-type -shared -s \
  -o amd_ags_x64.dll ags_proxy.c ags_proxy.def -ldxguid -static-libgcc
echo "built amd_ags_x64.dll"

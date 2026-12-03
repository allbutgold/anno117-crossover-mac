#!/bin/zsh
# Rebuild amd_ags_x64.dll (needs: brew install mingw-w64)
set -e; cd "${0:A:h}"
x86_64-w64-mingw32-gcc -O2 -Wall -shared -s -o amd_ags_x64.dll ags_proxy.c ags_proxy.def -ldxguid -static-libgcc

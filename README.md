# Anno 117: Pax Romana on a Mac with CrossOver

Scripts and a small proxy DLL that get **Anno 117: Pax Romana** (Ubisoft Connect version) running
in **CrossOver 25.1** on Apple Silicon, without buying a CrossOver upgrade.

Tested on a MacBook Pro 14" (M3 Pro, 18 GB, macOS 26) with CrossOver 25.1.1 and Apple's
Game Porting Toolkit 4.0 beta 3. The campaign and the benchmark both run.
The benchmark averages about 28 fps against a 30 fps cap at 3024×1890 with FSR Performance.

## What goes wrong and how each problem is fixed

| Symptom | Cause | Fix |
|---|---|---|
| Ubisoft Connect spins forever, game never appears | The game imports `GameInput.dll`; the bundled redist only installs `GameInputRedist.dll` | `install.sh` copies it to `system32/GameInput.dll` |
| Crash `c0000409` at startup | The game requires AVX, which Rosetta hides by default | `ROSETTA_ADVERTISE_AVX=1` in the bottle |
| Black screen, nothing is ever drawn | The game only creates *composition* swapchains (`CreateSwapChainForComposition`), which D3DMetal does not display | Proxy DLL redirects them to ordinary window swapchains (see below) |
| Hang while loading a campaign/benchmark | Bug in D3DMetal 2.1/3.0 (texture-to-buffer copy deadlock) | Swap in D3DMetal 4.0 from Apple's Game Porting Toolkit (`swap-d3dmetal.sh`) |
| "Streamline" error / game quits since game update 3.0 | NVIDIA Streamline refuses to load on a non-NVIDIA GPU | `D3DM_VENDOR_ID=0x10DE` makes D3DMetal report an NVIDIA GPU |
| "Outdated graphics driver!" dialog blocks startup until you click OK | D3DMetal's fake NVIDIA driver version is older than the game wants | Proxy DLL clicks OK automatically |
| Resolution stuck at 1512×982 | Wine renders at macOS "points", not pixels | `RetinaMode=y` in the Wine Mac driver registry key |
| Notch covers the top of the game / menu bar shows | Full screen uses the whole panel, notch included | Borderless window placed 64 px below the top (`apply-settings.py`) |
| Pointer slides into the macOS menu bar | Nothing keeps it in a borderless window | Proxy DLL confines the pointer to the game window while it has focus |

DLSS and MetalFX upscaling don't work: the game finds no NGX context. Use FSR instead.

## Requirements

- CrossOver 25.1 with a **Windows 10 64-bit** bottle (here: `Ubisoft Connect-2`) set to the **D3DMetal** graphics backend,
  with Ubisoft Connect and Anno 117 installed in it
- [Game Porting Toolkit 4.0 beta 3](https://developer.apple.com/games/game-porting-toolkit/) `.dmg` in `~/Downloads`
  (needs a free Apple Developer account; Apple's files are not included in this repo)
- `brew install mingw-w64` to build the DLL

All scripts default to the bottle `Ubisoft Connect-2`. For another bottle, prefix any command with `BOTTLE="Name"`.

## Setup from scratch

Quit CrossOver, Ubisoft Connect and the game before each step.

```bash
./swap-d3dmetal.sh
```

```bash
./install.sh
```

```bash
./apply-settings.py
```

```bash
./launch.sh
```

1. `swap-d3dmetal.sh` installs D3DMetal 4 into CrossOver and backs up CrossOver's own copy.
2. `install.sh` builds and installs the proxy DLL. It also adds `GameInput.dll`, the bottle environment variables and Retina mode.
3. `apply-settings.py` writes the recommended graphics and window settings to `engine.ini`. Start the game once before running it, so that the file exists.
4. `launch.sh` starts Ubisoft Connect and the game. You can also start it from CrossOver as usual.

## After an update

Run the check first. It's read-only and names the script that fixes each problem:

```bash
./check.sh
```

- **Game update**: Ubisoft may put back the original `amd_ags_x64.dll`, which brings back the black screen. Run `./install.sh`.
- **CrossOver update**: CrossOver puts back its own D3DMetal, so loading hangs again. Run `./swap-d3dmetal.sh`. Keep the GPTK `.dmg` in Downloads for this.

## Scripts

| File | What it does |
|---|---|
| `check.sh` | Read-only status of every piece of the setup |
| `install.sh` | Installs the proxy DLL (building it first if the source changed), `GameInput.dll`, env vars and Retina mode. Safe to rerun |
| `uninstall.sh` | Puts the game's original `amd_ags_x64.dll` back |
| `swap-d3dmetal.sh` | Installs D3DMetal 4 into CrossOver; `./swap-d3dmetal.sh restore` puts CrossOver's own version back |
| `apply-settings.py` | Writes graphics and window settings to `engine.ini`. Options: `--fps N` (0 = uncapped), `--notch PX`, `--fsr MODE`, `--dry-run` |
| `launch.sh` | Kills leftover Ubisoft processes (a stale `upc.exe` swallows launch requests) and starts the game. `./launch.sh kill` only kills them |
| `build.sh` | Compiles `ags_proxy.c` into `amd_ags_x64.dll` |
| `common.sh` | Shared paths and the list of bottle env vars |
| `ags_proxy.c`, `ags_proxy.def` | The proxy DLL source |

Backups go to `~/anno117-shim-backup/`: the original AGS DLL, `cxbottle.conf`, and CrossOver's D3DMetal.

## Recommended settings (M3 Pro)

`apply-settings.py` sets these values. The game is GPU-bound on this machine, so the frame cap mostly keeps it smooth and cool:

- Borderless window, 3024×1900 at y = 64 (below the notch), VSync on, 30 fps cap
- FSR Performance upscaling (renders at half resolution)
- Textures High; lighting, shadows, water, terrain, objects and view distance Medium; ray tracing off; HDR and frame generation off

For more fps, try `./apply-settings.py --fps 0`, or lower `Object` and `ViewDistance` in the script.
The game rewrites `engine.ini` when it exits, so only edit settings while it's closed. Changes made in the game's own options menu are kept too.

The strip beside the notch shows your desktop wallpaper. macOS's *Scale to fit below built-in camera* option isn't available for Wine processes. A black wallpaper hides the strip.

## How the proxy DLL works

The game loads AMD's `amd_ags_x64.dll` from its own folder. The proxy takes that file's place:

- The original DLL is kept as `amd_ags_orig.dll`. Every AGS function is forwarded to it through `ags_proxy.def`, except `agsInitialize`, which is wrapped.
- When the DLL loads, it hooks `CreateDXGIFactory`, `CreateDXGIFactory1` and `CreateDXGIFactory2`. It patches both the game exe's import table and `dxgi.dll`'s export table, so code that calls `GetProcAddress` later, such as Streamline, also gets the hooks. The export table needs a 64-bit absolute-jump trampoline allocated within 2 GB of `dxgi.dll`.
- D3DMetal's vtables live in macOS memory that Wine can't make writable. So every DXGI factory the game creates gets a private copy of its vtable, with slot 24, `CreateSwapChainForComposition`, replaced.
- The replacement calls `CreateSwapChainForHwnd` on the game's main window (`AlphaMode IGNORE`, `Scaling STRETCH`). The SDR swapchain gets the game window. HDR probe swapchains get hidden dummy windows so they can't take it over.
- After `agsInitialize`, a background thread starts. Until the game creates its first swapchain, it watches for the *Outdated graphics driver!* dialog and clicks OK.
- The same thread calls `ClipCursor` on the game window's client area 4 times a second while the game is the foreground window. It releases the pointer when you switch away (Cmd-Tab).

Log file: `drive_c/windows/temp/ags_shim_own.log` in the bottle. It's reset once it passes 1 MB.

Switches go in `cxbottle.conf` under `[EnvironmentVariables]`. They take effect on the next start.

| Variable | Effect |
|---|---|
| `ANNO_SHIM_DEBUG=1` | Also log `Present`/`ResizeBuffers` calls. This hooks every frame, so use it only for debugging |
| `ANNO_SHIM_NOCLIP=1` | Don't confine the mouse pointer |
| `ANNO_SHIM_KEEPDIALOG=1` | Leave the driver warning for you to click |
| `ANNO_SHIM_HDR=1` | Give the game window to the HDR swapchain instead of the SDR one |

## Troubleshooting

- **Nothing happens on launch**: run `./launch.sh`, which kills a stuck `upc.exe` first.
- **Black screen**: check that `./check.sh` reports *AGS proxy installed*. In the log, look for `CreateSwapChainForComposition hit` followed by `CreateSwapChainForHwnd (STRETCH) -> 0x00000000`.
- **Game logs**: `~/Documents/Anno 117 - Pax Romana/log/`. The bottle's Documents folder is linked to your Mac's.

## Uninstall

```bash
./uninstall.sh
```

```bash
./swap-d3dmetal.sh restore
```

Then remove the `ROSETTA_ADVERTISE_AVX`, `D3DM_VENDOR_ID` and `D3DM_ENABLE_METALFX` lines from the bottle's `cxbottle.conf` if you want to.

## Credits

The overall approach was informed by the README of
[maxhenkentech/anno117-mac-crossover](https://github.com/maxhenkentech/anno117-mac-crossover).
All code here was written independently.

#!/usr/bin/env python3
"""Anno 117 graphics/window settings for a MacBook Pro 14" M3 Pro (18-core GPU, 18 GB) on CrossOver + D3DMetal 4.

Defaults:
- Borderless 3024x1900 window placed below the notch (screen is 3024x1964; the notch strip is the top 64 px)
- FSR Performance: renders at 1512x950 and upscales (DLSS/MetalFX can't run: no NGX context)
- Medium detail, high textures, ray tracing off, VSync on, capped at 30 fps

Run only while the game is closed: the game rewrites engine.ini when it exits.
engine.ini is backed up first; the 5 newest backups are kept.

  ./apply-settings.py                 apply the defaults
  ./apply-settings.py --fps 40        different frame cap (0 = uncapped)
  ./apply-settings.py --notch 74      different top offset in pixels
  ./apply-settings.py --dry-run       show what would change
"""
import argparse, json, shutil, subprocess, sys, time
from pathlib import Path

SCREEN_W, SCREEN_H = 3024, 1964   # 14" MacBook Pro panel in Retina mode
INI = Path.home() / "Documents/Anno 117 - Pax Romana/config/engine.ini"
KEEP_BACKUPS = 5

ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
ap.add_argument("--fps", type=int, default=30, help="frame cap, 0 = off (default 30)")
ap.add_argument("--notch", type=int, default=64, help="pixels kept free at the top for the notch (default 64 = 32 pt)")
ap.add_argument("--fsr", type=int, default=1, choices=range(0, 5),
                help="FSR mode as stored in engine.ini (default 1 = Performance; the in-game menu shows the names)")
ap.add_argument("--dry-run", action="store_true")
a = ap.parse_args()

if subprocess.run(["pgrep", "-f", "Anno117"], capture_output=True).returncode == 0:
    sys.exit("Close Anno 117 first: it overwrites engine.ini when it exits.")
if not INI.exists():
    sys.exit(f"{INI} not found. Start the game once so it creates it.")

cfg = json.loads(INI.read_text())
before = json.dumps(cfg, sort_keys=True)

r = cfg["RenderEngine"]
r["QualitySetting"] = "Custom"
r["Custom"].update({
    "Texture": 2,       # High: 18 GB unified memory has room
    "Lighting": 1, "Shadow": 1, "Water": 1, "Terrain": 1,   # Medium
    "Object": 1,        # Medium: the biggest FPS cost
    "ViewDistance": 1,  # Medium
    "Raytracing": 0,    # Off
    "AA": 0,            # the upscaler does anti-aliasing
})
r["Upscaling"].update({"Upscaling": 3, "FSR": a.fsr})   # 3 = FSR
r["FrameGen"].update({"FrameGeneration": 0, "Reflex": 0, "AntiLag": 0, "XeLL": 0})
r["EnableHDR"] = False

cfg["Window"].update({
    "FullscreenType": 0, "NoWindowFrame": True, "MaximizedWindow": False,   # borderless window, not fullscreen
    "ScreenXPos": 0, "ScreenYPos": a.notch, "ScreenXSize": SCREEN_W, "ScreenYSize": SCREEN_H - a.notch,
    "VSync": 1, "EnableMaxFps": a.fps > 0, "MaxFPS": a.fps if a.fps > 0 else cfg["Window"].get("MaxFPS", 60),
})

summary = {"Custom": r["Custom"], "Upscaling": r["Upscaling"], "Window": cfg["Window"]}
if a.dry_run:
    print(json.dumps(summary, indent=1)); sys.exit(0)
if json.dumps(cfg, sort_keys=True) == before:
    print("engine.ini already has these settings"); sys.exit(0)

shutil.copy2(INI, INI.with_name(f"engine.ini.bak-{time.strftime('%Y%m%d-%H%M%S')}"))
for old in sorted(INI.parent.glob("engine.ini.bak-*"))[:-KEEP_BACKUPS]:
    old.unlink()
INI.write_text(json.dumps(cfg, indent=4))
w = cfg["Window"]
print(f"applied: {w['ScreenXSize']}x{w['ScreenYSize']} at y={w['ScreenYPos']}, "
      f"FSR mode {a.fsr}, {'cap ' + str(a.fps) + ' fps' if a.fps else 'no fps cap'}")

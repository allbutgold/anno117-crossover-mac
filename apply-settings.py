#!/usr/bin/env python3
"""Anno 117 settings for MacBook Pro 14" M3 Pro (18-core GPU, 18 GB), CrossOver + D3DMetal 4.0.
- Borderless window 3024x1900 placed below the notch (screen is 3024x1964; notch area = top 64 px)
- FSR Performance: renders 1512x950, upscales to 3024x1900
Run only while the game is closed (it rewrites engine.ini on exit). Backs up engine.ini first."""
import json, shutil, time
from pathlib import Path

ini = Path.home() / "Documents/Anno 117 - Pax Romana/config/engine.ini"
cfg = json.loads(ini.read_text())
shutil.copy2(ini, ini.with_name(f"engine.ini.bak-{time.strftime('%Y%m%d-%H%M%S')}"))

r = cfg["RenderEngine"]
r["QualitySetting"] = "Custom"
r["Custom"].update({
    "Texture": 2,       # High: 18 GB unified memory has room
    "Lighting": 1, "Shadow": 1, "Water": 1, "Terrain": 1,   # Medium
    "Object": 1,        # Medium: biggest FPS cost
    "ViewDistance": 1,  # Medium
    "Raytracing": 0,    # Off
    "AA": 0,            # handled by the upscaler
})
r["Upscaling"].update({"Upscaling": 3, "FSR": 1})   # FSR, Performance (DLSS/MetalFX not available: no NGX context)
r["FrameGen"].update({"FrameGeneration": 0, "Reflex": 0, "AntiLag": 0, "XeLL": 0})
r["EnableHDR"] = False

NOTCH = 64   # NSScreen.safeAreaInsets.top = 32 pt at 2x on the 14" MacBook Pro
cfg["Window"].update({
    "FullscreenType": 0, "NoWindowFrame": True, "MaximizedWindow": False,   # borderless window, not fullscreen
    "ScreenXPos": 0, "ScreenYPos": NOTCH, "ScreenXSize": 3024, "ScreenYSize": 1964 - NOTCH,
    "VSync": 1, "EnableMaxFps": True, "MaxFPS": 30,
})

ini.write_text(json.dumps(cfg, indent=4))
print("applied:", json.dumps({"Upscaling": r["Upscaling"], "Window": cfg["Window"]}, indent=1))

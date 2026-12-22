#!/usr/bin/env python3
"""Write game/assets/scenes/manifest.json. Sizes come from the files; boxes are measured here in pixels.

usage: scenes_manifest.py SCENES_DIR ICONS_DIR
"""
import json
import sys
from pathlib import Path

from PIL import Image

# pixel boxes: left, top, right, bottom
NEON = {"tube": (904, 103, 1044, 219), "glow": (864, 63, 1084, 259)}
WINDOWS = {
    "booths_left": (357, 300, 537, 546), "booths_right": (553, 272, 805, 553), "door": (909, 334, 1009, 576),
    "counter_left": (1120, 271, 1287, 566), "counter_right": (1300, 292, 1476, 556), "counter_edge": (1497, 313, 1536, 549),
}
DOOR_LAMP = (946, 252, 990, 267)
NEAR = (4, 141, 48, 233)
LAMPS = {
    "rain": {"near": NEAR, "mid": (257, 390, 274, 407), "far_left": (185, 448, 194, 458), "far_right": (288, 454, 301, 467)},
    "fog": {"near": NEAR, "mid": (251, 386, 270, 405), "far_left": (175, 437, 188, 452), "far_right": (289, 450, 298, 460)},
    "storm": {"near": NEAR, "mid": (263, 392, 275, 406), "far_right": (289, 456, 299, 466)},
    "clear": {"near": NEAR, "mid": (257, 391, 274, 407), "far_left": (185, 448, 194, 458), "far_right": (288, 454, 300, 466)},
}
# calm: room for type and buttons. subject: keep inside the frame when cropping.
LAYOUT = {
    "title_portrait": {"calm": {"logo": (0, 0, 1206, 700), "buttons": (0, 2030, 1206, 2622)}, "subject": (215, 1470, 935, 1905)},
    "title_landscape": {"calm": {"logo_and_menu": (0, 0, 590, 1024)}, "subject": (795, 570, 1315, 860)},
    "victory_portrait": {"calm": {"title": (0, 0, 725, 840), "field_and_buttons": (0, 1950, 1206, 2622)}, "subject": (215, 1420, 1100, 1835)},
    "victory_landscape": {"calm": {"title": (0, 0, 570, 610), "field_and_buttons": (0, 640, 640, 1024)}, "subject": (820, 650, 1420, 915)},
}
MOODS = {
    "breakfast": {"table_tint": [0.80, 0.90, 1.06], "window": [0.070, 0.155, 0.215]},
    "lunch": {"table_tint": [1.00, 1.04, 1.08], "window": [0.27, 0.31, 0.28]},
    "dinner": {"table_tint": [0.84, 0.80, 0.80], "lamp": [0.60, 0.32, 0.09],
               "neon_green": [0.03, 0.20, 0.14], "neon_pink": [0.20, 0.04, 0.11]},
}


def unit(box, size):
    x0, y0, x1, y1 = box
    w, h = size
    return [round(x0 / w, 4), round(y0 / h, 4), round((x1 - x0) / w, 4), round((y1 - y0) / h, 4)]


def units(boxes, size):
    return {k: unit(b, size) for k, b in boxes.items()}


def main(scenes, icons):
    size = lambda p: list(Image.open(p).size)
    files = {p.stem: p for p in sorted(scenes.glob("*.*")) if p.suffix in (".jpg", ".png")}
    entry = lambda name, **extra: {"file": files[name].name, "size": size(files[name]), **extra}
    diner = size(files["diner_rain"])
    data = {
        "boxes": "[x, y, width, height] in 0..1 of the image, origin top left",
        "table": {k: entry(f"table_{k}") for k in ("portrait", "landscape")},
        "light": {
            "use": "table * table_tint + color * mask. Neon: lamp mask flipped left to right; green uses mask^1.3, pink uses mask^2 moved up by 1/14 of the height.",
            "masks": {m: {k: entry(f"light_{m}_{k}") for k in ("portrait", "landscape")} for m in ("lamp", "window")},
            "suggested_moods": MOODS,
        },
        "diner": {
            "size": diner,
            "weathers": {n: {"file": files[f"diner_{n}"].name, "lamp_heads": units(LAMPS[n], diner)} for n in LAMPS},
            "neon_sign": units(NEON, diner), "windows": units(WINDOWS, diner), "door_lamp": unit(DOOR_LAMP, diner),
        },
        **{n: entry(n, calm=units(v["calm"], size(files[n])), subject=unit(v["subject"], size(files[n]))) for n, v in LAYOUT.items()},
        "icons": {p.name: size(p) for p in sorted(icons.glob("*.*")) if p.suffix in (".png", ".ico")},
    }
    out = scenes / "manifest.json"
    out.write_text(json.dumps(data, indent=2) + "\n")
    print(out, f"{out.stat().st_size} bytes,", len(files), "scene files,", len(data["icons"]), "icon files")


if __name__ == "__main__":
    main(Path(sys.argv[1]), Path(sys.argv[2]))

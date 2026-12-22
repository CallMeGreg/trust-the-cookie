"""Shared helpers for the Trust the Cookie object sprites: matte cleanup, grading, export.

Images are straight-alpha float32: rgb (h, w, 3) and a (h, w), both 0..1.
"""
import json
from pathlib import Path

import cv2
import numpy as np
from PIL import Image
from scipy import ndimage as ndi

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "game/assets/sprites"
OUTLINE = np.array([29, 15, 10], np.float32) / 255  # art bible: #1d0f0a, never pure black
LUMA = np.array([0.299, 0.587, 0.114], np.float32)
MARGIN = 6
SHADOW_SIGMA = 0.04  # of sprite width
SHADOW_SCALE = 4


def load(path):
    px = np.asarray(Image.open(path).convert("RGBA"), np.float32) / 255
    return px[..., :3].copy(), px[..., 3].copy()


def save(rgb, a, path):
    px = np.dstack([rgb, a])
    Image.fromarray((np.clip(px, 0, 1) * 255 + 0.5).astype(np.uint8), "RGBA").save(path, optimize=True)


def clean_matte(a, min_area=400, lo=0.10, hi=0.96):
    """Stretch the generator's soft alpha to a full 0..1 matte and drop haze and stray specks."""
    a = np.clip((a - lo) / (hi - lo), 0, 1)
    labels, _ = ndi.label(a > 0.3)
    keep = np.bincount(labels.ravel()) >= min_area
    keep[0] = False
    return np.where(ndi.binary_dilation(keep[labels], iterations=2), a, 0).astype(np.float32)


def bleed(rgb, a, solid=0.97, inset=True):
    """Give every soft or empty pixel the colour of the nearest solid one, so filtering shows no halo.

    inset skips the outermost solid pixel too: right for raw mattes, wrong for a contour that is only 2 px wide.
    """
    core = a >= solid
    if inset:
        core = ndi.binary_erosion(core)
    iy, ix = ndi.distance_transform_edt(~core, return_distances=False, return_indices=True)
    return rgb[iy, ix]


def unify_darks(rgb, a, depth=None, strength=0.8):
    """Pull near-blacks to the shared dark-brown outline colour; depth limits that to the contour (black objects)."""
    t = strength * np.clip((0.13 - rgb @ LUMA) / 0.07, 0, 1)
    if depth:
        t = t * np.clip((depth - ndi.distance_transform_edt(a > 0.5)) / 4, 0, 1)
    return rgb + (OUTLINE - rgb) * t[..., None]


def contour(rgb, a, px, thin=None, inset=0):
    """Thicken (px > 0) or trim (px < 0) the outer contour; thin is the amount for wire-like parts.

    inset also inks that many pixels inside the old edge, for paintings whose colour spills over their contour.
    """
    def disk(r):
        return np.hypot(*np.mgrid[-r:r + 1, -r:r + 1]) <= r + 0.3

    if px < 0:
        return rgb, ndi.grey_erosion(a, footprint=disk(-px))
    if thin is None:
        grown = ndi.grey_dilation(a, footprint=disk(px))
    else:
        body = ndi.binary_dilation(ndi.binary_opening(a > 0.5, disk(10)), iterations=2)
        grown = np.maximum(ndi.grey_dilation(a * body, footprint=disk(px)), ndi.grey_dilation(a, footprint=disk(thin)))
    ink = np.clip(grown - a, 0, 1)
    if inset:
        ink = np.maximum(ink, np.clip(inset + 0.5 - ndi.distance_transform_edt(a > 0.5), 0, 1))
    return rgb + (OUTLINE - rgb) * ink[..., None], grown


def grade(rgb, chroma=1.0, light=1.0, hue=0.0, deepen=0.0, weight=None):
    """Lab grade: chroma and lightness gain, hue turn in degrees, deeper darks, optional per-pixel weight."""
    lab = cv2.cvtColor(rgb.astype(np.float32), cv2.COLOR_RGB2LAB)
    dark = deepen * (1 - np.clip((lab[..., 0] - 10) / 40, 0, 1))
    ab = (lab[..., 1] + 1j * lab[..., 2]) * (chroma * (1 - 0.6 * dark)) * np.exp(1j * np.radians(hue))
    out = np.dstack([np.clip(lab[..., 0] * light * (1 - dark), 0, 100), ab.real, ab.imag]).astype(np.float32)
    out = np.clip(cv2.cvtColor(out, cv2.COLOR_LAB2RGB), 0, 1)
    return out if weight is None else rgb + (out - rgb) * weight[..., None]


def resample(rgb, a, scale, angle=0.0, widen=1.0):
    """Rotate (degrees, counter-clockwise) and scale in premultiplied space; widen stretches the width only."""
    pm = np.dstack([rgb * a[..., None], a])
    if angle:
        pad = int(0.08 * max(a.shape))
        pm = np.pad(pm, ((pad, pad), (pad, pad), (0, 0)))
        h, w = pm.shape[:2]
        turn = cv2.getRotationMatrix2D((w / 2, h / 2), angle, 1)
        pm = cv2.warpAffine(pm, turn, (w, h), flags=cv2.INTER_LANCZOS4)
    size = (round(pm.shape[1] * scale * widen), round(pm.shape[0] * scale))
    ch = [np.asarray(Image.fromarray(pm[..., i]).resize(size, Image.LANCZOS)) for i in range(4)]
    a = np.clip(ch[3], 0, 1)
    return np.clip(np.dstack(ch[:3]) / np.maximum(a, 1e-3)[..., None], 0, 1), a


def bbox(a, t=0.02):
    ys, xs = np.where(a > t)
    return xs.min(), ys.min(), xs.max() + 1, ys.max() + 1


def frame(rgb, a, margin=MARGIN):
    """Trim to content plus margin; grow the canvas to a multiple of 4 (texture blocks, exact 1/4 shadows).

    Also returns the (dx, dy) shift from input to output pixels.
    """
    x0, y0, x1, y1 = bbox(a)
    w, h = (-(-(n + 2 * margin) // 4) * 4 for n in (x1 - x0, y1 - y0))
    left, top = (w - (x1 - x0)) // 2, (h - (y1 - y0)) // 2
    pads = ((top, h - top - (y1 - y0)), (left, w - left - (x1 - x0)))
    trimmed = np.pad(rgb[y0:y1, x0:x1], (*pads, (0, 0)), "edge"), np.pad(a[y0:y1, x0:x1], pads)
    return *trimmed, np.array([left - x0, top - y0], float)


def shadow(a, sigma):
    """Blurred alpha at 1/4 scale on the sprite's own canvas, so the engine can draw both in the same rectangle.

    The 6 px margin is narrower than the blur, so it fades out over one sigma instead of being cut off straight.
    """
    def fade(n):
        t = np.clip((np.minimum(np.arange(n), np.arange(n)[::-1]) + 0.5) / sigma, 0, 1)
        return t * t * (3 - 2 * t)

    h, w = a.shape
    soft = ndi.gaussian_filter(a, sigma, mode="constant") * fade(h)[:, None] * fade(w)
    s = SHADOW_SCALE
    return soft.reshape(h // s, s, w // s, s).mean((1, 3))


def save_shadow(name, soft):
    save(np.ones((*soft.shape, 3), np.float32), soft, OUT / f"{name}_shadow.png")


def export(name, rgb, a, pivot, anchor, **extra):
    """Write <name>.png and <name>_shadow.png and return the manifest entry."""
    OUT.mkdir(parents=True, exist_ok=True)
    save(bleed(rgb, a, inset=False), a, OUT / f"{name}.png")
    h, w = a.shape
    x0, y0, x1, y1 = (int(v) for v in bbox(a))
    soft = shadow(a, SHADOW_SIGMA * w)
    save_shadow(name, soft)
    return {
        "file": f"{name}.png",
        "size": [w, h],
        "bbox": [x0, y0, x1 - x0, y1 - y0],
        "pivot": [round(float(pivot[0]), 4), round(float(pivot[1]), 4)],
        "pivot_kind": anchor,
        "shadow": {"file": f"{name}_shadow.png", "size": [soft.shape[1], soft.shape[0]]},
        **extra,
    }


def update_manifest(entries):
    path = OUT / "manifest.json"
    data = json.loads(path.read_text()) if path.exists() else {}
    data["_notes"] = {
        "pixels": "size and bbox [x, y, w, h] are sprite pixels; pivot, opening and well are 0..1 of size",
        "shadow": "1/4 scale of the same canvas, white RGB: draw it in the sprite's own rectangle, tinted black and "
                  "offset to the lower right. Both box layers carry the shadow of the whole box: draw it once",
    }
    sprites = data.setdefault("sprites", {})
    sprites.update(entries)
    data["sprites"] = dict(sorted(sprites.items()))
    path.write_text(json.dumps(data, indent=1) + "\n")

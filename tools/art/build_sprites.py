"""Turn the generated paintings into game sprites.

    python tools/art/build_sprites.py <folder with the generated PNGs> [sprite ...]

The file names are the generator's own; art/PROVENANCE_sprites.md lists the prompt behind each one.
"""
import sys
from pathlib import Path

import cv2
import numpy as np
from scipy import ndimage as ndi

import sprite_lib as sl

COOKIE_AREA = 372_000  # opaque pixels: equal mass, so the four commons read as one size
TOAST = np.array([0.84, 0.66, 0.46], np.float32)
IVORY = dict(hue=8, chroma=0.88, light=1.02)  # paper and china share the paper white of the interface
BLACK = 16  # contour depth in px: keeps the black of black objects from turning into outline brown

# name: painting, canvas size of the fitted side, then options
#   turn: degrees counter-clockwise; widen: stretch of the width; tone: grade(); darks: unify_darks() depth
#   contour: raw pixels added to the outer contour, so all objects carry the same weight at the size they are used
#   toast: soft baked patches (centre x, centre y, radius x, radius y, strength) in shares of the sprite
RECIPES = {
    "cookie_a": dict(file="image-38b2ae6840bcf732", area=COOKIE_AREA, turn=-2, tone=dict(chroma=1.10),
                     toast=[(0.25, 0.84, 0.24, 0.17, 0.45)]),
    "cookie_b": dict(file="image-78dfb81f9eb58153", area=COOKIE_AREA, turn=1, widen=1.12, tone=dict(chroma=1.10)),
    "cookie_c": dict(file="image-aa62b0bdf0349153", area=COOKIE_AREA, turn=3, widen=1.10, tone=dict(chroma=1.08, light=1.03, hue=1)),
    "cookie_d": dict(file="image-1fb64ce54fc31529", area=COOKIE_AREA, turn=4.5, tone=dict(chroma=1.12, light=0.96)),
    "cookie_rare": dict(file="image-8dda6f6b9b3e929a", width=1000, tone=dict(chroma=1.06)),
    "cookie_ancient": dict(file="image-959bd5fc725409ec", width=1000, tone=dict(chroma=1.04)),
    "plate": dict(file="image-549797877cc597bf", width=1536, tone=IVORY, contour=-2),
    "charm_clover": dict(file="image-30111012827f40ea", long=640),
    "charm_penny": dict(file="image-300644fd16575420", long=640),
    "charm_crystal": dict(file="image-7299e132a1811c65", long=640),
    "charm_thread": dict(file="image-a9959b9385c6193e", long=640),
    "charm_cat": dict(file="image-c760a4e0f68d0e88", long=640, tone=dict(deepen=0.45, chroma=0.9), darks=BLACK),
    "charm_horseshoe": dict(file="image-83138eb598158cff", long=640, tone=dict(light=1.14, chroma=0.85, hue=6)),
    "charm_wishbone": dict(file="image-16f8e9496db53522", long=640, tone=dict(light=1.05, chroma=0.76, hue=4)),
    "charm_jade": dict(file="image-d476fe8b3bbc52b3", long=640, tone=dict(chroma=1.12)),
    "bell": dict(file="image-2bb3f7c2f315da25", width=800),
    "chili": dict(file="image-2088cf707ac8545e", long=512),
    "pen": dict(file="image-5811f5f77090fb7d", width=900, tone=dict(deepen=0.2), darks=BLACK),
    "mug": dict(file="image-95e45124f3a6d4b1", width=560, tone=IVORY, contour=3),
    "sugar": dict(file="image-c33173f0ce9b1104", long=480, tone=IVORY, contour=3),
    "napkin": dict(file="image-b5c7444f409459ca", width=600, tone=IVORY, contour=4),
    "broken_cookie": dict(file="image-bbdc8def6085e02c", width=900, tone=dict(chroma=1.06), min_area=60, slip=True),
    "slip_curl": dict(file="image-a9d66d0e41612faf", width=900, turn=5, tone=dict(hue=8, chroma=0.74, light=1.02), contour=4),
}
# the paper slip in the painting of the broken cookie, in painting pixels
SLIP = [(642, 541), (660, 555), (680, 566), (700, 575), (720, 581), (760, 589), (800, 596), (840, 602), (880, 608), (920, 613),
        (960, 618), (1006, 622), (971, 728), (940, 726), (900, 722), (860, 717), (820, 711), (780, 705), (740, 699), (700, 690),
        (680, 685), (660, 679), (640, 670), (620, 657), (608, 645), (601, 629)]
RESTING = {"charm_crystal", "charm_thread", "charm_cat", "bell", "mug", "sugar"}
WELL = dict(center=(0.499, 0.500), half=(0.348, 0.284))  # inner edge of the plate's step, in shares of the sprite


def paint(raw, file, turn=0, widen=1, tone=None, darks=None, contour=0, thin=None, toast=(), min_area=400, slip=False, **size):
    """Load, clean, grade and scale one painting onto its canvas.

    Also returns the painting-to-sprite mapping of points, valid when the painting is neither turned nor widened.
    """
    rgb, a = sl.load(raw / f"{file}.png")
    a = sl.clean_matte(a, min_area)
    rgb = sl.bleed(rgb, a)
    graded = sl.grade(rgb, **(tone or {}))
    if slip:
        rgb, a = redraw_slip(graded, rgb, a)
    else:
        rgb = graded
    rgb = sl.unify_darks(rgb, a, darks)
    if contour:
        rgb, a = sl.contour(rgb, a, contour, thin)
    x0, y0, x1, y1 = sl.bbox(a, 0.5)
    (side, target), = size.items()
    inner = target - 2 * sl.MARGIN
    scale = {
        "area": lambda: (target / a.sum() / widen) ** 0.5,
        "width": lambda: inner / (x1 - x0),
        "long": lambda: inner / max(x1 - x0, y1 - y0),
    }[side]()
    if side != "area":  # resampling widens the soft edge by a pixel or so: correct for an exact canvas
        bx0, by0, bx1, by1 = sl.bbox(sl.resample(rgb, a, scale, turn, widen)[1])
        scale *= (inner - 1.5) / (bx1 - bx0 if side == "width" else max(bx1 - bx0, by1 - by0))
    rgb, a, shift = sl.frame(*sl.resample(rgb, a, scale, turn, widen))
    h, w = a.shape
    yy, xx = np.mgrid[0:h, 0:w]
    for cx, cy, rx, ry, strength in toast:
        r2 = ((xx / w - cx) / rx) ** 2 + ((yy / h - cy) / ry) ** 2
        rgb = rgb * TOAST ** (strength * np.exp(-1.2 * r2))[..., None]
    return rgb, a, lambda pts: np.asarray(pts, float) * scale + shift


def redraw_slip(graded, rgb, a):
    """Keep the paper slip among the cookie pieces ivory and give it the same contour weight as the rest."""
    outside = np.ones(a.shape, np.uint8)
    cv2.fillPoly(outside, [np.array(SLIP)], 0)
    away = ndi.distance_transform_edt(outside)
    ivory = sl.grade(rgb, hue=5, chroma=0.55, light=1.02)
    out = graded + (ivory - graded) * np.clip(1.5 - away, 0, 1)[..., None]
    ring = np.clip(8.5 - away, 0, 1) * (away > 1) * ((a < 0.6) | (rgb @ sl.LUMA < 0.25))
    return out + (sl.OUTLINE - out) * ring[..., None], np.maximum(a, ring).astype(np.float32)


def resting_point(a, cookie):
    """Where an object stands: level with its lowest edge, below its centre of mass (cookies) or its main body."""
    h, w = a.shape
    if cookie:
        x = (a.sum(0) * np.arange(w)).sum() / a.sum()
    else:  # opening with a large disk drops handles and loose ends
        r = int(0.12 * max(h, w))
        disk = cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (2 * r + 1, 2 * r + 1))
        body = np.where(cv2.morphologyEx((a > 0.5).astype(np.uint8), cv2.MORPH_OPEN, disk).any(0))[0]
        x = (body[0] + body[-1] + 1) / 2
    return float(x) / w, np.where((a > 0.5).any(1))[0].max() / h


def pivot_for(name, a):
    h, w = a.shape
    x0, y0, x1, y1 = sl.bbox(a)
    if name == "plate":
        return WELL["center"], "well"
    if name.startswith("cookie") or name in RESTING:
        return resting_point(a, cookie=name not in RESTING), "rest"
    return ((x0 + x1) / 2 / w, (y0 + y1) / 2 / h), "center"


if __name__ == "__main__":
    entries = {}
    for name in sys.argv[2:] or RECIPES:
        rgb, a, _ = paint(Path(sys.argv[1]), **RECIPES[name])
        extra = {"well": dict(zip(("half_width", "half_height"), WELL["half"]))} if name == "plate" else {}
        entries[name] = sl.export(name, rgb, a, *pivot_for(name, a), **extra)
        print(name, entries[name]["size"], entries[name]["pivot"])
    sl.update_manifest(entries)

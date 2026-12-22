"""Cut linocut proof sheets into rubber-stamp emblems.

Each sheet is black ink on white, laid out as a grid. For every emblem in stamps_plan.PLAN this script
separates the cell, applies the hand edits, fits it to the canvas, prints it with slightly uneven ink and writes
white RGB with the ink in the alpha channel.

    python tools/art/stamps_build.py --sheets <dir with sNN.png> --out game/assets/stamps [id ...]
"""
import argparse
import sys
from pathlib import Path

import cv2
import numpy as np
from PIL import Image
from scipy import ndimage as ndi

sys.path.insert(0, str(Path(__file__).parent))
from stamps_plan import PLAN  # noqa: E402

CANVAS = 256
COLS, ROWS = 3, 2
FILL = 0.86
UP = 4  # working resolution relative to the sheet
WORK = 1024  # working canvas before the final downsample


def sheet_mask(path):
    """Ink coverage of a whole sheet at UP times its size, as a boolean mask."""
    sheet = Image.open(path).convert("RGBA")
    white = Image.new("RGBA", sheet.size, "white")
    gray = np.asarray(Image.alpha_composite(white, sheet).convert("L"), np.float32) / 255.0
    ink = 1.0 - np.clip((gray - 0.12) / 0.76, 0, 1)
    big = cv2.resize(ink, None, fx=UP, fy=UP, interpolation=cv2.INTER_CUBIC)
    return cv2.GaussianBlur(big, (0, 0), UP * 0.55) > 0.5


def cut_cell(mask, col, row):
    """Collect the connected ink pieces whose center lies in the cell, so nothing is cropped at a cell border."""
    h, w = mask.shape
    labels, n = ndi.label(mask)
    centers = np.array(ndi.center_of_mass(mask, labels, np.arange(1, n + 1)))
    areas = ndi.sum_labels(mask, labels, np.arange(1, n + 1))
    keep = [
        i + 1
        for i, (cy, cx) in enumerate(centers)
        if int(cx * COLS / w) == col and int(cy * ROWS / h) == row and areas[i] > 40 * UP * UP
    ]
    return trim(np.isin(labels, keep))


def trim(mask):
    ys, xs = np.where(mask)
    return mask[ys.min() : ys.max() + 1, xs.min() : xs.max() + 1]


def disk(radius):
    r = max(1, int(round(radius)))
    return cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (2 * r + 1, 2 * r + 1))


def fill_holes(mask, max_area):
    """Fill white specks smaller than max_area (pixels at working size)."""
    labels, n = ndi.label(~mask)
    if n:
        areas = ndi.sum_labels(~mask, labels, np.arange(1, n + 1))
        mask = mask | np.isin(labels, [i + 1 for i, a in enumerate(areas) if a < max_area])
    return mask


def fit(mask, fill):
    """Center the emblem on the working canvas with its longest side at `fill` of the canvas."""
    img = mask.astype(np.float32)
    h, w = img.shape
    scale = WORK * fill / max(h, w)
    size = (max(1, round(w * scale)), max(1, round(h * scale)))
    interp = cv2.INTER_AREA if scale < 1 else cv2.INTER_CUBIC
    img = cv2.resize(img, size, interpolation=interp)
    out = np.zeros((WORK, WORK), np.float32)
    y, x = (WORK - size[1]) // 2, (WORK - size[0]) // 2
    out[y : y + size[1], x : x + size[0]] = img
    return out > 0.5


def smooth_noise(rng, sigma):
    n = ndi.gaussian_filter(rng.standard_normal((WORK, WORK)).astype(np.float32), sigma)
    return n / n.std()


def print_ink(mask, seed):
    """Ink one impression: wobbling edges, a denser squeezed rim, faint mottling and a few pinholes."""
    rng = np.random.default_rng(seed)
    sdf = ndi.distance_transform_edt(mask) - ndi.distance_transform_edt(~mask)
    wobble = 2.3 * smooth_noise(rng, 18) + 0.9 * smooth_noise(rng, 5)
    edge = np.clip((sdf + wobble) / 2.0 + 0.5, 0, 1)
    rim = np.exp(-np.clip(sdf, 0, None) / 14.0)
    mottle = 0.5 * smooth_noise(rng, 26) + 0.5 * smooth_noise(rng, 7)
    tone = 0.945 + 0.028 * mottle
    tone = np.clip(tone + rim * (1.0 - tone), 0.80, 1.0)
    holes = smooth_noise(rng, 3.2) - 0.35 * smooth_noise(rng, 40)
    tone *= 1.0 - 0.38 * np.clip((holes - 3.0) / 0.5, 0, 1) * (sdf > 16)
    return edge * tone


def build(emblem, plan, sheets, cache):
    if "draw" in plan:
        mask = trim(plan["draw"]())
    else:
        key = plan["sheet"]
        if key not in cache:
            cache[key] = sheet_mask(sheets / f"{key}.png")
        mask = cut_cell(cache[key], *plan["cell"])
    if "edit" in plan:
        mask = trim(plan["edit"](mask))
    mask = fit(mask, plan.get("fill", FILL))
    mask = fill_holes(mask, 260)
    if plan.get("grow", 0):
        mask = cv2.dilate(mask.astype(np.uint8), disk(plan["grow"] * WORK / CANVAS)) > 0
        mask = fit(trim(mask), plan.get("fill", FILL))
    ink = print_ink(mask, seed=sum(ord(c) * (i + 7) for i, c in enumerate(emblem)))
    alpha = cv2.resize(ink.astype(np.float32), (CANVAS, CANVAS), interpolation=cv2.INTER_AREA)
    out = np.full((CANVAS, CANVAS, 4), 255, np.uint8)
    out[..., 3] = np.clip(alpha * 255 + 0.5, 0, 255)
    out[..., 3][out[..., 3] < 3] = 0
    return Image.fromarray(out, "RGBA")


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--sheets", type=Path, required=True)
    ap.add_argument("--out", type=Path, required=True)
    ap.add_argument("ids", nargs="*")
    args = ap.parse_args()
    args.out.mkdir(parents=True, exist_ok=True)
    cache = {}
    for emblem, plan in PLAN.items():
        if args.ids and emblem not in args.ids:
            continue
        build(emblem, plan, args.sheets, cache).save(args.out / f"{emblem}.png", optimize=True)
        print(emblem)


if __name__ == "__main__":
    main()

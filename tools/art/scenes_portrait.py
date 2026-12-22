#!/usr/bin/env python3
"""Assemble a tall 1206x2622 portrait from an approved 1024x1536 painting and its two painted extensions.

usage: scenes_portrait.py {title|victory} BASE UP DOWN OUT
"""
import sys
from pathlib import Path

import cv2
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter

OUT_W, OUT_H = 1206, 2622
# rows added above the approved painting, and where the two seams may run (rows of the approved painting)
PLAN = {
    "title": {"top": 330, "upper": (90, 500), "lower": (1290, 1500)},
    "victory": {"top": 227, "upper": (20, 700), "lower": (1330, 1500)},
}


def load(path):
    return np.asarray(Image.open(path).convert("RGB"), np.float32)


def features(img):
    grey = cv2.createCLAHE(3.0, (8, 8)).apply(cv2.cvtColor(img.astype(np.uint8), cv2.COLOR_RGB2GRAY))
    return cv2.SIFT_create(12000, contrastThreshold=0.008).detectAndCompute(grey, None)


def place(img, base, top, height):
    """Warp an extension into canvas coordinates. Returns the image and the rows it really covers."""
    (km, dm), (kr, dr) = features(img), features(base)
    good = [a for a, b in cv2.BFMatcher().knnMatch(dm, dr, k=2) if a.distance < 0.75 * b.distance]
    src = np.float32([km[m.queryIdx].pt for m in good])
    dst = np.float32([kr[m.trainIdx].pt for m in good]) + [0, top]
    fit, inliers = cv2.estimateAffine2D(src, dst, ransacReprojThreshold=3)
    w = base.shape[1]
    out = cv2.warpAffine(img, fit, (w, height), flags=cv2.INTER_LANCZOS4, borderMode=cv2.BORDER_REFLECT_101)
    rows = [int(round(fit[1, 1] * y + fit[1, 2])) for y in (0, img.shape[0])]
    print(f"  {int(inliers.sum())} matches, covers rows {rows[0] - top}..{rows[1] - top} of the approved painting")
    return np.clip(out, 0, 255), rows


def match_tone(ext, ref, lo, hi, reach=260):
    """Pull the extension's broad tones to the reference inside rows lo..hi, fading out beyond them."""
    blur = lambda a: np.stack([gaussian_filter(a[..., c], 45, mode="nearest") for c in range(3)], -1)
    gain = np.clip((blur(ref[lo:hi]) + 3) / (blur(ext[lo:hi]) + 3), 0.7, 1.4)
    field = np.ones_like(ext)
    field[lo:hi] = gain
    for y in range(lo):
        field[y] = 1 + (gain[0] - 1) * np.exp(-(((lo - y) / reach) ** 2))
    for y in range(hi, ext.shape[0]):
        field[y] = 1 + (gain[-1] - 1) * np.exp(-(((y - hi) / reach) ** 2))
    return np.clip(ext * field, 0, 255)


def seam(a, b, lo, hi):
    """Left-to-right path through rows lo..hi along which the two paintings differ least."""
    diff = gaussian_filter(np.abs(a[lo:hi] - b[lo:hi]).sum(-1), 2.0) + 0.5
    cost, step = diff.copy(), np.zeros(diff.shape, np.int8)
    for x in range(1, diff.shape[1]):
        prev = cost[:, x - 1]
        options = np.stack([np.r_[np.inf, prev[:-1]] + 1, prev, np.r_[prev[1:], np.inf] + 1])
        step[:, x] = options.argmin(0) - 1
        cost[:, x] += options.min(0)
    y = int(cost[:, -1].argmin())
    path = np.zeros(diff.shape[1], int)
    for x in range(diff.shape[1] - 1, -1, -1):
        path[x] = y + lo
        y += int(step[y, x])
    print(f"  seam rows {path.min()}..{path.max()}, mean difference {diff[path - lo, np.arange(len(path))].mean() / 3:.1f} / 255")
    return path


def below(path, height, feather=5):
    rows = np.arange(height)[:, None]
    return gaussian_filter((rows > path[None]).astype(np.float32), feather)[..., None]


def smooth(t):
    t = np.clip(t, 0, 1)
    return t * t * (3 - 2 * t)


def assemble(kind, base, up, down):
    plan, w = PLAN[kind], base.shape[1]
    top, height = plan["top"], round(OUT_H * w / OUT_W)
    canvas = np.zeros((height, w, 3), np.float32)
    canvas[top:top + base.shape[0]] = base
    up, up_rows = place(up, base, top, height)
    down, down_rows = place(down, base, top, height)
    up = match_tone(up, canvas, top, min(up_rows[1], top + 800))
    down = match_tone(down, canvas, max(down_rows[0], top + 700), top + base.shape[0])
    upper = below(seam(up, canvas, *(top + v for v in plan["upper"])), height)
    lower = below(seam(canvas, down, *(top + v for v in plan["lower"])), height)
    out = up * (1 - upper) + canvas * upper * (1 - lower) + down * lower
    y = np.arange(height, dtype=np.float32)[:, None, None] / height
    if kind == "title":
        out *= 1 - 0.45 * smooth((0.16 - y) / 0.16)
        out *= 1 - 0.40 * smooth((y - 0.74) / 0.20)
    return out


if __name__ == "__main__":
    kind, out_path = sys.argv[1], Path(sys.argv[5])
    art = assemble(kind, *(load(p) for p in sys.argv[2:5]))
    art = cv2.resize(art, (OUT_W, OUT_H), interpolation=cv2.INTER_LANCZOS4)
    art += 0.35 * (art - cv2.GaussianBlur(art, (0, 0), 1.1))
    noise = gaussian_filter(np.random.default_rng(5).standard_normal(art.shape[:2]).astype(np.float32), 0.6)
    art *= 1 + (0.022 * noise / noise.std())[..., None]
    Image.fromarray((art + 0.5).clip(0, 255).astype(np.uint8)).save(out_path, quality=92, subsampling=0, optimize=True)
    print(out_path.name, (OUT_W, OUT_H), f"{out_path.stat().st_size / 1e6:.2f} MB")

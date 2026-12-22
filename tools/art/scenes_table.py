#!/usr/bin/env python3
"""Neutral diner-table plates made from the approved wood (art/scenes/table_top.png).

approved wood right of its lamp glare -> even light and contrast -> extended with its own half-turn
-> 1.5x upscale -> crisp brush facets -> mahogany ramp -> round mug rings lifted from a painted ring plate -> scratches -> grain

usage: scenes_table.py TABLE_TOP RINGS_PORTRAIT RINGS_LANDSCAPE OUT_DIR
"""
import sys
from pathlib import Path

import cv2
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter, map_coordinates

LUMA = np.array([0.2126, 0.7152, 0.0722], np.float32)
TARGET_LUMA = 0.158
CONTRAST = 0.106
SCALE = 1.5
GRAIN_BLUR = (0.5, 1.2)  # across and along the grain: takes the edge off the fine pixel weave in the dark areas
FACETS = 0.75
GLARE_END = 352
OLD_RING = (1392, 221, 172, 112)  # elliptical ring in the approved painting: x, y, half width, half height
PALE = np.array([206, 150, 112], np.float32) / 255

# stroke lightness -> colour
RAMP = np.array([
    [0.00, 25, 9, 6],
    [0.28, 48, 17, 10],
    [0.50, 83, 29.5, 16],
    [0.72, 118, 46, 22],
    [1.00, 161, 79, 39],
], np.float32)

# seed circles on the ring plates: x, y, radius as fractions of width, height, short side
RINGS = {
    "portrait": [(0.82, 0.157, 0.119), (-0.052, 0.455, 0.155), (0.902, 0.892, 0.068)],
    "landscape": [(0.865, 0.199, 0.133), (0.082, 0.864, 0.133), (0.719, 0.833, 0.070)],
}

SCRATCHES = {
    "portrait": [(0.17, 0.215, 150, -24), (0.60, 0.415, 95, 38), (0.86, 0.66, 170, -12), (0.31, 0.79, 120, 21)],
    "landscape": [(0.21, 0.17, 160, -22), (0.47, 0.36, 90, 36), (0.76, 0.60, 170, -11), (0.34, 0.74, 120, 23)],
}


def luma(a):
    return a @ LUMA


def smooth(t):
    t = np.clip(t, 0, 1)
    return t * t * (3 - 2 * t)


def strokes(table_top):
    """Brush-stroke lightness of the approved wood with the lamp's light and its uneven contrast divided out."""
    a = np.asarray(Image.open(table_top).convert("RGB"), np.float32)[:, GLARE_END:]
    z = np.log(a[..., 0] + 2) + 0.6 * np.log(a[..., 1] + 2)
    z = gaussian_filter(z, (GRAIN_BLUR[0], GRAIN_BLUR[1]), mode="reflect")
    z -= gaussian_filter(z, 70, mode="reflect")
    z /= np.sqrt(gaussian_filter(z * z, 90, mode="reflect"))
    turned = z[::-1, ::-1]
    h, w = z.shape
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    d = np.hypot((xx - OLD_RING[0] + GLARE_END) / OLD_RING[2], (yy - OLD_RING[1]) / OLD_RING[3])
    hide = smooth((1.12 - d) / 0.14)
    return z * (1 - hide) + turned * hide


def brush_facets(z, rx=15, ry=4, slope=0.06, sharpness=6, sectors=8):
    """Generalised Kuwahara filter with a long, slightly sloped kernel: fine texture becomes flat strokes with crisp edges."""
    yy, xx = np.mgrid[-ry * 2:ry * 2 + 1, -rx:rx + 1].astype(np.float32)
    u, v = xx / rx, (yy - slope * xx) / ry
    r2, angle = u * u + v * v, np.arctan2(v, u)
    total, weight = np.zeros_like(z), np.zeros_like(z)
    conv = lambda a, k: cv2.filter2D(a, -1, k, borderType=cv2.BORDER_REFLECT_101)
    for i in range(sectors):
        d = np.angle(np.exp(1j * (angle - 2 * np.pi * i / sectors)))
        k = np.exp(-2.2 * r2) * np.exp(-((d / 0.55) ** 2)) * (r2 <= 1.2)
        k[ry * 2, rx] = k.max()
        k = (k / k.sum()).astype(np.float32)
        mean = conv(z, k)
        w = 1 / (1 + (np.sqrt(np.maximum(conv(z * z, k) - mean * mean, 0)) * 4) ** sharpness)
        total += mean * w
        weight += w
    return total / weight


def join(a, b, overlap):
    """Put b below a, cut along the path where they differ least."""
    pa, pb = a[-overlap:], b[:overlap]
    diff = gaussian_filter(np.abs(pa - pb), 1.5) + 0.05
    cost, step = diff.copy(), np.zeros(diff.shape, np.int32)
    for x in range(1, diff.shape[1]):
        prev = cost[:, x - 1]
        options = np.stack([np.r_[np.inf, prev[:-1]], prev, np.r_[prev[1:], np.inf]])
        step[:, x] = options.argmin(0) - 1
        cost[:, x] += options.min(0)
    y, path = int(cost[:, -1].argmin()), np.zeros(diff.shape[1], int)
    for x in range(diff.shape[1] - 1, -1, -1):
        path[x] = y
        y += int(step[y, x])
    mix = gaussian_filter((np.arange(overlap)[:, None] > path[None]).astype(np.float32), 2.5)
    return np.concatenate([a[:-overlap], pa * (1 - mix) + pb * mix, b[overlap:]])


def plate(z, kind):
    turned = z[::-1, ::-1]
    if kind == "portrait":
        x = (z.shape[1] - 1024) // 2
        return join(z[:, x:x + 1024], turned[:, x:x + 1024], 512)[:1536]
    overlap = 2 * z.shape[1] - 1536
    return join(z.T, turned.T, overlap).T[:, :1536]


def rings(path, shape, seeds):
    """Coverage of the painted mug rings: refine each seed circle, keep only what is lighter than the wood on both sides."""
    grey = gaussian_filter(luma(np.asarray(Image.open(path).convert("RGB"), np.float32)), 1.2)
    h, w = grey.shape
    turn = np.linspace(-np.pi, np.pi, 360, endpoint=False)

    def around(cx, cy, r):
        x, y = cx + np.cos(turn) * r, cy + np.sin(turn) * r
        inside = (x > 2) & (x < w - 3) & (y > 2) & (y < h - 3)
        return map_coordinates(grey, [y[inside], x[inside]], order=1).mean()

    def score(c):
        return around(*c) - 0.5 * (around(c[0], c[1], c[2] - 13) + around(c[0], c[1], c[2] + 13))

    out = np.zeros((h, w), np.float32)
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    for fx, fy, fr in seeds:
        best = (fx * w, fy * h, fr * min(w, h))
        for reach in (12, 6, 3, 1):
            for _ in range(6):
                near = [(best[0] + i * reach, best[1] + j * reach, best[2] + k * reach) for i in (-1, 0, 1) for j in (-1, 0, 1) for k in (-1, 0, 1)]
                best, last = max(near, key=score), best
                if best == last:
                    break
        cx, cy, r = best
        d, angle = np.hypot(xx - cx, yy - cy), np.arctan2(yy - cy, xx - cx)
        side = [map_coordinates(gaussian_filter(grey, 2.5), [cy + np.sin(angle) * (r + o), cx + np.cos(angle) * (r + o)], order=1, mode="nearest") for o in (-17, 17)]
        lift = np.clip(grey / (np.mean(side, 0) + 1) - 1.05, 0, 0.6)
        out = np.maximum(out, lift * smooth((13 - np.abs(d - r)) / 6))
        print(f"  ring at {cx / w:.3f}, {cy / h:.3f} radius {r:.0f} px, contrast {score(best):.1f}")
    return cv2.resize(gaussian_filter(out, 0.8), shape[::-1], interpolation=cv2.INTER_CUBIC).clip(0, 1)


def scratch(shape, cx, cy, length, degrees):
    h, w = shape
    layer = np.zeros(shape, np.uint8)
    t = np.linspace(-0.5, 0.5, 40)
    a = np.radians(degrees)
    bow = 0.05 * length * (1 - (2 * t) ** 2)
    pts = np.stack([cx * w + length * t * np.cos(a) - bow * np.sin(a), cy * h + length * t * np.sin(a) + bow * np.cos(a)], -1)
    pts = (pts * 16).astype(int)
    for i in range(len(t) - 1):
        fade = int(255 * (1 - abs(2 * t[i])) ** 0.6)
        cv2.line(layer, tuple(map(int, pts[i])), tuple(map(int, pts[i + 1])), fade, 1, cv2.LINE_AA, 4)
    return layer.astype(np.float32) / 255


def finish(z, kind, ring_plate, out):
    rng = np.random.default_rng(12)
    h, w = z.shape
    big = cv2.resize(z.astype(np.float32), (int(w * SCALE), int(h * SCALE)), interpolation=cv2.INTER_LANCZOS4)
    big = FACETS * brush_facets(big) + (1 - FACETS) * big
    big /= big.std()
    big = np.where(big > 1.2, 1.2 + 0.5 * (big - 1.2), big)
    v = np.clip(0.5 + CONTRAST * big, 0, 1)
    art = np.stack([np.interp(v, RAMP[:, 0], RAMP[:, c]) for c in (1, 2, 3)], -1).astype(np.float32) / 255
    art *= TARGET_LUMA / luma(art).mean()

    shape = art.shape[:2]
    ring = rings(ring_plate, shape, RINGS[kind])[..., None]
    art = art * (1 + 0.34 * ring) + 0.09 * ring * PALE
    for s in SCRATCHES[kind]:
        line = scratch(shape, *s)
        art += (0.16 * line)[..., None] * (PALE - art) - (0.22 * np.roll(line, (2, 1), (0, 1)))[..., None] * art

    noise = gaussian_filter(rng.standard_normal(shape).astype(np.float32), 0.7)
    art = np.clip(art * (1 + (0.035 * noise / noise.std())[..., None]), 0, 1)
    Image.fromarray((art * 255 + 0.5).astype(np.uint8)).save(out, quality=92, subsampling=0, optimize=True)

    level = luma(art)
    th, tw = shape[0] // 4, shape[1] // 4
    zones = {"TL": level[:th, :tw], "TR": level[:th, -tw:], "BL": level[-th:, :tw], "BR": level[-th:, -tw:], "C": level[th:-th, tw:-tw]}
    print(out.name, art.shape[1::-1], f"{out.stat().st_size / 1e6:.2f} MB", f"luma {level.mean():.3f} sd {level.std():.3f}",
          {k: round(float(x.mean()), 3) for k, x in zones.items()})


if __name__ == "__main__":
    wood = strokes(sys.argv[1])
    out_dir = Path(sys.argv[4])
    finish(plate(wood, "portrait"), "portrait", sys.argv[2], out_dir / "table_portrait.jpg")
    finish(plate(wood, "landscape"), "landscape", sys.argv[3], out_dir / "table_landscape.jpg")

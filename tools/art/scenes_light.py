#!/usr/bin/env python3
"""Paint the grayscale light masks for the diner table, at half the table's size.

The engine shows  table + colour * mask.  The masks are broken up by the grain of the table they belong to,
so a pool of light ends in brush strokes and the wood stays visible inside it.

usage: scenes_light.py TABLE_TOP OUT_DIR
"""
import sys
from pathlib import Path

import cv2
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter, map_coordinates

from scenes_table import plate, smooth, strokes


def grain_of(wood, kind):
    """The bare wood of the table plate, without mug rings, so the masks can be offset without ghosts."""
    z = plate(wood, kind).astype(np.float32)
    h, w = z.shape
    z = cv2.resize(z, (w * 3 // 4, h * 3 // 4), interpolation=cv2.INTER_AREA)
    return np.clip(z / z.std(), -2.5, 2.5)


def brushed(field, grain, reach, facets, stepping=0.4, bite=0.16):
    """Drag the edges of a smooth light field along the grain, then settle it into soft gouache steps."""
    h, w = field.shape
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    coarse = gaussian_filter(grain, (2.2, 16), mode="reflect")
    coarse /= coarse.std()
    fine = gaussian_filter(grain, (0.8, 5), mode="reflect")
    fine /= fine.std()
    f = map_coordinates(field, [yy + 0.12 * reach * coarse, xx + reach * (0.7 * coarse + 0.3 * fine)], order=1, mode="nearest")
    steps = f * facets
    stepped = (np.floor(steps) + smooth((steps % 1 - 0.3) / 0.4)) / facets
    stepping = stepping * smooth(f / 0.35)  # no visible steps where the light dies away
    f = (1 - stepping) * f + stepping * stepped
    return f * (1 + bite * np.tanh(0.8 * gaussian_filter(grain, (0.6, 1.5))))


def lamp(w, h):
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    x, y, diagonal = xx / w, yy / h, np.hypot(w, h)
    a = np.arctan2(h, w)
    dx, dy = xx - 0.10 * w, yy - 0.06 * h
    along, across = dx * np.cos(a) + dy * np.sin(a), -dx * np.sin(a) + dy * np.cos(a)
    pool = np.exp(-(((along / (0.40 * diagonal)) ** 2 + (across / (0.30 * diagonal)) ** 2) ** 0.85))
    glint = np.exp(-((x / 0.085) ** 1.3)) * np.exp(-(((y - 0.15) / 0.17) ** 2))
    return pool * 0.62, glint


def window(w, h):
    """Three tall panes with one cross bar, thrown diagonally onto the table. Edges soften with distance."""
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    short = min(w, h)
    fall, sill = np.radians(50), np.radians(-7)
    ox, oy = -0.34 * short, -0.02 * h
    det = np.cos(fall) * np.sin(sill) - np.sin(fall) * np.cos(sill)
    dx, dy = xx - ox, yy - oy
    down = (dx * np.sin(sill) - dy * np.cos(sill)) / det / short
    over = (np.cos(fall) * dy - np.sin(fall) * dx) / det / short
    pane, bar, length = (0.36, 0.070, 1.24) if h > w else (0.43, 0.075, 1.12)
    edge = 0.035 + 0.075 * np.clip(down, 0, 2)
    box = lambda v, lo, hi, e: smooth((v - lo) / e + 0.5) * smooth((hi - v) / e + 0.5)
    columns = sum(box(over, i * (pane + bar), i * (pane + bar) + pane, edge) * k for i, k in enumerate((0.92, 1.0, 0.80)))
    split = 0.46 * length
    rows = box(down, 0.02, split - bar / 2, edge) + box(down, split + bar / 2, length, edge * 1.6)
    return columns * rows * np.exp(-0.75 * np.clip(down, 0, 3))


def save(mask, path):
    noise = np.random.default_rng(8).uniform(-0.5, 0.5, mask.shape)
    out = np.clip(mask * 255 + noise * (mask > 0.004), 0, 255).round().astype(np.uint8)
    Image.fromarray(out).save(path, optimize=True)
    h, w = out.shape
    print(path.name, (w, h), f"{path.stat().st_size / 1e6:.2f} MB", "max", out.max(), "far corner", out[-h // 10:, -w // 10:].mean().round(2))


if __name__ == "__main__":
    wood, folder = strokes(sys.argv[1]), Path(sys.argv[2])
    for kind in ("portrait", "landscape"):
        grain = grain_of(wood, kind)
        h, w = grain.shape
        pool, glint = lamp(w, h)
        light = brushed(pool, grain, 0.030 * w, 11)
        spark = brushed(glint, grain, 0.055 * w, 7)
        light = 1 - (1 - np.clip(light, 0, 1)) * (1 - np.clip(0.9 * spark, 0, 1))
        light *= smooth(light / 0.035)
        save(light, folder / f"light_lamp_{kind}.png")
        panes = brushed(window(w, h), grain, 0.007 * min(w, h), 9, stepping=0.2, bite=0.12)
        save(np.clip(panes * 0.98, 0, 1), folder / f"light_window_{kind}.png")

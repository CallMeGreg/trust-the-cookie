#!/usr/bin/env python3
"""Bring the four diner weathers onto one camera, tidy the far street, export.

usage: scenes_diner.py RAIN FOG STORM CLEAR OUT_DIR
"""
import sys
from pathlib import Path

import cv2
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter1d


def load(path):
    return np.asarray(Image.open(path).convert("RGB"), np.float32)


def features(img):
    grey = cv2.createCLAHE(3.0, (8, 8)).apply(cv2.cvtColor(img.astype(np.uint8), cv2.COLOR_RGB2GRAY))
    return cv2.SIFT_create(9000, contrastThreshold=0.01).detectAndCompute(grey, None)


def basis(p, w, h):
    x, y = p[:, 0] / w * 2 - 1, p[:, 1] / h * 2 - 1
    return np.stack([np.ones_like(x), x, y, x * y, x * x, y * y], -1)


def register(img, master):
    """Smooth quadratic warp fitted to matched features: enough to remove drift, too stiff to bend the drawing."""
    h, w = img.shape[:2]
    (km, dm), (kr, dr) = features(img), features(master)
    good = [a for a, b in cv2.BFMatcher().knnMatch(dm, dr, k=2) if a.distance < 0.8 * b.distance]
    src = np.float32([km[m.queryIdx].pt for m in good])
    dst = np.float32([kr[m.trainIdx].pt for m in good])
    keep = np.hypot(*(src - dst).T) < 12
    for _ in range(6):
        fit, *_ = np.linalg.lstsq(basis(dst[keep], w, h), (src - dst)[keep], rcond=None)
        err = np.hypot(*((src - dst) - basis(dst, w, h) @ fit).T)
        keep = err < max(1.5, 2.5 * np.median(err[keep]))
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    shift = (basis(np.stack([xx.ravel(), yy.ravel()], -1), w, h) @ fit).reshape(h, w, 2).astype(np.float32)
    out = cv2.remap(img, xx + shift[..., 0], yy + shift[..., 1], cv2.INTER_LANCZOS4, borderMode=cv2.BORDER_REPLICATE)
    print(f"  registered on {keep.sum()} points, residual median {np.median(err[keep]):.2f} px, warp max {np.abs(shift).max():.2f} px")
    return np.clip(out, 0, 255)


def clear_far_street(img, mend_window):
    """Two dark shapes on the far pavement read as people. Replace them with wall and a low hedge.

    mend_window: the left shape also covers the edge of a lit window, so mirror that window's clean side over it.
    """
    top, hedge_top, ground, bottom, right = 474, 489, 504, 513, 97
    left = 60 if mend_window else 65
    a = img.copy()
    hedge = np.median(img[491:502, 96:120].reshape(-1, 3), 0)
    patch = a[top:bottom, left:right].copy()
    rows = np.arange(ground - top)[:, None]
    for x in range(left, right):
        if mend_window and x < 68:
            column = img[top:ground, 120 - x]
        else:
            column = np.repeat(img[464:475, x].mean(0)[None], ground - top, 0)
        edge = hedge_top - top + 1.6 * np.sin(x * 0.9) + 1.1 * np.sin(x * 0.37 + 1)
        cover = np.clip(rows - edge + 0.5, 0, 1) * np.clip((x - 63) / 2, 0, 1)
        patch[: ground - top, x - left] = column + cover * (hedge - column)
        t = np.clip((x - 66) / 5, 0, 1)
        patch[ground - top:, x - left] = (1 - t) * img[ground:bottom, 59] + t * img[ground:bottom, 90]
    h, w = patch.shape[:2]
    grain = cv2.GaussianBlur(np.random.default_rng(3).standard_normal((h, w)).astype(np.float32), (0, 0), 0.9)[..., None]
    patch = cv2.GaussianBlur(patch, (0, 0), 0.6) * (1 + 0.07 * grain / grain.std())
    mask = np.zeros((h, w), np.float32)
    mask[1:-1, 1:-1] = 1
    a[top:bottom, left:right] += cv2.GaussianBlur(mask, (0, 0), 1.0)[..., None] * (patch - a[top:bottom, left:right])
    return np.clip(a, 0, 255)


LAMP = [(26, 140), (29, 150), (31, 158), (40, 168), (48, 180), (46, 190), (40, 208), (34, 214), (36, 224), (34, 233),
        (18, 233), (16, 224), (19, 214), (11, 208), (6, 190), (4, 180), (12, 168), (21, 158), (23, 150)]


def fog_lamp(img, rain, src=(28, 242), dst=(25, 187), scale=1.55, veil=0.30):
    """The fog painting has its near street lamp too low and too small.

    Rebuild plain fog and post there, move the painted halo to where the lamp belongs, and set the rain painting's
    lamp head into it behind a veil of fog.
    """
    y0, y1, x1 = 40, 336, 118
    region = img[y0:y1, :x1]
    h, w = region.shape[:2]
    yy, xx = np.mgrid[y0:y1, 0:x1].astype(np.float32)
    radius = np.hypot(xx - src[0], yy - src[1])
    post = (np.abs(xx - src[0]) < 11) & (yy > src[1])
    blur = lambda a, r: cv2.GaussianBlur(a, (0, 0), r)

    # plain fog: a smooth surface fitted to everything that is not lamp, halo or post
    u, v = xx / x1 * 2 - 1, (yy - y0) / h * 2 - 1
    terms = np.stack([np.ones_like(u), u, v, u * v, u * u, v * v, u * u * v, u * v * v, v ** 3], -1)
    clean = (radius > 84) & ~post & (yy < 326)
    fit, *_ = np.linalg.lstsq(terms[clean], region[clean], rcond=None)
    plain = (terms @ fit).astype(np.float32)
    fine = region - blur(region, 5)
    busy = blur(((radius < 48) | post).astype(np.float32), 3)[..., None]
    fog = plain + fine * (1 - busy) + fine[:, ::-1] * busy

    # the halo as light over radius, plus its painted brush marks outside the old lantern
    light = region - plain
    ring = np.clip(radius, 0, 95).astype(int)
    use = ~post
    profile = np.stack([np.bincount(ring[use], light[..., c][use], 96) / np.maximum(np.bincount(ring[use], minlength=96), 1) for c in range(3)], -1)
    profile = np.maximum(gaussian_filter1d(profile, 2.0, axis=0), 0) * np.clip((90 - np.arange(96)) / 34, 0, 1)[:, None]
    r = np.hypot(xx - dst[0], yy - dst[1]) / scale
    halo = np.stack([np.interp(r, np.arange(96), profile[:, c]) for c in range(3)], -1).astype(np.float32)
    marks = (light - blur(light, 3)) * (np.clip((radius - 30) / 8, 0, 1) * np.clip((90 - radius) / 34, 0, 1) * ~post)[..., None]
    move = np.float32([[scale, 0, dst[0] - scale * src[0]], [0, scale, dst[1] - y0 - scale * (src[1] - y0)]])
    fog += halo + cv2.warpAffine(marks.astype(np.float32), move, (w, h), flags=cv2.INTER_CUBIC)

    # the post, continued upwards from the stretch below the old halo
    left, right = src[0] - 12, src[0] + 12
    t = np.linspace(0, 1, right - left + 1)[None, :, None]
    strip = img[326:396, left:right + 1]
    shade = strip - (strip[:, :1] * (1 - t) + strip[:, -1:] * t)
    shade = np.concatenate([shade[::-1], shade, shade[::-1]])
    start = 228 - y0
    fog[start:, left - 3:right - 2] += shade[-(h - start):]

    head = np.zeros((h, w), np.uint8)
    cv2.fillPoly(head, [np.array(LAMP) - [0, y0]], 255)
    head = blur(head.astype(np.float32) / 255, 1.0) * (1 - veil)
    stem = blur(((xx > 19) & (xx < 32) & (yy >= 232)).astype(np.float32), 1.0) * 0.6 * np.clip((334 - yy) / 100, 0, 1)
    fog += np.maximum(head, stem)[..., None] * (rain[y0:y1, :x1] - fog)

    ramp = np.clip((x1 - xx) / 16, 0, 1) * np.clip((yy - y0) / 24, 0, 1) * np.clip((y1 - yy) / 12, 0, 1)
    out = img.copy()
    out[y0:y1, :x1] += ramp[..., None] * (fog - region)
    return np.clip(out, 0, 255)


def save(a, path):
    Image.fromarray((a + 0.5).clip(0, 255).astype(np.uint8)).save(path, quality=92, subsampling=0, optimize=True)
    print(path.name, a.shape[1::-1], f"{path.stat().st_size / 1e6:.2f} MB")


if __name__ == "__main__":
    out = Path(sys.argv[5])
    master = load(sys.argv[1])
    for name, path in zip(("rain", "fog", "storm", "clear"), sys.argv[1:5]):
        img = master if name == "rain" else register(load(path), master)
        save(fog_lamp(img, master) if name == "fog" else clear_far_street(img, name != "storm"), out / f"diner_{name}.jpg")

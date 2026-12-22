"""Tileable grain, cloud noise and rain, plus the soft glow.

    python tools/art/paper_weather.py [output folder]
"""
import sys

import cv2
import numpy as np
from paper_lib import UI, facets, fibers, noise, rgba, save, smooth
from scipy import ndimage as ndi


def paper_grain():
    """Cold-pressed tooth lit from the upper left, brush facets and hairs. Mid gray, deviation about 6 %."""
    s = (512, 512)
    tooth = noise(s, 301, 5.5) + 0.7 * noise(s, 302, 11) + 0.35 * noise(s, 303, 26)
    lit = tooth - np.roll(tooth, (2, 2), (0, 1))
    g = lit / lit.std() + 0.35 * tooth / tooth.std() + 0.50 * facets(s, 304, 17, 2.6) + 0.16 * noise(s, 307, 2.8)
    g += 2.0 * fibers(s, 305, 46) - 2.0 * fibers(s, 306, 46)
    g -= g.mean()
    return np.clip(0.5 + 0.06 * g / g.std(), 0, 1)


def clouds():
    """Smooth clouds spread nearly evenly over 0..1, with features small enough to hide the tile."""
    s = (256, 256)
    g = noise(s, 361, 104, 0.42) + 0.48 * noise(s, 362, 52, 0.42) + 0.20 * noise(s, 363, 26, 0.42)
    rank = np.argsort(np.argsort(g.ravel())).reshape(s) / (g.size - 1)
    even = 0.5 + g / g.std() / 5.2
    return np.clip(0.55 * even + 0.45 * rank, 0, 1)


def stamp_add(out, patch, y, x):
    """Lighten-blend a patch into a torus at integer top left y, x."""
    ys, xs = (np.arange(patch.shape[0]) + y) % out.shape[0], (np.arange(patch.shape[1]) + x) % out.shape[1]
    cell = np.ix_(ys, xs)
    out[cell] = np.maximum(out[cell], patch)


def rain_streaks(slant=0.067):
    """Tapered brush flicks falling to the lower left, in three depths, white on black."""
    size, up = 512, 4
    rng = np.random.default_rng(321)
    out = np.zeros((size, size), np.float32)
    layers = ((120, (26, 60), 0.75, 0.30), (62, (56, 120), 1.15, 0.58), (24, (110, 210), 1.7, 0.95))
    for count, length, width, power in layers:
        cells = rng.permutation(count)
        for i in range(count):
            n = rng.uniform(*length)
            w = width * rng.uniform(0.75, 1.3)
            hgt, wid = int(n) + 8, int(n * slant) + 12
            t = np.linspace(0, 1, int(n * 2))
            cx = wid - 6 - t * n * slant + 0.35 * np.sin(t * 9 + rng.uniform(0, 6))
            cy = 4 + t * n
            body = np.sin(np.pi * np.clip(t, 0, 1) ** 1.7) ** 0.8
            patch = np.zeros((hgt * up, wid * up), np.float32)
            for a, b, r in zip(cx, cy, body):
                if r > 0.05:
                    at, size_px = (round(a * up), round(b * up)), max(1, round(w * r * up / 2))
                    cv2.circle(patch, at, size_px, float(0.35 + 0.65 * r), -1)
            patch = cv2.resize(patch, (wid, hgt), interpolation=cv2.INTER_AREA)
            dry = 1 + 0.22 * ndi.gaussian_filter1d(rng.standard_normal(hgt), 3)[:, None] * 2
            x = int((cells[i] + rng.random()) / count * size)
            stamp_add(out, np.clip(patch * dry * power * rng.uniform(0.7, 1.1), 0, 1), rng.integers(size), x)
    return np.clip(ndi.gaussian_filter(out, 0.35, mode="wrap"), 0, 1)


def rain_drops():
    """R: smooth height, G: antialiased mask, B: a random value per drop to offset its animation."""
    size = 512
    rng = np.random.default_rng(331)
    y, x = np.mgrid[0:size, 0:size].astype(np.float32) + 0.5
    bend = [noise((size, size), 332 + i, 58) for i in range(2)]
    height, mask, owner = (np.zeros((size, size), np.float32) for _ in range(3))
    placed = []

    def free(px, py, r, gap):
        for qx, qy, q in placed:
            dx, dy = abs(px - qx), abs(py - qy)
            if np.hypot(min(dx, size - dx), min(dy, size - dy)) < r + q + gap:
                return False
        return True

    def drop(px, py, r, tall, value, lobes=0):
        """A round bead, a teardrop when tall > 1, or a few beads that ran together."""
        nonlocal height, mask, owner
        parts = [(0.0, 0.0, r)]
        for _ in range(lobes):
            a, k = rng.uniform(0, 2 * np.pi), rng.uniform(0.45, 0.72)
            parts.append((np.cos(a) * r * 0.72, np.sin(a) * r * 0.62, r * k))
        far = None
        for ox, oy, q in parts:
            dx = (x - px - ox + size / 2) % size - size / 2 + bend[0] * 0.10 * r
            dy = (y - py - oy + size / 2) % size - size / 2 + bend[1] * 0.10 * r
            dy = np.where(dy < 0, dy / tall, dy)
            d = q - np.hypot(dx, dy)
            if far is None:
                far = d
            else:
                k = 0.45 * r
                t = np.clip(0.5 + 0.5 * (far - d) / k, 0, 1)
                far = d + (far - d) * t + k * t * (1 - t)
        dome = np.sqrt(np.clip(1 - (1 - np.clip(far / r, 0, 1)) ** 2, 0, 1)) * min(1.0, 0.30 + r / 24)
        cover = np.clip(far + 0.5, 0, 1)
        owner = np.where(cover > mask, value, owner)
        height, mask = np.maximum(height, dome), np.maximum(mask, cover)
        placed.append((px, py, r * (1.25 if lobes else 1.05)))

    def scatter(count, lo, hi, gap, tall=(1.0, 1.15), lobes=(0, 1)):
        for _ in range(count):
            px, py, r = *rng.uniform(0, size, 2), rng.uniform(lo, hi)
            if free(px, py, r, gap):
                drop(px, py, r, rng.uniform(*tall), rng.uniform(0.1, 1), rng.integers(*lobes))

    for _ in range(9):  # runners: a heavy head with beads left on its trail
        for _ in range(60):
            px, py, r = *rng.uniform(0, size, 2), rng.uniform(9, 13)
            if free(px, py, r, 18):
                break
        value = rng.uniform(0.1, 1)
        drop(px, py, r, 1.7, value)
        at, drift = py - r * 2.0, 0.0
        for _ in range(rng.integers(4, 9)):
            at -= rng.uniform(8, 20)
            drift += rng.uniform(-1.6, 1.6)
            drop((px + drift) % size, at % size, rng.uniform(1.8, 4.2), 1.3, value)
    scatter(26, 9, 15, 7, lobes=(1, 4))
    scatter(110, 4.5, 8.5, 4, lobes=(0, 2))
    scatter(460, 1.7, 3.8, 2.5)
    return np.dstack([ndi.gaussian_filter(height, 0.7, mode="wrap"), mask, np.where(mask > 0, owner, 0)])


def glow():
    y, x = np.mgrid[0:256, 0:256].astype(np.float32) - 127.5
    d = np.hypot(x, y) / 127.5
    a = 0.62 * np.exp(-((d / 0.40) ** 2)) + 0.38 * np.exp(-((d / 0.17) ** 2))
    return rgba(np.ones((256, 256, 3), np.float32), a * (1 - smooth(0.62, 1.0, d)))


if __name__ == "__main__":
    out = sys.argv[1] if len(sys.argv) > 1 else UI
    save("noise_paper", paper_grain(), out)
    save("noise_soft", clouds(), out)
    save("rain_streaks", rain_streaks(), out)
    save("rain_drops", rain_drops(), out)
    save("glow_soft", glow(), out)

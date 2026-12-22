"""Shared brushes for the procedural paper, lacquer and weather textures. Colors are sRGB floats in 0..1."""
from pathlib import Path

import cv2
import numpy as np
from PIL import Image
from scipy import ndimage as ndi
from scipy.spatial import cKDTree

UI = Path(__file__).resolve().parents[2] / "game" / "assets" / "ui"


def rgb(code):
    return np.array([int(code[i : i + 2], 16) for i in (1, 3, 5)], np.float32) / 255.0


def ramp(t, *stops):
    """Color ramp through evenly spaced hex stops for t in 0..1."""
    cols = np.stack([rgb(s) for s in stops])
    x = np.linspace(0, 1, len(stops))
    return np.stack([np.interp(t, x, cols[:, c]) for c in range(3)], -1).astype(np.float32)


def mix(a, b, t):
    t = np.asarray(t, np.float32)
    return a + (b - a) * (t[..., None] if t.ndim else t)


def smooth(lo, hi, x):
    t = np.clip((x - lo) / (hi - lo), 0, 1)
    return t * t * (3 - 2 * t)


def noise(shape, seed, wave, spread=0.55):
    """Tileable band-passed noise with zero mean and unit deviation. wave: feature size in px, or (x, y)."""
    wx, wy = wave if isinstance(wave, tuple) else (wave, wave)
    h, w = shape
    f = np.hypot(np.fft.fftfreq(h)[:, None] * wy, np.fft.rfftfreq(w)[None] * wx)
    band = np.exp(-((np.log(np.maximum(f, 1e-6)) / spread) ** 2) / 2)
    band[0, 0] = 0
    white = np.random.default_rng(seed).standard_normal(shape)
    n = np.fft.irfft2(np.fft.rfft2(white) * band, s=shape)
    return (n / n.std()).astype(np.float32)


def facets(shape, seed, size, stretch=2.2, angle=-32.0, rough=1.6):
    """Tileable flat gouache marks in -1..1: every pixel takes the value of the nearest brush mark."""
    h, w = shape
    rng = np.random.default_rng(seed)
    count = max(4, int(h * w / (size * size * stretch)))
    pts = rng.random((count, 2)) * (w, h)
    tiled = np.concatenate([pts + (i * w, j * h) for j in (-1, 0, 1) for i in (-1, 0, 1)])
    a = np.deg2rad(angle)
    turn = np.array([[np.cos(a) / stretch, -np.sin(a)], [np.sin(a) / stretch, np.cos(a)]])
    y, x = np.mgrid[0:h, 0:w].astype(np.float32)
    x = x + rough * noise(shape, seed + 1, 7)
    y = y + rough * noise(shape, seed + 2, 7)
    _, i = cKDTree(tiled @ turn).query(np.stack([x.ravel(), y.ravel()], 1) @ turn, workers=-1)
    v = rng.uniform(-1, 1, count)[i % count].reshape(shape)
    return ndi.gaussian_filter(v, 0.7, mode="wrap").astype(np.float32)


def fibers(shape, seed, count, length=(8, 30), width=(0.6, 1.1)):
    """Tileable coverage map of short curved paper hairs in 0..1."""
    h, w = shape
    s = 4
    rng = np.random.default_rng(seed)
    out = np.zeros(shape, np.float32)
    for _ in range(count):
        n = rng.uniform(*length)
        a, bend = rng.uniform(0, 2 * np.pi), rng.uniform(-0.07, 0.07)
        steps = np.arange(int(n))
        ang = a + bend * steps
        px = np.cumsum(np.cos(ang)) + 40
        py = np.cumsum(np.sin(ang)) + 40
        tile = np.zeros((80 * s, 80 * s), np.uint8)
        line = (np.stack([px, py], 1) * s).round().astype(np.int32)
        cv2.polylines(tile, [line], False, 255, max(1, round(rng.uniform(*width) * s)), cv2.LINE_AA)
        hair = cv2.resize(tile, (80, 80), interpolation=cv2.INTER_AREA).astype(np.float32) / 255
        ys = (np.arange(80) + rng.integers(h)) % h
        xs = (np.arange(80) + rng.integers(w)) % w
        cell = np.ix_(ys, xs)
        out[cell] = np.maximum(out[cell], hair * rng.uniform(0.45, 1.0))
    return out


def round_box(shape, inset, radius):
    """Signed distance to a rounded rectangle at pixel centers, positive inside."""
    h, w = shape
    y, x = np.mgrid[0:h, 0:w] + 0.5
    qx = np.abs(x - w / 2) - (w / 2 - inset - radius)
    qy = np.abs(y - h / 2) - (h / 2 - inset - radius)
    return (radius - np.hypot(np.maximum(qx, 0), np.maximum(qy, 0)) - np.minimum(np.maximum(qx, qy), 0)).astype(
        np.float32
    )


def lit_side(sdf):
    """-1 on edges that face the lamp in the upper left, +1 on edges facing the lower right."""
    gy, gx = np.gradient(ndi.gaussian_filter(sdf, 2.0))
    n = np.maximum(np.hypot(gx, gy), 1e-6)
    return -(gx / n * 0.6 + gy / n * 0.8)


def rgba(color, alpha):
    a = np.broadcast_to(np.asarray(alpha, np.float32), color.shape[:2])
    return np.dstack([color, a])


def over(top, bottom):
    """Composite one straight-alpha RGBA image over another."""
    at, ab = top[..., 3:], bottom[..., 3:]
    a = at + ab * (1 - at)
    c = (top[..., :3] * at + bottom[..., :3] * ab * (1 - at)) / np.maximum(a, 1e-6)
    c = np.where(a > 1e-4, c, bottom[..., :3])
    return np.concatenate([c, a], -1)


def save(name, img, folder=UI):
    """Write 8 bit PNG with half a step of dither so soft gradients do not band."""
    folder = Path(folder)
    folder.mkdir(parents=True, exist_ok=True)
    img = np.asarray(img, np.float32)
    dither = np.random.default_rng(5).random(img.shape[:2]).astype(np.float32) - 0.5
    if img.ndim == 3:
        dither = dither[..., None]
    solid = (img <= 0) | (img >= 1)
    out = np.clip(np.where(solid, img * 255, img * 255 + dither).round(), 0, 255).astype(np.uint8)
    Image.fromarray(out).save(folder / f"{name}.png", optimize=True)
    print(f"{name}.png {out.shape[1]}x{out.shape[0]}")

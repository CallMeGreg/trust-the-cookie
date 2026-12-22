"""Split each whole cookie into two registered halves with a painted, broken biscuit edge.

    python tools/art/crack_cookies.py <folder with the generated PNGs> [cookie ...]

Reads the finished <name>.png and writes <name>_l.png and <name>_r.png on the same canvas. Both halves share
one jagged break line, so drawn at the same position they give the whole cookie with a crack in it.
"""
import sys
from pathlib import Path

import cv2
import numpy as np
from scipy import ndimage as ndi
from scipy.interpolate import PchipInterpolator
from scipy.spatial import cKDTree

import sprite_lib as sl

RIM_ART = "image-37f63d3fd4f7c641"  # five painted strips of broken biscuit edge
CRUST = np.array([0.50, 0.26, 0.09], np.float32)
RIM = np.array([[0.52, 0.28, 0.10], [0.79, 0.54, 0.26], [0.94, 0.79, 0.53], [0.99, 0.92, 0.75]], np.float32)  # shade to light
TORN = {None: (1, 1, 1), "paper": (0.97, 0.83, 0.74), "foil": (0.99, 0.87, 0.58)}  # bare edge of the wrapper

# seed; sideways drift of the break from the crease (share of width, at 1/4, 1/2 and 3/4 of its length)
# "via" replaces the crease by fixed points where the wrapper hides it
COOKIES = {
    "cookie_a": dict(seed=11, drift=(0.022, 0.034, 0.012)),
    "cookie_b": dict(seed=23, drift=(-0.026, -0.012, 0.022)),
    "cookie_c": dict(seed=37, drift=(0.012, -0.030, -0.018)),
    "cookie_d": dict(seed=41, drift=(-0.018, 0.020, 0.030)),
    "cookie_rare": dict(seed=53, wrap="paper", via=((370, 0), (354, 130), (350, 225), (374, 305), (438, 372), (484, 440), (500, 520))),
    "cookie_ancient": dict(seed=67, wrap="foil", drift=(0.020, -0.018, 0.022)),
}


def gap_apex(a):
    """Top of the open gap between the two lobes."""
    h, w = a.shape
    low = h - 1 - np.argmax((a > 0.5)[::-1], 0)
    xs = np.arange(int(0.35 * w), int(0.68 * w))
    x = xs[np.argmin(low[xs])]
    return int(x), int(low[x])


def crease(rgb, a, bx, by):
    """Darkest path from the gap up to the top edge: one x per row."""
    w = a.shape[1]
    lum = ndi.gaussian_filter(rgb @ sl.LUMA + 2 * (a < 0.5), 1.5)
    top, lo, hi = int(np.argmax(a[:, bx] > 0.5)), bx - int(0.09 * w), bx + int(0.09 * w)
    cost, back = lum[top:by, lo:hi].copy(), np.zeros((by - top, hi - lo), int)
    for y in range(1, len(cost)):
        prev = np.pad(cost[y - 1], 1, constant_values=1e9)
        options = np.stack([prev[1 + k: 1 + k + hi - lo] + 0.02 * abs(k) for k in (-1, 0, 1)])
        back[y] = options.argmin(0) - 1
        cost[y] += options.min(0)
    x, xs = bx - lo, []
    for y in range(len(cost) - 1, -1, -1):
        xs.append(x + lo)
        x = int(np.clip(x + back[y][x], 0, hi - lo - 1))
    return np.array(xs[::-1], float), np.arange(top, by, dtype=float)


def base_path(rgb, a, spec):
    bx, by = gap_apex(a)
    if "via" in spec:
        px, py = np.array([*spec["via"], (bx, by)], float).T
        y = np.arange(py[0], by + 1)
        x = PchipInterpolator(py, px)(y)
        start = int(np.argmax(a[y.astype(int), x.astype(int)] > 0.5))
        x, y = x[start:], y[start:]
    else:
        x, y = crease(rgb, a, bx, by)
        t = (y - y[0]) / (y[-1] - y[0])
        x = ndi.gaussian_filter1d(x, 9, mode="nearest")
        x += a.shape[1] * PchipInterpolator((0, 0.25, 0.5, 0.75, 1), (0, *spec["drift"], 0))(t)
    return np.column_stack([x, y])


def along(path):
    return np.r_[0, np.cumsum(np.hypot(*np.diff(path, axis=0).T))]


def noise(rng, length, step, smooth=0.6):
    """1D value noise, about -1..1, one sample per pixel of path."""
    n = int(length / step) + 4
    v = ndi.gaussian_filter1d(rng.uniform(-1, 1, n), smooth)
    return np.interp(np.arange(int(length) + 2), np.arange(n) * step, v / np.abs(v).max())


def shatter(path, rng, k):
    """Brittle break around the base path: clean runs, sudden snaps to the other side, small crumbs."""
    s_all = along(path)
    length = s_all[-1]
    s, off, flip, knots = 0.0, 0.0, rng.choice([-1, 1]), [(0.0, 0.0)]
    while s < length:
        s += k * rng.uniform(12, 56)
        knots.append((s, off + k * rng.normal(0, 3)))
        s += k * rng.uniform(3, 15)
        off = flip * k * rng.uniform(3, 14)
        flip = flip if rng.random() < 0.2 else -flip
        knots.append((s, off))
    ks, ko = np.array(knots).T
    s = np.arange(0, length, 0.25)
    si = s.astype(int)
    off = np.interp(s, ks, ko) + k * (2.6 * noise(rng, length, 11 * k)[si] + 1.5 * noise(rng, length, 5 * k, 0.4)[si])
    fade = np.clip(np.minimum(s / (26 * k), (length - s) / (80 * k)), 0, 1)
    off *= fade * fade * (3 - 2 * fade)
    pts = np.column_stack([np.interp(s, s_all, path[:, i]) for i in (0, 1)])
    tan = np.gradient(ndi.gaussian_filter1d(pts, 40, axis=0, mode="nearest"), axis=0)
    tan /= np.linalg.norm(tan, axis=1, keepdims=True)
    pts = pts + np.column_stack([-tan[:, 1], tan[:, 0]]) * off[:, None]
    return ndi.gaussian_filter1d(pts, 4 * k, axis=0, mode="nearest")


def left_side(a, line):
    """True left of the break; below it the split runs down the middle of the gap."""
    h, w = a.shape
    x, mids = int(line[-1, 0]), []
    for y in range(int(line[-1, 1]) + 3, h):
        solid = np.where(a[y] > 0.5)[0]
        l, r = solid[solid < x], solid[solid > x]
        if len(l) and len(r):
            x = (l.max() + r.min()) // 2
        mids.append((x, y))
    poly = np.array([(line[0, 0], -9), *line, *mids, (x, h + 9), (-9, h + 9), (-9, -9)])
    mask = np.zeros((h, w), np.uint8)
    cv2.fillPoly(mask, [np.round(poly * 16).astype(np.int32)], 1, shift=4)
    return mask.astype(bool)


def rim_strips(raw):
    """Unroll the painted strips to rectangles: row 0 at the crust, last row at the broken edge."""
    rgb, a = sl.load(raw / f"{RIM_ART}.png")
    labels, n = ndi.label(a > 0.5)
    boxes = sorted((b for b in ndi.find_objects(labels) if b[1].stop - b[1].start > 900), key=lambda b: b[0].start)
    strips = []
    for ys, xs in boxes:
        art, m = rgb[ys, xs][:, 40:-40], a[ys, xs][:, 40:-40]
        lit = (art @ sl.LUMA > 0.36) & (m > 0.9)
        low = len(m) - 1 - np.argmax(lit[::-1], 0) - 4
        low = np.maximum(ndi.gaussian_filter1d(ndi.minimum_filter1d(low, 9).astype(float), 3), 30)
        v = np.linspace(0, 1, 48)[:, None]
        rows = 14 + v * (low - 14)
        cols = np.broadcast_to(np.arange(art.shape[1]), rows.shape)
        strips.append(np.dstack([ndi.map_coordinates(art[..., c], [rows, cols], order=1) for c in range(3)]))
    return strips


def paper_mask(rgb, k):
    """Where the burgundy wrapper lies, from smoothed hue."""
    lab = cv2.cvtColor(rgb.astype(np.float32), cv2.COLOR_RGB2LAB)
    aa, bb = (ndi.gaussian_filter(lab[..., i], 4 * k) for i in (1, 2))
    hue = np.degrees(np.arctan2(bb, aa))
    return np.clip((44 - hue) / 8, 0, 1)


def step(d, edge, soft=0.75):
    """1 beyond the edge, 0 before it, anti-aliased."""
    return np.clip((d - edge) / (2 * soft) + 0.5, 0, 1)


def signed_distance(line, a, pix):
    """Distance to a polyline, positive on its left; also the outward normal seen from each pixel."""
    dist, near = cKDTree(line).query(pix, workers=-1)
    tan, off = np.gradient(line, axis=0)[near], pix - line[near]
    cross = tan[:, 0] * off[:, 1] - tan[:, 1] * off[:, 0]
    left = np.where(dist < 2, cross > 0, left_side(a, line).ravel())
    normal = -off / np.maximum(dist, 0.5)[:, None]
    return np.where(left, dist, -dist).reshape(a.shape), normal.reshape(*a.shape, 2)


def ramp(t, *colours):
    stops = np.linspace(0, 1, len(colours))
    return np.dstack([np.interp(t, stops, [c[i] for c in colours]) for i in range(3)]).astype(np.float32)


def crack(name, strips):
    spec, rng = COOKIES[name], np.random.default_rng(COOKIES[name]["seed"])
    rgb, a = sl.load(sl.OUT / f"{name}.png")
    h, w = a.shape
    k = w / 800
    path = base_path(rgb, a, spec)
    line = shatter(path, rng, k)

    yy, xx = np.mgrid[0:h, 0:w]
    pix = np.column_stack([xx.ravel(), yy.ravel()]).astype(float)
    to_break, normal = signed_distance(line, a, pix)
    to_base, _ = signed_distance(path, a, pix)
    s = along(path)[cKDTree(path).query(pix, workers=-1)[1].reshape(h, w)]
    si, length = s.astype(int), along(path)[-1]
    ends = np.clip(np.minimum((s + 12 * k) / (40 * k), (length - s) / (50 * k)), 0, 1) ** 0.7
    body = step(ndi.distance_transform_edt(a > 0.5), 8.5 * k)  # never paint over the cookie's own contour
    wrap = {None: np.zeros_like(a), "foil": np.ones_like(a), "paper": paper_mask(rgb, k)}[spec.get("wrap")]
    flat = np.dstack([ndi.gaussian_filter(rgb[..., c], 5 * k) for c in range(3)])

    halves = {}
    for side, sign in (("l", 1), ("r", -1)):
        d, base = sign * to_break, sign * to_base
        n = [noise(rng, length, gap * k)[si] for gap in (9, 34, 12, 8, 15)]
        ink = k * (4.0 + 0.8 * n[0])
        depth = k * (19 + 5 * n[1] + 2.5 * n[2]) * ends  # shell thickness, measured from the unbroken base path
        depth = depth * (1 - wrap) + depth * (0.62 + 0.30 * n[3]) * wrap
        room = np.maximum(depth - base, ink + 6 * k * ends - d)  # how far the rim still reaches inward

        art = strips[rng.integers(len(strips))]
        stretch = min(3.0 / k, (art.shape[1] - 2) / length)
        u = s * stretch + rng.uniform(0, max(0, art.shape[1] - 2 - length * stretch))
        v = np.clip(1 - (d - ink) / np.maximum(d - ink + room, 1), 0, 1) * (art.shape[0] - 1)
        grain = ndi.map_coordinates(art @ sl.LUMA, [v, u], order=1)
        lamp = (normal @ (-0.6, -0.8)) * np.exp(-np.maximum(d - ink, 0) / (9 * k))
        tone = 0.60 + 1.5 * (grain - 0.68) + 0.26 * lamp - 0.30 * wrap * (1 - step(room, 4 * k, 2.5 * k))
        biscuit = ramp(tone, *RIM)

        out = rgb.copy()
        lip = k * (2.4 + 1.0 * n[4])
        fibre = k * np.clip(3.6 + 2.4 * n[4] + 1.8 * n[3], 0.8, 8)
        for colour, reach, where in (
            (CRUST, lip, (1 - wrap) * 0.9),
            (rgb * 0.4, fibre + 1.6 * k, wrap * 0.8),
            (flat * 0.15 + np.float32(TORN[spec.get("wrap")]) * 0.85, fibre, wrap),
            (biscuit, 0, 1),
        ):
            out += (colour - out) * (body * where * step(room, -reach))[..., None]
        out += (sl.OUTLINE - out) * (1 - step(d, ink))[..., None]
        halves[side] = (np.clip(out, 0, 1), a * np.clip(d + 1.5, 0, 1))
    return halves


def main(raw, names):
    strips, entries = rim_strips(raw), {}
    for name in names:
        for side, (rgb, a) in crack(name, strips).items():
            h, w = a.shape
            cy, cx = ndi.center_of_mass(a)
            entries[f"{name}_{side}"] = sl.export(f"{name}_{side}", rgb, a, (cx / w, cy / h), "mass")
        print(name, entries[f"{name}_l"]["pivot"], entries[f"{name}_r"]["pivot"])
    sl.update_manifest(entries)


if __name__ == "__main__":
    main(Path(sys.argv[1]), sys.argv[2:] or list(COOKIES))

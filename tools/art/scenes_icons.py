#!/usr/bin/env python3
"""Build every app icon and the boot mark from one painted cookie and two painted grounds.

usage: scenes_icons.py COOKIE GROUND TEST_GROUND OUT_DIR
"""
import subprocess
import sys
from io import BytesIO
from pathlib import Path

import cv2
import numpy as np
from PIL import Image, ImageDraw
from scipy.ndimage import distance_transform_edt, gaussian_filter

LUMA = np.array([0.2126, 0.7152, 0.0722], np.float32)
GOLD = "#e8b44f"

BURGUNDY, GOLD_RGB, INK = (np.array(c, np.float32) / 255 for c in ((122, 31, 51), (232, 180, 79), (29, 15, 10)))

# The emblem follows the painted cookie, in the painting's own 1024 px coordinates.
# left half, right half and slip share their corner points, so every line meets another one
LEFT = "M462 362 C362 390 258 466 210 580 C170 680 196 774 268 830 C316 866 368 884 408 886 C438 888 440 862 444 828 C450 778 490 724 519 676 L519 606 L474 516 L498 446 Z"
RIGHT = "M519 676 C556 738 636 792 686 846 C704 870 718 876 736 868 C764 854 796 796 814 720 C834 630 812 530 752 454 C716 410 676 386 634 374 L578 446 L602 510 L519 606 Z"
SLIP = "M498 446 C492 352 530 292 552 236 C566 196 574 166 580 136 L706 164 C698 214 684 264 660 312 C648 336 640 354 634 374 L578 446 L602 510 L519 606 L474 516 Z"
SVG = '<svg xmlns="http://www.w3.org/2000/svg" viewBox="{box}">{body}</svg>'
BOOT_MARK = SVG.format(box="96 98 824 824", body=f'<g fill="none" stroke="{GOLD}" stroke-width="27" stroke-linejoin="round"><path d="{LEFT}"/><path d="{RIGHT}"/><path d="{SLIP}"/></g>')
SOLID = SVG.format(box="0 0 1024 1024", body="".join(f'<path d="{d}" fill="#fff" stroke="#000" stroke-width="34" stroke-linejoin="round"/>' for d in (SLIP, LEFT, RIGHT)) + '<path d="M519 628 V656" stroke="#fff" stroke-width="42"/>')


def smooth(t):
    t = np.clip(t, 0, 1)
    return t * t * (3 - 2 * t)


def load_cookie(path):
    """Trimmed RGBA in 0..1 with edge colour carried under the transparent pixels, so filtering never shows a halo."""
    a = np.asarray(Image.open(path).convert("RGBA"), np.float32) / 255
    alpha = np.clip((a[..., 3] / a[..., 3].max() - 0.04) / 0.92, 0, 1)
    nearest = distance_transform_edt(alpha < 0.98, return_distances=False, return_indices=True)
    rgb = a[..., :3][tuple(nearest)]
    rgb = np.where(alpha[..., None] > 0.98, a[..., :3], rgb)
    ys, xs = np.nonzero(alpha > 0.02)
    box = slice(ys.min(), ys.max() + 1), slice(xs.min(), xs.max() + 1)
    return np.dstack([rgb, alpha])[box]


def place(cookie, size, scale, centre):
    """Cookie on a transparent square. scale is its height as a fraction of the square."""
    h, w = cookie.shape[:2]
    k = scale * size / h
    move = np.float32([[k, 0, centre[0] * size - k * w / 2], [0, k, centre[1] * size - k * h / 2]])
    pre = cookie.copy()
    pre[..., :3] *= pre[..., 3:]
    if k < 0.7:
        big = cv2.warpAffine(pre, move * 4, (size * 4, size * 4), flags=cv2.INTER_CUBIC)
        out = cv2.resize(big, (size, size), interpolation=cv2.INTER_AREA)
    else:
        out = cv2.warpAffine(pre, move, (size, size), flags=cv2.INTER_CUBIC)
    out[..., :3] /= np.maximum(out[..., 3:], 1e-4)
    return np.clip(out, 0, 1)


def slip_of(layer):
    """The paper strip: the only large pale, unsaturated area."""
    rgb = layer[..., :3]
    pale = smooth((rgb.min(-1) - 0.55) / 0.15) * layer[..., 3]
    return gaussian_filter(cv2.morphologyEx(pale, cv2.MORPH_OPEN, np.ones((9, 9))), 1.5)


def over(ground, layer):
    return ground * (1 - layer[..., 3:]) + layer[..., :3] * layer[..., 3:]


def shadow(layer, size, strength):
    soft = gaussian_filter(layer[..., 3], 0.022 * size)
    return 1 - strength * np.roll(soft, (int(0.026 * size), int(0.018 * size)), (0, 1))[..., None]


def load_ground(path, size=1024):
    return np.asarray(Image.open(path).convert("RGB").resize((size, size), Image.LANCZOS), np.float32) / 255


def production_ground(path):
    a = load_ground(path)
    lift = np.array([44, 17, 10], np.float32) / 255
    return a + lift * (1 - smooth((a @ LUMA) / 0.16))[..., None]


def test_ground(path):
    """Plain ivory paper: the painted tape is swapped for paper from the opposite corner."""
    a = load_ground(path)
    yy, xx = np.mgrid[0:1024, 0:1024].astype(np.float32) / 1024
    corner = smooth((0.47 - xx - 1.08 * yy) / 0.05)[..., None]
    paper = a * (1 - corner) + a[::-1, ::-1] * corner
    return paper + 0.5 * (np.array([250, 240, 216], np.float32) / 255 - paper)


def tape(ground, near, far, stripe):
    """Hazard tape across the upper left corner, painted onto the paper. Distances from the corner, as fractions of the size."""
    size = ground.shape[0]
    yy, xx = np.mgrid[0:size, 0:size].astype(np.float32) / size
    rng = np.random.default_rng(4)
    wobble = gaussian_filter(rng.standard_normal((size, size)).astype(np.float32), 0.012 * size)
    wobble *= 0.0006 / wobble.std()
    across, along = (xx + yy) / np.sqrt(2) + wobble, (xx - yy) / np.sqrt(2) + wobble
    soft, line = 1.6 / size, 0.0085
    inside = lambda lo, hi: smooth((across - lo) / soft + 0.5) * smooth((hi - across) / soft + 0.5)
    phase = (along + 0.55 * across) / stripe % 2
    gold = smooth((0.5 - np.abs(phase - 0.5)) * stripe / soft + 0.5)[..., None]
    brush = gaussian_filter(rng.standard_normal((size, size)).astype(np.float32), (0.002 * size, 0.012 * size))
    grain = (ground @ LUMA) / gaussian_filter(ground @ LUMA, 0.03 * size)
    paint = (BURGUNDY * (1 - gold) + GOLD_RGB * gold) * (1 + 0.6 * (grain - 1) + 0.022 * brush / brush.std())[..., None]
    out = ground * (1 - inside(near - line, far + line)[..., None]) + INK * inside(near - line, far + line)[..., None]
    return out * (1 - inside(near, far)[..., None]) + paint * inside(near, far)[..., None]


def production(ground, cookie, scale, centre):
    size = ground.shape[0]
    layer = place(cookie, size, scale, centre)
    slip = slip_of(layer)
    halo = gaussian_filter(slip, 0.085 * size)[..., None] * np.array([1.0, 0.60, 0.22]) * 1.55
    halo += gaussian_filter(slip, 0.022 * size)[..., None] * np.array([1.0, 0.80, 0.46]) * 0.85
    art = over(1 - (1 - ground * shadow(layer, size, 0.62)) * (1 - np.clip(halo, 0, 1)), layer)
    shell = gaussian_filter(smooth(((layer[..., :3] @ LUMA) - 0.22) / 0.1) * layer[..., 3] * (1 - slip), 0.004 * size)
    away = int(0.014 * size)
    rim = np.clip(shell - np.roll(shell, (away, away), (0, 1)), 0, 1) * smooth(shell / 0.6)
    rim *= smooth((0.045 - distance_transform_edt(layer[..., 3] > 0.5) / size) / 0.012)
    art += (0.42 * rim)[..., None] * np.array([1.0, 0.80, 0.46])
    spill = gaussian_filter(slip, 0.016 * size)[..., None] * np.array([1.0, 0.78, 0.42]) * 0.30
    return 1 - (1 - np.clip(art, 0, 1)) * (1 - spill)


def trial(ground, cookie, scale, centre):
    size = ground.shape[0]
    layer = place(cookie, size, scale, centre)
    return over(ground * shadow(layer, size, 0.42), layer)


def bleed(layer):
    """Carry edge colour under the transparent pixels."""
    nearest = distance_transform_edt(layer[..., 3] < 0.5, return_distances=False, return_indices=True)
    rgb = np.where(layer[..., 3:] < 0.02, layer[..., :3][tuple(nearest)], layer[..., :3])
    return np.dstack([rgb, layer[..., 3]])


def image(a, mode="RGB"):
    return Image.fromarray((np.clip(a, 0, 1) * 255 + 0.5).astype(np.uint8), mode)


def rounded_square(size, body, radius, ss=4):
    """Apple's continuous-corner square, centred, anti-aliased."""
    r, lo, hi = radius * ss, (size - body) / 2 * ss, (size + body) / 2 * ss
    corner = [((1.52866, 0), None, None), ((0.66993, 0.06550), (1.08849, 0), (0.86841, 0)), ((0.63149, 0.07491), None, None),
              ((0.07491, 0.63149), (0.37282, 0.16906), (0.16906, 0.37282)), ((0, 1.52866), (0, 0.86841), (0, 1.08849))]
    pts, here = [], None
    for end, c1, c2 in corner:
        if c1 is None:
            pts.append(end)
        else:
            for t in np.linspace(0, 1, 24)[1:]:
                pts.append(tuple((1 - t) ** 3 * here[i] + 3 * (1 - t) ** 2 * t * c1[i] + 3 * (1 - t) * t * t * c2[i] + t ** 3 * end[i] for i in (0, 1)))
        here = end
    p = np.array(pts) * r
    tl = [(lo + x, lo + y) for x, y in p]
    bl = [(lo + x, hi - y) for x, y in p[::-1]]
    br = [(hi - x, hi - y) for x, y in p]
    tr = [(hi - x, lo + y) for x, y in p[::-1]]
    m = Image.new("L", (size * ss, size * ss))
    ImageDraw.Draw(m).polygon(tl + bl + br + tr, fill=255)
    return np.asarray(m.resize((size, size), Image.LANCZOS), np.float32) / 255


def macos(square, out):
    mask = rounded_square(1024, 824, 185.4)
    inner = np.zeros((1024, 1024, 3), np.float32)
    inner[100:924, 100:924] = np.asarray(square.resize((824, 824), Image.LANCZOS), np.float32) / 255
    drop = 0.42 * np.roll(gaussian_filter(mask, 13), 12, 0)
    alpha = mask + drop * (1 - mask)
    rgb = inner * (mask / np.maximum(alpha, 1e-4))[..., None]
    image(np.dstack([rgb, alpha]), "RGBA").save(out, optimize=True)


def circle_fit(cookie, size, diameter, shift=(0, 0)):
    """Scale and centre so the whole cookie sits inside a centred circle."""
    pts = np.argwhere(cookie[..., 3] > 0.1)[:, ::-1].astype(np.float32)
    (cx, cy), r = cv2.minEnclosingCircle(cv2.convexHull(pts))
    k = (diameter / 2 - 1.5) / r
    h, w = cookie.shape[:2]
    centre = (0.5 + (shift[0] - k * (cx - w / 2)) / size, 0.5 + (shift[1] - k * (cy - h / 2)) / size)
    return k * h / size, centre


def render(svg, size):
    return subprocess.run(["rsvg-convert", "-w", str(size), "-h", str(size)], input=svg.encode(), capture_output=True, check=True).stdout


def monochrome(size, diameter, shift):
    """Solid halves and slip with open lines between them."""
    a = np.asarray(Image.open(BytesIO(render(SOLID, 2048))).convert("RGBA"), np.float32) / 255
    flat = np.dstack([a[..., :3], a[..., 0] * a[..., 3]])
    ys, xs = np.nonzero(flat[..., 3] > 0.02)
    flat = flat[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
    scale, centre = circle_fit(flat, size, diameter, shift)
    return place(flat, size, scale, centre)[..., 3]


def android(cookie, ground, out, prefix, diameter, shift, stripes):
    size = 432
    scale, centre = circle_fit(cookie, size, diameter, shift)
    layer = place(cookie, size, scale, centre)
    image(bleed(layer), "RGBA").save(out / f"{prefix}foreground_432.png", optimize=True)
    image(ground).resize((size, size), Image.LANCZOS).save(out / f"{prefix}background_432.png", optimize=True)
    solid = monochrome(size, diameter, shift)
    if stripes:
        yy, xx = np.mgrid[0:size, 0:size].astype(np.float32)
        d = (xx + yy - 2 * 216) / np.sqrt(2)
        band = smooth((d + 124) / 1.5) * smooth((-94 - d) / 1.5) * (np.hypot(xx - 216, yy - 216) < 130)
        along = (xx - yy) / np.sqrt(2) + 0.6 * d
        band = band * smooth((np.abs((along % 30) - 15) - 7.5) / 1.5 + 0.5)
        solid = np.maximum(solid * (1 - smooth((-88 - d) / 1.5)), band)
    white = np.ones((size, size, 3), np.float32)
    image(np.dstack([white, solid]), "RGBA").save(out / f"{prefix}monochrome_432.png", optimize=True)
    far = np.hypot(*(np.argwhere(layer[..., 3] > 0.05) - 215.5).T).max()
    print(f"{prefix}foreground: farthest pixel {far:.1f} px from centre (safe circle 132)")


def ico(ground, cookie, out):
    frames = []
    for size in (256, 128, 64, 48, 32, 24, 16):
        tight = size <= 48
        art = production(ground, cookie, 0.93 if tight else 0.84, (0.5, 0.5))
        rgba = np.dstack([art, rounded_square(1024, 1024, 200)])
        im = image(rgba, "RGBA").resize((size, size), Image.LANCZOS)
        if tight:
            a = np.asarray(im, np.float32)
            a[..., :3] += 0.45 * (a[..., :3] - cv2.GaussianBlur(a[..., :3], (0, 0), 0.8))
            im = Image.fromarray(a.clip(0, 255).astype(np.uint8), "RGBA")
        frames.append(im)
    frames[0].save(out, format="ICO", sizes=[f.size for f in frames], append_images=frames[1:])


if __name__ == "__main__":
    cookie, out = load_cookie(sys.argv[1]), Path(sys.argv[4])
    ground, paper = production_ground(sys.argv[2]), test_ground(sys.argv[3])
    icon = image(production(ground, cookie, 0.84, (0.5, 0.495)))
    icon_test = image(trial(tape(paper, 0.150, 0.300, 0.088), cookie, 0.80, (0.53, 0.525)))
    icon.save(out / "icon_1024.png", optimize=True)
    icon_test.save(out / "icon_test_1024.png", optimize=True)
    macos(icon, out / "icon_macos_1024.png")
    macos(icon_test, out / "icon_test_macos_1024.png")
    android(cookie, ground, out, "icon_", 262, (0, 0), False)
    android(cookie, tape(paper, 0.392, 0.500, 0.064), out, "icon_test_", 226, (14, 14), True)
    ico(ground, cookie, out / "icon.ico")
    line = np.asarray(Image.open(BytesIO(render(BOOT_MARK, 512))).convert("RGBA"), np.float32)[..., 3] / 255
    image(np.dstack([np.broadcast_to(GOLD_RGB, (512, 512, 3)), line]), "RGBA").save(out / "boot_mark.png", optimize=True)
    for f in sorted(out.glob("*")):
        if f.suffix in (".png", ".ico"):
            im = Image.open(f)
            print(f"{f.name:32} {im.size} {im.mode} {f.stat().st_size / 1024:.0f} KB", sorted(im.info.get("sizes", [])) if f.suffix == ".ico" else "")

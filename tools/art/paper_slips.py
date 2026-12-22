"""Fortune slips, their shadow, the diner check and the lucky ticket.

    python tools/art/paper_slips.py [output folder]
"""
import sys

import numpy as np
from paper_lib import UI, facets, fibers, lit_side, mix, noise, ramp, rgb, rgba, round_box, save, smooth
from scipy import ndimage as ndi


def surface(shape, seed, light, tone):
    """Painted paper: a color ramp driven by `light` (0 = lit, 1 = shaded) with facets, grain and hairs."""
    col = ramp(light + 0.05 * noise(shape, seed, 150), *tone)
    value = (
        0.0085 * facets(shape, seed + 10, 24, 2.6, -34)
        + 0.0050 * facets(shape, seed + 20, 10, 3.0, -28)
        + 0.0075 * noise(shape, seed + 30, 3.2)
        + 0.0050 * noise(shape, seed + 40, 11)
    )
    col = col * (1 + value[..., None])
    hairs = fibers(shape, seed + 50, shape[0] * shape[1] // 6200)
    col = mix(col, rgb("#a98452"), 0.20 * hairs)
    pale = fibers(shape, seed + 60, shape[0] * shape[1] // 7800)
    return mix(col, rgb("#fffaf0"), 0.40 * pale)


def edge(col, sdf, strength=1.0):
    """A 2 px darker edge line, lighter toward the lamp, plus a little form shadow inside the lower right."""
    side = lit_side(sdf)
    line = 1 - smooth(1.2, 3.0, sdf)
    dark = line * (0.17 + 0.09 * side) * strength
    form = np.exp(-np.clip(sdf, 0, None) / 6.0) * np.clip(side, 0, 1) * 0.055 * strength
    glint = np.exp(-(((sdf - 4.0) / 1.3) ** 2)) * np.clip(-side, 0, 1) * 0.022 * strength
    shade = rgb("#8a5f35")
    return mix(col, col * shade / shade.max(), np.clip(dark * 1.9, 0, 1)) * (1 - form + glint)[..., None]


def diagonal(shape):
    h, w = shape
    y, x = np.mgrid[0:h, 0:w].astype(np.float32)
    return 0.46 * x / (w - 1) + 0.54 * y / (h - 1)


def wobble(shape, seed, amount, margin=48):
    """Edge irregularity. The stretching middle only gets long waves, so small nine-patches never look jagged."""
    h, w = shape
    y, x = np.mgrid[0:h, 0:w].astype(np.float32) + 0.5
    corner = 1 - smooth(margin * 0.5, margin, np.minimum(x, w - x))
    corner = np.minimum(corner, 1 - smooth(margin * 0.5, margin, np.minimum(y, h - y)))
    return amount * (noise(shape, seed, 170) + 0.55 * corner * noise(shape, seed + 1, 18))


def slip(band=None):
    shape = (512, 512)
    tone = ("#fdf6e4", "#f7ecd2", "#ead9b4")
    col = surface(shape, 11, diagonal(shape), tone)
    sdf = round_box(shape, 1.6, 3.5) + wobble(shape, 71, 0.26)
    if band:
        y = np.mgrid[0:512, 0:512][0] + 0.5
        depth = 25.6 + 0.40 * noise(shape, 73, (130, 4000)) - y
        paint, rim, drop = band(shape)
        col = col * (1 - drop * np.exp(-np.clip(-depth, 0, None) / 2.4) * (depth < 0))[..., None]
        paint = mix(paint, rgb(rim), 0.62 * (1 - smooth(0.4, 2.4, depth)))
        col = mix(col, paint, np.clip(depth + 0.5, 0, 1))
    col = edge(col, sdf)
    return rgba(col, np.clip(sdf + 0.5, 0, 1))


def band_burgundy(shape):
    x = np.linspace(0, 1, shape[1])[None].repeat(shape[0], 0)
    col = ramp(x * 0.8 + 0.1, "#92304a", "#7a1f33", "#661628")
    value = 0.055 * facets(shape, 101, 10, 4.5, -4) + 0.035 * noise(shape, 102, (26, 3)) + 0.02 * noise(shape, 103, 3)
    y = np.mgrid[0 : shape[0], 0 : shape[1]][0]
    value += 0.10 * np.exp(-(((y - 6) / 3.0) ** 2))
    return col * (1 + value[..., None]), "#430d1b", 0.05


def band_tan(shape):
    x = np.linspace(0, 1, shape[1])[None].repeat(shape[0], 0)
    col = ramp(x, "#d9ab68", "#cb9a57", "#b98545")
    value = 0.035 * facets(shape, 111, 9, 3.5, -6) + 0.030 * noise(shape, 112, 3) + 0.025 * noise(shape, 113, (18, 3))
    col = col * (1 + value[..., None])
    col = mix(col, rgb("#94632b"), 0.30 * fibers(shape, 114, 260, (6, 20)))
    return mix(col, rgb("#ecd3a4"), 0.35 * fibers(shape, 115, 200, (6, 18))), "#7c5529", 0.05


def slow_middle(img, margin=48, rate=0.42):
    """Resample columns so the stretching middle holds fewer, wider marks and survives being squeezed."""
    x = np.arange(img.shape[1], dtype=np.float32)
    end = img.shape[1] - margin
    at = np.minimum(x, margin) + np.clip(x - margin, 0, end - margin) * rate + np.maximum(x - end, 0)
    out = ndi.map_coordinates(img, np.broadcast_arrays(np.arange(img.shape[0])[:, None], at[None]), order=1)
    soft = ndi.gaussian_filter(out, (0.4, 2.2))
    t = smooth(margin * 0.6, margin * 1.4, np.minimum(x, img.shape[1] - x))[None]
    return out + (soft - out) * t


def band_gold(shape):
    """Crinkled antique foil: flat facets on a gold ramp, creases catching the lamp."""
    big = slow_middle(facets(shape, 121, 13, 2.6, -14, 0.25))
    small = slow_middle(facets(shape, 122, 8, 2.2, 30, 0.2))
    x = np.linspace(0, 1, shape[1])[None].repeat(shape[0], 0)
    y = np.mgrid[0 : shape[0], 0 : shape[1]][0]
    t = 0.57 + 0.25 * big + 0.10 * small - 0.10 * (x - 0.5) + 0.16 * np.exp(-(((y - 7) / 5.0) ** 2)) - 0.006 * (y - 12)
    col = ramp(np.clip(t, 0, 1), "#6b3f12", "#a86e21", "#d69d3a", "#e8b44f", "#f3c669", "#ffeab4")
    crease = np.clip(ndi.gaussian_gradient_magnitude(big, 0.8) * 2.4, 0, 1)
    col = mix(col, rgb("#fff0c4"), 0.38 * crease * (big > 0))
    col = mix(col, rgb("#7a4a16"), 0.38 * crease * (big <= 0))
    return col * (1 + 0.015 * noise(shape, 123, 3)[..., None]), "#4a2a0c", 0.16


def shadow():
    """Slip silhouette 36 px inside the canvas, flat from 80 px on: a tight contact shadow plus a wide soft one."""
    shape = (256, 256)
    box = np.clip(round_box(shape, 36, 4) + 0.5, 0, 1)
    a = 0.42 * ndi.gaussian_filter(box, 4.5) + 0.58 * ndi.gaussian_filter(box, 13)
    r = np.clip(round_box(shape, 0, 36) / 12, 0, 1)
    return rgba(np.ones((*shape, 3), np.float32), a / a.max() * smooth(0, 1, r))


def check():
    """Receipt stock. Columns 48..720 repeat every 672 px (42 teeth), so teeth and grain tile.

    A phone check draws that middle about 1.5 times wider, which brings its 16 px teeth to the 24 px of the corners."""
    size, m = 768, 48
    span = size - 2 * m
    x = (np.arange(size) - m) % span
    y = np.mgrid[0:size, 0:size][0].astype(np.float32)
    u = np.arange(size, dtype=np.float32) + 0.5
    tooth = np.where((u < m) | (u > size - m), 24.0, 16.0)

    curl = 0.10 * np.sin((u - m) / span * 2 * np.pi + 0.5)
    light = 0.12 + 0.62 * (y / size) ** 1.3 + curl[None]
    col = surface((size, span), 31, light[:, m : m + span], ("#fbf9f1", "#f3f0e6", "#e6e1d3"))[:, x]
    d = u[None] - size / 2 + 0.25 * noise((size, span), 33, (4000, 240))[:, x]
    near = np.exp(-np.abs(d) / 30.0)
    crease = np.where(d < 0, 0.012, -0.026) * near - 0.030 * np.exp(-((d / 1.2) ** 2))
    col = col * (1 + crease[..., None])

    at = np.where(u > size - m, u - size + m, u - m)
    short = np.random.default_rng(34).uniform(0, 2.4, span)[(at // tooth).astype(int) % (span // 16)]
    valley = np.abs((at % tooth) / tooth * 2 - 1)
    bottom = size - 2.5 - 12.5 * valley - short * (1 - valley)
    rag = 0.28 * noise((size, span), 35, 11)[:, x]
    teeth = (bottom - y - 0.5) / np.hypot(1, 25 / tooth) + rag
    side_x = np.minimum(u - 1.6, size - 1.6 - u)[None] + 0.4 * noise((size, size), 37, 200)
    top = y + 0.5 - 1.6 + 0.35 * noise((size, span), 38, 170)[:, x]
    sdf = np.minimum(np.minimum(side_x, top), teeth).astype(np.float32)
    col = edge(col, sdf, 0.8)
    return rgba(col, np.clip(sdf + 0.5, 0, 1))


def ticket():
    """Card strip with a perforated left and right edge, drawn for stretching.

    Each 48 px margin holds two round notches 24 px apart. The middle holds four that are 1.6 times too tall: a strip
    58 to 78 pt high squeezes them back to round, evenly spaced holes."""
    h, w, m, r = 256, 768, 48, 6.0
    y, x = np.mgrid[0:h, 0:w].astype(np.float32) + 0.5
    light = np.broadcast_to((0.10 + 0.75 * x / w), (h, w))
    col = surface((h, w), 51, light, ("#fcf4e1", "#f6ead0", "#ecdab4"))
    sdf = round_box((h, w), 1.6, 5) + 0.3 * noise((h, w), 52, (170, 64))
    end = np.minimum(y, h - y)
    gap = np.where(end < m, np.abs(end % 24 - 12), np.abs((y - m) % 40 - 20) / 1.6)
    for cx in (1.0, w - 1.0):
        sdf = np.minimum(sdf, np.hypot(x - cx, gap) - r)
    col = edge(col, sdf, 1.15)
    return rgba(col, np.clip(sdf + 0.5, 0, 1))


if __name__ == "__main__":
    out = sys.argv[1] if len(sys.argv) > 1 else UI
    save("paper_slip", slip(), out)
    save("paper_slip_burgundy", slip(band_burgundy), out)
    save("paper_slip_gold", slip(band_gold), out)
    save("paper_slip_tan", slip(band_tan), out)
    save("paper_shadow", shadow(), out)
    save("check_paper", check(), out)
    save("ticket_paper", ticket(), out)

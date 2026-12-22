"""Lacquered panels and enamel buttons, all nine-patches authored at 2 px per point.

    python tools/art/paper_panels.py [output folder]
"""
import sys

import numpy as np
from paper_lib import UI, facets, lit_side, mix, noise, over, ramp, rgb, rgba, round_box, save, smooth

GOLD = ("#ffe3a0", "#e8b44f", "#a8752c")


def band(sdf, inner, outer):
    """Antialiased ring between two depths below the edge."""
    return np.clip(sdf - inner + 0.5, 0, 1) - np.clip(sdf - outer + 0.5, 0, 1)


def gold(shape, sdf, seed=None):
    side = lit_side(sdf) * 0.5 + 0.5
    if seed:
        side = side + 0.05 * noise(shape, seed, 20)
    return ramp(np.clip(side, 0, 1), *GOLD)


def rows(shape):
    return (np.mgrid[0 : shape[0], 0 : shape[1]][0].astype(np.float32) + 0.5) / shape[0]


def dashes(shape, margin=24, inset=2.0, radius=9.0, period=16.0, per_corner=3, share=0.56):
    """Dash coverage along the border. The middle holds whole periods, so it tiles; each corner holds three."""
    h, w = shape
    y, x = np.mgrid[0:h, 0:w].astype(np.float32) + 0.5
    fx, fy = np.minimum(x, w - x), np.minimum(y, h - y)
    c = inset + radius
    run = margin - c
    arc = radius * np.pi / 2
    turn = np.arctan2(np.maximum(c - fx, 0), np.maximum(c - fy, 1e-6)) * radius
    s = np.where(fx > c, margin - fx, np.where(fy > c, run + arc + fy - c, run + turn))
    step = (2 * run + arc) / per_corner
    edge = np.where(fy < fx, x, y) - margin
    corner = (fx < margin) & (fy < margin)
    s, p = np.where(corner, s, edge), np.where(corner, step, period)
    t = np.mod(s, p)
    return np.clip(share * p / 2 - np.minimum(t, p - t) + 0.5, 0, 1)


def panel():
    shape = (192, 192)
    sdf = round_box(shape, 1, 10)
    col = ramp(rows(shape), "#28140d", "#1a0c08", "#140805")
    col = col * (1 + 0.05 * facets(shape, 201, 12, 5, -3) + 0.03 * noise(shape, 202, (60, 5)))[..., None]
    sheen = np.exp(-(((sdf - 4.2) / 1.6) ** 2)) * np.clip(-lit_side(sdf), 0, 1)
    col = mix(col, rgb("#a8683c"), 0.20 * sheen)
    body = rgba(col, np.clip(sdf + 0.5, 0, 1) * 0.78)
    return over(rgba(gold(shape, sdf, 203), band(sdf, 0, 2) * 0.45), body)


def panel_dashed():
    """Everything between the margins is flat, so the middle can tile and be cut at any length."""
    shape = (192, 192)
    sdf = round_box(shape, 1, 10)
    body = rgba(np.broadcast_to(rgb("#1a0c08"), (*shape, 3)), np.clip(sdf + 0.5, 0, 1) * 0.36)
    return over(rgba(gold(shape, sdf), band(sdf, 0, 2) * dashes(shape) * 0.45), body)


def button(tone, line, pressed, enamel):
    """Dark keyline, thin gold edge, then the glazed face. Pressed: sunk, lit from below the rim, gold dimmed."""
    shape = (128, 256)
    sdf = round_box(shape, 0.5, 12.5)
    face = sdf - 3.5
    y = rows(shape)
    t = y + 0.02 * noise(shape, 211, (90, 24))
    col = ramp(np.clip(t, 0, 1), *tone)
    strokes = 0.5 * facets(shape, 212, 9, 9, -2, 1.0) + 0.5 * noise(shape, 213, (110, 5))
    col = col * (1 + 0.028 * strokes)[..., None]
    up, down = np.clip(-lit_side(sdf), 0, 1), np.clip(lit_side(sdf), 0, 1)
    if pressed:
        sunk = np.exp(-np.clip(face, 0, None) / 7.0) * up
        col = col * (1 - 0.42 * sunk)[..., None]
        col = mix(col, rgb(enamel), 0.10 * np.exp(-(((face - 1.4) / 1.2) ** 2)) * down)
    else:
        gloss = 0.40 * np.exp(-(((face - 2.0) / 1.3) ** 2)) * up + 0.07 * (1 - smooth(0.10, 0.50, y))
        col = mix(col, rgb(enamel), gloss)
        col = col * (1 - 0.26 * np.exp(-np.clip(face, 0, None) / 5.0) * down)[..., None]
    out = rgba(col, np.clip(sdf - 1 + 0.5, 0, 1))
    trim = gold(shape, sdf, 214) * (0.72 if pressed else 1.0)
    out = over(rgba(trim, band(sdf, 1.5, 3.5) * line), out)
    key = rgba(np.broadcast_to(rgb("#1d0f0a"), (*shape, 3)), band(sdf, 0, 1.5) * 0.85)
    return over(key, out)


if __name__ == "__main__":
    out = sys.argv[1] if len(sys.argv) > 1 else UI
    save("wood_panel", panel(), out)
    save("wood_panel_dashed", panel_dashed(), out)
    burgundy = ("#9e2f43", "#8a263a", "#7a1f31", "#6b1828")
    save("button_burgundy", button(burgundy, 0.92, False, "#ffb79a"), out)
    save("button_burgundy_pressed", button(("#661828", "#6b1a2b", "#731e30"), 0.92, True, "#ffb79a"), out)
    lacquer = ("#2e1912", "#1f100b", "#190b08")
    save("button_dark", button(lacquer, 0.62, False, "#e9b98a"), out)
    save("button_dark_pressed", button(("#120705", "#150906", "#1b0d09"), 0.62, True, "#e9b98a"), out)

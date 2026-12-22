"""Nine-patch sampling that matches Godot's canvas shader, for previews and tests."""
import cv2
import numpy as np


def _axis(draw, tex, m0, m1, mode):
    p = np.arange(draw, dtype=np.float32) + 0.5
    src, dst = tex - m0 - m1, draw - m0 - m1
    q = p - m0
    if mode == "stretch":
        mid = q / max(dst, 1e-6) * src
    elif mode == "tile":
        mid = np.mod(q, src)
    else:  # tile_fit
        k = max(1.0, np.floor(dst / src + 0.5))
        mid = np.mod(q / max(dst, 1e-6) * k, 1.0) * src
    out = m0 + mid
    out = np.where(p < m0, p, out)
    return np.where(p >= draw - m1, tex - (draw - p), out)


def nine_slice(tex, size, margins, h="stretch", v="stretch"):
    """tex: RGBA uint8, size: (w, h), margins: (left, top, right, bottom)."""
    w, hgt = size
    left, top, right, bottom = margins
    mx = np.tile(_axis(w, tex.shape[1], left, right, h)[None], (hgt, 1)).astype(np.float32) - 0.5
    my = np.tile(_axis(hgt, tex.shape[0], top, bottom, v)[:, None], (1, w)).astype(np.float32) - 0.5
    return cv2.remap(tex, mx, my, cv2.INTER_LINEAR, borderMode=cv2.BORDER_REPLICATE)


def paste(canvas, img, x, y, tint=None, opacity=1.0):
    """Alpha-blend an RGBA uint8 image onto a float RGB canvas (0..255) in place."""
    h, w = img.shape[:2]
    x0, y0, x1, y1 = max(x, 0), max(y, 0), min(x + w, canvas.shape[1]), min(y + h, canvas.shape[0])
    if x1 <= x0 or y1 <= y0:
        return
    part = img[y0 - y : y1 - y, x0 - x : x1 - x].astype(np.float32)
    a = part[..., 3:] / 255 * opacity
    c = part[..., :3] if tint is None else part[..., :3] * np.asarray(tint, np.float32) / 255
    canvas[y0:y1, x0:x1] = canvas[y0:y1, x0:x1] * (1 - a) + c * a

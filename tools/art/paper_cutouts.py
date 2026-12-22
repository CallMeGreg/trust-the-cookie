"""Key the painted wax seal and foil corner off their flat backgrounds.

    python tools/art/paper_cutouts.py <folder with *_src.png> [output folder]
"""
import sys
from pathlib import Path

import cv2
import numpy as np
from PIL import Image
from paper_lib import UI, rgb, rgba, save, smooth
from scipy import ndimage as ndi

OUTLINE = rgb("#1d0f0a")
SIZE, MARGIN, PAD = 256, 6, 32


def key(path):
    """Color distance plus border-connected flood fill, 1 px choke, fringe pulled to the outline color."""
    img = np.asarray(Image.open(path).convert("RGB"), np.float32) / 255
    back = np.median(np.concatenate([img[:8].reshape(-1, 3), img[-8:].reshape(-1, 3)]), 0)
    dist = np.linalg.norm(img - back, axis=-1)
    labels, _ = ndi.label(dist < 0.55)
    rim = np.concatenate([labels[0], labels[-1], labels[:, 0], labels[:, -1]])
    ground = np.isin(labels, rim[rim > 0])
    solid = ndi.binary_fill_holes(~ground)
    parts, n = ndi.label(solid)
    solid = parts == 1 + np.argmax(ndi.sum_labels(solid, parts, np.arange(1, n + 1)))
    depth = ndi.distance_transform_edt(solid)
    alpha = np.clip(ndi.gaussian_filter(solid.astype(np.float32), 1.0) * 2 - 1, 0, 1) * (depth > 1)
    fringe = (1 - smooth(3.0, 6.0, depth))[..., None]
    img = img * (1 - fringe) + OUTLINE * fringe
    near = ndi.distance_transform_edt(depth <= 3, return_distances=False, return_indices=True)
    return rgba(img[near[0], near[1]], alpha)


def place(cut, anchor):
    """Trim, scale to 256 with a 6 px margin; anchor (0, 0) pins the object to the upper left margin."""
    ys, xs = np.where(cut[..., 3] > 0.02)
    y0, y1, x0, x1 = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1
    k = (SIZE - 2 * MARGIN) / max(y1 - y0, x1 - x0)
    w, h = (x1 - x0) * k, (y1 - y0) * k
    ox = MARGIN + (SIZE - 2 * MARGIN - w) * anchor[0]
    oy = MARGIN + (SIZE - 2 * MARGIN - h) * anchor[1]
    up = 4
    m = np.float32([[k * up, 0, (ox - x0 * k) * up], [0, k * up, (oy - y0 * k) * up]])
    big = (SIZE * up, SIZE * up)
    big = cv2.warpAffine(cut, m, big, flags=cv2.INTER_AREA, borderMode=cv2.BORDER_REPLICATE)
    out = cv2.resize(big, (SIZE, SIZE), interpolation=cv2.INTER_AREA)
    col = out[..., :3]
    out[..., :3] = np.clip(col + 0.35 * (col - ndi.gaussian_filter(col, (0.8, 0.8, 0))), 0, 1)
    return out


def shadow(img):
    """Blurred alpha at quarter scale on a canvas 32 px larger on every side, white RGB."""
    a = ndi.gaussian_filter(np.pad(img[..., 3], PAD), SIZE * 0.04)
    a = cv2.resize(a, None, fx=0.25, fy=0.25, interpolation=cv2.INTER_AREA)
    return rgba(np.ones((*a.shape, 3), np.float32), a)


if __name__ == "__main__":
    src = Path(sys.argv[1])
    out = sys.argv[2] if len(sys.argv) > 2 else UI
    for name, anchor in (("wax_seal", (0.5, 0.5)), ("foil_corner", (0.0, 0.0))):
        img = place(key(src / f"{name}_src.png"), anchor)
        save(name, img, out)
        save(f"{name}_shadow", shadow(img), out)

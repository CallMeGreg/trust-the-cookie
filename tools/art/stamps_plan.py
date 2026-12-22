"""Where every emblem comes from and what is adjusted by hand.

sheet: proof sheet name (prompts in art/PROVENANCE_stamps.md), cell: (column, row) in the 3x2 grid,
edit: hand correction applied to the cut-out, draw: emblem built here instead of cut from a sheet,
grow: thicken all ink by px at 256,
fill: longest side as a share of the canvas (0.86 unless a flat or heavy shape needs optical balancing).
"""
from pathlib import Path

import cv2
import numpy as np
from PIL import Image
from scipy import ndimage as ndi


def grid(mask):
    """Normalized x and y of every pixel, for edits given in shares of the emblem's own box."""
    h, w = mask.shape
    y, x = np.mgrid[0:h, 0:w]
    return x / w, y / h


def holes(mask):
    """Labels of white areas fully enclosed by ink."""
    labels, _ = ndi.label(~np.pad(mask, 1))
    labels[labels == labels[0, 0]] = 0
    return labels[1:-1, 1:-1]


def scaled(mask, k):
    h, w = mask.shape
    return cv2.resize(mask.astype(np.float32), (round(w * k), round(h * k)), interpolation=cv2.INTER_AREA) > 0.5


def spread(share):
    """Move the left and right halves apart so the gap survives at 26 px."""

    def edit(mask):
        w = mask.shape[1]
        gap = np.zeros((mask.shape[0], int(w * share)), bool)
        return np.hstack([mask[:, : w // 2], gap, mask[:, w // 2 :]])

    return edit


def one_flap(mask):
    """Envelope: keep only the upper flap lines and make the wax seal solid."""
    x, y = grid(mask)
    aspect = mask.shape[1] / mask.shape[0]
    r = np.hypot(x - 0.503, (y - 0.525) / aspect)
    return mask | ((y > 0.545) & (y < 0.985) & (r > 0.224)) | (r < 0.10)


def plain_windows(mask):
    """House: one white opening per window instead of four small panes."""
    x, _ = grid(mask)
    labels = holes(mask)
    out = mask.copy()
    for side in (x < 0.5, x >= 0.5):
        panes = np.isin(labels, np.unique(labels[side & (labels > 0)])).astype(np.uint8)
        hull = cv2.convexHull(cv2.findNonZero(panes))
        cut = np.zeros(mask.shape, np.uint8)
        cv2.fillPoly(cut, [hull], 1)
        out &= cut == 0
    return out


def solid_worm(mask):
    """Early bird: fill the segment lines of the worm."""
    x, _ = grid(mask)
    labels = holes(mask)
    ids = [i for i in np.unique(labels[labels > 0]) if x[labels == i].mean() > 0.85]
    return mask | np.isin(labels, ids)


def bigger_pea(mask):
    """Pea on a plate: 2.3 times larger so it survives at 26 px."""
    labels, n = ndi.label(mask)
    areas = ndi.sum_labels(mask, labels, np.arange(1, n + 1))
    pea = labels == 1 + int(np.argmin(areas))
    ys, xs = np.where(pea)
    big = scaled(pea[ys.min() : ys.max() + 1, xs.min() : xs.max() + 1], 2.3)
    out = mask & ~pea
    h, w = mask.shape
    top, left = int(h * 0.60 - big.shape[0] / 2), int(w * 0.555 - big.shape[1] / 2)
    out[top : top + big.shape[0], left : left + big.shape[1]] |= big
    return out


def thick_coins(mask):
    """Coin plant: swap the notched blossoms for round coins that show their edge, keeping stars and stems."""
    labels = holes(mask)
    stars = sorted(np.unique(labels[labels > 0]), key=lambda i: -(labels == i).sum())[:3]
    pad = int(mask.shape[1] * 0.06)
    out = np.pad(mask, pad)
    y, x = np.mgrid[0 : out.shape[0], 0 : out.shape[1]]
    for i in stars:
        star = np.pad(labels == i, pad)
        cy, cx = ndi.center_of_mass(star)
        filled = np.pad(mask, pad) | star
        dist, turn = np.hypot(x - cx, y - cy), np.arctan2(y - cy, x - cx)
        rays = np.linspace(-np.pi, np.pi, 180, endpoint=False)
        reach = np.arange(0, mask.shape[1] // 3)
        hit = filled[
            np.clip((cy + reach[:, None] * np.sin(rays)).astype(int), 0, out.shape[0] - 1),
            np.clip((cx + reach[:, None] * np.cos(rays)).astype(int), 0, out.shape[1] - 1),
        ]
        rim = np.where(hit.all(0), 0, np.argmin(hit, 0))
        r = np.median(rim[rim > 0])
        stem = np.interp(turn, rays, (rim == 0) | (rim > r * 1.25)) > 0.5
        out &= (dist > r * 1.25) | stem
        edge = np.hypot(x - cx - 0.27 * r, y - cy - 0.10 * r) < r
        out = (out | edge) & ~((dist >= r) & (dist < r * 1.10) & ~stem) | (dist < r)
        out &= ~star
    return out


def game_cookie():
    """The fortune cookie players crack: silhouette of art/sprites/cookie_common.png, cut in knife facets."""
    sprite = Path(__file__).resolve().parents[2] / "art" / "sprites" / "cookie_common.png"
    alpha = np.asarray(Image.open(sprite))[..., 3].astype(np.float32)
    big = np.pad(cv2.resize(alpha, None, fx=4, fy=4, interpolation=cv2.INTER_CUBIC) > 128, 8).astype(np.uint8)
    line = max(cv2.findContours(big, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_NONE)[0], key=cv2.contourArea)
    out = np.zeros(big.shape, np.uint8)
    cv2.fillPoly(out, [cv2.approxPolyDP(line, 9, True)], 1)
    ys, xs = np.where(out)
    return out[ys.min() : ys.max() + 1, xs.min() : xs.max() + 1] > 0


def cookie_pair():
    """Two identical cookies on a diagonal; the front one is set off by a white cut."""
    solid = game_cookie()
    h, w = solid.shape
    cuts = np.zeros((h, w), np.uint8)
    fold = [(0.455, 0.05), (0.535, 0.04), (0.60, 0.30), (0.60, 0.60), (0.545, 0.60), (0.535, 0.33)]
    light = [(0.13, 0.50), (0.20, 0.30), (0.35, 0.14), (0.30, 0.27), (0.21, 0.42)]
    for shape in (fold, light):
        cv2.fillPoly(cuts, [(np.array(shape) * (w, h)).round().astype(np.int32)], 1)
    carved = solid & (cuts == 0)
    gap = int(w * 0.05)
    pad = gap + 2
    k = cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (2 * gap + 1, 2 * gap + 1))
    halo = cv2.dilate(np.pad(solid, pad).astype(np.uint8), k) > 0
    dx, dy = int(w * 0.70), int(h * 0.66)
    out = np.zeros((h + dy + 2 * pad, w + dx + 2 * pad), bool)
    out[pad : pad + h, pad : pad + w] = carved
    out[dy:, dx:] &= ~halo
    out[dy + pad : dy + pad + h, dx + pad : dx + pad + w] |= carved
    return out


PLAN = {
    # common
    "c01": dict(sheet="s01", cell=(0, 0)),
    "c02": dict(sheet="s02", cell=(0, 0)),
    "c03": dict(sheet="s02", cell=(1, 0)),
    "c04": dict(sheet="s01", cell=(1, 0)),
    "c05": dict(sheet="s05", cell=(2, 1), fill=0.89),
    "c06": dict(sheet="s17", cell=(1, 1), edit=spread(0.03)),
    "c07": dict(sheet="s15", cell=(0, 1)),
    "c08": dict(sheet="s09", cell=(0, 0)),
    "c09": dict(sheet="s10", cell=(1, 1), fill=0.90),
    "c10": dict(sheet="s16", cell=(2, 0)),
    "c11": dict(sheet="s11", cell=(1, 0), grow=1.5),
    "c12": dict(sheet="s13", cell=(2, 0)),
    "c13": dict(sheet="s13", cell=(0, 1)),
    "c14": dict(sheet="s03", cell=(0, 1)),
    # rare
    "r01": dict(sheet="s16", cell=(1, 0), fill=0.89),
    "r02": dict(sheet="s13", cell=(1, 1)),
    "r03": dict(sheet="s13", cell=(2, 1)),
    "r04": dict(sheet="s09", cell=(2, 0), edit=bigger_pea),
    "r05": dict(sheet="s15", cell=(2, 0), fill=0.90),
    "r06": dict(sheet="s01", cell=(2, 1)),
    "r07": dict(sheet="s20", cell=(2, 0), grow=1.5),
    "r08": dict(sheet="s12", cell=(1, 0)),
    "r09": dict(sheet="s04", cell=(1, 1), edit=solid_worm, fill=0.90),
    "r10": dict(sheet="s16", cell=(0, 0), edit=thick_coins),
    "r11": dict(sheet="s05", cell=(0, 0)),
    "r12": dict(sheet="s08", cell=(2, 1), fill=0.84),
    # ancient
    "a01": dict(sheet="s13", cell=(0, 0)),
    "a02": dict(sheet="s14", cell=(0, 1)),
    "a03": dict(sheet="s05", cell=(0, 1)),
    "a04": dict(sheet="s10", cell=(0, 0)),
    "a05": dict(sheet="s11", cell=(2, 0)),
    "a06": dict(sheet="s10", cell=(1, 0), grow=1.0, fill=0.90),
    # curses
    "q_broken_mirror": dict(sheet="s18", cell=(2, 0)),
    "q_bad_karma": dict(sheet="s18", cell=(1, 1)),
    "q_fate_is_sealed": dict(sheet="s16", cell=(1, 1), edit=one_flap, fill=0.84),
    "q_house_divided": dict(sheet="s06", cell=(2, 1), edit=plain_windows),
    "q_friday_13": dict(sheet="s07", cell=(0, 0)),
    "q_mercury": dict(sheet="s15", cell=(1, 0), fill=0.90),
    "q_slow_kitchen": dict(sheet="s11", cell=(0, 1), grow=1.0, fill=0.90),
    "q_last_word": dict(sheet="s07", cell=(0, 1), fill=0.84),
    "q_empty_promises": dict(sheet="s07", cell=(1, 1), fill=0.90),
    "q_unlucky_stars": dict(sheet="s15", cell=(2, 1)),
    # special orders
    "o_extra_spicy": dict(sheet="s08", cell=(0, 0)),
    "o_double_up": dict(draw=cookie_pair),
    "o_86_it": dict(sheet="s12", cell=(2, 0)),
    "o_substitution": dict(sheet="s14", cell=(2, 0)),
}

"""Sprites that are assembled from paintings: the two To-Go Box layers, the crumb atlases, the tiny chili.

    python tools/art/build_parts.py <folder with the generated PNGs>
"""
import subprocess
import sys
from pathlib import Path

import cv2
import numpy as np
from scipy import ndimage as ndi

import sprite_lib as sl
from build_sprites import paint

BOX = dict(file="image-7726e6360b8f471f", width=720, tone=dict(hue=6, chroma=1.08, light=1.04), contour=4, thin=1)
# Read off the painting, relative to its content box. RIM is the top edge of the front wall and its folded flap;
# LEFT and RIGHT continue it through the dark contour between the side flaps and the wire hooks.
LEFT = [(110, 424), (140, 424), (150, 430), (165, 439)]
RIM = [(178, 447), (228, 447), (269, 417), (594, 414), (647, 441), (688, 441)]
RIGHT = [(697, 433), (710, 423), (720, 418), (760, 418)]
OPENING = [(187, 277), (637, 270), (689, 441), (176, 447)]
LABEL = (278, 508, 309, 253)  # calm part of the front wall, between its creases: x, y, width, height
SEAT = (424, 600, 420)  # a cookie's resting point and width inside the box
INK = np.array([0.20, 0.11, 0.065], np.float32)

CELL, COLS, ROWS = 128, 4, 3
CRUMBS, PAPER, FOIL = "image-01f3d3a0d1674438", "image-4bfa6c8610390f03", "image-abac4759b50425aa"
SIZES = [104, 98, 94, 88, 74, 66, 58, 52, 42, 34, 27, 21]  # long side of the piece in each cell
BISCUITS = [(CRUMBS, i) for i in (1, 3, 6, 5, 4, 7, 8, 9, 10, 11, 12, 14)]  # reading order in the painted sheet
SWAPS = {1: 0, 3: 1, 5: 3, 6: 4, 8: 6, 10: 8}  # atlas cell: scrap of wrapper that replaces the crumb

CHILI = """<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 96 96">
<g stroke="#1d0f0a" stroke-width="7" stroke-linejoin="round" stroke-linecap="round">
<path fill="none" stroke-width="19" d="M69 25C71 17 76 12 83 11"/>
<path fill="none" stroke="#8a8a3c" stroke-width="7" d="M69 25C71 17 76 12 83 11"/>
<path fill="#d3271c" d="M45 26C42 44 31 63 10 76C6 79 7 86 13 87C40 90 71 76 80 42C78 27 56 17 45 26Z"/>
</g>
<path fill="#8c1218" d="M14 83.500C38 84 63 73 74 47C72 73 44 90 14 83.500Z"/>
<path fill="none" stroke="#ffd9bf" stroke-width="6" stroke-linecap="round" d="M50 37C47 48 40 59 31 67"/>
<path fill="#76752f" stroke="#1d0f0a" stroke-width="5" stroke-linejoin="round" d="M42 28C46 18 58 13 68 17C78 21 85 31 82 45C76 44 72 40 69 35C62 38 55 36 52 29C49 31 45 31 42 28Z"/>
</svg>"""


def fill(shape, points, ss=4):
    """Anti-aliased polygon mask."""
    big = np.zeros((shape[0] * ss, shape[1] * ss), np.uint8)
    cv2.fillPoly(big, [np.round((np.asarray(points) + 0.5) * ss).astype(np.int32)], 255)
    return big.reshape(shape[0], ss, shape[1], ss).mean((1, 3)).astype(np.float32) / 255


def snap(lum, points, reach=7):
    """Turn a rough polyline into one point per column on the strongest dark-to-light step."""
    xs = np.arange(np.ceil(points[0, 0]), points[-1, 0]).astype(int)
    ys = np.interp(xs, *points.T).round().astype(int)
    rows = ys[:, None] + np.arange(-reach, reach + 1)
    rise = lum[rows + 2, xs[:, None]] - lum[rows - 2, xs[:, None]]
    best = rows[np.arange(len(xs)), rise.argmax(1)].astype(float)
    return np.column_stack([xs, ndi.gaussian_filter1d(ndi.median_filter(best, 11, mode="nearest"), 2.5, mode="nearest")])


def polish_wire(rgb, a):
    """Lighten the steel of the handle, so the thin wire still shows on dark mahogany."""
    disk = np.hypot(*np.mgrid[-9:10, -9:10]) <= 9
    wire = ndi.binary_dilation((a > 0.5) & ~ndi.binary_opening(a > 0.5, disk), iterations=1)
    wire[int(0.58 * len(a)):] = False
    steel = ndi.gaussian_filter((wire & (rgb @ sl.LUMA > 0.17)).astype(np.float32), 0.7)
    return sl.grade(rgb, light=1.55, chroma=0.9, weight=steel)


def build_box(raw):
    rgb, a, place = paint(raw, **BOX)
    rgb = polish_wire(rgb, a)
    h, w = a.shape
    origin = sl.bbox(sl.load(raw / f"{BOX['file']}.png")[1], 0.094)[:2]
    spot = lambda pts: place(np.asarray(pts, float).reshape(-1, 2) + origin)

    rim = snap(ndi.gaussian_filter(rgb @ sl.LUMA, 1), spot(RIM)) - (0, 3)
    base = spot([(760, 960), (110, 960)])
    outline = np.vstack([spot(LEFT), rim, spot(RIGHT), base])
    front = fill(a.shape, outline)
    line = np.zeros((h * 4, w * 4), np.uint8)
    cv2.polylines(line, [np.round((rim + (0.5, 2.3)) * 4).astype(np.int32)], False, 255, 16, cv2.LINE_AA)
    line = line.reshape(h, 4, w, 4).mean((1, 3)) / 255
    above = ndi.distance_transform_edt(front < 0.5)
    shade = 0.5 * np.clip(1 - above / 40, 0, 1) ** 1.7 * fill(a.shape, spot(OPENING))  # grounds whatever sits inside

    layers = {
        "box_back": (rgb, a * (1 - fill(a.shape, outline + (0, 16)))),  # runs on under the front: no seam
        "box_front": (rgb + (INK - rgb) * line[..., None], a * front + (1 - front) * shade),
    }
    low = np.where(a[-24:].max(0) > 0.5)[0]
    pivot = (low.mean() / w, np.where((a > 0.5).any(1))[0].max() / h)
    share = lambda pts: [round(float(v), 4) for v in (spot(pts) / (w, h)).ravel()]
    size = lambda dx, dy: [round(float(v), 4) for v in (np.subtract(spot([(dx, dy)]), spot([(0, 0)])) / (w, h)).ravel()]
    top, bottom = np.mean(OPENING[:2], 0), np.mean(OPENING[2:], 0)
    facts = {
        "opening": {"center": share((top + bottom) / 2), "width": size(482, 0)[0], "height": size(0, 170)[1]},
        "seat": {"cookie_pivot": share(SEAT[:2]), "cookie_width": size(SEAT[2], 0)[0]},
        "label_area": share(LABEL[:2]) + size(*LABEL[2:]),
    }
    entries = {name: sl.export(name, *layer, pivot, "rest", **facts) for name, layer in layers.items()}
    for name in layers:  # whichever layer the shadow is drawn for, it is that of the whole box
        sl.save_shadow(name, sl.shadow(a, sl.SHADOW_SIGMA * w))
    return entries


def cut_pieces(raw, file, per_row, tone):
    """Pieces of a painted sheet in reading order, with a contour that survives the small size."""
    rgb, a = sl.load(raw / f"{file}.png")
    a = sl.clean_matte(a, 60)
    rgb = sl.unify_darks(sl.grade(sl.bleed(rgb, a), **tone), a)
    labels, n = ndi.label(a > 0.3)
    spots = sorted(zip(ndi.center_of_mass(a, labels, range(1, n + 1)), range(1, n + 1)))
    rows = [spots[i:i + per_row] for i in range(0, n, per_row)]
    cut = []
    for _, i in (spot for row in rows for spot in sorted(row, key=lambda s: s[0][1])):
        only = np.where(ndi.binary_dilation(labels == i, iterations=2), a, 0)
        x0, y0, x1, y1 = sl.bbox(only)
        piece = np.pad(rgb[y0:y1, x0:x1], ((8, 8), (8, 8), (0, 0)), "edge"), np.pad(only[y0:y1, x0:x1], 8)
        cut.append(sl.contour(*piece, 3 if max(y1 - y0, x1 - x0) > 70 else 2, inset=3))
    return cut


def build_atlas(name, picks, sheets):
    rgb, a = np.zeros((ROWS * CELL, COLS * CELL, 3), np.float32), np.zeros((ROWS * CELL, COLS * CELL), np.float32)
    for cell, (sheet, i) in enumerate(picks):
        part, alpha = sheets[sheet][i]
        part, alpha = sl.resample(part, alpha, SIZES[cell] / (max(alpha.shape) - 10))
        cy, cx = ndi.center_of_mass(alpha)
        y, x = (round(CELL * (k + 0.5) - c) for k, c in zip(divmod(cell, COLS), (cy, cx)))
        rgb[y:y + len(alpha), x:x + alpha.shape[1]], a[y:y + len(alpha), x:x + alpha.shape[1]] = part, alpha
    cells = a.reshape(ROWS, CELL, COLS, CELL).swapaxes(1, 2)
    soft = np.stack([[ndi.gaussian_filter(c, sl.SHADOW_SIGMA * CELL) for c in row] for row in cells])
    soft = soft.swapaxes(1, 2).reshape(a.shape)
    entry = sl.export(name, rgb, a, (0.5, 0.5), "cell center", grid=[COLS, ROWS], cell=CELL)
    s = sl.SHADOW_SCALE
    soft = soft.reshape(a.shape[0] // s, s, a.shape[1] // s, s).mean((1, 3))
    sl.save_shadow(name, soft)
    return entry


def build_chili_small():
    png = subprocess.run(["rsvg-convert", "-w", "768"], input=CHILI.encode(), capture_output=True, check=True).stdout
    px = cv2.cvtColor(cv2.imdecode(np.frombuffer(png, np.uint8), cv2.IMREAD_UNCHANGED), cv2.COLOR_BGRA2RGBA) / 255.0
    rgb, a = px[..., :3].astype(np.float32), px[..., 3].astype(np.float32)
    x0, y0, x1, y1 = sl.bbox(a, 0.5)
    rgb, a, _ = sl.frame(*sl.resample(sl.bleed(rgb, a), a, (96 - 2 * sl.MARGIN - 1) / max(x1 - x0, y1 - y0)))
    return sl.export("chili_small", rgb, a, (0.5, 0.5), "center")


if __name__ == "__main__":
    raw = Path(sys.argv[1])
    entries = build_box(raw)
    sheets = {CRUMBS: cut_pieces(raw, CRUMBS, 4, dict(chroma=1.05)), PAPER: cut_pieces(raw, PAPER, 3, {}),
              FOIL: cut_pieces(raw, FOIL, 3, {})}
    print("pieces per sheet:", *(len(v) for v in sheets.values()))
    entries["crumbs"] = build_atlas("crumbs", BISCUITS, sheets)
    for name, scraps in (("crumbs_rare", PAPER), ("crumbs_ancient", FOIL)):
        mixed = [(scraps, SWAPS[c]) if c in SWAPS else pick for c, pick in enumerate(BISCUITS)]
        entries[name] = build_atlas(name, mixed, sheets)
    entries["chili_small"] = build_chili_small()
    sl.update_manifest(entries)
    for name, e in entries.items():
        print(name, e["size"], e["pivot"], {k: e[k] for k in ("opening", "seat", "label_area") if k in e and name == "box_back"})

#!/usr/bin/env python3
"""Prepare a title painting for what moves in it: paint the still steam over the cup out, and mask the places of the rain and the shimmer.

usage: scenes_title.py {portrait|landscape} PAINTING OUT.jpg MASK.png

The mask is half the size of the painting. Red is the glass of the window, without the seat in front of it; green is the
fortune in the cookie. Run it once on a fresh painting: steam that is gone cannot be found again.
"""
import sys

import cv2
import numpy as np
from PIL import Image, JpegImagePlugin
from scipy.ndimage import gaussian_filter, map_coordinates

# Outlines in pixels of the painting, clockwise. "left" and "right" are columns of bare wall beside the steam.
PLACES = {
    "portrait": {
        "glass": [(795, 640), (1206, 640), (1206, 1134), (942, 1126), (937, 1111), (932, 1089), (925, 1072), (910, 1057), (885, 1047), (838, 1041), (795, 1039)],
        "slip": [(491, 1658), (511, 1639), (526, 1614), (542, 1587), (568, 1559), (598, 1540), (637, 1522), (663, 1506), (690, 1482), (696, 1504), (704, 1540), (711, 1563),
                 (713, 1583), (684, 1598), (651, 1614), (625, 1630), (601, 1652), (583, 1679), (574, 1695), (557, 1716), (536, 1729), (524, 1738), (511, 1706), (500, 1679)],
        "steam": [(1000, 1344), (1009, 1323), (1027, 1297), (1064, 1267), (1084, 1250), (1076, 1237), (1058, 1228), (1054, 1198), (1047, 1169), (1054, 1148), (1099, 1146), (1120, 1148),
                  (1123, 1169), (1140, 1195), (1158, 1224), (1164, 1250), (1155, 1285), (1126, 1311), (1106, 1334), (1120, 1369), (1116, 1391), (1076, 1386), (1064, 1383), (1041, 1366)],
        "plate": [(866, 1328), (948, 1335), (1006, 1344), (1047, 1357), (1073, 1373), (1083, 1390), (1083, 1424), (866, 1424)],
        "left": (955, 1003), "right": (1164, 1203),
    },
    "landscape": {
        "glass": [(1121, 0), (1536, 0), (1536, 316), (1268, 300), (1262, 280), (1255, 263), (1240, 250), (1215, 244), (1165, 241), (1121, 239)],
        "slip": [(996, 693), (1012, 680), (1023, 665), (1039, 642), (1057, 626), (1076, 614), (1098, 605), (1118, 593), (1140, 574), (1146, 598), (1153, 624), (1157, 642),
                 (1132, 654), (1110, 666), (1092, 680), (1078, 693), (1066, 709), (1058, 720), (1046, 730), (1033, 739), (1022, 745), (1016, 726), (1008, 709)],
        "steam": [(1372, 479), (1374, 462), (1384, 448), (1405, 432), (1422, 420), (1426, 405), (1415, 385), (1398, 365), (1386, 342), (1387, 328), (1405, 325), (1435, 325),
                  (1440, 345), (1462, 371), (1485, 390), (1490, 410), (1484, 440), (1468, 456), (1454, 470), (1460, 495), (1458, 506), (1435, 503), (1422, 502), (1402, 503), (1388, 486)],
        "plate": [(1330, 472), (1355, 475), (1375, 479), (1392, 484), (1410, 492), (1424, 499), (1430, 506), (1430, 525), (1330, 525)],
        "left": (1288, 1368), "right": (1494, 1532),
    },
}
SLOPE = 0.05  # of the window sill


def filled(points, size):
    big = np.zeros((size[1] * 4, size[0] * 4), np.uint8)
    cv2.fillPoly(big, [np.round(np.float32(points) * 4).astype(np.int32)], 255)
    return cv2.resize(big, size, interpolation=cv2.INTER_AREA).astype(np.float32) / 255


def without_steam(img, place):
    """Row by row: the tones run from one side of the steam to the other along the sill, the brush strokes come from beside it."""
    h, w = img.shape[:2]
    steam = np.clip(cv2.dilate(filled(place["steam"], (w, h)), np.ones((5, 5))) * (1 - filled(place["plate"], (w, h))), 0, 1)
    tone = np.dstack([gaussian_filter(img[..., k], (0.8, 5)) for k in range(3)])
    strokes = img - np.dstack([gaussian_filter(img[..., k], (2.2, 7)) for k in range(3)])
    plate_top = min(y for _, y in place["plate"])
    out = img.copy()
    for y in np.unique(np.nonzero(steam > 0.02)[0]):
        xs = np.nonzero(steam[y] > 0.02)[0]
        a, b = xs.min() - 3, min(xs.max() + 3, w - 1)
        x = np.arange(a, b + 1)
        from_left = np.stack([map_coordinates(tone[..., k], [y - SLOPE * (x - a), np.full(x.shape, a - 3)], order=1) for k in range(3)], 1)
        from_right = np.stack([map_coordinates(tone[..., k], [y + SLOPE * (b - x), np.full(x.shape, min(b + 4, w - 1))], order=1) for k in range(3)], 1)
        k = ((x - a) / max(b - a, 1))[:, None]
        k = k * k * (3 - 2 * k)
        beside_plate = y > plate_top - 5
        if beside_plate:
            k = np.ones_like(k)
        lo, hi = place["right" if beside_plate else "left"]
        fold = (x - a) % (2 * (hi - lo))
        sx = hi - 1 - np.where(fold < hi - lo, fold, 2 * (hi - lo) - 1 - fold)
        sy = np.clip(np.round(y - SLOPE * (x - sx)).astype(int), 0, h - 1)
        out[y, a:b + 1] = from_left * (1 - k) + from_right * k + strokes[sy, sx]
    soft = gaussian_filter(steam, 1.1)[..., None]
    return img * (1 - soft) + out * soft


if __name__ == "__main__":
    place = PLACES[sys.argv[1]]
    source = Image.open(sys.argv[2])
    clean = without_steam(np.asarray(source.convert("RGB"), np.float32), place)
    # the tables of the original, so that everything else survives being saved again
    Image.fromarray(clean.clip(0, 255).round().astype(np.uint8)).save(
        sys.argv[3], qtables=source.quantization, subsampling=JpegImagePlugin.get_sampling(source), optimize=True)
    glass, slip = (gaussian_filter(filled(place[k], source.size), 1.2) for k in ("glass", "slip"))
    top = min(y for _, y in place["glass"])
    if top > 0:  # the upper end of this window is lost in the dark
        k = np.clip((np.arange(source.height) - top) / 150, 0, 1)[:, None]
        glass *= k * k * (3 - 2 * k)
    mask = np.dstack([glass, slip, np.zeros_like(slip)])
    half = cv2.resize(mask, (source.width // 2, source.height // 2), interpolation=cv2.INTER_AREA)
    Image.fromarray((half * 255).round().astype(np.uint8)).save(sys.argv[4], optimize=True)

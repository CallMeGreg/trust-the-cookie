"""Look at the emblems the way a player will: burgundy ink on ivory at 26, 40 and 120 px, and rank look-alikes.

    python tools/art/stamps_check.py --stamps game/assets/stamps --out <scratch dir>
"""
import argparse
from itertools import combinations
from pathlib import Path

import cv2
import numpy as np
from PIL import Image, ImageDraw, ImageFont
from scipy import ndimage as ndi

INK = np.array([0x7A, 0x1F, 0x33], np.float32)
PAPER = np.array([0xF7, 0xEC, 0xD2], np.float32)


def mip_resize(alpha, size):
    """Downsample as a GPU with mipmaps does: halve until just above the target, then filter linearly."""
    a = alpha.astype(np.float32)
    while a.shape[0] // 2 >= size:
        a = a.reshape(a.shape[0] // 2, 2, a.shape[1] // 2, 2).mean((1, 3))
    return cv2.resize(a, (size, size), interpolation=cv2.INTER_LINEAR)


def tint(alpha, ink=INK, paper=PAPER):
    a = alpha[..., None] / 255.0
    return (paper * (1 - a) + ink * a).round().astype(np.uint8)


def look_alikes(stamps, size=26, top=14):
    """Highest correlation between two emblems at the smallest size, allowing a 2 px shift."""
    small = {k: ndi.gaussian_filter(mip_resize(a, size), 0.6) for k, a in stamps.items()}
    rows = []
    for (ka, a), (kb, b) in combinations(small.items(), 2):
        best = -1.0
        za = (a - a.mean()) / a.std()
        for dy in range(-2, 3):
            for dx in range(-2, 3):
                s = ndi.shift(b, (dy, dx), order=0)
                best = max(best, float((za * (s - s.mean()) / s.std()).mean()))
        rows.append((best, ka, kb))
    return sorted(rows, reverse=True)[:top]


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--stamps", type=Path, required=True)
    ap.add_argument("--out", type=Path, required=True)
    ap.add_argument("--only", nargs="*")
    args = ap.parse_args()
    args.out.mkdir(parents=True, exist_ok=True)
    stamps = {
        p.stem: np.asarray(Image.open(p))[..., 3]
        for p in sorted(args.stamps.glob("*.png"))
        if not args.only or p.stem in args.only
    }
    font = ImageFont.load_default(12)
    cols = 8
    rows = -(-len(stamps) // cols)

    big = Image.new("RGB", (cols * 190, rows * 170), tuple(int(v) for v in PAPER))
    zoom = Image.new("RGB", (cols * 190, rows * 170), tuple(int(v) for v in PAPER))
    tiny = Image.new("RGB", (cols * 80, rows * 48), tuple(int(v) for v in PAPER))
    for i, (key, a) in enumerate(stamps.items()):
        x, y = i % cols, i // cols
        big.paste(Image.fromarray(tint(mip_resize(a, 120))), (x * 190 + 4, y * 170 + 8))
        big.paste(Image.fromarray(tint(mip_resize(a, 40))), (x * 190 + 130, y * 170 + 12))
        big.paste(Image.fromarray(tint(mip_resize(a, 26))), (x * 190 + 137, y * 170 + 74))
        ImageDraw.Draw(big).text((x * 190 + 8, y * 170 + 140), key, fill=(60, 30, 20), font=font)
        z = Image.fromarray(tint(mip_resize(a, 26))).resize((156, 156), Image.NEAREST)
        zoom.paste(z, (x * 190 + 16, y * 170 + 0))
        ImageDraw.Draw(zoom).text((x * 190 + 16, y * 170 + 156), key, fill=(60, 30, 20), font=font)
        tiny.paste(Image.fromarray(tint(mip_resize(a, 40))), (x * 80 + 2, y * 48 + 4))
        tiny.paste(Image.fromarray(tint(mip_resize(a, 26))), (x * 80 + 46, y * 48 + 11))
    big.save(args.out / "stamps_big.png")
    zoom.save(args.out / "stamps_26_zoom.png")
    tiny.save(args.out / "stamps_tiny.png")

    print("look-alikes at 26 px (correlation):")
    for score, a, b in look_alikes(stamps):
        print(f"  {score:.2f}  {a} / {b}")
    print("coverage and content box (share of canvas):")
    for key, a in stamps.items():
        ys, xs = np.where(a > 24)
        box = (np.ptp(xs) + 1) / a.shape[1], (np.ptp(ys) + 1) / a.shape[0]
        print(f"  {key:18s} ink {a.mean() / 255:.2f}  box {box[0]:.2f} x {box[1]:.2f}")


if __name__ == "__main__":
    main()

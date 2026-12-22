"""Lay every sprite out on the table at the size it has on a phone, to judge the set as a whole.

    python tools/art/contact_sheet.py <output.jpg>
"""
import json
import sys

from PIL import Image

import sprite_lib as sl

W, H = 2000, 2340
SPRITES = json.loads((sl.OUT / "manifest.json").read_text())["sprites"]


def sprite(name):
    return Image.open(sl.OUT / f"{name}.png").convert("RGBA")


def shadow(name, k):
    """Shadow tinted black at 45%, in the sprite's own rectangle."""
    w, h = SPRITES[name]["size"]
    soft = Image.open(sl.OUT / SPRITES[name]["shadow"]["file"]).getchannel("A").resize((round(w * k), round(h * k)), Image.BICUBIC)
    out = Image.new("RGBA", soft.size, (0, 0, 0, 255))
    out.putalpha(soft.point(lambda v: v * 0.45))
    return out


def put(sheet, name, x, y, width, turn=0, drop=0.035, with_shadow=True):
    """Draw with the sprite's canvas centre at (x, y); width is the canvas width on screen."""
    k = width / SPRITES[name]["size"][0]
    if with_shadow:
        soft = shadow(name, k).rotate(turn, Image.BICUBIC, expand=True)
        d = drop * max(SPRITES[name]["size"]) * k
        sheet.alpha_composite(soft, (round(x - soft.width / 2 + d), round(y - soft.height / 2 + d * 1.3)))
    im = sprite(name)
    im = im.resize((round(im.width * k), round(im.height * k)), Image.LANCZOS).rotate(turn, Image.BICUBIC, expand=True)
    sheet.alpha_composite(im, (round(x - im.width / 2), round(y - im.height / 2)))


def put_at(sheet, name, px, py, width, **options):
    """Draw with the sprite's pivot at (px, py)."""
    e = SPRITES[name]
    k = width / e["size"][0]
    put(sheet, name, px + (0.5 - e["pivot"][0]) * width, py + (0.5 - e["pivot"][1]) * e["size"][1] * k, width, **options)


def box(sheet, x, y, width, cookie=None):
    seat, (w, h) = SPRITES["box_back"]["seat"], SPRITES["box_back"]["size"]
    put(sheet, "box_back", x, y, width)
    if cookie:
        put_at(sheet, cookie, x + (seat["cookie_pivot"][0] - 0.5) * width, y + (seat["cookie_pivot"][1] - 0.5) * width * h / w,
               seat["cookie_width"] * width, with_shadow=False)
    put(sheet, "box_front", x, y, width, with_shadow=False)


def main(out):
    table = Image.open(sl.ROOT / "art/scenes/table_top.png").convert("RGBA").rotate(90, expand=True)
    sheet = table.resize((W, H), Image.LANCZOS)

    put(sheet, "plate", 590, 330, 1080, drop=0.02)
    for name, x in (("cookie_a", 290), ("cookie_b", 590), ("cookie_c", 890)):
        put_at(sheet, name, x, 400, 300)
    box(sheet, 1330, 330, 270)
    box(sheet, 1610, 330, 270, "cookie_d")
    box(sheet, 1860, 330, 200, "cookie_rare")

    for i, name in enumerate(("cookie_d", "cookie_rare", "cookie_ancient")):
        put(sheet, name, 200 + i * 340, 790, 300)
    for i, name in enumerate(("crumbs", "crumbs_rare", "crumbs_ancient")):
        put(sheet, name, 1260 + i * 260, 790, 240)

    for i, name in enumerate(("cookie_a", "cookie_b", "cookie_c", "cookie_d", "cookie_rare", "cookie_ancient")):
        x, y = 340 + (i % 3) * 660, 1100 + (i // 3) * 330
        for side, turn, dx in (("l", 35, -120), ("r", -35, 120)):
            pivot = SPRITES[f"{name}_{side}"]["pivot"]
            put(sheet, f"{name}_{side}", x + dx + (0.5 - pivot[0]) * 160, y, 300, turn=turn)

    charms = ("clover", "penny", "crystal", "thread", "cat", "horseshoe", "wishbone", "jade")
    for i, name in enumerate(charms):
        w, h = SPRITES[f"charm_{name}"]["size"]
        put(sheet, f"charm_{name}", 150 + i * 243, 1690, 150 * w / max(w, h))

    put(sheet, "bell", 200, 1930, 270)
    put(sheet, "mug", 480, 1950, 210)
    put(sheet, "sugar", 680, 1930, 100)
    put(sheet, "napkin", 900, 1960, 225)
    put(sheet, "pen", 1220, 1950, 340)
    put(sheet, "chili", 1510, 1940, 180)
    paper = Image.new("RGBA", (230, 130), (247, 236, 210, 255))
    for size, x in ((14, 24), (20, 58), (28, 102), (64, 168)):
        icon = sprite("chili_small").resize((size, size), Image.LANCZOS)
        paper.alpha_composite(icon, (x - size // 2, 65 - size // 2))
    sheet.alpha_composite(paper, (1700, 1880))
    put(sheet, "broken_cookie", 420, 2205, 520)
    put(sheet, "slip_curl", 1000, 2205, 340)

    sheet.convert("RGB").save(out, quality=92)


if __name__ == "__main__":
    main(sys.argv[1])

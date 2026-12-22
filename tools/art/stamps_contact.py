"""Contact sheet: every emblem on a slip at 26, 40 and 120 px, then every UI texture in use at 3x phone scale.

    python tools/art/stamps_contact.py <output.jpg>
"""
import sys
from pathlib import Path

import cv2
import numpy as np
from paper_nine import nine_slice, paste
from PIL import Image, ImageDraw, ImageFont
from stamps_check import mip_resize

ROOT = Path(__file__).resolve().parents[2]
ASSETS = ROOT / "game" / "assets"
BURGUNDY, INK, GOLD, IVORY, JADE = (122, 31, 51), (46, 24, 18), (243, 198, 105), (247, 236, 210), (31, 111, 88)
M48, M24 = (48,) * 4, (24,) * 4
WIDTH, TOP, HEIGHT = 2400, 1130, 3330


def tex(name):
    return np.asarray(Image.open(ASSETS / "ui" / f"{name}.png").convert("RGBA"))


def lato(size, weight="Regular"):
    return ImageFont.truetype(str(ASSETS / "fonts" / f"Lato-{weight}.ttf"), size)


def serif(size, weight=600):
    font = ImageFont.truetype(str(ASSETS / "fonts" / "SourceSerif4.ttf"), size)
    font.set_variation_by_axes([weight, min(60, max(8, size / 3))])
    return font


def table(w, h):
    wood = Image.open(ROOT / "art" / "scenes" / "table_top.png").convert("RGB")
    k = max(w / wood.width, h / wood.height)
    wood = wood.resize((round(wood.width * k) + 1, round(wood.height * k) + 1), Image.LANCZOS)
    return np.asarray(wood)[:h, :w].astype(np.float32).copy()


class Sheet:
    def __init__(self):
        self.px = np.concatenate([np.full((TOP, WIDTH, 3), (38, 20, 14), np.float32), table(WIDTH, HEIGHT - TOP)])
        self.words = []

    def text(self, x, y, s, font, fill, anchor="la", angle=0.0):
        self.words.append((x, y, s, font, fill, anchor, angle))

    def patch(self, name, x, y, w, h, m=M48, sx="stretch", sy="stretch", scale=1.0, shadow=0.0, drop=(5, 9)):
        if shadow:
            soft = nine_slice(tex("paper_shadow"), (w + 72, h + 72), (80,) * 4)
            paste(self.px, soft, x - 36 + drop[0], y - 36 + drop[1], tint=(12, 5, 3), opacity=shadow)
        img = nine_slice(tex(name), (round(w / scale), round(h / scale)), m, sx, sy)
        if scale != 1.0:
            img = cv2.resize(img, (w, h), interpolation=cv2.INTER_LINEAR)
        paste(self.px, img, x, y)

    def stamp(self, key, x, y, size, ink=BURGUNDY, opacity=0.95):
        a = mip_resize(np.asarray(Image.open(ASSETS / "stamps" / f"{key}.png"))[..., 3], size)
        img = np.full((size, size, 4), 255, np.uint8)
        img[..., 3] = a.round()
        paste(self.px, img, x, y, tint=ink, opacity=opacity)

    def sprite(self, name, x, y, size, shadow=0.6):
        wide = round(size * 320 / 256)
        soft = cv2.resize(tex(f"{name}_shadow"), (wide, wide), interpolation=cv2.INTER_LINEAR)
        d = (wide - size) // 2
        paste(self.px, soft, x - d + size // 40 + 2, y - d + size // 24 + 3, tint=(12, 5, 3), opacity=shadow)
        paste(self.px, cv2.resize(tex(name), (size, size), interpolation=cv2.INTER_AREA), x, y)

    def finish(self, path):
        im = Image.fromarray(self.px.clip(0, 255).round().astype(np.uint8))
        draw = ImageDraw.Draw(im)
        for x, y, s, font, fill, anchor, angle in self.words:
            if angle:
                layer = Image.new("RGBA", im.size)
                ImageDraw.Draw(layer).text((x, y), s, font=font, fill=fill, anchor=anchor)
                layer = layer.rotate(angle, Image.BICUBIC, center=(x, y))
                im.paste(layer, (0, 0), layer)
            else:
                draw.text((x, y), s, font=font, fill=fill, anchor=anchor)
        im.save(path, quality=93, subsampling=0)


def stamps(sheet):
    order = ("c", "r", "a", "q", "o")
    keys = sorted((p.stem for p in (ASSETS / "stamps").glob("*.png")), key=lambda k: (order.index(k[0]), k))
    for i, key in enumerate(keys):
        x, y = 24 + (i % 10) * 236, 24 + (i // 10) * 220
        band = {"r": "paper_slip_burgundy", "a": "paper_slip_gold", "c": "paper_slip_tan"}.get(key[0], "paper_slip")
        sheet.patch(band, x, y, 224, 200)
        sheet.stamp(key, x + 12, y + 38, 120)
        sheet.stamp(key, x + 156, y + 46, 40)
        sheet.stamp(key, x + 163, y + 112, 26)
        sheet.text(x + 14, y + 166, key, lato(19, "Bold"), INK)
    on_dark(sheet, 1448, TOP - 226)


def on_dark(sheet, x, y):
    """Emblems in light ink on the dark panel, as curses and special orders use them."""
    sheet.patch("wood_panel", x, y, 924, 200, M24, scale=1.5)
    keys = "o_extra_spicy o_double_up o_86_it o_substitution q_broken_mirror q_friday_13 q_last_word".split()
    for i, key in enumerate(keys):
        ink = GOLD if key[0] == "o" else (243, 196, 184)
        sheet.stamp(key, x + 26 + i * 126, y + 30, 100, ink)
        sheet.stamp(key, x + 56 + i * 126, y + 144, 40, ink)


def row_of_five(sheet, x, y):
    items = (
        ("tan", "c12", "Small steps", "+5 Pattern on\na run"),
        ("tan", "c08", "Lucky streak", "+1 Ticket\nper hit"),
        ("burgundy", "r01", "Good\ncompany", "+0.2× per\nlucky no."),
        ("gold", "a06", "The end is the\nbeginning", "Loose change\nscores best"),
    )
    for i, (kind, key, name, rule) in enumerate(items):
        sx = x + i * 196
        sheet.patch(f"paper_slip_{kind}", sx, y, 186, 226, shadow=0.8)
        sheet.stamp(key, sx + 124, y + 30, 54)
        sheet.text(sx + 12, y + (92 if "\n" not in name else 84), name, lato(25, "ExtraBold"), INK)
        sheet.text(sx + 12, y + 148, rule, lato(24), INK)
    sheet.patch("wood_panel_dashed", x + 784, y, 186, 226, M24, "tile", "tile", 1.5)
    sheet.text(x + 877, y + 113, "empty", lato(27), (200, 160, 120), "mm")


def cards(sheet, x, y):
    items = (
        ("burgundy", "r09", "The early bird", "If your first cookie is a hit, its Heat counts\nfour times."),
        ("gold", "a03", "Lightning strikes twice", "Your two leftmost fortunes count twice."),
        ("tan", "c02", "Every penny counts", "+8 Base per Wealth cookie."),
        ("plain", "q_house_divided", "A house divided", "Fortunes in slots 1, 3 and 5 sleep at Breakfast\nand Dinner."),
    )
    for i, (kind, key, name, rule) in enumerate(items):
        cy = y + i * 236
        sheet.patch("paper_slip" if kind == "plain" else f"paper_slip_{kind}", x, cy, 970, 210, shadow=0.8)
        sheet.stamp(key, x + 34, cy + 52, 120)
        sheet.text(x + 186, cy + 42, name, serif(54), BURGUNDY)
        sheet.text(x + 186, cy + 116, rule, lato(36), INK, "la")
    sheet.sprite("wax_seal", x + 848, y - 34, 132)
    sheet.sprite("foil_corner", x - 8, y + 228, 108)


def ticket(sheet, x, y):
    sheet.patch("ticket_paper", x, y, 970, 174, shadow=0.8)
    for i, (n, heat, hit) in enumerate(((7, 7, 1), (8, 5, 1), (9, 3, 0), (22, 4, 0), (23, 7, 0), (24, 6, 1))):
        cx = x + 104 + i * 152
        yy, xx = np.mgrid[0 : sheet.px.shape[0], cx - 50 : cx + 50]
        d = np.hypot(xx - cx + 0.5, yy - y - 64 + 0.5)
        a = np.clip(45 - d, 0, 1) * (1 if hit else np.clip(d - 39, 0, 1))
        part = sheet.px[:, cx - 50 : cx + 50]
        part[:] = part * (1 - a[..., None]) + np.array(JADE if hit else BURGUNDY) * a[..., None]
        sheet.text(cx, y + 64, str(n), lato(48, "Black"), IVORY if hit else BURGUNDY, "mm")
        sheet.text(cx, y + 130, f"Heat {heat}", lato(26, "Bold"), INK, "mm")


def check(sheet, x, y, w, h):

    sheet.patch("check_paper", x, y, w, h, shadow=0.85, drop=(8, 14))
    sheet.text(x + w // 2, y + 84, "Day 11 cleared", serif(66), INK, "mm")
    lines = (
        ("Breakfast", "4,547", 0),
        ("Lunch · Lucky Break", "202,464", 0),
        ("Total", "207,011", 1),
        ("Target", "100,000", 0),
        ("", "", 2),
        ("Day cleared", "$4", 0),
        ("Dinner not needed", "$1", 0),
        ("In your wallet", "$10", 1),
    )
    yy = y + 160
    for left, right, kind in lines:
        if kind == 2:
            yy += 26
            continue
        sheet.text(x + 60, yy, left, lato(40, "Bold" if kind else "Regular"), INK)
        sheet.text(x + w - 60, yy, right, lato(42, "Black" if kind else "Bold"), INK, "ra")
        a = np.array((196, 184, 160), np.float32)
        sheet.px[yy + 58 : yy + 60, x + 60 : x + w - 60] = a
        yy += 76
    hand = ImageFont.truetype(str(ASSETS / "fonts" / "Hand.ttf"), 51)
    sheet.text(x + 84, yy + 40, "Five for five. I saw that.", hand, (39, 51, 116), angle=1.8)
    sheet.text(x + 120, yy + 106, "Pie’s on me. Même heure demain?", hand, (39, 51, 116), angle=1.8)


def controls(sheet, x, y):
    items = (
        ("button_burgundy", 640, "Crack 23", "then keep 22 in the box", IVORY),
        ("button_dark", 310, "Box instead", "", IVORY),
        ("button_burgundy_pressed", 640, "Crack 23", "pressed", (226, 206, 184)),
        ("button_dark_pressed", 310, "Box instead", "pressed", (206, 186, 164)),
    )
    for i, (name, w, a, b, col) in enumerate(items):
        bx, by = x + (i % 2) * 660, y + (i // 2) * 160
        sheet.patch(name, bx, by, w, 138, M24, scale=1.5)
        sheet.text(bx + w // 2, by + (52 if b else 69), a, lato(42, "Bold"), col, "mm")
        sheet.text(bx + w // 2, by + 98, b, lato(30), col, "mm")
    y += 340
    for i, (a, b) in enumerate((("Up to", "3 meals"), ("Send-backs", "3"), ("To-Go Box", "carried"))):
        sheet.patch("wood_panel", x + i * 328, y, 314, 140, M24, scale=1.5)
        sheet.text(x + i * 328 + 26, y + 26, a, lato(32), (216, 186, 150))
        sheet.text(x + i * 328 + 26, y + 70, b, lato(42, "Bold"), IVORY)
    sheet.patch("wood_panel_dashed", x, y + 164, 970, 116, M24, "tile", "tile", 1.5)
    sheet.text(x + 485, y + 222, "Tap a cookie", lato(40, "Bold"), (190, 150, 112), "mm")


def swatches(sheet, x, y):
    def tile(name, i, note, size=360):
        img = np.asarray(Image.open(ASSETS / "ui" / f"{name}.png"))
        img = np.tile(img, (3, 3) + (1,) * (img.ndim - 2))
        img = np.roll(img, (170, 170), (0, 1))[:size, :size]
        sx = x + i * 392
        sheet.px[y : y + size, sx : sx + size] = img[..., None] if img.ndim == 2 else img
        sheet.text(sx, y + size + 10, f"{name}: {note}", lato(22), IVORY)

    tile("noise_paper", 0, "seam at 170 px")
    tile("noise_soft", 1, "seam at 170 px")
    tile("rain_streaks", 2, "seam at 170 px")
    tile("rain_drops", 3, "R height, G mask")
    gx = x + 4 * 392
    sheet.px[y : y + 360, gx : gx + 360] = (18, 9, 6)
    paste(sheet.px, cv2.resize(tex("glow_soft"), (360, 360)), gx, y, tint=(255, 190, 96), opacity=0.8)
    sheet.sprite("wax_seal", gx + 100, y + 100, 160)
    sheet.text(gx, y + 370, "glow_soft behind wax_seal", lato(22), IVORY)
    px = x + 5 * 392
    drops = np.asarray(Image.open(ASSETS / "ui" / "rain_drops.png")).astype(np.float32) / 255
    rain = np.asarray(Image.open(ASSETS / "ui" / "rain_streaks.png")).astype(np.float32) / 255
    scene = Image.open(ROOT / "art" / "scenes" / "diner_exterior.png").convert("RGB")
    scene = scene.resize((round(scene.width * 0.7), round(scene.height * 0.7)), Image.LANCZOS)
    back = np.asarray(scene.crop((330, 60, 330 + 512, 60 + 512))).astype(np.float32) * 0.9
    gy, gx2 = np.gradient(drops[..., 0])
    yy, xx = np.mgrid[0:512, 0:512].astype(np.float32)
    blurred = cv2.GaussianBlur(back, (0, 0), 5) + 70 * rain[..., None]
    bent = cv2.remap(back, xx - gx2 * 160, yy - gy * 160, cv2.INTER_LINEAR, borderMode=cv2.BORDER_REFLECT)
    shine = np.clip(-(gx2 * 0.6 + gy * 0.8) * -9, 0, 1)[..., None] * 70
    mask = drops[..., 1:2]
    look = blurred * (1 - mask) + (bent * 1.12 + shine) * mask
    sheet.px[y : y + 360, px : px + 340] = look[:360, :340]
    sheet.text(px, y + 370, "both rain maps on a window", lato(22), IVORY)


def main():
    sheet = Sheet()
    stamps(sheet)
    row_of_five(sheet, 60, TOP + 60)
    ticket(sheet, 60, TOP + 330)
    cards(sheet, 60, TOP + 560)
    check(sheet, 1130, TOP + 60, 1080, 960)
    controls(sheet, 1130, TOP + 1080)
    swatches(sheet, 34, TOP + 1770)
    sheet.finish(sys.argv[1])


if __name__ == "__main__":
    main()

"""Procedural pixel-art generator for The Jester's Zero Hour.

Membuat semua ilustrasi cutscene, portrait, background area, dan prop
secara prosedural (PIL + numpy) ke assets/art/ — bebas lisensi.
Gaya: pixel-art berlapis (silhouette + glow + ember + vignette).

Jalankan:  python tools/generate_art.py
"""
import os
import math
import random
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

W, H = 576, 324          # kanvas kerja (di-upscale 2x -> 1152x648)
OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "art")

# ── Palet ────────────────────────────────────────────────────────────────
C_VOID = (12, 9, 12)
C_ASH = (34, 28, 32)
C_SMOKE = (58, 48, 54)
C_RED_DARK = (60, 16, 18)
C_RED = (122, 28, 26)
C_RED_HOT = (196, 62, 36)
C_ORANGE = (236, 122, 48)
C_GOLD = (232, 184, 84)
C_PALE = (238, 224, 196)
C_JESTER_RED = (150, 34, 40)
C_JESTER_GREEN = (52, 112, 70)
C_JESTER_YELLOW = (214, 172, 64)
C_JOKER_WHITE = (238, 236, 232)


def ensure_dir():
    os.makedirs(OUT, exist_ok=True)


def new_canvas(w=W, h=H, top=C_VOID, bottom=C_RED_DARK):
    img = Image.new("RGB", (w, h), top)
    px = img.load()
    for y in range(h):
        t = y / max(1, h - 1)
        r = int(top[0] + (bottom[0] - top[0]) * t)
        g = int(top[1] + (bottom[1] - top[1]) * t)
        b = int(top[2] + (bottom[2] - top[2]) * t)
        for x in range(w):
            px[x, y] = (r, g, b)
    return img


def add_grain(img, amount=10, seed=1):
    rng = np.random.default_rng(seed)
    arr = np.asarray(img).astype(np.int16)
    noise = rng.integers(-amount, amount + 1, size=(arr.shape[0], arr.shape[1], 1))
    arr = np.clip(arr + noise, 0, 255).astype(np.uint8)
    return Image.fromarray(arr, "RGB")


def vignette(img, strength=0.55):
    w, h = img.size
    arr = np.asarray(img).astype(np.float32)
    yy, xx = np.mgrid[0:h, 0:w]
    nx = (xx - w / 2) / (w / 2)
    ny = (yy - h / 2) / (h / 2)
    d = np.clip(np.sqrt(nx * nx + ny * ny) / 1.25, 0, 1)
    mask = 1.0 - (d ** 2) * strength
    arr *= mask[:, :, None]
    return Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), "RGB")


def glow_layer(img, draw_fn, blur=8, alpha=140):
    """Gambar di layer terpisah, blur, lalu composite screen-like."""
    layer = Image.new("RGBA", img.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    draw_fn(d)
    layer = layer.filter(ImageFilter.GaussianBlur(blur))
    arr = np.asarray(img).astype(np.float32)
    larr = np.asarray(layer).astype(np.float32)
    a = (larr[:, :, 3:4] / 255.0) * (alpha / 255.0)
    arr = arr + larr[:, :, :3] * a
    return Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), "RGB")


def ridge(img, base_y, amp, color, seed, jag=0.45, step=6):
    """Silhouette gunung/puing bergerigi."""
    w, h = img.size
    rng = random.Random(seed)
    d = ImageDraw.Draw(img)
    pts = [(0, h)]
    y = base_y
    for x in range(0, w + step, step):
        y += rng.uniform(-amp * jag, amp * jag)
        if rng.random() < 0.18:
            y -= rng.uniform(0, amp)
        y = max(base_y - amp, min(base_y + amp * 0.4, y))
        pts.append((x, int(y)))
    pts.append((w, h))
    d.polygon(pts, fill=color)


def smoke_column(img, x, top_y, bottom_y, width, color, seed):
    rng = random.Random(seed)
    d = ImageDraw.Draw(img, "RGBA")
    y = bottom_y
    while y > top_y:
        t = (bottom_y - y) / max(1, bottom_y - top_y)
        cx = x + math.sin(y * 0.05 + seed) * (10 + 30 * t) + rng.uniform(-4, 4)
        r = width * (0.5 + t * 1.3) * rng.uniform(0.7, 1.2)
        a = int(110 * (1 - t) + 20)
        d.ellipse([cx - r, y - r * 0.8, cx + r, y + r * 0.8], fill=color + (a,))
        y -= r * 0.7


def embers(img, count, seed, y_min=0.25, y_max=1.0, color=C_ORANGE):
    rng = random.Random(seed)
    w, h = img.size
    layer = Image.new("RGBA", img.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    for _ in range(count):
        x = rng.randint(0, w - 1)
        y = rng.randint(int(h * y_min), int(h * y_max))
        s = rng.choice([1, 1, 1, 2, 2, 3])
        c = rng.choice([C_ORANGE, C_GOLD, C_RED_HOT])
        d.rectangle([x, y, x + s, y + s], fill=c + (rng.randint(140, 240),))
    layer = layer.filter(ImageFilter.GaussianBlur(0.7))
    img.paste(layer, (0, 0), layer)
    return img


def stars(img, count, seed, y_max=0.5):
    rng = random.Random(seed)
    w, h = img.size
    d = ImageDraw.Draw(img)
    for _ in range(count):
        x = rng.randint(0, w - 1)
        y = rng.randint(0, int(h * y_max))
        c = rng.randint(90, 190)
        d.point((x, y), fill=(c, c, c + 10))


def fire_glow(img, cx, cy, radius, color=(255, 140, 60), strength=1.0):
    def fn(d):
        for i in range(4):
            r = radius * (1 - i * 0.2)
            a = int(70 * strength * (i + 1) / 4)
            d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=color + (a,))
    return glow_layer(img, fn, blur=max(6, radius // 4), alpha=200)


def skyline(img, base_y, color, seed, max_h=46, min_h=10, width_range=(12, 34)):
    rng = random.Random(seed)
    w, h = img.size
    d = ImageDraw.Draw(img)
    x = -10
    while x < w + 10:
        bw = rng.randint(*width_range)
        bh = rng.randint(min_h, max_h)
        d.rectangle([x, base_y - bh, x + bw, base_y], fill=color)
        if rng.random() < 0.4:
            tw = rng.randint(4, 8)
            d.rectangle([x + bw // 2 - tw // 2, base_y - bh - rng.randint(8, 18), x + bw // 2 + tw // 2, base_y - bh], fill=color)
        # jendela bercahaya
        if rng.random() < 0.5:
            for _ in range(rng.randint(1, 3)):
                wx = x + rng.randint(2, max(3, bw - 3))
                wy = base_y - rng.randint(4, max(5, bh - 2))
                d.point((wx, wy), fill=(240, 150, 60))
        x += bw + rng.randint(0, 6)


def jester_figure(d, cx, foot_y, scale=1.0, color=C_ASH, hood_color=C_JESTER_RED, pose="stand"):
    """Silhouette Jester kecil dengan topi dua ujung dan bauble."""
    s = scale
    # badan
    d.polygon([(cx - 5 * s, foot_y), (cx - 4 * s, foot_y - 16 * s), (cx + 4 * s, foot_y - 16 * s), (cx + 5 * s, foot_y)], fill=color)
    # kepala
    d.ellipse([cx - 4 * s, foot_y - 24 * s, cx + 4 * s, foot_y - 16 * s], fill=color)
    # topi dua ujung
    d.polygon([(cx - 4 * s, foot_y - 22 * s), (cx - 10 * s, foot_y - 31 * s), (cx - 6 * s, foot_y - 27 * s), (cx - 1 * s, foot_y - 25 * s)], fill=hood_color)
    d.polygon([(cx + 4 * s, foot_y - 22 * s), (cx + 10 * s, foot_y - 31 * s), (cx + 6 * s, foot_y - 27 * s), (cx + 1 * s, foot_y - 25 * s)], fill=hood_color)
    # lonceng
    d.point((cx - 10 * s, foot_y - 32 * s), fill=C_GOLD)
    d.point((cx + 10 * s, foot_y - 32 * s), fill=C_GOLD)
    # bauble
    if pose == "stand":
        d.line([(cx + 6 * s, foot_y - 12 * s), (cx + 12 * s, foot_y - 2 * s)], fill=color, width=max(1, int(s)))
        d.ellipse([cx + 10 * s, foot_y - 6 * s, cx + 14 * s, foot_y - 2 * s], fill=color)


def tall_fool(d, cx, foot_y, s=1.0, body=C_ASH, hood=C_SMOKE):
    """Sosok The Fool tinggi berjubah dengan topi dua ujung."""
    d.polygon([(cx - 16 * s, foot_y), (cx - 11 * s, foot_y - 70 * s), (cx + 11 * s, foot_y - 70 * s), (cx + 16 * s, foot_y)], fill=body)
    d.ellipse([cx - 11 * s, foot_y - 92 * s, cx + 11 * s, foot_y - 68 * s], fill=hood)
    d.polygon([(cx - 11 * s, foot_y - 84 * s), (cx - 30 * s, foot_y - 112 * s), (cx - 18 * s, foot_y - 100 * s), (cx - 4 * s, foot_y - 92 * s)], fill=hood)
    d.polygon([(cx + 11 * s, foot_y - 84 * s), (cx + 30 * s, foot_y - 112 * s), (cx + 18 * s, foot_y - 100 * s), (cx + 4 * s, foot_y - 92 * s)], fill=hood)
    d.ellipse([cx - 31 * s, foot_y - 116 * s, cx - 27 * s, foot_y - 112 * s], fill=C_GOLD)
    d.ellipse([cx + 27 * s, foot_y - 116 * s, cx + 31 * s, foot_y - 112 * s], fill=C_GOLD)
    # tangan terulur
    d.line([(cx + 10 * s, foot_y - 56 * s), (cx + 34 * s, foot_y - 50 * s)], fill=hood, width=max(2, int(4 * s)))
    d.ellipse([cx + 32 * s, foot_y - 54 * s, cx + 40 * s, foot_y - 46 * s], fill=C_PALE)


def tarot_card(img, cx, cy, scale=1.0, glow=C_GOLD, symbol="0"):
    """Kartu tarot bercahaya dengan simbol (0 atau infinity)."""
    w = int(34 * scale)
    h = int(52 * scale)
    def gl(d):
        d.ellipse([cx - w, cy - h, cx + w, cy + h], fill=glow + (110,))
    img = glow_layer(img, gl, blur=max(6, int(10 * scale)), alpha=190)
    d = ImageDraw.Draw(img)
    d.rectangle([cx - w // 2, cy - h // 2, cx + w // 2, cy + h // 2], fill=C_PALE, outline=C_GOLD, width=max(1, int(2 * scale)))
    d.rectangle([cx - w // 2 + 3, cy - h // 2 + 3, cx + w // 2 - 3, cy + h // 2 - 3], outline=C_RED_DARK, width=1)
    if symbol == "inf":
        r = max(3, int(w * 0.22))
        d.ellipse([cx - r * 2, cy - r, cx, cy + r], outline=C_GOLD, width=max(1, int(2 * scale)))
        d.ellipse([cx, cy - r, cx + r * 2, cy + r], outline=C_GOLD, width=max(1, int(2 * scale)))
    else:
        d.text((cx - 3 * scale, cy - 5 * scale), "0", fill=C_RED_DARK)
    return img


def flame(d, x, y, s=1.0, seed=0):
    rng = random.Random(seed)
    for i in range(4):
        h = rng.uniform(10, 26) * s
        w = rng.uniform(4, 9) * s
        ox = rng.uniform(-5, 5) * s
        d.polygon([(x + ox - w, y), (x + ox, y - h), (x + ox + w, y)], fill=rng.choice([C_RED_HOT, C_ORANGE, C_GOLD]))


def finish(img, name, pixel_scale=2, grain=8, seed=1, vig=0.5):
    img = add_grain(img, grain, seed)
    img = vignette(img, vig)
    big = img.resize((img.size[0] * pixel_scale, img.size[1] * pixel_scale), Image.NEAREST)
    path = os.path.join(OUT, name + ".png")
    big.save(path)
    print("  ", name + ".png", big.size)


# ── CUTSCENE ART ─────────────────────────────────────────────────────────

def art_act1_burning():
    img = new_canvas(top=(30, 8, 12), bottom=(120, 30, 22))
    d = ImageDraw.Draw(img)
    # matahari merah
    img = fire_glow(img, W * 0.68, H * 0.30, 120, (255, 110, 50), 1.0)
    d = ImageDraw.Draw(img)
    d.ellipse([W * 0.68 - 34, H * 0.30 - 34, W * 0.68 + 34, H * 0.30 + 34], fill=(210, 70, 34))
    # gunung mayat & puing
    ridge(img, H * 0.62, 22, (44, 18, 20), 11, 0.5)
    ridge(img, H * 0.72, 16, (30, 13, 15), 12, 0.5)
    skyline(img, int(H * 0.74), (26, 11, 13), 13, max_h=40, min_h=8)
    # api kota
    d = ImageDraw.Draw(img)
    for fx in [W * 0.18, W * 0.30, W * 0.82, W * 0.90]:
        flame(d, fx, H * 0.74, 1.2, int(fx))
    img = fire_glow(img, W * 0.25, H * 0.68, 70, (255, 130, 50), 0.8)
    img = fire_glow(img, W * 0.86, H * 0.68, 70, (255, 130, 50), 0.8)
    # asap
    smoke_column(img, W * 0.24, H * 0.05, H * 0.72, 14, C_SMOKE, 3)
    smoke_column(img, W * 0.86, H * 0.02, H * 0.70, 16, C_SMOKE, 4)
    # puing kastil di kiri-depan
    d = ImageDraw.Draw(img)
    d.polygon([(0, H), (0, H * 0.55), (40, H * 0.60), (70, H * 0.70), (110, H * 0.72), (150, H * 0.86), (200, H)], fill=(20, 10, 12))
    d.rectangle([60, H * 0.46, 84, H * 0.70], fill=(20, 10, 12))
    d.rectangle([44, H * 0.43, 56, H * 0.48], fill=(20, 10, 12))
    d.rectangle([88, H * 0.43, 100, H * 0.48], fill=(20, 10, 12))
    # jester kecil di atas puing
    jester_figure(d, 96, int(H * 0.60), 1.35, (14, 8, 10), (90, 24, 28))
    img = embers(img, 90, 21)
    finish(img, "act1_burning", seed=1)


def art_fool_smoke():
    img = new_canvas(top=(26, 8, 12), bottom=(96, 26, 20))
    img = fire_glow(img, W * 0.5, H * 0.62, 150, (230, 100, 50), 0.8)
    ridge(img, H * 0.72, 14, (36, 15, 16), 31, 0.4)
    d = ImageDraw.Draw(img)
    # sosok asap tinggi di tengah
    layer = Image.new("RGBA", img.size, (0, 0, 0, 0))
    ld = ImageDraw.Draw(layer)
    tall_fool(ld, W * 0.5, int(H * 0.88), 1.9, (26, 20, 26, 235), (48, 38, 46, 240))
    layer = layer.filter(ImageFilter.GaussianBlur(1.2))
    img.paste(layer, (0, 0), layer)
    # mata bercahaya
    d = ImageDraw.Draw(img)
    for ex in (-7, 7):
        d.rectangle([W * 0.5 + ex * 1.9 - 2, H * 0.88 - 82 * 1.9, W * 0.5 + ex * 1.9 + 2, H * 0.88 - 82 * 1.9 + 3], fill=(240, 220, 170))
    # tangan terulur bercahaya
    img = glow_layer(img, lambda dd: dd.ellipse([W * 0.5 + 66, H * 0.88 - 100, W * 0.5 + 84, H * 0.88 - 82], fill=(255, 220, 160, 150)), blur=7, alpha=200)
    # api di depan
    d = ImageDraw.Draw(img)
    for fx in [W * 0.10, W * 0.20, W * 0.80, W * 0.92]:
        flame(d, fx, H * 0.92, 1.5, int(fx))
    img = embers(img, 80, 22, 0.1, 0.95)
    finish(img, "fool_smoke", seed=2)


def _face_unmasked(d, cx, cy, s=1.0, pale=C_JOKER_WHITE, grin=True):
    d.ellipse([cx - 30 * s, cy - 38 * s, cx + 30 * s, cy + 38 * s], fill=pale)
    # mata kosong
    d.ellipse([cx - 18 * s, cy - 12 * s, cx - 6 * s, cy + 2 * s], fill=(10, 6, 8))
    d.ellipse([cx + 6 * s, cy - 12 * s, cx + 18 * s, cy + 2 * s], fill=(10, 6, 8))
    if grin:
        # senyum lebar
        d.arc([cx - 24 * s, cy - 6 * s, cx + 24 * s, cy + 34 * s], start=15, end=165, fill=(120, 20, 20), width=max(2, int(3 * s)))
        d.arc([cx - 20 * s, cy + 2 * s, cx + 20 * s, cy + 30 * s], start=20, end=160, fill=(40, 8, 10), width=max(2, int(3 * s)))


def art_fool_unmasked():
    img = new_canvas(top=(30, 10, 12), bottom=(140, 44, 26))
    img = fire_glow(img, W * 0.5, H * 0.55, 170, (255, 120, 60), 0.9)
    ridge(img, H * 0.78, 12, (30, 12, 14), 41, 0.4)
    d = ImageDraw.Draw(img)
    # jester kiri (punggung, melihat cermin)
    layer = Image.new("RGBA", img.size, (0, 0, 0, 0))
    ld = ImageDraw.Draw(layer)
    jester_figure(ld, int(W * 0.30), int(H * 0.90), 2.6, (28, 18, 22, 245), (150, 34, 40, 245))
    img.paste(layer, (0, 0), layer)
    # The Fool kanan: jubah asap + wajah pucat terbuka
    layer2 = Image.new("RGBA", img.size, (0, 0, 0, 0))
    ld2 = ImageDraw.Draw(layer2)
    tall_fool(ld2, int(W * 0.68), int(H * 0.92), 2.2, (34, 26, 34, 245), (52, 40, 50, 245))
    img.paste(layer2, (0, 0), layer2)
    d = ImageDraw.Draw(img)
    _face_unmasked(d, int(W * 0.68), int(H * 0.92 - 92 * 2.2 + 4), 1.9)
    # topeng asap terangkat di tangan kiri sosok
    d.ellipse([int(W * 0.68) - 92, int(H * 0.92) - 186, int(W * 0.68) - 56, int(H * 0.92) - 146], fill=(70, 58, 66), outline=C_SMOKE)
    # api latar
    for fx in [W * 0.08, W * 0.48, W * 0.88]:
        flame(d, fx, H * 0.88, 1.4, int(fx) + 5)
    img = embers(img, 100, 23, 0.1, 0.95)
    finish(img, "fool_unmasked", seed=3)


def art_cliff_fool():
    img = new_canvas(top=(14, 10, 20), bottom=(70, 22, 26))
    stars(img, 60, 51, 0.35)
    # bulan sabit / planet redup
    img = fire_glow(img, W * 0.22, H * 0.24, 50, (200, 170, 150), 0.5)
    d = ImageDraw.Draw(img)
    d.ellipse([W * 0.22 - 16, H * 0.24 - 16, W * 0.22 + 16, H * 0.24 + 16], fill=(210, 190, 170))
    # dunia terbakar di kejauhan (kanan-belakang)
    ridge(img, H * 0.62, 14, (46, 20, 22), 61, 0.4)
    skyline(img, int(H * 0.66), (34, 14, 16), 62, max_h=26, min_h=6)
    d = ImageDraw.Draw(img)
    for fx in [W * 0.62, W * 0.72, W * 0.84]:
        flame(d, fx, H * 0.66, 1.0, int(fx))
    img = fire_glow(img, W * 0.74, H * 0.62, 80, (255, 120, 50), 0.7)
    smoke_column(img, W * 0.70, H * 0.18, H * 0.64, 12, C_SMOKE, 7)
    # tebing di kiri
    d = ImageDraw.Draw(img)
    d.polygon([(0, H), (0, H * 0.52), (W * 0.28, H * 0.56), (W * 0.40, H * 0.66), (W * 0.34, H * 0.78), (W * 0.16, H * 0.84), (W * 0.10, H)], fill=(16, 10, 14))
    d.polygon([(W * 0.10, H), (W * 0.16, H * 0.84), (W * 0.30, H * 0.80), (W * 0.34, H * 0.78), (W * 0.38, H)], fill=(24, 14, 18))
    # jester di tepi tebing, membelakangi
    jester_figure(d, int(W * 0.30), int(H * 0.60), 1.9, (12, 8, 12), (120, 28, 34))
    # jurang gelap di kanan-bawah
    d.polygon([(W * 0.34, H), (W * 0.40, H * 0.72), (W * 0.55, H * 0.66), (W, H * 0.70), (W, H)], fill=(8, 6, 10))
    # kartu The Fool melayang
    img = tarot_card(img, int(W * 0.40), int(H * 0.50), 1.2, C_GOLD, "0")
    img = embers(img, 60, 24, 0.2, 0.95)
    finish(img, "cliff_fool", seed=4)


def art_joker_form():
    img = new_canvas(top=(24, 6, 12), bottom=(150, 34, 30))
    # pusaran merah di langit
    for i in range(5):
        img = fire_glow(img, W * 0.5 + i * 8, H * 0.30, 170 - i * 20, (200, 50, 40), 0.5)
    d = ImageDraw.Draw(img)
    # pusaran: busur
    for r in range(30, 190, 18):
        d.arc([W * 0.5 - r, H * 0.32 - r * 0.6, W * 0.5 + r, H * 0.32 + r * 0.6], start=r * 2, end=r * 2 + 220, fill=(120, 22, 24), width=3)
    ridge(img, H * 0.86, 12, (30, 10, 12), 71, 0.4)
    # sosok Joker besar di tengah
    layer = Image.new("RGBA", img.size, (0, 0, 0, 0))
    ld = ImageDraw.Draw(layer)
    cx, foot = int(W * 0.5), int(H * 0.96)
    s = 3.0
    ld.polygon([(cx - 22 * s, foot), (cx - 14 * s, foot - 50 * s), (cx + 14 * s, foot - 50 * s), (cx + 22 * s, foot)], fill=(70, 24, 34, 250))
    # lengan terangkat
    ld.line([(cx - 14 * s, foot - 42 * s), (cx - 34 * s, foot - 74 * s)], fill=(70, 24, 34, 250), width=8)
    ld.line([(cx + 14 * s, foot - 42 * s), (cx + 34 * s, foot - 74 * s)], fill=(70, 24, 34, 250), width=8)
    # kepala putih + topi joker
    ld.ellipse([cx - 16 * s, foot - 82 * s, cx + 16 * s, foot - 50 * s], fill=(238, 236, 232, 255))
    ld.polygon([(cx - 16 * s, foot - 76 * s), (cx - 40 * s, foot - 104 * s), (cx - 22 * s, foot - 90 * s), (cx - 2 * s, foot - 80 * s)], fill=(150, 34, 40, 255))
    ld.polygon([(cx + 16 * s, foot - 76 * s), (cx + 40 * s, foot - 104 * s), (cx + 22 * s, foot - 90 * s), (cx + 2 * s, foot - 80 * s)], fill=(150, 34, 40, 255))
    img.paste(layer, (0, 0), layer)
    d = ImageDraw.Draw(img)
    _face_unmasked(d, cx, foot - 66 * s, 1.6)
    # partikel tersedot
    img = embers(img, 140, 25, 0.05, 0.95)
    finish(img, "joker_form", seed=5)


def art_ending_joker():
    img = new_canvas(top=(60, 10, 18), bottom=(20, 6, 10))
    # vortex di langit
    for i in range(4):
        img = fire_glow(img, W * 0.5, H * 0.34, 160 - i * 24, (210, 60, 44), 0.6)
    d = ImageDraw.Draw(img)
    for r in range(24, 170, 16):
        d.arc([W * 0.5 - r, H * 0.34 - r * 0.55, W * 0.5 + r, H * 0.34 + r * 0.55], start=r * 3, end=r * 3 + 200, fill=(140, 28, 28), width=3)
    # tanah runtuh di bawah
    d.polygon([(0, H), (0, H * 0.82), (W * 0.2, H * 0.86), (W * 0.5, H * 0.94), (W * 0.8, H * 0.86), (W, H * 0.82), (W, H)], fill=(12, 6, 10))
    # sosok Joker melayang di tengah
    layer = Image.new("RGBA", img.size, (0, 0, 0, 0))
    ld = ImageDraw.Draw(layer)
    cx, cy = int(W * 0.5), int(H * 0.50)
    s = 2.4
    ld.polygon([(cx - 16 * s, cy + 24 * s), (cx - 10 * s, cy - 20 * s), (cx + 10 * s, cy - 20 * s), (cx + 16 * s, cy + 24 * s)], fill=(74, 24, 34, 250))
    ld.line([(cx - 10 * s, cy - 14 * s), (cx - 30 * s, cy - 34 * s)], fill=(74, 24, 34, 250), width=7)
    ld.line([(cx + 10 * s, cy - 14 * s), (cx + 30 * s, cy - 34 * s)], fill=(74, 24, 34, 250), width=7)
    ld.ellipse([cx - 13 * s, cy - 46 * s, cx + 13 * s, cy - 20 * s], fill=(240, 238, 234, 255))
    img.paste(layer, (0, 0), layer)
    d = ImageDraw.Draw(img)
    _face_unmasked(d, cx, cy - 33 * s, 1.3)
    img = embers(img, 120, 26, 0.05, 0.9)
    finish(img, "ending_joker", seed=6)


def art_ending_jester():
    img = new_canvas(top=(34, 26, 40), bottom=(120, 70, 52))
    # cahaya keemasan dari balik asap
    img = fire_glow(img, W * 0.5, H * 0.42, 150, (255, 210, 140), 0.9)
    d = ImageDraw.Draw(img)
    # tebing atas (kiri)
    d.polygon([(0, 0), (W * 0.34, 0), (W * 0.40, H * 0.16), (W * 0.28, H * 0.22), (0, H * 0.26)], fill=(16, 12, 16))
    d.polygon([(W * 0.28, H * 0.22), (W * 0.34, H * 0.10), (W * 0.38, 0), (W * 0.44, 0), (W * 0.36, H * 0.20)], fill=(26, 18, 20))
    # sosok jester melayang di tengah
    layer = Image.new("RGBA", img.size, (0, 0, 0, 0))
    ld = ImageDraw.Draw(layer)
    cx, cy = int(W * 0.52), int(H * 0.52)
    s = 2.2
    ld.polygon([(cx - 10 * s, cy + 14 * s), (cx - 8 * s, cy - 14 * s), (cx + 8 * s, cy - 14 * s), (cx + 10 * s, cy + 14 * s)], fill=(60, 26, 30, 245))
    # lengan terbuka
    ld.line([(cx - 8 * s, cy - 10 * s), (cx - 22 * s, cy - 2 * s)], fill=(60, 26, 30, 245), width=6)
    ld.line([(cx + 8 * s, cy - 10 * s), (cx + 22 * s, cy - 2 * s)], fill=(60, 26, 30, 245), width=6)
    ld.ellipse([cx - 7 * s, cy - 28 * s, cx + 7 * s, cy - 14 * s], fill=(228, 208, 178, 250))
    # topi dua ujung
    ld.polygon([(cx - 7 * s, cy - 26 * s), (cx - 20 * s, cy - 38 * s), (cx - 10 * s, cy - 31 * s), (cx - 2 * s, cy - 28 * s)], fill=(150, 34, 40, 245))
    ld.polygon([(cx + 7 * s, cy - 26 * s), (cx + 20 * s, cy - 38 * s), (cx + 10 * s, cy - 31 * s), (cx + 2 * s, cy - 28 * s)], fill=(150, 34, 40, 245))
    img.paste(layer, (0, 0), layer)
    # awan & ember
    d = ImageDraw.Draw(img)
    for i in range(6):
        x = 60 + i * 95
        y = int(H * (0.72 + 0.05 * math.sin(i)))
        d.ellipse([x - 46, y - 14, x + 46, y + 14], fill=(92, 76, 72))
    img = embers(img, 70, 27, 0.1, 0.9)
    finish(img, "ending_jester", seed=7)


def art_ending_infinity():
    img = new_canvas(top=(20, 12, 16), bottom=(64, 24, 22))
    ridge(img, H * 0.80, 10, (22, 12, 14), 81, 0.4)
    # cahaya kartu
    img = fire_glow(img, W * 0.5, H * 0.56, 120, (240, 200, 110), 0.9)
    img = tarot_card(img, int(W * 0.5), int(H * 0.56), 2.6, C_GOLD, "inf")
    img = embers(img, 70, 28, 0.3, 0.95)
    finish(img, "ending_infinity", seed=8)


def art_act3_village():
    img = new_canvas(top=(40, 14, 22), bottom=(150, 50, 26))
    img = fire_glow(img, W * 0.30, H * 0.40, 100, (240, 110, 50), 0.9)
    d = ImageDraw.Draw(img)
    d.ellipse([W * 0.30 - 26, H * 0.40 - 26, W * 0.30 + 26, H * 0.40 + 26], fill=(220, 90, 40))
    ridge(img, H * 0.64, 12, (40, 18, 18), 91, 0.4)
    # rumah-rumah desa
    rng = random.Random(92)
    d = ImageDraw.Draw(img)
    for i in range(7):
        hx = 40 + i * 78 + rng.randint(-10, 10)
        hw = rng.randint(46, 70)
        hh = rng.randint(30, 52)
        base = int(H * 0.80)
        d.rectangle([hx, base - hh, hx + hw, base], fill=(30, 14, 14))
        d.polygon([(hx - 6, base - hh), (hx + hw // 2, base - hh - 22), (hx + hw + 6, base - hh)], fill=(40, 18, 16))
        if i in (1, 3, 5):
            flame(d, hx + hw // 2, base - hh - 8, 1.5, i)
    img = fire_glow(img, W * 0.24, H * 0.66, 90, (255, 130, 50), 0.8)
    img = fire_glow(img, W * 0.62, H * 0.66, 90, (255, 130, 50), 0.8)
    smoke_column(img, W * 0.26, H * 0.08, H * 0.66, 14, C_SMOKE, 9)
    smoke_column(img, W * 0.64, H * 0.10, H * 0.66, 14, C_SMOKE, 10)
    d = ImageDraw.Draw(img)
    d.rectangle([0, int(H * 0.80), W, H], fill=(22, 12, 12))
    # jalan
    d.polygon([(W * 0.46, H * 0.80), (W * 0.54, H * 0.80), (W * 0.70, H), (W * 0.30, H)], fill=(34, 20, 18))
    # penduduk lari
    for px in [W * 0.42, W * 0.47, W * 0.57]:
        d.rectangle([px - 3, H * 0.82, px + 3, H * 0.88], fill=(14, 8, 10))
        d.ellipse([px - 3, H * 0.80, px + 3, H * 0.83], fill=(14, 8, 10))
    img = embers(img, 90, 29)
    finish(img, "act3_village", seed=9)


def art_act3_room():
    img = new_canvas(top=(16, 12, 16), bottom=(40, 26, 24))
    d = ImageDraw.Draw(img)
    # jendela dengan langit merah
    d.rectangle([W * 0.58, H * 0.18, W * 0.78, H * 0.52], fill=(110, 32, 26), outline=(20, 14, 14), width=4)
    d.line([(W * 0.68, H * 0.18), (W * 0.68, H * 0.52)], fill=(20, 14, 14), width=4)
    d.line([(W * 0.58, H * 0.35), (W * 0.78, H * 0.35)], fill=(20, 14, 14), width=4)
    img = fire_glow(img, W * 0.68, H * 0.36, 70, (240, 100, 50), 0.7)
    d = ImageDraw.Draw(img)
    # meja + lilin
    d.rectangle([W * 0.12, H * 0.62, W * 0.40, H * 0.68], fill=(26, 16, 14))
    d.rectangle([W * 0.15, H * 0.68, W * 0.18, H * 0.88], fill=(26, 16, 14))
    d.rectangle([W * 0.34, H * 0.68, W * 0.37, H * 0.88], fill=(26, 16, 14))
    d.rectangle([W * 0.25, H * 0.54, W * 0.27, H * 0.62], fill=C_PALE)
    img = fire_glow(img, W * 0.26, H * 0.52, 34, (255, 210, 130), 0.9)
    d = ImageDraw.Draw(img)
    d.ellipse([W * 0.26 - 2, H * 0.52 - 4, W * 0.26 + 2, H * 0.52 + 1], fill=(255, 220, 140))
    # jester duduk di kursi dekat meja
    jester_figure(d, int(W * 0.22), int(H * 0.86), 2.0, (12, 8, 10), (110, 26, 32), "stand")
    d.rectangle([W * 0.18, H * 0.80, W * 0.28, H * 0.88], fill=(18, 12, 14))
    # lantai
    d.rectangle([0, int(H * 0.88), W, H], fill=(14, 10, 12))
    img = embers(img, 30, 30, 0.2, 0.8)
    finish(img, "act3_room", seed=10)


# ── PORTRAITS ────────────────────────────────────────────────────────────

def _portrait_base(bg_top, bg_bottom):
    img = new_canvas(96, 96, bg_top, bg_bottom)
    return img


def _portrait_finish(img, name):
    img = vignette(img, 0.45)
    big = img.resize((96 * 2, 96 * 2), Image.NEAREST)
    path = os.path.join(OUT, name + ".png")
    big.save(path)
    print("  ", name + ".png", big.size)


def portrait_jester():
    img = _portrait_base((44, 20, 22), (24, 12, 14))
    d = ImageDraw.Draw(img)
    # bahu + kostum
    d.polygon([(8, 96), (20, 70), (76, 70), (88, 96)], fill=(52, 100, 66))
    d.polygon([(44, 70), (58, 70), (70, 96), (44, 96)], fill=(150, 34, 40))
    # leher + kepala
    d.rectangle([42, 62, 54, 72], fill=(214, 190, 160))
    d.ellipse([28, 22, 68, 66], fill=(228, 206, 176))
    # topi jester dua ujung
    d.polygon([(28, 34), (10, 6), (26, 20), (42, 28)], fill=(150, 34, 40))
    d.polygon([(68, 34), (86, 6), (70, 20), (54, 28)], fill=(150, 34, 40))
    d.rectangle([28, 30, 68, 38], fill=(214, 172, 64))
    d.ellipse([6, 2, 12, 8], fill=C_GOLD)
    d.ellipse([84, 2, 90, 8], fill=C_GOLD)
    # mata & senyum lelah
    d.rectangle([38, 42, 43, 46], fill=(26, 16, 16))
    d.rectangle([53, 42, 58, 46], fill=(26, 16, 16))
    d.arc([38, 48, 58, 62], start=20, end=160, fill=(120, 44, 40), width=2)
    _portrait_finish(img, "portrait_jester")


def portrait_fool():
    img = _portrait_base((30, 22, 30), (14, 10, 14))
    d = ImageDraw.Draw(img)
    # jubah asap
    d.polygon([(6, 96), (20, 66), (76, 66), (90, 96)], fill=(48, 40, 48))
    # kepala asap gelap
    d.ellipse([26, 16, 70, 66], fill=(30, 24, 30))
    # topi dua ujung asap
    d.polygon([(28, 32), (8, 2), (26, 18), (44, 26)], fill=(58, 48, 56))
    d.polygon([(68, 32), (88, 2), (70, 18), (52, 26)], fill=(58, 48, 56))
    d.ellipse([5, 0, 11, 6], fill=C_GOLD)
    d.ellipse([85, 0, 91, 6], fill=C_GOLD)
    # mata bercahaya pucat
    d.rectangle([36, 38, 44, 42], fill=(244, 230, 200))
    d.rectangle([52, 38, 60, 42], fill=(244, 230, 200))
    # senyum tipis
    d.arc([38, 46, 58, 60], start=20, end=160, fill=(190, 170, 150), width=1)
    _portrait_finish(img, "portrait_fool")


def portrait_joker():
    img = _portrait_base((70, 16, 22), (24, 8, 12))
    d = ImageDraw.Draw(img)
    d.polygon([(4, 96), (18, 64), (78, 64), (92, 96)], fill=(84, 24, 34))
    # kepala putih
    d.ellipse([24, 14, 72, 68], fill=(240, 238, 234))
    # topi jester
    d.polygon([(26, 28), (6, 0), (26, 16), (44, 24)], fill=(150, 34, 40))
    d.polygon([(70, 28), (90, 0), (70, 16), (52, 24)], fill=(150, 34, 40))
    d.ellipse([3, -2, 9, 4], fill=C_GOLD)
    d.ellipse([87, -2, 93, 4], fill=C_GOLD)
    # mata kosong besar
    d.ellipse([34, 34, 44, 46], fill=(8, 4, 6))
    d.ellipse([52, 34, 62, 46], fill=(8, 4, 6))
    # senyum lebar melampaui batas
    d.arc([26, 38, 70, 72], start=10, end=170, fill=(120, 16, 20), width=4)
    d.arc([32, 46, 64, 68], start=20, end=160, fill=(30, 6, 8), width=3)
    _portrait_finish(img, "portrait_joker")


# ── AREA BACKGROUNDS & PROPS ─────────────────────────────────────────────

def _floor_and_walls(img, floor_y, wall_color, floor_color):
    d = ImageDraw.Draw(img)
    d.rectangle([0, int(H * floor_y), W, H], fill=floor_color)
    # garis lantai
    for i in range(6):
        y = int(H * floor_y) + 6 + i * 12
        d.line([(0, y), (W, y)], fill=tuple(max(0, c - 10) for c in floor_color), width=1)


def _arches(img, color, count=4, top=0.10, bottom=0.55):
    d = ImageDraw.Draw(img)
    for i in range(count):
        x = int(W * (i + 0.5) / count)
        rw = 42
        d.rectangle([x - rw, int(H * top), x + rw, int(H * bottom)], fill=color)
        d.ellipse([x - rw, int(H * top) - rw, x + rw, int(H * top) + rw], fill=color)


def _torch(d, x, y):
    d.rectangle([x - 3, y, x + 3, y + 16], fill=(60, 40, 30))
    flame(d, x, y - 2, 0.8, x)


def _shelf(img, x, y, w, h, rows=3):
    d = ImageDraw.Draw(img)
    d.rectangle([x, y, x + w, y + h], fill=(38, 24, 18))
    for r in range(rows):
        ry = y + 8 + r * (h // rows)
        d.line([(x + 4, ry), (x + w - 4, ry)], fill=(70, 46, 30), width=2)
        rng = random.Random(x + r)
        bx = x + 6
        while bx < x + w - 8:
            bw = rng.randint(3, 6)
            bh = rng.randint(10, h // rows - 14)
            col = rng.choice([(120, 34, 34), (40, 80, 60), (60, 60, 110), (150, 120, 50)])
            d.rectangle([bx, ry - bh, bx + bw, ry - 1], fill=col)
            bx += bw + 1


def area_halaman():
    img = new_canvas(top=(14, 14, 30), bottom=(30, 26, 40))
    stars(img, 70, 101, 0.45)
    img = fire_glow(img, W * 0.78, H * 0.20, 46, (220, 210, 190), 0.5)
    d = ImageDraw.Draw(img)
    d.ellipse([W * 0.78 - 14, H * 0.20 - 14, W * 0.78 + 14, H * 0.20 + 14], fill=(222, 214, 196))
    _arches(img, (22, 22, 36), 5, 0.10, 0.50)
    _floor_and_walls(img, 0.62, (22, 22, 36), (28, 26, 36))
    d = ImageDraw.Draw(img)
    # tembok batu
    for i in range(0, W, 28):
        d.line([(i, H * 0.62), (i, H)], fill=(20, 18, 28), width=1)
    # target latihan kayu
    d.rectangle([W * 0.55, H * 0.56, W * 0.65, H * 0.74], fill=(84, 60, 36))
    d.ellipse([W * 0.57, H * 0.48, W * 0.63, H * 0.56], fill=(96, 70, 44))
    d.line([(W * 0.60, H * 0.74), (W * 0.60, H * 0.80)], fill=(84, 60, 36), width=4)
    _torch(d, W * 0.16, H * 0.42)
    _torch(d, W * 0.84, H * 0.42)
    finish(img, "area_halaman", 2, 6, 11, 0.5)


def area_gudang():
    img = new_canvas(top=(30, 20, 16), bottom=(50, 32, 22))
    _floor_and_walls(img, 0.66, (44, 28, 20), (36, 24, 18))
    d = ImageDraw.Draw(img)
    # rak pedang
    for i in range(3):
        x = int(W * (0.14 + i * 0.28))
        d.rectangle([x, H * 0.30, x + 64, H * 0.68], fill=(58, 38, 24))
        for j in range(4):
            sx = x + 8 + j * 14
            d.line([(sx, H * 0.36), (sx, H * 0.62)], fill=(170, 170, 178), width=2)
            d.line([(sx - 4, H * 0.60), (sx + 4, H * 0.60)], fill=(200, 170, 80), width=2)
    # perisai
    d.ellipse([W * 0.44, H * 0.34, W * 0.56, H * 0.46], fill=(80, 60, 40), outline=(150, 120, 60), width=3)
    _torch(d, W * 0.06, H * 0.40)
    _torch(d, W * 0.94, H * 0.40)
    finish(img, "area_gudang", 2, 6, 12, 0.5)


def area_perpustakaan():
    img = new_canvas(top=(26, 20, 16), bottom=(48, 34, 22))
    d = ImageDraw.Draw(img)
    d.rectangle([0, 0, W, int(H * 0.68)], fill=(34, 24, 18))
    for i in range(5):
        _shelf(img, 16 + i * 112, int(H * 0.12), 96, int(H * 0.52), 3)
    _floor_and_walls(img, 0.68, (34, 24, 18), (44, 30, 20))
    # meja baca + peta
    d = ImageDraw.Draw(img)
    d.rectangle([W * 0.36, H * 0.62, W * 0.62, H * 0.68], fill=(78, 52, 30))
    d.rectangle([W * 0.40, H * 0.65, W * 0.58, H * 0.70], fill=(196, 172, 120))
    img = fire_glow(img, W * 0.50, H * 0.55, 40, (255, 210, 130), 0.7)
    d = ImageDraw.Draw(img)
    d.rectangle([W * 0.49, H * 0.56, W * 0.51, H * 0.62], fill=C_PALE)
    d.ellipse([W * 0.49, H * 0.53, W * 0.51, H * 0.56], fill=(255, 220, 140))
    finish(img, "area_perpustakaan", 2, 6, 13, 0.5)


def area_pasar():
    img = new_canvas(top=(70, 46, 40), bottom=(140, 84, 50))
    img = fire_glow(img, W * 0.5, H * 0.22, 80, (255, 190, 120), 0.6)
    d = ImageDraw.Draw(img)
    d.ellipse([W * 0.5 - 18, H * 0.22 - 18, W * 0.5 + 18, H * 0.22 + 18], fill=(250, 210, 150))
    # deretan kios dengan tenda
    cols = [(150, 40, 40), (40, 90, 70), (170, 130, 50), (60, 60, 120)]
    for i in range(4):
        x = 20 + i * 138
        d.rectangle([x, H * 0.52, x + 110, H * 0.80], fill=(58, 38, 26))
        d.polygon([(x - 8, H * 0.52), (x + 55, H * 0.40), (x + 118, H * 0.52)], fill=cols[i])
        d.rectangle([x + 10, H * 0.64, x + 100, H * 0.72], fill=(90, 62, 38))
        for k in range(3):
            d.rectangle([x + 20 + k * 28, H * 0.58, x + 36 + k * 28, H * 0.64], fill=(120, 90, 50))
    d.rectangle([0, int(H * 0.80), W, H], fill=(70, 50, 34))
    # kerumunan
    rng = random.Random(121)
    for i in range(14):
        px = rng.randint(20, W - 20)
        py = rng.randint(int(H * 0.78), int(H * 0.88))
        d.rectangle([px - 3, py - 14, px + 3, py], fill=(36, 24, 20))
        d.ellipse([px - 4, py - 20, px + 4, py - 12], fill=(48, 34, 28))
    finish(img, "area_pasar", 2, 6, 14, 0.5)


def area_kuil():
    img = new_canvas(top=(18, 14, 26), bottom=(40, 30, 44))
    _arches(img, (26, 20, 38), 5, 0.12, 0.52)
    _floor_and_walls(img, 0.64, (26, 20, 38), (32, 26, 42))
    img = fire_glow(img, W * 0.5, H * 0.50, 90, (180, 160, 240), 0.8)
    d = ImageDraw.Draw(img)
    # altar + 4 simbol arcana bercahaya
    d.rectangle([W * 0.36, H * 0.58, W * 0.64, H * 0.66], fill=(52, 42, 66))
    d.rectangle([W * 0.40, H * 0.50, W * 0.60, H * 0.58], fill=(70, 56, 88))
    for i, col in enumerate([(230, 190, 90), (150, 200, 240), (200, 90, 110), (230, 220, 180)]):
        cx = W * (0.42 + i * 0.053)
        d.ellipse([cx - 6, H * 0.44, cx + 6, H * 0.50], fill=col)
    # jendela kaca patri tinggi
    for i in range(3):
        x = int(W * (0.24 + i * 0.26))
        d.rectangle([x, H * 0.10, x + 22, H * 0.34], fill=(60, 40, 90), outline=(30, 22, 40), width=2)
        d.ellipse([x - 4, H * 0.06, x + 26, H * 0.16], fill=(60, 40, 90))
    finish(img, "area_kuil", 2, 6, 15, 0.55)


def area_alkemis():
    img = new_canvas(top=(22, 26, 24), bottom=(40, 44, 36))
    _floor_and_walls(img, 0.66, (30, 34, 30), (34, 38, 32))
    d = ImageDraw.Draw(img)
    # rak botol
    for r in range(3):
        y = int(H * (0.20 + r * 0.14))
        d.line([(20, y), (W - 20, y)], fill=(70, 60, 44), width=3)
        rng = random.Random(131 + r)
        for i in range(22):
            bx = 34 + i * 24 + rng.randint(-4, 4)
            bh = rng.randint(10, 20)
            col = rng.choice([(90, 200, 160), (160, 110, 220), (220, 180, 80), (220, 100, 100), (110, 170, 230)])
            d.rectangle([bx, y - bh, bx + 7, y - 1], fill=col)
            d.rectangle([bx + 2, y - bh - 4, bx + 5, y - bh], fill=col)
    # kawah mendidih
    img = fire_glow(img, W * 0.60, H * 0.62, 46, (120, 230, 170), 0.7)
    d = ImageDraw.Draw(img)
    d.ellipse([W * 0.52, H * 0.60, W * 0.68, H * 0.72], fill=(36, 32, 28))
    d.ellipse([W * 0.54, H * 0.61, W * 0.66, H * 0.68], fill=(70, 190, 140))
    for i in range(6):
        d.ellipse([W * 0.55 + i * 8, H * 0.58 - (i % 3) * 6, W * 0.55 + i * 8 + 5, H * 0.61 - (i % 3) * 6], fill=(150, 230, 190))
    finish(img, "area_alkemis", 2, 6, 16, 0.5)


def area_desa():
    img = new_canvas(top=(50, 26, 30), bottom=(120, 60, 40))
    img = fire_glow(img, W * 0.72, H * 0.26, 80, (240, 120, 60), 0.7)
    d = ImageDraw.Draw(img)
    d.ellipse([W * 0.72 - 16, H * 0.26 - 16, W * 0.72 + 16, H * 0.26 + 16], fill=(220, 110, 60))
    ridge(img, H * 0.60, 14, (50, 26, 24), 141, 0.4)
    # rumah desa
    d = ImageDraw.Draw(img)
    for i, hx in enumerate([30, 170, 330, 470]):
        hw, hh = 100, 58
        base = int(H * 0.74)
        d.rectangle([hx, base - hh, hx + hw, base], fill=(56, 34, 26))
        d.polygon([(hx - 8, base - hh), (hx + hw // 2, base - hh - 30), (hx + hw + 8, base - hh)], fill=(78, 44, 30))
        d.rectangle([hx + 34, base - 28, hx + 56, base], fill=(28, 16, 12))
        d.rectangle([hx + 14, base - hh + 14, hx + 32, base - hh + 30], fill=(240, 180, 90))
    d.rectangle([0, int(H * 0.74), W, H], fill=(66, 42, 28))
    d.polygon([(W * 0.44, H * 0.74), (W * 0.56, H * 0.74), (W * 0.74, H), (W * 0.26, H)], fill=(86, 58, 36))
    # sumur
    d.ellipse([W * 0.55, H * 0.74, W * 0.65, H * 0.80], fill=(90, 84, 78))
    d.rectangle([W * 0.57, H * 0.56, W * 0.63, H * 0.60], fill=(70, 50, 34))
    d.line([(W * 0.57, H * 0.60), (W * 0.57, H * 0.76)], fill=(70, 50, 34), width=3)
    d.line([(W * 0.63, H * 0.60), (W * 0.63, H * 0.76)], fill=(70, 50, 34), width=3)
    finish(img, "area_desa", 2, 6, 17, 0.5)


def area_judi():
    img = new_canvas(top=(18, 14, 22), bottom=(36, 26, 34))
    _floor_and_walls(img, 0.66, (28, 22, 30), (32, 24, 30))
    d = ImageDraw.Draw(img)
    # meja judi bundar
    d.ellipse([W * 0.36, H * 0.56, W * 0.64, H * 0.76], fill=(52, 34, 28))
    d.ellipse([W * 0.39, H * 0.58, W * 0.61, H * 0.72], fill=(96, 30, 34))
    # kartu & dadu di meja
    for i in range(4):
        d.rectangle([W * 0.43 + i * 16, H * 0.62 + (i % 2) * 6, W * 0.43 + i * 16 + 10, H * 0.62 + (i % 2) * 6 + 14], fill=C_PALE)
    # roda keberuntungan di dinding
    cx, cy, r = int(W * 0.24), int(H * 0.40), 54
    d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=(70, 50, 30))
    for i in range(8):
        a0 = math.radians(i * 45)
        a1 = math.radians((i + 1) * 45)
        col = [(150, 34, 40), (214, 172, 64), (40, 80, 60), (60, 60, 110)][i % 4]
        d.pieslice([cx - r + 6, cy - r + 6, cx + r - 6, cy + r - 6], math.degrees(a0), math.degrees(a1), fill=col)
    d.ellipse([cx - 8, cy - 8, cx + 8, cy + 8], fill=C_GOLD)
    # tangga ke kegelapan
    for i in range(6):
        d.rectangle([W * 0.80 + i * 6, H * 0.44 - i * 14, W * 0.92 + i * 6, H * 0.48 - i * 14], fill=(18, 14, 22))
    img = fire_glow(img, W * 0.24, H * 0.40, 70, (255, 190, 90), 0.5)
    _torch(d, W * 0.70, H * 0.34)
    finish(img, "area_judi", 2, 6, 18, 0.55)


# ── PROPS (sprite kecil 48x48, di-scale 1.4 di game) ─────────────────────

def prop(name, draw_fn):
    img = Image.new("RGBA", (48, 48), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    draw_fn(d)
    big = img.resize((96, 96), Image.NEAREST)
    path = os.path.join(OUT, name + ".png")
    big.save(path)
    print("  ", name + ".png")


def props():
    prop("prop_halaman", lambda d: (
        d.rectangle([20, 14, 28, 40], fill=(96, 68, 40)),
        d.ellipse([18, 8, 30, 20], fill=(110, 78, 46)),
        d.line([(24, 40), (24, 46)], fill=(96, 68, 40), width=3),
        d.line([(14, 22), (34, 22)], fill=(96, 68, 40), width=3),
    ))
    prop("prop_gudang", lambda d: (
        d.rectangle([10, 34, 38, 38], fill=(70, 46, 28)),
        d.line([(16, 34), (16, 8)], fill=(190, 190, 198), width=3),
        d.line([(24, 34), (24, 6)], fill=(190, 190, 198), width=3),
        d.line([(32, 34), (32, 10)], fill=(190, 190, 198), width=3),
        d.line([(12, 30), (20, 30)], fill=(210, 176, 84), width=2),
        d.line([(28, 30), (36, 30)], fill=(210, 176, 84), width=2),
    ))
    prop("prop_perpustakaan", lambda d: (
        d.rectangle([8, 8, 40, 40], fill=(66, 42, 26)),
        d.line([(8, 18), (40, 18)], fill=(110, 74, 44), width=2),
        d.line([(8, 29), (40, 29)], fill=(110, 74, 44), width=2),
        *[d.rectangle([12 + i * 6, 11 + (i % 2) * 11, 16 + i * 6, 18 + (i % 2) * 11], fill=(150, 40, 40)) for i in range(4)],
        *[d.rectangle([12 + i * 6, 22 + (i % 2) * 7, 16 + i * 6, 29 + (i % 2) * 7], fill=(50, 90, 110)) for i in range(4)],
    ))
    prop("prop_pasar", lambda d: (
        d.rectangle([10, 26, 38, 40], fill=(78, 52, 32)),
        d.polygon([(6, 26), (24, 12), (42, 26)], fill=(150, 40, 40)),
        d.rectangle([14, 20, 22, 26], fill=(190, 140, 70)),
        d.rectangle([26, 22, 34, 26], fill=(110, 170, 110)),
    ))
    prop("prop_kuil", lambda d: (
        d.rectangle([10, 32, 38, 40], fill=(56, 44, 70)),
        d.rectangle([14, 22, 34, 32], fill=(74, 58, 92)),
        d.ellipse([20, 8, 28, 18], fill=(240, 214, 130)),
        d.ellipse([16, 12, 20, 16], fill=(160, 200, 240)),
        d.ellipse([28, 12, 32, 16], fill=(220, 110, 120)),
    ))
    prop("prop_alkemis", lambda d: (
        d.ellipse([10, 22, 38, 40], fill=(40, 36, 30)),
        d.ellipse([13, 24, 35, 34], fill=(70, 190, 140)),
        d.rectangle([20, 14, 28, 24], fill=(70, 190, 140)),
        d.ellipse([18, 10, 30, 16], fill=(150, 230, 190)),
        d.rectangle([8, 38, 40, 42], fill=(24, 22, 18)),
    ))
    prop("prop_desa", lambda d: (
        d.ellipse([12, 30, 36, 40], fill=(96, 90, 82)),
        d.rectangle([14, 26, 34, 32], fill=(72, 68, 62)),
        d.line([(14, 10), (14, 28)], fill=(72, 50, 34), width=3),
        d.line([(34, 10), (34, 28)], fill=(72, 50, 34), width=3),
        d.rectangle([10, 6, 38, 10], fill=(80, 56, 36)),
    ))
    prop("prop_judi", lambda d: (
        d.ellipse([6, 20, 42, 44], fill=(52, 34, 28)),
        d.ellipse([10, 22, 38, 38], fill=(110, 34, 38)),
        d.rectangle([16, 26, 22, 32], fill=C_PALE),
        d.rectangle([26, 28, 32, 34], fill=C_PALE),
        d.rectangle([18, 6, 26, 14], fill=(220, 200, 160)),
        d.point((20, 8), fill=(20, 20, 20)),
        d.point((24, 12), fill=(20, 20, 20)),
    ))


def main():
    ensure_dir()
    print("Generating cutscene art...")
    art_act1_burning()
    art_fool_smoke()
    art_fool_unmasked()
    art_cliff_fool()
    art_joker_form()
    art_ending_joker()
    art_ending_jester()
    art_ending_infinity()
    art_act3_village()
    art_act3_room()
    print("Generating portraits...")
    portrait_jester()
    portrait_fool()
    portrait_joker()
    print("Generating area backgrounds...")
    area_halaman()
    area_gudang()
    area_perpustakaan()
    area_pasar()
    area_kuil()
    area_alkemis()
    area_desa()
    area_judi()
    print("Generating props...")
    props()
    print("Done.")


if __name__ == "__main__":
    main()

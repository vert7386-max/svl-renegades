"""Generate high-resolution procedural PBR textures & crisp Jiangnan calligraphy signage
for 《枕河灯巷 · 烟火夜市》 (Lantern Canal Snack Street).
Outputs to godot4/assets/textures/snackstreet/.
"""
import math
import os
import random
from PIL import Image, ImageDraw, ImageFont

OUT_DIR = r"C:\Users\verti\.gemini\antigravity\scratch\svl-project\godot4\assets\textures\snackstreet"
os.makedirs(OUT_DIR, exist_ok=True)

FONT_CANDIDATES = [
    r"C:\Users\verti\AppData\Local\Microsoft\Windows\Fonts\NotoSerifSC-VF.ttf",
    r"C:\Windows\Fonts\STZHONGS.TTF",
    r"C:\Windows\Fonts\msyhbd.ttc",
    r"C:\Windows\Fonts\msyh.ttc",
    r"C:\Windows\Fonts\simhei.ttf",
]


def load_font(size: int):
    for fp in FONT_CANDIDATES:
        if os.path.exists(fp):
            try:
                return ImageFont.truetype(fp, size)
            except Exception:
                pass
    return ImageFont.load_default()


def fbm_grid(w: int, h: int, seed: int, octaves=4, base_period=8):
    rng = random.Random(seed)
    acc = [[0.0] * w for _ in range(h)]
    amp = 1.0
    norm = 0.0
    for o in range(octaves):
        p = base_period * (2 ** o)
        grid = [[rng.random() for _ in range(p)] for _ in range(p)]
        for y in range(h):
            fy = (y / h) * p
            iy0 = int(fy) % p
            iy1 = (iy0 + 1) % p
            ty = fy - int(fy)
            sy = ty * ty * (3.0 - 2.0 * ty)
            row = acc[y]
            for x in range(w):
                fx = (x / w) * p
                ix0 = int(fx) % p
                ix1 = (ix0 + 1) % p
                tx = fx - int(fx)
                sx = tx * tx * (3.0 - 2.0 * tx)
                v00 = grid[iy0][ix0]
                v10 = grid[iy0][ix1]
                v01 = grid[iy1][ix0]
                v11 = grid[iy1][ix1]
                vx0 = v00 + (v10 - v00) * sx
                vx1 = v01 + (v11 - v01) * sx
                row[x] += (vx0 + (vx1 - vx0) * sy) * amp
        norm += amp
        amp *= 0.5
    return [[v / norm for v in row] for row in acc]


def height_to_normal(height_img: Image.Image, strength: float = 1.8) -> Image.Image:
    w, h = height_img.size
    px = height_img.load()
    out = Image.new("RGB", (w, h))
    opx = out.load()
    for y in range(h):
        ym = (y - 1) % h
        yp = (y + 1) % h
        for x in range(w):
            xm = (x - 1) % w
            xp = (x + 1) % w
            dx = (px[xp, y] - px[xm, y]) / 255.0 * strength
            dy = (px[x, yp] - px[x, ym]) / 255.0 * strength
            nx, ny, nz = -dx, -dy, 1.0
            ln = math.sqrt(nx * nx + ny * ny + nz * nz)
            opx[x, y] = (
                int((nx / ln * 0.5 + 0.5) * 255),
                int((ny / ln * 0.5 + 0.5) * 255),
                int((nz / ln * 0.5 + 0.5) * 255),
            )
    return out


def make_flagstone():
    """Worn Jiangnan bluestone street slabs (青石板) with damp mortar & puddles."""
    size = 512
    n = fbm_grid(size, size, 401, octaves=4, base_period=6)
    img = Image.new("RGB", (size, size))
    himg = Image.new("L", (size, size))
    rimg = Image.new("L", (size, size))
    px, hpx, rpx = img.load(), himg.load(), rimg.load()
    row_h = 64
    for y in range(size):
        row = y // row_h
        ry = y % row_h
        offset = (row * 96) % 128
        for x in range(size):
            slab_w = 128
            rx = (x + offset) % slab_w
            slab_id = (row * 7 + ((x + offset) // slab_w) * 13) % 11
            tone = (slab_id / 10.0 - 0.5) * 22.0
            nv = n[y][x]
            seam = ry < 3 or ry > row_h - 2 or rx < 3 or rx > slab_w - 2
            if seam:
                moss = 1.0 if nv > 0.56 else 0.0
                px[x, y] = (34 + int(moss * 10), 42 + int(moss * 18), 38)
                hpx[x, y] = 58
                rpx[x, y] = 228
            else:
                b = 84 + tone + nv * 32
                puddle = max(0.0, (0.46 - nv) * 2.2)
                px[x, y] = (int(b * 0.90), int(b * 0.95), int(b * 1.03))
                hpx[x, y] = int(162 + nv * 34)
                rpx[x, y] = int(max(36, 128 - puddle * 86 + (nv - 0.5) * 32))
    img.save(os.path.join(OUT_DIR, "flagstone_albedo.png"))
    height_to_normal(himg, 1.45).save(os.path.join(OUT_DIR, "flagstone_normal.png"))
    rimg.save(os.path.join(OUT_DIR, "flagstone_rough.png"))


def make_plaster():
    """Jiangnan aged whitewash wall plaster (粉墙) with subtle damp streaks near edges."""
    size = 512
    n = fbm_grid(size, size, 402, octaves=5, base_period=6)
    img = Image.new("RGB", (size, size))
    himg = Image.new("L", (size, size))
    rimg = Image.new("L", (size, size))
    px, hpx, rpx = img.load(), himg.load(), rimg.load()
    for y in range(size):
        yf = y / size
        damp = max(0.0, (yf - 0.72) / 0.28)
        for x in range(size):
            nv = n[y][x]
            streak = 0.5 + 0.5 * math.sin(x * 0.06 + nv * 4.2)
            dark = damp * (0.20 + 0.22 * streak)
            base = 224 + (nv - 0.5) * 26 - dark * 82
            px[x, y] = (int(base), int(base * 0.985), int(base * 0.935))
            hpx[x, y] = int(148 + nv * 38)
            rpx[x, y] = int(204 + nv * 28 - damp * 32)
    img.save(os.path.join(OUT_DIR, "plaster_albedo.png"))
    height_to_normal(himg, 0.85).save(os.path.join(OUT_DIR, "plaster_normal.png"))
    rimg.save(os.path.join(OUT_DIR, "plaster_rough.png"))


def make_roof_tile():
    """Ribbed dark charcoal clay roof tiles (黛瓦)."""
    size = 512
    n = fbm_grid(size, size, 403, octaves=4, base_period=8)
    img = Image.new("RGB", (size, size))
    himg = Image.new("L", (size, size))
    rimg = Image.new("L", (size, size))
    px, hpx, rpx = img.load(), himg.load(), rimg.load()
    for y in range(size):
        row = y // 48
        ry = y % 48
        overlap = 1.0 if ry < 5 else 0.0
        for x in range(size):
            rib = 0.5 + 0.5 * math.cos(x * TAU_OVER(32.0))
            nv = n[y][x]
            c = 38 + rib * 24 + nv * 16 - overlap * 16 + (row % 2) * 3
            px[x, y] = (int(c * 0.92), int(c * 0.98), int(c * 1.10))
            hpx[x, y] = int(95 + rib * 120 - overlap * 42)
            rpx[x, y] = int(145 - rib * 28 + nv * 35)
    img.save(os.path.join(OUT_DIR, "roof_tile_albedo.png"))
    height_to_normal(himg, 2.1).save(os.path.join(OUT_DIR, "roof_tile_normal.png"))
    rimg.save(os.path.join(OUT_DIR, "roof_tile_rough.png"))


def TAU_OVER(d: float) -> float:
    return (math.pi * 2.0) / d


def make_dark_wood():
    """Warm oiled dark elm/camphor wood for pillars, counters, stairs & balcony decks."""
    size = 512
    n = fbm_grid(size, size, 404, octaves=4, base_period=8)
    img = Image.new("RGB", (size, size))
    himg = Image.new("L", (size, size))
    rimg = Image.new("L", (size, size))
    px, hpx, rpx = img.load(), himg.load(), rimg.load()
    plank_h = 64
    for y in range(size):
        py = y % plank_h
        row = y // plank_h
        seam = py < 2
        for x in range(size):
            nv = n[y][x]
            grain = 0.5 + 0.5 * math.sin(y * 0.44 + nv * 10.5 + row * 2.1)
            end_s = ((x + row * 151) % 256) < 2
            if seam or end_s:
                px[x, y] = (24, 16, 12)
                hpx[x, y] = 72
                rpx[x, y] = 224
            else:
                v = 0.72 + 0.28 * grain + (nv - 0.5) * 0.14
                px[x, y] = (int(98 * v), int(58 * v), int(36 * v))
                hpx[x, y] = int(146 + grain * 34)
                rpx[x, y] = int(112 + (1.0 - grain) * 44)
    img.save(os.path.join(OUT_DIR, "dark_wood_albedo.png"))
    height_to_normal(himg, 1.0).save(os.path.join(OUT_DIR, "dark_wood_normal.png"))
    rimg.save(os.path.join(OUT_DIR, "dark_wood_rough.png"))


def make_canal_normal():
    """Seamless ripple normal texture for lantern-reflecting Jiangnan canal."""
    size = 512
    n = fbm_grid(size, size, 405, octaves=4, base_period=8)
    himg = Image.new("L", (size, size))
    hpx = himg.load()
    for y in range(size):
        for x in range(size):
            nv = n[y][x]
            rip = 0.5 + 0.28 * math.sin(y * TAU_OVER(64.0) + nv * 4.5) + 0.22 * math.sin(x * TAU_OVER(128.0) - y * TAU_OVER(64.0))
            hpx[x, y] = int(max(0, min(255, rip * 185 + nv * 65)))
    height_to_normal(himg, 1.65).save(os.path.join(OUT_DIR, "canal_normal.png"))


def draw_centered_text(draw, box, text, font, fill):
    bbox = draw.textbbox((0, 0), text, font=font)
    tw, th = bbox[2] - bbox[0], bbox[3] - bbox[1]
    x = box[0] + (box[2] - box[0] - tw) / 2 - bbox[0]
    y = box[1] + (box[3] - box[1] - th) / 2 - bbox[1]
    draw.text((x, y), text, font=font, fill=fill)


def make_plaque(fname, w, h, bg, border, title, subtitle, title_col, sub_col, vertical=False):
    img = Image.new("RGB", (w, h), bg)
    draw = ImageDraw.Draw(img)
    pad = max(10, min(w, h) // 18)
    draw.rectangle([pad, pad, w - pad, h - pad], outline=border, width=max(4, pad // 3))
    draw.rectangle([pad * 2, pad * 2, w - pad * 2, h - pad * 2], outline=border, width=2)
    if vertical:
        f_main = load_font(int(w * 0.44))
        chars = list(title)
        step = (h - pad * 6) / max(len(chars), 1)
        for i, ch in enumerate(chars):
            cy0 = pad * 3 + i * step
            draw_centered_text(draw, (0, cy0, w, cy0 + step), ch, f_main, title_col)
        if subtitle:
            f_sub = load_font(int(w * 0.14))
            draw_centered_text(draw, (0, h - pad * 4.5, w, h - pad * 2), subtitle, f_sub, sub_col)
    else:
        f_main = load_font(int(h * 0.44))
        f_sub = load_font(int(h * 0.17))
        if subtitle:
            draw_centered_text(draw, (0, pad, w, int(h * 0.66)), title, f_main, title_col)
            draw_centered_text(draw, (0, int(h * 0.64), w, h - pad), subtitle, f_sub, sub_col)
        else:
            draw_centered_text(draw, (0, pad, w, h - pad), title, f_main, title_col)
    img.save(os.path.join(OUT_DIR, fname))


def make_dessert_menu():
    w, h = 512, 680
    img = Image.new("RGB", (w, h), (234, 224, 202))
    draw = ImageDraw.Draw(img)
    draw.rectangle([18, 18, w - 18, h - 18], outline=(98, 48, 32), width=6)
    draw.rectangle([30, 30, w - 30, h - 30], outline=(168, 126, 58), width=2)
    f_hdr = load_font(56)
    f_item = load_font(38)
    f_sub = load_font(22)
    draw_centered_text(draw, (30, 48, w - 30, 148), "枕河糖水 · 水牌", f_hdr, (72, 28, 20))
    draw.line([64, 152, w - 64, 152], fill=(156, 114, 52), width=3)
    items = [
        ("一  杨枝甘露", "鲜芒西柚 · 冰爽椰香"),
        ("二  桂花酒酿圆子", "手工小圆子 · 暖胃清甜"),
        ("三  陈皮红豆沙", "慢熬沙软 · 老陈皮香"),
        ("四  冰镇杏仁豆腐", "嫩滑清凉 · 糖桂花蜜"),
    ]
    for i, (t, s) in enumerate(items):
        y0 = 186 + i * 112
        draw_centered_text(draw, (36, y0, w - 36, y0 + 52), t, f_item, (42, 32, 24))
        draw_centered_text(draw, (36, y0 + 54, w - 36, y0 + 88), s, f_sub, (116, 86, 58))
        if i < 3:
            draw.line([96, y0 + 100, w - 96, y0 + 100], fill=(192, 172, 140), width=1)
    img.save(os.path.join(OUT_DIR, "menu_dessert.png"))


def make_ink_scroll():
    """Delicate Jiangnan lantern-canal ink wash scroll painting for interior wall."""
    w, h = 512, 680
    img = Image.new("RGB", (w, h), (228, 222, 208))
    draw = ImageDraw.Draw(img)
    # Soft dusk mist bands
    for y in range(h):
        yf = y / h
        c = int(226 - yf * 36)
        draw.line([0, y, w, y], fill=(c, c - 4, c - 14))
    # Distant misty hills
    draw.polygon([(0, 320), (95, 220), (210, 285), (340, 195), (465, 260), (512, 240), (512, 390), (0, 390)], fill=(142, 148, 152))
    draw.polygon([(0, 370), (130, 290), (270, 340), (410, 275), (512, 320), (512, 430), (0, 430)], fill=(92, 98, 102))
    # Arched stone bridge silhouette
    draw.rectangle([40, 388, 472, 435], fill=(56, 58, 60))
    draw.pieslice([175, 360, 337, 488], 180, 360, fill=(204, 202, 194))
    # Canal water ripples & glowing red lantern dot
    for y in range(440, 620, 14):
        ln = 40 + (y - 440) // 2
        draw.line([256 - ln, y, 256 + ln, y], fill=(122, 126, 128), width=2)
    draw.ellipse([240, 312, 272, 348], fill=(192, 54, 42))
    draw.ellipse([246, 468, 266, 492], fill=(214, 118, 92))
    # Silk scroll frame
    draw.rectangle([16, 16, w - 16, h - 16], outline=(82, 62, 42), width=8)
    f_sig = load_font(34)
    draw_centered_text(draw, (32, 60, 120, 220), "夜\n泊\n灯\n巷", f_sig, (46, 36, 30))
    draw.rectangle([52, 232, 92, 272], fill=(176, 42, 34))
    img.save(os.path.join(OUT_DIR, "poster_ink.png"))


def main():
    make_flagstone()
    make_plaster()
    make_roof_tile()
    make_dark_wood()
    make_canal_normal()
    make_plaque("sign_paifang.png", 1024, 280, (28, 22, 20), (206, 168, 86), "枕河灯巷", "水巷烟火 · 夜市老街", (236, 198, 108), (196, 168, 118))
    make_plaque("sign_skewer.png", 768, 240, (124, 28, 22), (222, 182, 96), "炭火烤串", "现串现烤 · 烟火炙味", (246, 226, 178), (228, 188, 134))
    make_plaque("sign_tea.png", 768, 240, (26, 52, 68), (208, 188, 146), "手作茶铺", "手打鲜柠 · 黑糖厚乳", (238, 232, 212), (186, 204, 212))
    make_plaque("sign_noodle.png", 768, 240, (34, 26, 20), (208, 152, 68), "老街汤面", "热气砂锅 · 现煮高汤", (242, 208, 124), (202, 172, 128))
    make_plaque("sign_cart.png", 768, 240, (136, 36, 28), (236, 198, 112), "糖葫芦 · 小丸子", "街头现制 · 边走边吃", (252, 236, 196), (236, 204, 158))
    make_plaque("sign_dessert.png", 896, 256, (30, 56, 52), (212, 184, 108), "枕河糖水铺", "古法慢熬 · 入座细品", (240, 226, 176), (188, 212, 198))
    make_plaque("banner_skewer.png", 256, 512, (148, 32, 24), (232, 192, 104), "炙烤", "炭火", (248, 232, 186), (238, 208, 146), vertical=True)
    make_plaque("banner_tea.png", 256, 512, (32, 68, 86), (216, 206, 172), "茗茶", "鲜果", (244, 238, 224), (196, 216, 220), vertical=True)
    make_plaque("banner_noodle.png", 256, 512, (162, 108, 34), (58, 34, 16), "汤面", "砂锅", (40, 22, 12), (76, 44, 18), vertical=True)
    make_dessert_menu()
    make_ink_scroll()
    print("Generated textures & signage in", OUT_DIR)


if __name__ == "__main__":
    main()

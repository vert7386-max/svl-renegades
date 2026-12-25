"""Generate high-resolution procedural PBR textures & crisp Chinese signage
for 《渊蓝温室 · 潮汐穹顶》 (Abyssal Conservatory & Tidal Café).
Outputs to godot4/assets/textures/abyss/.
"""
import math
import os
import random
from PIL import Image, ImageDraw, ImageFilter, ImageFont

OUT_DIR = r"C:\Users\verti\.gemini\antigravity\scratch\svl-project\godot4\assets\textures\abyss"
os.makedirs(OUT_DIR, exist_ok=True)

FONT_CANDIDATES = [
    r"C:\Users\verti\AppData\Local\Microsoft\Windows\Fonts\NotoSerifSC-VF.ttf",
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


def height_to_normal(height_img: Image.Image, strength: float = 2.0) -> Image.Image:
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


def make_travertine_mosaic():
    """Warm cream-slate limestone mosaic tile with delicate brass diamond inlays."""
    size = 512
    n = fbm_grid(size, size, 301, octaves=4, base_period=6)
    img = Image.new("RGB", (size, size))
    himg = Image.new("L", (size, size))
    rimg = Image.new("L", (size, size))
    px, hpx, rpx = img.load(), himg.load(), rimg.load()

    tile = 128
    for y in range(size):
        ty = y % tile
        gy = y // tile
        for x in range(size):
            tx = x % tile
            gx = x // tile
            nv = n[y][x]
            vein = 0.5 + 0.5 * math.sin((x + y) * 0.045 + nv * 7.5)
            grout = tx < 3 or ty < 3 or tx > tile - 2 or ty > tile - 2
            is_dark = (gx + gy) % 2 == 1
            # Tiny centered brass diamond inlay at tile intersections
            cx = min(tx, tile - tx)
            cy = min(ty, tile - ty)
            inlay = (cx + cy) < 12

            if inlay:
                px[x, y] = (206, 168, 92)
                hpx[x, y] = 178
                rpx[x, y] = 68
            elif grout:
                px[x, y] = (62, 72, 78)
                hpx[x, y] = 65
                rpx[x, y] = 228
            elif is_dark:
                base = 52 + int(vein * 24 + nv * 22)
                px[x, y] = (base - 6, base + 12, base + 24)  # deep ocean slate-teal
                hpx[x, y] = 165 + int(nv * 32)
                rpx[x, y] = 88 + int(nv * 42)
            else:
                base = 172 + int(vein * 28 + nv * 20)
                px[x, y] = (base + 10, base + 4, base - 10)  # warm pale travertine limestone
                hpx[x, y] = 172 + int(nv * 28)
                rpx[x, y] = 104 + int(nv * 38)

    img.save(os.path.join(OUT_DIR, "floor_mosaic_albedo.png"))
    height_to_normal(himg, 1.35).save(os.path.join(OUT_DIR, "floor_mosaic_normal.png"))
    rimg.save(os.path.join(OUT_DIR, "floor_mosaic_rough.png"))


def make_teak_wood():
    """Warm oiled marine teak decking / walnut paneling for 2F book bar & café counters."""
    size = 512
    n = fbm_grid(size, size, 302, octaves=4, base_period=8)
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
            grain = 0.5 + 0.5 * math.sin(y * 0.42 + nv * 11.0 + row * 1.9)
            end_seam = ((x + row * 173) % 256) < 2
            if seam or end_seam:
                px[x, y] = (28, 22, 18)
                hpx[x, y] = 75
                rpx[x, y] = 220
            else:
                v = 0.72 + 0.28 * grain + (nv - 0.5) * 0.16
                px[x, y] = (int(118 * v), int(76 * v), int(48 * v))
                hpx[x, y] = int(148 + grain * 36)
                rpx[x, y] = int(108 + (1.0 - grain) * 44)

    img.save(os.path.join(OUT_DIR, "teak_albedo.png"))
    height_to_normal(himg, 0.95).save(os.path.join(OUT_DIR, "teak_normal.png"))
    rimg.save(os.path.join(OUT_DIR, "teak_rough.png"))


def make_sea_stone():
    """Moss-kissed wet ocean basalt / limestone rock for seabed & columns."""
    size = 512
    n = fbm_grid(size, size, 303, octaves=5, base_period=6)
    img = Image.new("RGB", (size, size))
    himg = Image.new("L", (size, size))
    rimg = Image.new("L", (size, size))
    px, hpx, rpx = img.load(), himg.load(), rimg.load()
    for y in range(size):
        for x in range(size):
            v = n[y][x]
            moss = max(0.0, (v - 0.56) * 2.2)
            r = int(42 + v * 46 - moss * 14)
            g = int(56 + v * 58 + moss * 34)
            b = int(72 + v * 62 - moss * 10)
            px[x, y] = (max(0, min(255, r)), max(0, min(255, g)), max(0, min(255, b)))
            hpx[x, y] = int(v * 255)
            rpx[x, y] = int(145 + (1.0 - v) * 75)
    img.save(os.path.join(OUT_DIR, "seabed_albedo.png"))
    height_to_normal(himg, 2.2).save(os.path.join(OUT_DIR, "seabed_normal.png"))
    rimg.save(os.path.join(OUT_DIR, "seabed_rough.png"))


def make_caustic_map():
    """Seamless glowing underwater Voronoi-wave caustic shimmer texture."""
    size = 512
    rng = random.Random(404)
    pts = [(rng.random() * size, rng.random() * size) for _ in range(38)]
    img = Image.new("L", (size, size))
    px = img.load()
    for y in range(size):
        for x in range(size):
            d1, d2 = 1e9, 1e9
            for cx, cy in pts:
                dx = abs(x - cx)
                dy = abs(y - cy)
                if dx > size * 0.5:
                    dx = size - dx
                if dy > size * 0.5:
                    dy = size - dy
                d = math.sqrt(dx * dx + dy * dy)
                if d < d1:
                    d2 = d1
                    d1 = d
                elif d < d2:
                    d2 = d
            edge = max(0.0, 1.0 - (d2 - d1) / 22.0)
            val = int(min(1.0, edge ** 2.2 * 1.45) * 255)
            px[x, y] = val
    img = img.filter(ImageFilter.GaussianBlur(radius=1.2))
    img.save(os.path.join(OUT_DIR, "caustics.png"))


def make_menu_sign():
    """Victorian brass & midnight-teal glass café menu board."""
    w, h = 768, 512
    img = Image.new("RGB", (w, h), (14, 34, 46))
    d = ImageDraw.Draw(img)
    # Double brass art-nouveau border
    d.rectangle([16, 16, w - 16, h - 16], outline=(216, 178, 96), width=5)
    d.rectangle([28, 28, w - 28, h - 28], outline=(164, 134, 72), width=2)

    ft_title = load_font(44)
    ft_sub = load_font(22)
    ft_item = load_font(28)
    ft_price = load_font(26)

    d.text((w // 2, 74), "潮汐温室 · 虹吸特调", font=ft_title, fill=(242, 212, 136), anchor="mm")
    d.text((w // 2, 118), "TIDAL CONSERVATORY COFFEE & BUBBLES", font=ft_sub, fill=(138, 198, 210), anchor="mm")
    d.line([(84, 146), (w - 84, 146)], fill=(198, 164, 88), width=2)

    items = [
        ("01  潮汐海盐冷萃", "¥48"),
        ("02  珊瑚西柚气泡饮", "¥42"),
        ("03  幽蓝蝶豆花拿铁", "¥46"),
        ("04  琥珀桂花气泡茶", "¥38"),
    ]
    y = 205
    for name, price in items:
        d.text((92, y), name, font=ft_item, fill=(238, 240, 236), anchor="lm")
        d.text((w - 92, y), price, font=ft_price, fill=(232, 194, 108), anchor="rm")
        y += 66

    d.text((w // 2, h - 52), "靠近吧台按 E 召唤玻璃虹吸自调  ·  按 F 举杯细饮", font=ft_sub, fill=(154, 208, 218), anchor="mm")
    img.save(os.path.join(OUT_DIR, "sign_tidal_menu.png"))


def make_crest_sign():
    """Brass transom plaque above entry corridor doors."""
    w, h = 1024, 256
    img = Image.new("RGB", (w, h), (16, 40, 52))
    d = ImageDraw.Draw(img)
    d.rectangle([10, 10, w - 10, h - 10], outline=(218, 182, 98), width=6)
    d.rectangle([22, 22, w - 22, h - 22], outline=(136, 178, 186), width=2)
    ft = load_font(68)
    fs = load_font(28)
    d.text((w // 2, 102), "渊蓝温室 · 潮汐穹顶", font=ft, fill=(244, 216, 146), anchor="mm")
    d.text((w // 2, 184), "ABYSSAL CONSERVATORY  ·  EST. 1894", font=fs, fill=(152, 212, 224), anchor="mm")
    img.save(os.path.join(OUT_DIR, "sign_abyss_crest.png"))


def make_botanical_fern_leaf():
    """Transparent painted fern/monstera leaf sprite for lush planters."""
    w, h = 256, 512
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    # Central dark stem
    d.line([(w // 2, h - 10), (w // 2, 28)], fill=(38, 86, 46, 255), width=7)
    for i in range(13):
        t = i / 12.0
        y = int(h - 46 - t * (h - 90))
        span = int((1.0 - t * 0.72) * 102 * (0.65 + 0.35 * math.sin(t * math.pi)))
        g_col = (44 + int(t * 28), 116 + int(t * 48), 64 + int(t * 20), 255)
        for side in (-1, 1):
            poly = [
                (w // 2, y + 6),
                (w // 2 + side * int(span * 0.55), y - 16),
                (w // 2 + side * span, y - 4),
                (w // 2 + side * int(span * 0.52), y + 14),
            ]
            d.polygon(poly, fill=g_col)
    img.save(os.path.join(OUT_DIR, "fern_frond.png"))


if __name__ == "__main__":
    make_travertine_mosaic()
    make_teak_wood()
    make_sea_stone()
    make_caustic_map()
    make_menu_sign()
    make_crest_sign()
    make_botanical_fern_leaf()
    print("Generated abyss textures:", sorted(os.listdir(OUT_DIR)))

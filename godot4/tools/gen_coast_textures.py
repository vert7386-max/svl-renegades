"""Generate high-resolution procedural PBR textures & crisp signage
for 《椰风白湾 · 扬帆出海》 (Tropical Beach & Sailing Bay).
Outputs to godot4/assets/textures/coast/.
"""
import math
import os
import random
from PIL import Image, ImageDraw, ImageFont

OUT_DIR = r"C:\Users\verti\.gemini\antigravity\scratch\svl-project\godot4\assets\textures\coast"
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


def height_to_normal(height_img: Image.Image, strength: float = 1.4) -> Image.Image:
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


def make_coral_sand():
    """Silky pale warm coral sand with wind ripples & sparkle roughness."""
    size = 512
    n = fbm_grid(size, size, 501, octaves=4, base_period=8)
    img = Image.new("RGB", (size, size))
    himg = Image.new("L", (size, size))
    rimg = Image.new("L", (size, size))
    px, hpx, rpx = img.load(), himg.load(), rimg.load()
    for y in range(size):
        for x in range(size):
            nv = n[y][x]
            rip = 0.5 + 0.5 * math.sin(y * (math.tau / 42.0) + nv * 4.5)
            v = 0.90 + (nv - 0.5) * 0.14 + (rip - 0.5) * 0.08
            px[x, y] = (int(min(255, 240 * v)), int(min(255, 224 * v)), int(min(255, 192 * v)))
            hpx[x, y] = int(120 + rip * 70 + nv * 45)
            rpx[x, y] = int(206 + (nv - 0.5) * 32)
    img.save(os.path.join(OUT_DIR, "sand_albedo.png"))
    height_to_normal(himg, 1.1).save(os.path.join(OUT_DIR, "sand_normal.png"))
    rimg.save(os.path.join(OUT_DIR, "sand_rough.png"))


def make_pier_wood():
    """Sun-bleached coastal driftwood/teak planks for jetties, deck & boat."""
    size = 512
    n = fbm_grid(size, size, 502, octaves=4, base_period=8)
    img = Image.new("RGB", (size, size))
    himg = Image.new("L", (size, size))
    rimg = Image.new("L", (size, size))
    px, hpx, rpx = img.load(), himg.load(), rimg.load()
    ph = 64
    for y in range(size):
        py = y % ph
        row = y // ph
        seam = py < 3
        for x in range(size):
            nv = n[y][x]
            grain = 0.5 + 0.5 * math.sin(y * 0.48 + nv * 9.5 + row * 1.7)
            end_s = ((x + row * 167) % 256) < 2
            if seam or end_s:
                px[x, y] = (48, 38, 28)
                hpx[x, y] = 65
                rpx[x, y] = 235
            else:
                v = 0.78 + 0.24 * grain + (nv - 0.5) * 0.14
                px[x, y] = (int(164 * v), int(124 * v), int(86 * v))
                hpx[x, y] = int(152 + grain * 34)
                rpx[x, y] = int(146 + (1.0 - grain) * 44)
    img.save(os.path.join(OUT_DIR, "pier_wood_albedo.png"))
    height_to_normal(himg, 1.15).save(os.path.join(OUT_DIR, "pier_wood_normal.png"))
    rimg.save(os.path.join(OUT_DIR, "pier_wood_rough.png"))


def make_thatch():
    """Golden dried palm-thatch texture for beach tiki pavilion roof."""
    size = 512
    n = fbm_grid(size, size, 503, octaves=4, base_period=10)
    img = Image.new("RGB", (size, size))
    himg = Image.new("L", (size, size))
    px, hpx = img.load(), himg.load()
    for y in range(size):
        layer = (y % 64) / 64.0
        for x in range(size):
            nv = n[y][x]
            stalk = 0.5 + 0.5 * math.sin(x * 0.92 + nv * 6.5)
            v = 0.68 + 0.30 * stalk + layer * 0.14
            px[x, y] = (int(min(255, 176 * v)), int(min(255, 136 * v)), int(min(255, 76 * v)))
            hpx[x, y] = int(100 + stalk * 90 + layer * 45)
    img.save(os.path.join(OUT_DIR, "thatch_albedo.png"))
    height_to_normal(himg, 1.9).save(os.path.join(OUT_DIR, "thatch_normal.png"))


def make_ocean_normal():
    """Seamless lively ocean swell normal texture."""
    size = 512
    n = fbm_grid(size, size, 504, octaves=4, base_period=8)
    himg = Image.new("L", (size, size))
    hpx = himg.load()
    for y in range(size):
        for x in range(size):
            nv = n[y][x]
            w1 = math.sin(x * (math.tau / 128.0) + y * (math.tau / 256.0) + nv * 3.8)
            w2 = math.sin(x * (math.tau / 64.0) - y * (math.tau / 64.0) + nv * 2.5)
            val = 0.5 + 0.28 * w1 + 0.16 * w2 + (nv - 0.5) * 0.32
            hpx[x, y] = int(max(0, min(255, val * 255)))
    height_to_normal(himg, 2.0).save(os.path.join(OUT_DIR, "ocean_normal.png"))


def draw_centered(draw, box, text, font, fill):
    bb = draw.textbbox((0, 0), text, font=font)
    tw, th = bb[2] - bb[0], bb[3] - bb[1]
    x = box[0] + (box[2] - box[0] - tw) / 2 - bb[0]
    y = box[1] + (box[3] - box[1] - th) / 2 - bb[1]
    draw.text((x, y), text, font=font, fill=fill)


def make_sign(fname, w, h, bg, border, title, sub, tcol, scol):
    img = Image.new("RGB", (w, h), bg)
    d = ImageDraw.Draw(img)
    pad = max(12, h // 16)
    d.rectangle([pad, pad, w - pad, h - pad], outline=border, width=5)
    d.rectangle([pad * 2, pad * 2, w - pad * 2, h - pad * 2], outline=border, width=2)
    draw_centered(d, (pad, pad, w - pad, int(h * 0.65)), title, load_font(int(h * 0.42)), tcol)
    draw_centered(d, (pad, int(h * 0.62), w - pad, h - pad), sub, load_font(int(h * 0.18)), scol)
    img.save(os.path.join(OUT_DIR, fname))


def make_volcanic_rock():
    size = 512
    n = fbm_grid(size, size, 505, octaves=5, base_period=6)
    img = Image.new("RGB", (size, size))
    himg = Image.new("L", (size, size))
    px, hpx = img.load(), himg.load()
    for y in range(size):
        for x in range(size):
            v = n[y][x]
            c = 66 + v * 68
            px[x, y] = (int(c * 0.96), int(c * 0.98), int(c * 1.02))
            hpx[x, y] = int(v * 235)
    img.save(os.path.join(OUT_DIR, "rock_albedo.png"))
    height_to_normal(himg, 2.3).save(os.path.join(OUT_DIR, "rock_normal.png"))


def main():
    make_coral_sand()
    make_pier_wood()
    make_thatch()
    make_ocean_normal()
    make_volcanic_rock()
    make_sign("sign_kiosk.png", 768, 240, (24, 98, 114), (242, 224, 178), "椰风冷饮站", "海盐甜筒 · 冰镇椰青 · 芒果冰沙", (252, 246, 232), (218, 242, 244))
    make_sign("sign_dock.png", 768, 220, (58, 38, 24), (236, 198, 120), "白沙帆影码头", "E 登船起航 · 环游灯塔与石拱门", (252, 238, 206), (222, 198, 152))
    print("Generated coastal textures in", OUT_DIR)


if __name__ == "__main__":
    main()

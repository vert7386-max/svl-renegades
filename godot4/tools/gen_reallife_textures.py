import math
import os
import random
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

OUT_DIR = r"C:\Users\verti\.gemini\antigravity\scratch\svl-project\godot4\assets\textures\reallife"
os.makedirs(OUT_DIR, exist_ok=True)

FONT_SERIF_HEAVY = r"C:\Windows\Fonts\NotoSerifSC-VF.ttf"
FONT_SANS_BOLD = r"C:\Windows\Fonts\Noto Sans SC Bold (TrueType).otf"
FONT_SANS_MED = r"C:\Windows\Fonts\Noto Sans SC Medium (TrueType).otf"
FONT_SANS = r"C:\Windows\Fonts\Noto Sans SC (TrueType).otf"


def get_font(path, size):
    try:
        return ImageFont.truetype(path, size)
    except Exception:
        return ImageFont.truetype(r"C:\Windows\Fonts\msyhbd.ttc", size)


def tileable_noise(h, w, scale, seed=0):
    rng = np.random.default_rng(seed)
    gh = max(2, h // scale)
    gw = max(2, w // scale)
    grid = rng.random((gh, gw), dtype=np.float32)
    img = Image.fromarray((grid * 255).astype(np.uint8), mode="L")
    # Wrap-around upsampling for seamless tiling
    pad = np.pad(grid, 2, mode="wrap")
    pimg = Image.fromarray((pad * 255).astype(np.uint8), mode="L")
    up = pimg.resize(((gw + 4) * scale, (gh + 4) * scale), Image.Resampling.BICUBIC)
    arr = np.asarray(up, dtype=np.float32) / 255.0
    m = 2 * scale
    crop = arr[m : m + h, m : m + w]
    if crop.shape != (h, w):
        crop = np.asarray(
            Image.fromarray((crop * 255).astype(np.uint8)).resize((w, h), Image.Resampling.BICUBIC),
            dtype=np.float32,
        ) / 255.0
    return crop


def fbm_tileable(h, w, octaves=(64, 32, 16, 8, 4), weights=(0.38, 0.26, 0.18, 0.11, 0.07), seed=42):
    out = np.zeros((h, w), dtype=np.float32)
    for i, (sc, wt) in enumerate(zip(octaves, weights)):
        out += tileable_noise(h, w, sc, seed=seed + i * 31) * wt
    out = (out - out.min()) / max(1e-5, out.max() - out.min())
    return out


def height_to_normal(height, strength=3.0):
    dx = (np.roll(height, -1, axis=1) - np.roll(height, 1, axis=1)) * strength
    dy = (np.roll(height, -1, axis=0) - np.roll(height, 1, axis=0)) * strength
    nx = -dx
    ny = -dy
    nz = np.ones_like(height)
    inv = 1.0 / np.sqrt(nx * nx + ny * ny + nz * nz + 1e-8)
    rgb = np.stack([(nx * inv * 0.5 + 0.5), (ny * inv * 0.5 + 0.5), (nz * inv * 0.5 + 0.5)], axis=-1)
    return np.clip(rgb * 255.0, 0, 255).astype(np.uint8)


def save_rgb(arr, name):
    Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), mode="RGB").save(os.path.join(OUT_DIR, name))


def save_gray(arr, name):
    Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), mode="L").save(os.path.join(OUT_DIR, name))


def gen_asphalt():
    S = 512
    macro = fbm_tileable(S, S, (128, 64, 32, 16), (0.4, 0.3, 0.2, 0.1), seed=10)
    rng = np.random.default_rng(11)
    grit = rng.normal(0.5, 0.16, (S, S)).astype(np.float32)
    pebbles = tileable_noise(S, S, 4, seed=12)
    sparkle = (rng.random((S, S)) > 0.965).astype(np.float32) * 0.25
    h = np.clip(0.5 * pebbles + 0.35 * grit + 0.15 * macro, 0, 1)

    base = 52 + macro * 26 + (pebbles - 0.5) * 28 + (grit - 0.5) * 18 + sparkle * 50
    r = base * 1.00
    g = base * 0.99
    b = base * 1.01
    # subtle warm dust patches
    dust = np.clip((macro - 0.58) * 2.2, 0, 1)
    r += dust * 16
    g += dust * 13
    b += dust * 8
    save_rgb(np.stack([r, g, b], axis=-1), "asphalt_albedo.png")
    save_rgb(height_to_normal(h, strength=4.2), "asphalt_normal.png")
    rough = 205 + (0.5 - macro) * 48 - sparkle * 90 + (0.5 - pebbles) * 24
    save_gray(rough, "asphalt_rough.png")


def gen_sidewalk():
    S = 512
    macro = fbm_tileable(S, S, (128, 64, 32, 8), (0.4, 0.3, 0.2, 0.1), seed=21)
    fine = tileable_noise(S, S, 4, seed=22)
    rng = np.random.default_rng(23)
    speck = rng.normal(0.0, 0.035, (S, S)).astype(np.float32)

    # 4x4 concrete pavers
    n = 4
    cell = S // n
    yy, xx = np.mgrid[0:S, 0:S]
    gx = xx % cell
    gy = yy % cell
    ix = xx // cell
    iy = yy // cell
    rng2 = np.random.default_rng(24)
    tile_tone = rng2.uniform(-11, 11, (n, n)).astype(np.float32)[iy, ix]

    seam = ((gx < 3) | (gx >= cell - 2) | (gy < 3) | (gy >= cell - 2)).astype(np.float32)
    bevel = np.minimum.reduce([gx, cell - 1 - gx, gy, cell - 1 - gy]).astype(np.float32)
    bevel_h = np.clip((bevel - 2.0) / 5.0, 0.0, 1.0)

    h = np.clip(0.82 * bevel_h + 0.12 * macro + 0.06 * fine - 0.55 * seam, 0, 1)
    base = 166 + tile_tone + (macro - 0.5) * 28 + (fine - 0.5) * 14 + speck * 255 - seam * 76
    # slight moss/grime along joints
    grime = seam * (0.6 + 0.4 * macro)
    r = base * 1.02 - grime * 16
    g = base * 0.99 - grime * 10
    b = base * 0.94 - grime * 14
    save_rgb(np.stack([r, g, b], axis=-1), "sidewalk_albedo.png")
    save_rgb(height_to_normal(h, strength=5.0), "sidewalk_normal.png")
    rough = 212 + (0.5 - macro) * 28 + seam * 30 - bevel_h * 10
    save_gray(rough, "sidewalk_rough.png")


def gen_tactile():
    S = 256
    base = np.zeros((S, S, 3), dtype=np.float32)
    base[..., 0] = 214
    base[..., 1] = 171
    base[..., 2] = 62
    n = fbm_tileable(S, S, (64, 32, 8), (0.5, 0.3, 0.2), seed=30)
    h = np.ones((S, S), dtype=np.float32) * 0.35
    yy, xx = np.mgrid[0:S, 0:S]
    # 4 raised rounded strips
    for cx in [32, 96, 160, 224]:
        d = np.abs(xx - cx)
        strip = np.clip(1.0 - (d / 14.0) ** 2, 0.0, 1.0)
        h = np.maximum(h, 0.35 + strip * 0.65)
    # tile border
    border = ((xx < 3) | (xx >= S - 3) | (yy < 3) | (yy >= S - 3)).astype(np.float32)
    h = h * (1.0 - border * 0.75)
    shade = (n - 0.5) * 28 - border * 68 + (h - 0.35) * 18
    for c in range(3):
        base[..., c] += shade
    save_rgb(base, "tactile_albedo.png")
    save_rgb(height_to_normal(h, strength=6.5), "tactile_normal.png")


def gen_stucco():
    S = 512
    macro = fbm_tileable(S, S, (128, 64, 32, 16), (0.42, 0.28, 0.18, 0.12), seed=41)
    fine = fbm_tileable(S, S, (16, 8, 4), (0.45, 0.35, 0.2), seed=42)
    # subtle vertical rain streaks
    streak_x = tileable_noise(8, S, 4, seed=43)
    streak_full = np.asarray(
        Image.fromarray((streak_x * 255).astype(np.uint8)).resize((S, S), Image.Resampling.BILINEAR),
        dtype=np.float32,
    ) / 255.0
    streak_mask = np.clip((streak_full - 0.45) * 1.4, 0, 1) * np.clip(macro * 1.2, 0, 1)

    r = 226 - (1.0 - macro) * 22 - (1.0 - fine) * 10 - streak_mask * 26
    g = 216 - (1.0 - macro) * 24 - (1.0 - fine) * 10 - streak_mask * 27
    b = 198 - (1.0 - macro) * 26 - (1.0 - fine) * 11 - streak_mask * 28
    save_rgb(np.stack([r, g, b], axis=-1), "stucco_albedo.png")
    save_rgb(height_to_normal(fine * 0.65 + macro * 0.35, strength=2.6), "stucco_normal.png")
    rough = 228 + (0.5 - fine) * 22 - streak_mask * 18
    save_gray(rough, "stucco_rough.png")


def gen_brick():
    S = 512
    rows = 16
    cols = 8
    rh = S // rows
    cw = S // cols
    macro = fbm_tileable(S, S, (128, 64, 16), (0.45, 0.35, 0.2), seed=51)
    fine = fbm_tileable(S, S, (16, 8, 4), (0.4, 0.35, 0.25), seed=52)
    rng = np.random.default_rng(53)

    albedo = np.zeros((S, S, 3), dtype=np.float32)
    height = np.zeros((S, S), dtype=np.float32)
    rough = np.ones((S, S), dtype=np.float32) * 235

    mortar_col = np.array([172.0, 163.0, 149.0])
    palette = [
        np.array([154, 86, 66]),
        np.array([138, 76, 58]),
        np.array([164, 96, 70]),
        np.array([124, 68, 56]),
        np.array([148, 82, 62]),
    ]

    for ry in range(rows):
        y0 = ry * rh
        y1 = (ry + 1) * rh
        shift = (cw // 2) if (ry % 2 == 1) else 0
        for cx in range(cols + 1):
            x0 = cx * cw - shift
            x1 = x0 + cw
            col_b = palette[rng.integers(0, len(palette))] + rng.uniform(-14, 14, 3)
            for xx in range(max(0, x0), min(S, x1)):
                pass
            xs = np.arange(max(0, x0), min(S, x1))
            if xs.size == 0:
                continue
            ys = np.arange(y0, y1)
            lx = (xs - x0)[None, :]
            ly = (ys - y0)[:, None]
            in_b = (ly >= 3) & (ly < rh - 2) & (lx >= 3) & (lx < cw - 2)
            # slightly rounded edges
            dy_e = np.minimum(ly - 2, rh - 2 - ly)
            dx_e = np.minimum(lx - 2, cw - 2 - lx)
            bevel = np.clip(np.minimum(dy_e, dx_e) / 3.5, 0.0, 1.0)
            sl = (slice(y0, y1), slice(xs[0], xs[-1] + 1))
            m_val = macro[sl]
            f_val = fine[sl]
            for ch in range(3):
                brick_c = col_b[ch] + (m_val - 0.5) * 32 + (f_val - 0.5) * 24
                mort_c = mortar_col[ch] + (f_val - 0.5) * 20
                albedo[sl + (ch,)] = np.where(in_b, brick_c, mort_c)
            height[sl] = np.where(in_b, 0.38 + bevel * 0.52 + f_val * 0.1, 0.08 + f_val * 0.08)
            rough[sl] = np.where(in_b, 205 + (0.5 - f_val) * 35, 240)

    save_rgb(albedo, "brick_albedo.png")
    save_rgb(height_to_normal(height, strength=5.8), "brick_normal.png")
    save_gray(rough, "brick_rough.png")


def gen_wood():
    S = 512
    yy, xx = np.mgrid[0:S, 0:S]
    n_planks = 8
    pw = S // n_planks
    pi = xx // pw
    px = xx % pw
    rng = np.random.default_rng(61)
    plank_shift = rng.uniform(-16, 16, n_planks)[pi]
    plank_hue = rng.uniform(0, 100, n_planks)[pi]

    warp = fbm_tileable(S, S, (64, 32, 16), (0.5, 0.3, 0.2), seed=62) * 18.0
    grain = 0.5 + 0.5 * np.sin((xx * 0.42 + warp + plank_hue) * 0.85)
    fine = fbm_tileable(S, S, (32, 8, 4), (0.4, 0.4, 0.2), seed=63)
    seam = ((px < 2) | (px >= pw - 1)).astype(np.float32)

    r = 128 + plank_shift + grain * 24 + (fine - 0.5) * 20 - seam * 68
    g = 86 + plank_shift * 0.72 + grain * 18 + (fine - 0.5) * 14 - seam * 50
    b = 54 + plank_shift * 0.48 + grain * 11 + (fine - 0.5) * 10 - seam * 34
    save_rgb(np.stack([r, g, b], axis=-1), "wood_albedo.png")
    h = np.clip(0.6 + grain * 0.22 + fine * 0.14 - seam * 0.65, 0, 1)
    save_rgb(height_to_normal(h, strength=3.6), "wood_normal.png")
    rough = 158 + (1.0 - grain) * 38 + seam * 60
    save_gray(rough, "wood_rough.png")


def gen_tile_wall():
    S = 512
    rows, cols = 8, 8
    rh, cw = S // rows, S // cols
    yy, xx = np.mgrid[0:S, 0:S]
    gx, gy = xx % cw, yy % rh
    seam = ((gx < 3) | (gy < 3)).astype(np.float32)
    ix, iy = xx // cw, yy // rh
    rng = np.random.default_rng(71)
    tint = rng.uniform(-7, 7, (rows, cols))[iy, ix]
    macro = fbm_tileable(S, S, (128, 32, 8), (0.5, 0.3, 0.2), seed=72)
    r = np.where(seam > 0.5, 148, 212 + tint + (macro - 0.5) * 16)
    g = np.where(seam > 0.5, 142, 206 + tint + (macro - 0.5) * 16)
    b = np.where(seam > 0.5, 132, 194 + tint + (macro - 0.5) * 16)
    save_rgb(np.stack([r, g, b], axis=-1), "tile_wall_albedo.png")
    h = np.where(seam > 0.5, 0.15, 0.85)
    save_rgb(height_to_normal(h, strength=4.5), "tile_wall_normal.png")
    rough = np.where(seam > 0.5, 232, 88 + (0.5 - macro) * 28)
    save_gray(rough, "tile_wall_rough.png")


def gen_awning():
    S = 512
    yy, xx = np.mgrid[0:S, 0:S]
    stripe = ((xx // 64) % 2) == 0
    weave = (np.sin(xx * 1.4) * np.sin(yy * 1.4)) * 6.0
    n = fbm_tileable(S, S, (64, 16, 4), (0.5, 0.3, 0.2), seed=81)
    r = np.where(stripe, 38, 224) + weave + (n - 0.5) * 18
    g = np.where(stripe, 78, 215) + weave + (n - 0.5) * 18
    b = np.where(stripe, 56, 194) + weave + (n - 0.5) * 16
    save_rgb(np.stack([r, g, b], axis=-1), "awning_albedo.png")
    h = 0.5 + weave * 0.03 + (n - 0.5) * 0.15
    save_rgb(height_to_normal(h, strength=3.0), "awning_normal.png")


def gen_bark():
    S = 512
    macro = fbm_tileable(S, S, (128, 64, 32, 16), (0.4, 0.3, 0.2, 0.1), seed=91)
    patch = fbm_tileable(S, S, (64, 32, 8), (0.5, 0.3, 0.2), seed=92)
    # Plane-tree mottled cream/olive/brown bark!
    m1 = (patch > 0.62).astype(np.float32)
    m2 = (patch < 0.34).astype(np.float32)
    r = 108 + m1 * 76 - m2 * 24 + (macro - 0.5) * 28
    g = 99 + m1 * 72 - m2 * 22 + (macro - 0.5) * 24
    b = 82 + m1 * 50 - m2 * 20 + (macro - 0.5) * 20
    save_rgb(np.stack([r, g, b], axis=-1), "bark_albedo.png")
    save_rgb(height_to_normal(patch * 0.6 + macro * 0.4, strength=4.2), "bark_normal.png")


def draw_leaf(draw, cx, cy, length, angle, color, vein_col):
    # Smooth, lush sycamore/ficus leaf cluster lobe silhouette
    pts = []
    steps = 56
    ca, sa = math.cos(angle), math.sin(angle)
    for i in range(steps):
        t = i / steps * 2.0 * math.pi
        # Broad 5-lobed organic shape (no harsh spiky artifacts)
        lobe = 0.62 + 0.24 * math.cos(t * 5.0) + 0.14 * math.cos(t)
        if math.cos(t) < -0.6:
            lobe *= 0.62
        lx = math.cos(t) * lobe * length
        ly = math.sin(t) * lobe * length * 0.90
        rx = cx + lx * ca - ly * sa
        ry = cy + lx * sa + ly * ca
        pts.append((rx, ry))
    draw.polygon(pts, fill=color)
    # Soft inner shading stroke & connected veins
    p0x = cx - ca * length * 0.50
    p0y = cy - sa * length * 0.50
    p1x = cx + ca * length * 0.62
    p1y = cy + sa * length * 0.62
    draw.line([(p0x, p0y), (p1x, p1y)], fill=vein_col, width=2)
    for da in (-0.72, 0.72):
        vx = cx + math.cos(angle + da) * length * 0.44
        vy = cy + math.sin(angle + da) * length * 0.44
        draw.line([(cx - ca * length * 0.12, cy - sa * length * 0.12), (vx, vy)], fill=vein_col, width=1)


def gen_leaf_cluster():
    S = 512
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    draw = ImageDraw.Draw(img)
    rng = random.Random(101)
    # Connected branching twigs fanning out
    twigs = [
        ((256, 488), (256, 130), 7),
        ((256, 390), (140, 270), 5),
        ((256, 375), (374, 255), 5),
        ((256, 295), (120, 175), 4),
        ((256, 280), (392, 165), 4),
        ((190, 320), (112, 300), 3),
        ((322, 305), (402, 292), 3),
        ((256, 210), (188, 102), 3),
        ((256, 200), (328, 96), 3),
    ]
    for a, b, w in twigs:
        draw.line([a, b], fill=(78, 62, 42, 255), width=w)

    # Dark back layer leaves for internal self-shadow depth
    back_centers = [
        (256, 255, 78), (195, 295, 72), (318, 285, 74),
        (165, 232, 68), (346, 224, 68), (225, 198, 70),
        (292, 195, 70), (256, 338, 68), (180, 345, 62),
        (332, 340, 62), (256, 146, 62), (196, 152, 58), (320, 146, 58),
    ]
    dark_greens = [(44, 72, 32), (52, 82, 36), (38, 66, 30), (58, 86, 36)]
    for cx, cy, size in back_centers:
        c = rng.choice(dark_greens) + (255,)
        v = (c[0] + 14, c[1] + 18, c[2] + 8, 255)
        draw_leaf(draw, cx + rng.randint(-10, 10), cy + rng.randint(-10, 10), size, rng.uniform(0, 2 * math.pi), c, v)

    # Mid + sunlit front leaves clustered strictly around twigs
    front_centers = [
        (256, 240, 62), (204, 272, 58), (312, 268, 58),
        (134, 262, 56), (378, 252, 56), (124, 186, 52),
        (386, 174, 52), (212, 192, 58), (304, 188, 58),
        (256, 128, 54), (188, 118, 50), (326, 114, 50),
        (250, 324, 58), (168, 328, 50), (344, 322, 50),
        (114, 302, 46), (400, 294, 46), (256, 292, 56),
        (224, 232, 54), (290, 230, 54), (258, 176, 54),
        (158, 224, 50), (354, 218, 50), (202, 362, 48), (310, 358, 48),
    ]
    greens = [
        (76, 118, 48), (92, 134, 52), (66, 104, 44),
        (112, 146, 56), (86, 122, 46), (128, 154, 60),
        (140, 146, 52), (102, 138, 50),
    ]
    for cx, cy, size in front_centers:
        c = list(rng.choice(greens))
        c = (
            max(40, min(185, c[0] + rng.randint(-12, 14))),
            max(60, min(195, c[1] + rng.randint(-12, 14))),
            max(28, min(110, c[2] + rng.randint(-8, 10))),
            255,
        )
        v = (min(255, c[0] + 22), min(255, c[1] + 26), min(255, c[2] + 10), 255)
        draw_leaf(draw, cx + rng.randint(-9, 9), cy + rng.randint(-9, 9), size, rng.uniform(0, 2 * math.pi), c, v)

    img.save(os.path.join(OUT_DIR, "leaf_cluster.png"))


def gen_manhole():
    S = 512
    img = Image.new("RGB", (S, S), (72, 68, 64))
    draw = ImageDraw.Draw(img)
    cx, cy = S // 2, S // 2
    h = np.ones((S, S), dtype=np.float32) * 0.4
    yy, xx = np.mgrid[0:S, 0:S]
    r = np.sqrt((xx - cx) ** 2 + (yy - cy) ** 2)
    draw.ellipse([18, 18, S - 18, S - 18], fill=(82, 74, 68), outline=(44, 40, 38), width=14)
    for rad in [210, 165, 118, 62]:
        draw.ellipse([cx - rad, cy - rad, cx + rad, cy + rad], outline=(52, 48, 44), width=8)
        ring = np.abs(r - rad) < 5
        h[ring] = 0.85
    for k in range(16):
        ang = k / 16.0 * 2.0 * math.pi
        for rr in [140, 188]:
            px = cx + math.cos(ang) * rr
            py = cy + math.sin(ang) * rr
            draw.rectangle([px - 9, py - 9, px + 9, py + 9], fill=(96, 86, 78), outline=(42, 38, 34), width=2)
    f = get_font(FONT_SANS_BOLD, 34)
    draw.text((cx, cy - 2), "市政", fill=(108, 98, 90), font=f, anchor="mm")
    arr = np.asarray(img, dtype=np.float32)
    noise = fbm_tileable(S, S, (64, 16, 4), (0.5, 0.3, 0.2), seed=111)
    arr += (noise[..., None] - 0.5) * 32
    save_rgb(arr, "manhole_albedo.png")
    save_rgb(height_to_normal(h * 0.7 + noise * 0.3, strength=5.0), "manhole_normal.png")


def gen_ac_grille():
    S = 512
    img = Image.new("RGB", (S, S), (222, 220, 214))
    draw = ImageDraw.Draw(img)
    # Dark circular cavity for fan
    draw.ellipse([38, 68, 340, 370], fill=(34, 38, 42))
    # 3 fan blades inside
    cx, cy = 189, 219
    for k in range(3):
        a = k * 2.094 + 0.4
        pts = [
            (cx, cy),
            (cx + math.cos(a - 0.32) * 126, cy + math.sin(a - 0.32) * 126),
            (cx + math.cos(a + 0.28) * 120, cy + math.sin(a + 0.28) * 120),
        ]
        draw.polygon(pts, fill=(52, 56, 60))
    draw.ellipse([cx - 28, cy - 28, cx + 28, cy + 28], fill=(42, 46, 50))
    # Wire concentric safety grille
    for rad in [45, 75, 105, 135, 152]:
        draw.ellipse([cx - rad, cy - rad, cx + rad, cy + rad], outline=(168, 170, 172), width=3)
    for y in range(74, 368, 14):
        draw.line([(36, y), (342, y)], fill=(185, 185, 182), width=2)
    # Control panel right
    draw.rectangle([368, 68, 476, 444], outline=(175, 172, 166), width=3)
    draw.rectangle([386, 98, 458, 136], fill=(54, 118, 158))
    draw.rectangle([386, 156, 458, 172], fill=(168, 166, 160))
    draw.rectangle([386, 182, 458, 198], fill=(168, 166, 160))
    # Slight weather dirt at bottom
    arr = np.asarray(img, dtype=np.float32)
    n = fbm_tileable(S, S, (64, 16, 4), (0.5, 0.3, 0.2), seed=121)
    yy = np.linspace(0, 1, S)[:, None, None]
    arr -= yy * 26 * (0.4 + 0.6 * n[..., None])
    save_rgb(arr, "ac_grille.png")


def gen_signs():
    # 1. Corner Café fascia signboard
    img = Image.new("RGB", (1024, 256), (34, 48, 38))
    draw = ImageDraw.Draw(img)
    draw.rectangle([10, 10, 1014, 246], outline=(198, 166, 104), width=5)
    draw.rectangle([20, 20, 1004, 236], outline=(146, 122, 76), width=2)
    f_big = get_font(FONT_SERIF_HEAVY, 96)
    f_sub = get_font(FONT_SANS_MED, 34)
    draw.text((512, 104), "角町咖啡", fill=(242, 224, 184), font=f_big, anchor="mm")
    draw.text((512, 188), "KADO COFFEE  ·  ROASTERS & BAKERY", fill=(208, 184, 132), font=f_sub, anchor="mm")
    # add subtle wood/paint texture
    arr = np.asarray(img, dtype=np.float32)
    n = fbm_tileable(256, 1024, (32, 8, 4), (0.5, 0.3, 0.2), seed=131)
    arr += (n[..., None] - 0.5) * 16
    save_rgb(arr, "sign_cafe.png")

    # 2. Convenience store signboard
    img = Image.new("RGB", (1024, 256), (242, 240, 234))
    draw = ImageDraw.Draw(img)
    draw.rectangle([0, 0, 1024, 44], fill=(42, 126, 86))
    draw.rectangle([0, 44, 1024, 60], fill=(224, 126, 52))
    draw.rectangle([0, 212, 1024, 256], fill=(42, 126, 86))
    f1 = get_font(FONT_SANS_BOLD, 88)
    f2 = get_font(FONT_SANS_BOLD, 48)
    draw.rounded_rectangle([54, 82, 166, 194], radius=18, fill=(42, 126, 86))
    draw.text((110, 138), "日和", fill=(250, 248, 242), font=get_font(FONT_SANS_BOLD, 44), anchor="mm")
    draw.text((488, 136), "日和便利", fill=(36, 48, 42), font=f1, anchor="mm")
    draw.rounded_rectangle([740, 96, 956, 180], radius=14, fill=(224, 126, 52))
    draw.text((848, 138), "24H 营业", fill=(255, 252, 246), font=f2, anchor="mm")
    img.save(os.path.join(OUT_DIR, "sign_store.png"))

    # 3. Bookshop / Sundries sign
    img = Image.new("RGB", (768, 224), (234, 226, 210))
    draw = ImageDraw.Draw(img)
    draw.rectangle([10, 10, 758, 214], outline=(98, 62, 42), width=6)
    draw.text((384, 92), "梧桐旧书 · 杂货", fill=(68, 44, 30), font=get_font(FONT_SERIF_HEAVY, 68), anchor="mm")
    draw.text((384, 168), "USED BOOKS  ·  VINYL  ·  STATIONERY", fill=(122, 86, 62), font=get_font(FONT_SANS_MED, 26), anchor="mm")
    img.save(os.path.join(OUT_DIR, "sign_bookshop.png"))

    # 4. A-frame Chalkboard Menu
    img = Image.new("RGB", (512, 768), (36, 40, 42))
    draw = ImageDraw.Draw(img)
    draw.rectangle([16, 16, 496, 752], outline=(218, 210, 192), width=4)
    draw.text((256, 84), "TODAY'S MENU", fill=(238, 210, 148), font=get_font(FONT_SANS_BOLD, 38), anchor="mm")
    draw.line([(68, 122), (444, 122)], fill=(218, 210, 192), width=2)
    items = [
        ("手冲耶加雪菲", "¥28"),
        ("海盐桂花拿铁", "¥26"),
        ("冰镇冷萃咖啡", "¥24"),
        ("抹茶生椰拿铁", "¥29"),
        ("焦糖黄油可颂", "¥14"),
        ("海盐柠檬塔", "¥22"),
    ]
    y = 198
    f_item = get_font(FONT_SANS_MED, 34)
    f_price = get_font(FONT_SANS_BOLD, 34)
    for name, price in items:
        draw.text((58, y), name, fill=(242, 238, 228), font=f_item, anchor="lm")
        draw.text((452, y), price, fill=(244, 214, 142), font=f_price, anchor="rm")
        y += 74
    draw.line([(68, 636), (444, 636)], fill=(198, 190, 172), width=2)
    draw.text((256, 686), "08:00 - 21:30  ·  欢迎入座", fill=(208, 222, 198), font=get_font(FONT_SANS_MED, 28), anchor="mm")
    arr = np.asarray(img, dtype=np.float32)
    n = fbm_tileable(768, 512, (64, 16, 4), (0.5, 0.3, 0.2), seed=139)
    arr += (n[..., None] - 0.5) * 18
    save_rgb(arr, "sign_menu_board.png")

    # 5. Street name enamel plate
    img = Image.new("RGB", (768, 220), (24, 92, 58))
    draw = ImageDraw.Draw(img)
    draw.rounded_rectangle([8, 8, 760, 212], radius=22, outline=(242, 244, 242), width=8)
    draw.text((384, 88), "梧桐东街", fill=(246, 248, 246), font=get_font(FONT_SANS_BOLD, 86), anchor="mm")
    draw.text((384, 168), "WUTONG EAST ST.  ·  梧桐巷", fill=(224, 236, 228), font=get_font(FONT_SANS_MED, 30), anchor="mm")
    img.save(os.path.join(OUT_DIR, "sign_street.png"))

    # 6. Cafe interior wall menu
    img = Image.new("RGB", (768, 384), (34, 38, 36))
    draw = ImageDraw.Draw(img)
    draw.text((384, 52), "ESPRESSO  &  POUR OVER", fill=(238, 216, 168), font=get_font(FONT_SANS_BOLD, 34), anchor="mm")
    cols_items = [
        [("美式咖啡", "20"), ("澳白 Flat White", "26"), ("拿铁咖啡", "24"), ("卡布奇诺", "25")],
        [("手冲埃塞", "28"), ("手冲哥伦比亚", "30"), ("黄油可颂", "14"), ("巴斯克蛋糕", "28")],
    ]
    for ci, clist in enumerate(cols_items):
        ox = 44 + ci * 368
        for ri, (nm, pr) in enumerate(clist):
            yy = 128 + ri * 62
            draw.text((ox, yy), nm, fill=(238, 235, 224), font=get_font(FONT_SANS_MED, 26), anchor="lm")
            draw.text((ox + 308, yy), pr, fill=(238, 210, 144), font=get_font(FONT_SANS_BOLD, 26), anchor="rm")
    img.save(os.path.join(OUT_DIR, "cafe_interior_menu.png"))


def gen_vending_and_cooler():
    # Vending machine front
    img = Image.new("RGB", (512, 896), (236, 234, 228))
    draw = ImageDraw.Draw(img)
    # red accent side/top frame
    draw.rectangle([0, 0, 512, 76], fill=(198, 52, 46))
    draw.text((256, 38), "DRINKS  ·  冷热饮品", fill=(252, 248, 240), font=get_font(FONT_SANS_BOLD, 34), anchor="mm")
    # Display glass recess
    draw.rectangle([28, 92, 484, 520], fill=(244, 248, 250), outline=(140, 144, 148), width=4)
    can_colors = [
        (46, 128, 198), (212, 58, 52), (58, 164, 92), (232, 166, 48),
        (114, 78, 54), (228, 108, 142), (62, 174, 184), (242, 236, 212),
    ]
    rng = random.Random(155)
    prices = ["¥4", "¥5", "¥6", "¥4", "¥7", "¥5", "¥6"]
    f_pr = get_font(FONT_SANS_BOLD, 12)
    for row in range(3):
        shelf_y = 198 + row * 134
        draw.rectangle([34, shelf_y - 12, 478, shelf_y], fill=(224, 230, 234))
        draw.rectangle([34, shelf_y, 478, shelf_y + 18], fill=(184, 192, 198))
        for col in range(7):
            x = 54 + col * 60
            col_c = rng.choice(can_colors)
            h_can = 76 if row < 2 else 62
            # cast soft shadow on back wall
            draw.rounded_rectangle([x + 4, shelf_y - h_can + 2, x + 42, shelf_y - 2], radius=6, fill=(214, 220, 224))
            draw.rounded_rectangle([x, shelf_y - h_can, x + 38, shelf_y - 2], radius=6, fill=col_c, outline=(72, 76, 80), width=1)
            # metallic top rim & specular highlight stripe
            draw.rectangle([x + 4, shelf_y - h_can + 1, x + 34, shelf_y - h_can + 5], fill=(222, 226, 228))
            hl = tuple(min(255, v + 52) for v in col_c)
            draw.rectangle([x + 7, shelf_y - h_can + 6, x + 13, shelf_y - 6], fill=hl)
            # label stripe
            draw.rectangle([x + 2, shelf_y - h_can // 2 - 8, x + 36, shelf_y - h_can // 2 + 8], fill=(248, 248, 244))
            draw.rectangle([x + 6, shelf_y - h_can // 2 - 2, x + 32, shelf_y - h_can // 2 + 2], fill=col_c)
            # button bar (blue=cold, red=hot) + price
            btn_c = (42, 118, 212) if (row < 2 or col < 4) else (216, 62, 48)
            draw.rounded_rectangle([x + 2, shelf_y + 22, x + 36, shelf_y + 40], radius=4, fill=btn_c)
            draw.text((x + 19, shelf_y + 31), prices[(col + row) % len(prices)], fill=(252, 250, 246), font=f_pr, anchor="mm")
    # Payment panel
    draw.rectangle([296, 548, 472, 650], fill=(42, 46, 52), outline=(140, 142, 146), width=3)
    draw.rectangle([318, 572, 396, 594], fill=(120, 218, 148))
    draw.ellipse([416, 570, 448, 602], fill=(180, 182, 186))
    # Pickup flap
    draw.rounded_rectangle([42, 686, 470, 846], radius=12, fill=(44, 48, 52), outline=(120, 124, 128), width=4)
    draw.rectangle([62, 706, 450, 756], fill=(74, 78, 84))
    img.save(os.path.join(OUT_DIR, "vending_front.png"))

    # Convenience store lit cooler wall
    img = Image.new("RGB", (1024, 512), (242, 246, 248))
    draw = ImageDraw.Draw(img)
    for shelf in range(4):
        sy = 108 + shelf * 116
        draw.rectangle([0, sy, 1024, sy + 14], fill=(192, 200, 206))
        for i in range(20):
            x = 22 + i * 50
            c = rng.choice(can_colors)
            bh = rng.randint(66, 86)
            draw.rounded_rectangle([x, sy - bh, x + 32, sy], radius=5, fill=c)
            draw.rectangle([x + 2, sy - bh + 22, x + 30, sy - bh + 40], fill=(248, 248, 244))
    # Vertical door mullions
    for mx in [256, 512, 768]:
        draw.rectangle([mx - 8, 0, mx + 8, 512], fill=(138, 148, 152))
    img.save(os.path.join(OUT_DIR, "store_cooler.png"))


def gen_window_curtain():
    S = 256
    img = Image.new("RGB", (S, S), (58, 62, 68))
    draw = ImageDraw.Draw(img)
    # Soft warm interior back glow behind pleated sheer curtains
    yy, xx = np.mgrid[0:S, 0:S]
    pleat = 0.5 + 0.5 * np.sin(xx * 0.24)
    top_grad = np.clip(1.0 - yy / S * 0.55, 0.2, 1.0)
    base = np.zeros((S, S, 3), dtype=np.float32)
    # Center strip shows dark interior room, edges show warm cream sheer curtains
    curtain = (np.abs(xx - S * 0.5) > S * 0.21).astype(np.float32)
    curtain = np.asarray(Image.fromarray((curtain * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(6)), dtype=np.float32) / 255.0
    room_r = 68 * top_grad
    room_g = 66 * top_grad
    room_b = 72 * top_grad
    c_r = (196 + pleat * 34) * top_grad
    c_g = (188 + pleat * 32) * top_grad
    c_b = (172 + pleat * 28) * top_grad
    base[..., 0] = room_r * (1 - curtain) + c_r * curtain
    base[..., 1] = room_g * (1 - curtain) + c_g * curtain
    base[..., 2] = room_b * (1 - curtain) + c_b * curtain
    # Horizontal window mullion bar shadow
    save_rgb(base, "window_curtain.png")


if __name__ == "__main__":
    gen_asphalt()
    gen_sidewalk()
    gen_tactile()
    gen_stucco()
    gen_brick()
    gen_wood()
    gen_tile_wall()
    gen_awning()
    gen_bark()
    gen_leaf_cluster()
    gen_manhole()
    gen_ac_grille()
    gen_signs()
    gen_vending_and_cooler()
    gen_window_curtain()
    print(f"Generated textures in {OUT_DIR}: {len(os.listdir(OUT_DIR))} files")

import math
import os
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

OUT_DIR = r"C:\Users\verti\.gemini\antigravity\scratch\svl-project\godot4\assets\textures\castle"
os.makedirs(OUT_DIR, exist_ok=True)

FONT_SERIF = r"C:\Windows\Fonts\NotoSerifSC-VF.ttf"
FONT_SANS_BOLD = r"C:\Windows\Fonts\Noto Sans SC Bold (TrueType).otf"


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
    pad = np.pad(grid, 2, mode="wrap")
    pimg = Image.fromarray((pad * 255).astype(np.uint8), mode="L")
    up = pimg.resize(((gw + 4) * scale, (gh + 4) * scale), Image.Resampling.BICUBIC)
    arr = np.asarray(up, dtype=np.float32) / 255.0
    m = 2 * scale
    crop = arr[m : m + h, m : m + w]
    if crop.shape != (h, w):
        crop = (
            np.asarray(
                Image.fromarray((crop * 255).astype(np.uint8)).resize((w, h), Image.Resampling.BICUBIC),
                dtype=np.float32,
            )
            / 255.0
        )
    return crop


def fbm_tileable(h, w, octaves=(64, 32, 16, 8, 4), weights=(0.38, 0.26, 0.18, 0.11, 0.07), seed=42):
    out = np.zeros((h, w), dtype=np.float32)
    for i, (sc, wt) in enumerate(zip(octaves, weights)):
        out += tileable_noise(h, w, sc, seed=seed + i * 37) * wt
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


def gen_marble_checker():
    """Dark veined obsidian-charcoal & warm antique-ivory checkerboard marble."""
    S = 512
    yy, xx = np.mgrid[0:S, 0:S].astype(np.float32)
    tile = 256
    ix = (xx // tile).astype(np.int32)
    iy = (yy // tile).astype(np.int32)
    checker = ((ix + iy) % 2) == 0

    # Grout lines
    gx = np.minimum(xx % tile, tile - (xx % tile))
    gy = np.minimum(yy % tile, tile - (yy % tile))
    grout = np.clip(1.0 - np.minimum(gx, gy) / 3.2, 0.0, 1.0)

    warp = fbm_tileable(S, S, (128, 64, 32, 16, 8), (0.4, 0.25, 0.18, 0.11, 0.06), seed=101)
    warp2 = fbm_tileable(S, S, (64, 32, 16, 8), (0.45, 0.28, 0.17, 0.10), seed=202)
    veins = np.abs(np.sin((xx * 0.018 + yy * 0.012) * math.pi + warp * 7.5))
    veins = np.power(1.0 - np.clip(veins, 0.0, 1.0), 10.0)
    veins_fine = np.power(1.0 - np.abs(np.sin((xx * 0.025 - yy * 0.02) * math.pi + warp2 * 5.0)), 14.0)

    # Dark tile: moody oil-painting slate-obsidian with faint gold/cool veins
    dr = 24 + warp * 14 + veins * 54 + veins_fine * 24
    dg = 22 + warp * 12 + veins * 46 + veins_fine * 26
    db = 29 + warp * 16 + veins * 52 + veins_fine * 34

    # Antique light tile: dusty warm taupe-marble (not blinding white!)
    lr = 132 + (warp - 0.5) * 28 - veins * 42 - veins_fine * 18
    lg = 120 + (warp - 0.5) * 26 - veins * 44 - veins_fine * 20
    lb = 112 + (warp - 0.5) * 24 - veins * 40 - veins_fine * 18

    r = np.where(checker, dr, lr)
    g = np.where(checker, dg, lg)
    b = np.where(checker, db, lb)

    # Soft oil-painting edge wear + dark grout
    r = r * (1.0 - grout * 0.72) + 14 * grout
    g = g * (1.0 - grout * 0.72) + 12 * grout
    b = b * (1.0 - grout * 0.72) + 16 * grout

    h = 0.85 - grout * 0.65 + (warp - 0.5) * 0.08 - veins * 0.04
    rough = np.where(checker, 0.22 + warp * 0.14, 0.30 + warp * 0.16)
    rough = np.clip(rough + grout * 0.55 + veins * 0.08, 0.12, 0.96) * 255.0

    save_rgb(np.stack([r, g, b], axis=-1), "marble_check_albedo.png")
    save_rgb(height_to_normal(h, strength=3.4), "marble_check_normal.png")
    save_gray(rough, "marble_check_rough.png")


def gen_damask_wall():
    """Victorian crimson-burgundy damask silk wallpaper (subtle ornate Gothic motifs)."""
    S = 512
    img = Image.new("RGB", (S, S), (58, 13, 19))
    draw = ImageDraw.Draw(img)

    # Subtle vertical silk stripes
    for x in range(0, S, 64):
        draw.rectangle([x, 0, x + 28, S], fill=(66, 15, 22))
        draw.rectangle([x + 28, 0, x + 31, S], fill=(48, 10, 15))

    mask = Image.new("L", (S, S), 0)
    md = ImageDraw.Draw(mask)
    centers = [(128, 128), (384, 128), (128, 384), (384, 384), (256, 256), (0, 0), (512, 0), (0, 512), (512, 512)]
    for cx, cy in centers:
        # Gothic quatrefoil / fleur medallion
        md.polygon([(cx, cy - 68), (cx + 26, cy - 18), (cx + 46, cy), (cx + 26, cy + 18),
                    (cx, cy + 68), (cx - 26, cy + 18), (cx - 46, cy), (cx - 26, cy - 18)], fill=175)
        md.polygon([(cx, cy - 46), (cx + 16, cy - 12), (cx + 28, cy), (cx + 16, cy + 12),
                    (cx, cy + 46), (cx - 16, cy + 12), (cx - 28, cy), (cx - 16, cy - 12)], fill=55)
        md.ellipse([cx - 11, cy - 11, cx + 11, cy + 11], fill=210)
        for ang_deg in range(0, 360, 45):
            ang = math.radians(ang_deg)
            px = cx + math.cos(ang) * 58
            py = cy + math.sin(ang) * 58
            md.ellipse([px - 7, py - 7, px + 7, py + 7], fill=135)
        # Curving acanthus diamond lattice
        for sx in (-1, 1):
            for sy in (-1, 1):
                pts = [
                    (cx + sx * 42, cy + sy * 16),
                    (cx + sx * 66, cy + sy * 48),
                    (cx + sx * 46, cy + sy * 78),
                    (cx + sx * 16, cy + sy * 54),
                ]
                md.line(pts, fill=140, width=5)

    mask = mask.filter(ImageFilter.GaussianBlur(radius=0.8))
    m_arr = np.asarray(mask, dtype=np.float32) / 255.0
    base = np.asarray(img, dtype=np.float32)
    weave = fbm_tileable(S, S, (64, 32, 8, 4), (0.4, 0.25, 0.2, 0.15), seed=303)
    brush = tileable_noise(S, S, 16, seed=304)

    # Raised embossed velvet-gold sheen motif
    r = base[:, :, 0] + m_arr * 42.0 + (weave - 0.5) * 16.0 - (1.0 - brush) * 6.0
    g = base[:, :, 1] + m_arr * 14.0 + (weave - 0.5) * 6.0
    b = base[:, :, 2] + m_arr * 8.0 + (weave - 0.5) * 8.0

    # Slight vertical patina/oil-painting grime toward bottom/edges
    h = 0.25 + m_arr * 0.58 + weave * 0.17
    rough = np.clip((0.78 - m_arr * 0.28 + weave * 0.12) * 255.0, 95, 235)

    save_rgb(np.stack([r, g, b], axis=-1), "damask_albedo.png")
    save_rgb(height_to_normal(h, strength=3.2), "damask_normal.png")
    save_gray(rough, "damask_rough.png")


def gen_dark_wood():
    """Carved antique dark walnut / mahogany wood panels."""
    S = 512
    yy, xx = np.mgrid[0:S, 0:S].astype(np.float32)
    grain_n = fbm_tileable(S, S, (64, 32, 16, 8, 4), (0.35, 0.25, 0.20, 0.12, 0.08), seed=404)
    rings = np.sin((xx * 0.085 + grain_n * 3.8) * math.pi) * 0.5 + 0.5
    fine = np.sin((xx * 0.52 + grain_n * 6.0) * math.pi) * 0.5 + 0.5
    wood = 0.65 * rings + 0.35 * fine

    r = 38 + wood * 34 + (grain_n - 0.5) * 12
    g = 22 + wood * 20 + (grain_n - 0.5) * 8
    b = 15 + wood * 12 + (grain_n - 0.5) * 6

    # Subtle paneled joints every 256px
    seam_x = np.minimum(xx % 256, 256 - (xx % 256))
    joint = np.clip(1.0 - seam_x / 3.5, 0.0, 1.0)
    r *= (1.0 - joint * 0.55)
    g *= (1.0 - joint * 0.55)
    b *= (1.0 - joint * 0.55)

    h = wood * 0.55 - joint * 0.45 + grain_n * 0.12
    rough = np.clip((0.52 - wood * 0.12 + joint * 0.30 + grain_n * 0.12) * 255.0, 80, 215)
    save_rgb(np.stack([r, g, b], axis=-1), "dark_wood_albedo.png")
    save_rgb(height_to_normal(h, strength=2.6), "dark_wood_normal.png")
    save_gray(rough, "dark_wood_rough.png")


def gen_gothic_stone():
    """Weathered dark slate-limestone ashlar blocks for pillars, walls & wet courtyard."""
    S = 512
    yy, xx = np.mgrid[0:S, 0:S].astype(np.float32)
    rows = 8
    row_h = S / rows
    row_idx = (yy // row_h).astype(np.int32)
    col_off = (row_idx % 2) * 64.0
    blk_w = 128.0
    bx = (xx + col_off) % blk_w
    by = yy % row_h
    mx = np.minimum(bx, blk_w - bx)
    my = np.minimum(by, row_h - by)
    mortar = np.clip(1.0 - np.minimum(mx, my) / 4.0, 0.0, 1.0)

    # Per-block tone variation
    blk_id = row_idx * 17 + (((xx + col_off) // blk_w).astype(np.int32) % 4) * 31
    tone = ((np.sin(blk_id * 12.9898) * 43758.5453) % 1.0)
    tone = np.abs(tone)

    noise = fbm_tileable(S, S, (64, 32, 16, 8, 4), (0.38, 0.25, 0.17, 0.12, 0.08), seed=505)
    moss = np.clip((fbm_tileable(S, S, (64, 32, 16), (0.5, 0.3, 0.2), seed=506) - 0.62) * 2.4, 0.0, 1.0)

    base = 46 + tone * 26 + (noise - 0.5) * 30
    r = base * 0.96 - moss * 12
    g = base * 0.98 + moss * 6
    b = base * 1.10 - moss * 10
    r = r * (1.0 - mortar * 0.7) + 18 * mortar
    g = g * (1.0 - mortar * 0.7) + 18 * mortar
    b = b * (1.0 - mortar * 0.7) + 24 * mortar

    h = 0.65 + (tone - 0.5) * 0.18 + (noise - 0.5) * 0.24 - mortar * 0.55
    rough = np.clip((0.72 - noise * 0.18 + mortar * 0.22 + moss * 0.15) * 255.0, 110, 248)
    save_rgb(np.stack([r, g, b], axis=-1), "gothic_stone_albedo.png")
    save_rgb(height_to_normal(h, strength=4.2), "gothic_stone_normal.png")
    save_gray(rough, "gothic_stone_rough.png")


def gen_velvet_carpet():
    """Plush crimson velvet runner carpet with ornate antique-gold woven borders."""
    W, H = 512, 1024
    img = Image.new("RGB", (W, H), (88, 12, 22))
    draw = ImageDraw.Draw(img)

    # Outer dark border & gilded filigree bands
    draw.rectangle([0, 0, W - 1, H - 1], fill=(56, 9, 15))
    draw.rectangle([16, 0, W - 17, H - 1], fill=(166, 128, 56))
    draw.rectangle([28, 0, W - 29, H - 1], fill=(66, 11, 18))
    draw.rectangle([52, 0, W - 53, H - 1], fill=(154, 116, 48))
    draw.rectangle([60, 0, W - 61, H - 1], fill=(98, 14, 24))
    # Subtle side woven gold vine ticks
    for y in range(0, H, 32):
        draw.polygon([(40, y + 6), (48, y + 16), (40, y + 26), (32, y + 16)], fill=(178, 142, 68))
        draw.polygon([(W - 40, y + 6), (W - 32, y + 16), (W - 40, y + 26), (W - 48, y + 16)], fill=(178, 142, 68))

    # Central repeating Gothic medallion pattern
    for cy in (256, 768):
        cx = W // 2
        draw.ellipse([cx - 120, cy - 150, cx + 120, cy + 150], outline=(168, 128, 58), width=4)
        draw.polygon([(cx, cy - 135), (cx + 95, cy), (cx, cy + 135), (cx - 95, cy)], outline=(146, 106, 44), width=3)
        draw.polygon([(cx, cy - 82), (cx + 58, cy), (cx, cy + 82), (cx - 58, cy)], fill=(76, 10, 18), outline=(176, 138, 62), width=3)
        draw.ellipse([cx - 26, cy - 26, cx + 26, cy + 26], fill=(142, 104, 42))
        draw.ellipse([cx - 14, cy - 14, cx + 14, cy + 14], fill=(82, 11, 20))

    # Plush fabric nap noise
    arr = np.asarray(img, dtype=np.float32)
    nap = fbm_tileable(H, W, (64, 32, 8, 4), (0.35, 0.25, 0.22, 0.18), seed=606)
    arr[:, :, 0] += (nap - 0.5) * 24
    arr[:, :, 1] += (nap - 0.5) * 8
    arr[:, :, 2] += (nap - 0.5) * 8
    save_rgb(arr, "velvet_carpet_albedo.png")
    save_rgb(height_to_normal(nap * 0.65, strength=2.0), "velvet_carpet_normal.png")


def gen_rose_window():
    """Hero circular Gothic stained-glass rose window (ruby, sapphire, antique gold, emerald)."""
    S = 1024
    cx, cy = S // 2, S // 2
    img = Image.new("RGBA", (S, S), (12, 14, 24, 255))
    draw = ImageDraw.Draw(img)

    # Outer radial stained glass glow rings
    rings = [
        (495, (18, 22, 34)),
        (468, (24, 36, 98)),
        (415, (132, 20, 38)),
        (335, (34, 62, 138)),
        (250, (168, 30, 48)),
        (165, (218, 162, 62)),
        (95, (196, 36, 56)),
    ]
    for r, col in rings:
        draw.ellipse([cx - r, cy - r, cx + r, cy + r], fill=col)

    # 12 ornate lancet petals radiating outward
    petals = 12
    for i in range(petals):
        a0 = i * (2 * math.pi / petals)
        a_mid = a0 + math.pi / petals
        # Bright outer glass wedge
        p_col = (210, 42, 68) if i % 2 == 0 else (64, 118, 228)
        g_col = (242, 188, 86) if i % 3 == 0 else (92, 162, 240)
        pts = [
            (cx + math.cos(a0) * 165, cy + math.sin(a0) * 165),
            (cx + math.cos(a0 + 0.09) * 320, cy + math.sin(a0 + 0.09) * 320),
            (cx + math.cos(a_mid) * 448, cy + math.sin(a_mid) * 448),
            (cx + math.cos(a0 + 2 * math.pi / petals - 0.09) * 320, cy + math.sin(a0 + 2 * math.pi / petals - 0.09) * 320),
            (cx + math.cos(a0 + 2 * math.pi / petals) * 165, cy + math.sin(a0 + 2 * math.pi / petals) * 165),
        ]
        draw.polygon(pts, fill=p_col, outline=(18, 14, 22), width=12)
        # Inner teardrop trefoil medallion
        tx = cx + math.cos(a_mid) * 368
        ty = cy + math.sin(a_mid) * 368
        draw.ellipse([tx - 46, ty - 46, tx + 46, ty + 46], fill=g_col, outline=(18, 14, 22), width=10)
        draw.ellipse([tx - 20, ty - 20, tx + 20, ty + 20], fill=(246, 224, 162), outline=(18, 14, 22), width=6)

        # Mid trefoil jewel
        mx = cx + math.cos(a_mid) * 240
        my = cy + math.sin(a_mid) * 240
        draw.ellipse([mx - 28, my - 28, mx + 28, my + 28], fill=(238, 178, 72) if i % 2 == 0 else (188, 34, 62), outline=(18, 14, 22), width=8)

        # Heavy black iron spoke bars
        draw.line([(cx, cy), (cx + math.cos(a0) * 490, cy + math.sin(a0) * 490)], fill=(14, 12, 18), width=14)

    # Center crimson rose medallion
    for i in range(8):
        ang = i * math.pi / 4
        px = cx + math.cos(ang) * 72
        py = cy + math.sin(ang) * 72
        draw.ellipse([px - 42, py - 42, px + 42, py + 42], fill=(238, 52, 72), outline=(16, 12, 18), width=9)
    draw.ellipse([cx - 58, cy - 58, cx + 58, cy + 58], fill=(248, 206, 112), outline=(16, 12, 18), width=12)
    draw.ellipse([cx - 28, cy - 28, cx + 28, cy + 28], fill=(192, 24, 44), outline=(16, 12, 18), width=8)

    # Heavy outer stone/lead tracery rings
    for r, w in [(486, 28), (455, 14), (318, 14), (178, 14), (112, 10)]:
        draw.ellipse([cx - r, cy - r, cx + r, cy + r], outline=(14, 12, 18), width=w)

    # Subtle glass watercolor mottling for authentic oil-painted luminescence
    arr = np.asarray(img.convert("RGB"), dtype=np.float32)
    mottle = fbm_tileable(S, S, (64, 32, 16, 8), (0.4, 0.3, 0.2, 0.1), seed=707)
    arr = arr * (0.82 + mottle[:, :, None] * 0.36)
    save_rgb(arr, "rose_window.png")


def gen_lancet_glass():
    """Tall pointed Gothic lancet stained-glass window texture."""
    W, H = 512, 1024
    img = Image.new("RGB", (W, H), (22, 34, 72))
    draw = ImageDraw.Draw(img)

    # Diamond lead quarrels (stormy sapphire + subtle ruby accents)
    step = 64
    for y in range(-step, H + step, step):
        for x in range(-step, W + step, step):
            pts = [(x, y - step // 2), (x + step // 2, y), (x, y + step // 2), (x - step // 2, y)]
            hval = ((x * 37 + y * 91) ^ 0x5A) % 100
            if hval < 20:
                col = (94, 34, 68)
            elif hval < 42:
                col = (44, 78, 152)
            elif hval < 68:
                col = (30, 56, 120)
            else:
                col = (56, 98, 178)
            draw.polygon(pts, fill=col, outline=(12, 12, 18), width=6)

    # Side ornate crimson & gold border bands
    for bx in (0, W - 54):
        draw.rectangle([bx, 0, bx + 54, H], fill=(118, 22, 38), outline=(12, 12, 18), width=8)
        for y in range(28, H, 72):
            draw.polygon([(bx + 27, y - 16), (bx + 42, y), (bx + 27, y + 16), (bx + 12, y)], fill=(214, 162, 68), outline=(12, 12, 18), width=4)

    # Central crimson crest diamond medallions
    for cy in (230, 520, 800):
        draw.ellipse([W // 2 - 76, cy - 102, W // 2 + 76, cy + 102], fill=(166, 26, 48), outline=(12, 12, 18), width=12)
        draw.polygon([(W // 2, cy - 82), (W // 2 + 52, cy), (W // 2, cy + 82), (W // 2 - 52, cy)], fill=(238, 182, 82), outline=(12, 12, 18), width=9)
        draw.ellipse([W // 2 - 22, cy - 22, W // 2 + 22, cy + 22], fill=(198, 28, 52), outline=(12, 12, 18), width=6)

    # Heavy vertical mullions & horizontal transoms
    draw.rectangle([W // 2 - 8, 0, W // 2 + 8, H], fill=(12, 11, 16))
    for ty in (360, 680):
        draw.rectangle([0, ty - 7, W, ty + 7], fill=(12, 11, 16))

    arr = np.asarray(img, dtype=np.float32)
    mottle = fbm_tileable(H, W, (64, 32, 16, 8), (0.4, 0.3, 0.2, 0.1), seed=708)
    arr = arr * (0.80 + mottle[:, :, None] * 0.40)
    save_rgb(arr, "lancet_glass.png")


def gen_paintings():
    """Two moody dark-oil-painting canvases for gilt wall frames."""
    # 1. Blood-moon Gothic castle silhouette over misty cliff
    W, H = 512, 640
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    sky = np.zeros((H, W, 3), dtype=np.float32)
    t = yy / float(H)
    sky[:, :, 0] = 16 + 44 * (t ** 1.4)
    sky[:, :, 1] = 18 + 22 * t
    sky[:, :, 2] = 42 + 28 * (1.0 - t)
    clouds = fbm_tileable(H, W, (128, 64, 32, 16), (0.45, 0.28, 0.17, 0.10), seed=801)
    sky[:, :, 0] += clouds * 26
    sky[:, :, 1] += clouds * 18
    sky[:, :, 2] += clouds * 30
    img1 = Image.fromarray(np.clip(sky, 0, 255).astype(np.uint8))
    d1 = ImageDraw.Draw(img1)
    # Huge crimson-amber moon
    mx, my, mr = 256, 200, 108
    for g in range(36, 0, -6):
        c = (min(255, 115 + g * 2), 26 + g, 34 + g)
        d1.ellipse([mx - mr - g, my - mr - g, mx + mr + g, my + mr + g], fill=c)
    d1.ellipse([mx - mr, my - mr, mx + mr, my + mr], fill=(214, 72, 62))
    d1.ellipse([mx - 88, my - 88, mx + 72, my + 78], fill=(236, 112, 82))
    # Jagged misty cliff & spire castle silhouette
    d1.polygon([(0, 640), (0, 440), (110, 410), (185, 365), (320, 362), (420, 430), (512, 465), (512, 640)], fill=(12, 11, 18))
    d1.rectangle([195, 290, 318, 375], fill=(10, 9, 15))
    for sx, sy, sw, sh in [(188, 175, 26, 140), (242, 125, 34, 185), (300, 195, 24, 125), (156, 250, 24, 115)]:
        d1.rectangle([sx, sy + 52, sx + sw, sy + sh], fill=(10, 9, 15))
        d1.polygon([(sx - 4, sy + 54), (sx + sw // 2, sy), (sx + sw + 4, sy + 54)], fill=(10, 9, 15))
    # Tiny glowing castle windows
    for wx, wy in [(200, 250), (254, 210), (262, 265), (308, 275), (226, 322), (272, 324)]:
        d1.rectangle([wx, wy, wx + 6, wy + 12], fill=(244, 168, 72))
    # Subtle canvas brushstroke grain + vignette
    a1 = np.asarray(img1, dtype=np.float32)
    vig = np.clip(1.0 - (((xx - W * 0.5) / (W * 0.65)) ** 2 + ((yy - H * 0.5) / (H * 0.65)) ** 2) * 0.55, 0.3, 1.0)
    a1 *= vig[:, :, None]
    save_rgb(a1, "painting_moon_castle.png")

    # 2. Still-life crimson rose & silver goblet (Baroque chiaroscuro)
    img2 = Image.new("RGB", (W, H), (16, 10, 14))
    d2 = ImageDraw.Draw(img2)
    # Soft warm spotlight oval behind bouquet
    for r in range(210, 10, -10):
        k = (210 - r) / 200.0
        d2.ellipse([256 - r, 290 - r * 1.15, 256 + r, 290 + r * 1.15],
                   fill=(int(18 + 56 * k), int(12 + 24 * k), int(15 + 16 * k)))
    # Marble table ledge
    d2.rectangle([0, 465, W, H], fill=(28, 18, 20))
    d2.line([(0, 465), (W, 465)], fill=(86, 62, 46), width=4)
    # Ornate silver goblet
    d2.polygon([(215, 360), (297, 360), (282, 445), (230, 445)], fill=(142, 138, 148), outline=(48, 42, 52), width=3)
    d2.rectangle([248, 442, 264, 522], fill=(122, 118, 128))
    d2.ellipse([205, 514, 307, 540], fill=(154, 148, 158), outline=(48, 42, 52), width=3)
    d2.ellipse([215, 350, 297, 370], fill=(120, 14, 28), outline=(188, 182, 192), width=4)
    # Deep velvet roses spilling over table
    for rx, ry, rr, c in [
        (170, 280, 56, (124, 16, 28)), (170, 280, 38, (172, 24, 38)), (170, 280, 18, (224, 52, 62)),
        (332, 245, 48, (112, 14, 26)), (332, 245, 30, (166, 22, 34)), (332, 245, 14, (218, 46, 58)),
        (258, 195, 52, (132, 18, 30)), (258, 195, 32, (186, 30, 42)), (258, 195, 15, (238, 72, 74)),
        (192, 522, 34, (138, 20, 32)), (192, 522, 18, (198, 42, 54)),
    ]:
        d2.ellipse([rx - rr, ry - rr, rx + rr, ry + rr], fill=c)
    a2 = np.asarray(img2, dtype=np.float32) * vig[:, :, None]
    save_rgb(a2, "painting_blood_rose.png")


def gen_wine_menu_and_crest():
    """Gold-foil Victorian framed menu behind the bar + carved crest over gate."""
    W, H = 768, 512
    img = Image.new("RGB", (W, H), (26, 12, 16))
    d = ImageDraw.Draw(img)
    d.rectangle([16, 16, W - 16, H - 16], outline=(196, 156, 78), width=5)
    d.rectangle([28, 28, W - 28, H - 28], outline=(136, 102, 48), width=2)

    f_title = get_font(FONT_SERIF, 46)
    f_sub = get_font(FONT_SERIF, 20)
    f_item = get_font(FONT_SERIF, 29)
    f_price = get_font(FONT_SERIF, 26)

    t = "绯红庄园 · 深夜酒单"
    tb = d.textbbox((0, 0), t, font=f_title)
    d.text(((W - (tb[2] - tb[0])) // 2, 52), t, font=f_title, fill=(238, 202, 118))
    sub = "CRIMSON MANOR  ·  CELLAR & HEARTH"
    sb = d.textbbox((0, 0), sub, font=f_sub)
    d.text(((W - (sb[2] - sb[0])) // 2, 114), sub, font=f_sub, fill=(176, 140, 82))
    d.line([(96, 154), (W - 96, 154)], fill=(172, 134, 68), width=2)

    items = [
        ("1.  猩红月露 · 夜莺酒庄", "¥88"),
        ("2.  午夜玫瑰黑茶", "¥42"),
        ("3.  烬火肉桂热红酒", "¥68"),
        ("4.  苍月接骨木苏打", "¥46"),
    ]
    y = 186
    for name, price in items:
        d.text((88, y), name, font=f_item, fill=(242, 224, 188))
        pb = d.textbbox((0, 0), price, font=f_price)
        d.text((W - 88 - (pb[2] - pb[0]), y + 4), price, font=f_price, fill=(228, 178, 92))
        y += 66

    d.text((235, H - 56), "按 E 点单  ·  按 F 举杯细饮", font=get_font(FONT_SERIF, 20), fill=(184, 148, 96))
    save_rgb(np.asarray(img), "sign_wine_menu.png")

    # Gothic Iron Gate Crest
    CW, CH = 768, 256
    cr = Image.new("RGB", (CW, CH), (22, 15, 19))
    cd = ImageDraw.Draw(cr)
    cd.rectangle([10, 10, CW - 10, CH - 10], outline=(186, 148, 72), width=6)
    cd.rectangle([24, 24, CW - 24, CH - 24], outline=(120, 92, 42), width=2)
    ct = "绯 红 庄 园"
    ctb = cd.textbbox((0, 0), ct, font=get_font(FONT_SERIF, 74))
    cd.text(((CW - (ctb[2] - ctb[0])) // 2, 48), ct, font=get_font(FONT_SERIF, 74), fill=(226, 188, 106))
    cs = "MANOR  DE  VELVET  ·  EST. 1848"
    csb = cd.textbbox((0, 0), cs, font=get_font(FONT_SERIF, 26))
    cd.text(((CW - (csb[2] - csb[0])) // 2, 162), cs, font=get_font(FONT_SERIF, 26), fill=(178, 134, 78))
    save_rgb(np.asarray(cr), "sign_crest.png")


if __name__ == "__main__":
    gen_marble_checker()
    gen_damask_wall()
    gen_dark_wood()
    gen_gothic_stone()
    gen_velvet_carpet()
    gen_rose_window()
    gen_lancet_glass()
    gen_paintings()
    gen_wine_menu_and_crest()
    print("Generated castle textures:", sorted(os.listdir(OUT_DIR)))

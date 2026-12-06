"""04.12: winter Escape/Quit background - procedural "flat lay" (view from above).

Muted dark-blue wooden boards with snow dust; frosted fir sprigs, pinecones, cotton,
cinnamon, star anise, berries and a pale bauble lie ONLY along the edges, so the
centre stays clear for the title, the message and the buttons of every Esc screen.
Everything is drawn here (no photo sources); fixed seed -> the same image each run.
The untouched previous art is kept in assets/ChristmasUI/source/.

    python tools/build_escape_decor.py [--preview out.png] [--seed N]
"""
import argparse
import math
import random
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / 'tools'))
from convert_ui_tga_to_blp import blp_encode  # noqa: E402

OUT = ROOT / 'assets/ChristmasUI/files/UI/WOS/Theme/ui_wos_escape-christmas.blp'
W, H = 1024, 512
K = 2                      # supersampling
SW, SH = W * K, H * K


def smooth_noise(rng, w, h, cell_w, cell_h):
    small = rng.random((max(2, h // cell_h + 2), max(2, w // cell_w + 2))).astype(np.float32)
    img = Image.fromarray((small * 255).astype(np.uint8), 'L').resize((w, h), Image.BICUBIC)
    return np.asarray(img, dtype=np.float32) / 255.0


def boards(rng):
    """Horizontal planks, dark muted navy, with grain, seams and light wear."""
    base = np.zeros((SH, SW, 3), np.float32)
    plank_h = SH / 4.0
    seams = [int(plank_h * i + rng.uniform(-8, 8) * K) for i in range(1, 4)]
    edges = [0] + seams + [SH]
    for i in range(4):
        y0, y1 = edges[i], edges[i + 1]
        h = y1 - y0
        tint = np.array([24, 38, 58], np.float32) * rng.uniform(0.92, 1.08)
        grain = smooth_noise(rng, SW, h, 260 * K, 3 * K)
        grain2 = smooth_noise(rng, SW, h, 60 * K, 1 * K)
        fine = rng.random((h, SW)).astype(np.float32)
        shade = 0.80 + 0.30 * grain + 0.12 * grain2 + 0.05 * fine
        # slightly darker towards each seam -> rounded plank edges
        yy = np.linspace(0, 1, h, dtype=np.float32)[:, None]
        shade *= 0.86 + 0.14 * np.clip(np.sin(np.pi * yy), 0, 1) ** 0.5
        base[y0:y1] = tint[None, None, :] * shade[..., None]
    for y in seams:
        base[max(0, y - 2 * K):y + 2 * K] *= 0.35
        base[y + 2 * K:y + 3 * K] *= 1.18
    # soft vignette keeps the eye in the centre
    yy, xx = np.mgrid[0:SH, 0:SW].astype(np.float32)
    d = ((xx / SW - 0.5) ** 2 * 1.2 + (yy / SH - 0.5) ** 2 * 2.0)
    base *= (1.05 - 0.55 * d)[..., None]
    return Image.fromarray(np.clip(base, 0, 255).astype(np.uint8), 'RGB').convert('RGBA')


def snow_dust(rng, img, count=900):
    layer = Image.new('RGBA', img.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    for _ in range(count):
        x, y = rng.uniform(0, SW), rng.uniform(0, SH)
        # denser near the edges, sparse in the middle
        edge = min(x / SW, 1 - x / SW, y / SH * 1.6, (1 - y / SH) * 1.6)
        if edge > 0.18 and rng.random() < 0.75:
            continue
        r = rng.choice([0.8, 1.0, 1.3, 1.6, 2.2]) * K
        a = int(rng.uniform(40, 150) * (0.6 if r > 2 * K else 1.0))
        d.ellipse([x - r, y - r, x + r, y + r], fill=(235, 242, 250, a))
    img.alpha_composite(layer.filter(ImageFilter.GaussianBlur(0.6 * K)))


def with_shadow(img, layer, dx=4, dy=6, blur=6, opacity=0.55):
    a = np.asarray(layer.getchannel('A'), np.float32) * opacity
    sh = Image.new('RGBA', layer.size, (4, 8, 16, 0))
    sh.putalpha(Image.fromarray(a.astype(np.uint8), 'L'))
    sh = sh.filter(ImageFilter.GaussianBlur(blur * K))
    img.alpha_composite(sh, (dx * K, dy * K))
    img.alpha_composite(layer)


def lerp(c1, c2, t):
    return tuple(int(a + (b - a) * t) for a, b in zip(c1, c2))


def fir_sprig(rng, x, y, angle, length, frost=0.6, side=True):
    """Frosted fir branch: curved stem, needles both sides, a few side twigs."""
    layer = Image.new('RGBA', (SW, SH), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)

    def branch(x, y, angle, length, width, depth):
        steps = int(length / (2 * K)) + 2
        bend = rng.uniform(-0.25, 0.25)
        pts = []
        for i in range(steps):
            t = i / (steps - 1)
            a = angle + bend * t
            pts.append((x + math.cos(a) * length * t, y + math.sin(a) * length * t))
        d.line(pts, fill=(70, 62, 52, 255), width=max(1, int(width)))
        for i in range(1, steps):
            t = i / (steps - 1)
            px, py = pts[i]
            a = angle + bend * t
            nlen = (26 * K) * (1.0 - 0.55 * t) * (length / (220 * K)) ** 0.3
            for sgn in (-1, 1):
                na = a + sgn * rng.uniform(0.75, 1.05)
                ex = px + math.cos(na) * nlen * rng.uniform(0.8, 1.1)
                ey = py + math.sin(na) * nlen * rng.uniform(0.8, 1.1)
                f = min(1.0, frost * rng.uniform(0.6, 1.4) + 0.25 * t)
                col = lerp((40, 64, 62), (176, 192, 204), f)
                d.line([(px, py), (ex, ey)], fill=col + (255,), width=max(1, int(1.6 * K)))
                if rng.random() < frost * 0.25:
                    r = rng.uniform(1.2, 2.2) * K
                    d.ellipse([ex - r, ey - r, ex + r, ey + r], fill=(224, 232, 240, 200))
            if depth > 0 and i % max(3, steps // 4) == 0 and 0.15 < t < 0.75:
                for sgn in (-1, 1):
                    if rng.random() < 0.8:
                        branch(px, py, a + sgn * rng.uniform(0.55, 0.85), length * rng.uniform(0.35, 0.5), width * 0.6, depth - 1)

    branch(x * K, y * K, angle, length * K, 2.6 * K, 1 if side else 0)
    return layer.filter(ImageFilter.GaussianBlur(0.35 * K))


def pinecone(rng, x, y, length, angle, frost=0.7):
    """Side view of a cone: egg silhouette, staggered rows of scales, tips down."""
    size = int(length * K * 1.5)
    layer = Image.new('RGBA', (size, size), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    c = size / 2
    L = length * K
    rows = 8
    sh = L / rows * 1.35
    # bottom row first: every upper row overlaps the base of the row below it
    for row in range(rows, -1, -1):
        t = row / rows                     # 0 = top (stem), 1 = bottom tip
        cy = c - L / 2 + L * t
        prof = math.sin(math.pi * (0.12 + 0.80 * t)) ** 0.8   # widest a bit below the middle
        half = L * 0.30 * prof + 2 * K
        n = 3
        for j in range(n):
            u = (j + 0.5 * (row % 2) + 0.25) / n * 2 - 1     # -1..1 across the cone
            if abs(u) > 1:
                continue
            sx = c + u * half
            sw = half / n * 1.25 * (0.55 + 0.45 * math.cos(u * math.pi / 2))
            col = lerp((64, 44, 32), (128, 92, 64), 0.35 + 0.4 * math.cos(u * math.pi / 2) + rng.uniform(-0.1, 0.1))
            d.ellipse([sx - sw, cy - sh * 0.55, sx + sw, cy + sh * 0.45], fill=(46, 32, 24, 255))
            d.ellipse([sx - sw * 0.86, cy - sh * 0.30, sx + sw * 0.86, cy + sh * 0.40], fill=col + (255,))
            d.ellipse([sx - sw * 0.5, cy + sh * 0.02, sx + sw * 0.5, cy + sh * 0.34], fill=lerp(col, (170, 130, 96), 0.35) + (255,))
            if rng.random() < frost:
                d.ellipse([sx - sw * 0.62, cy + sh * 0.18, sx + sw * 0.62, cy + sh * 0.46], fill=(222, 230, 238, 225))
    d.line([(c, c - L / 2 - sh * 0.6), (c + 2 * K, c - L / 2 - sh * 1.1)], fill=(70, 50, 36, 255), width=3 * K)
    layer = layer.filter(ImageFilter.GaussianBlur(0.45 * K))
    layer = layer.rotate(math.degrees(-angle), resample=Image.BICUBIC)
    full = Image.new('RGBA', (SW, SH), (0, 0, 0, 0))
    full.alpha_composite(layer, (int(x * K - size / 2), int(y * K - size / 2)))
    return full


def ball(layer, cx, cy, r, base, light=(255, 255, 255)):
    """Shaded sphere into an existing RGBA layer (numpy radial shading)."""
    x0, y0 = int(cx - r - 2), int(cy - r - 2)
    n = int(2 * r + 5)
    yy, xx = np.mgrid[0:n, 0:n].astype(np.float32)
    dx, dy = (xx + x0 - cx) / r, (yy + y0 - cy) / r
    rr = dx * dx + dy * dy
    inside = np.clip((1.0 - rr) * r * 0.8, 0, 1)
    nz = np.sqrt(np.clip(1 - rr, 0, 1))
    lam = np.clip(-0.45 * dx - 0.55 * dy + 0.70 * nz, 0, 1)
    spec = np.clip((lam - 0.86) / 0.14, 0, 1) ** 2
    col = np.array(base, np.float32)[None, None] * (0.35 + 0.75 * lam[..., None])
    col = col + (np.array(light, np.float32)[None, None] - col) * spec[..., None] * 0.85
    rgba = np.dstack([np.clip(col, 0, 255), inside * 255]).astype(np.uint8)
    layer.alpha_composite(Image.fromarray(rgba, 'RGBA'), (x0, y0))


def bauble(x, y, r, base):
    layer = Image.new('RGBA', (SW, SH), (0, 0, 0, 0))
    ball(layer, x * K, y * K, r * K, base)
    d = ImageDraw.Draw(layer)
    cw, ch = r * 0.34 * K, r * 0.26 * K
    top = (y - r) * K
    d.rounded_rectangle([x * K - cw, top - ch, x * K + cw, top + ch * 0.4], radius=2 * K, fill=(150, 140, 120, 255))
    d.arc([x * K - cw * 0.6, top - ch * 2.2, x * K + cw * 0.6, top - ch * 0.6], 180, 360, fill=(170, 160, 140, 255), width=2 * K)
    return layer


def cotton(rng, x, y, r):
    layer = Image.new('RGBA', (SW, SH), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    cx, cy, R = x * K, y * K, r * K
    for i in range(5):  # dry sepals behind
        a = i * 2 * math.pi / 5 + 0.3
        px, py = cx + math.cos(a) * R * 0.95, cy + math.sin(a) * R * 0.95
        d.polygon([(cx, cy), (px + math.cos(a + 1.6) * R * 0.3, py + math.sin(a + 1.6) * R * 0.3),
                   (cx + math.cos(a) * R * 1.15, cy + math.sin(a) * R * 1.15),
                   (px + math.cos(a - 1.6) * R * 0.3, py + math.sin(a - 1.6) * R * 0.3)], fill=(92, 66, 48, 255))
    for i in range(4):
        a = i * math.pi / 2 + rng.uniform(-0.2, 0.2) + 0.7
        ball(layer, cx + math.cos(a) * R * 0.42, cy + math.sin(a) * R * 0.42, R * 0.52, (212, 214, 218))
    ball(layer, cx, cy, R * 0.45, (218, 220, 224))
    return layer.filter(ImageFilter.GaussianBlur(0.8 * K))


def cinnamon(x, y, length, angle, thick=15):
    size = int(length * K * 1.2)
    layer = Image.new('RGBA', (size, size), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    c, L, T = size / 2, length * K, thick * K
    d.rounded_rectangle([c - L / 2, c - T / 2, c + L / 2, c + T / 2], radius=T * 0.45, fill=(112, 70, 46, 255))
    d.rounded_rectangle([c - L / 2, c - T / 2, c + L / 2, c - T * 0.1], radius=T * 0.3, fill=(140, 92, 62, 255))
    d.line([(c - L / 2 + T * 0.3, c + T * 0.05), (c + L / 2 - T * 0.3, c + T * 0.05)], fill=(78, 46, 30, 255), width=max(1, K))
    d.ellipse([c + L / 2 - T * 0.7, c - T / 2, c + L / 2 + T * 0.1, c + T / 2], fill=(96, 58, 38, 255))
    d.arc([c + L / 2 - T * 0.55, c - T * 0.35, c + L / 2 - T * 0.05, c + T * 0.35], 90, 300, fill=(150, 104, 72, 255), width=max(1, K))
    layer = layer.rotate(math.degrees(-angle), resample=Image.BICUBIC)
    full = Image.new('RGBA', (SW, SH), (0, 0, 0, 0))
    full.alpha_composite(layer, (int(x * K - size / 2), int(y * K - size / 2)))
    return full.filter(ImageFilter.GaussianBlur(0.3 * K))


def star_anise(rng, x, y, r, angle=0.0):
    layer = Image.new('RGBA', (SW, SH), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    cx, cy, R = x * K, y * K, r * K
    for i in range(8):
        a = angle + i * math.pi / 4 + rng.uniform(-0.06, 0.06)
        tip = (cx + math.cos(a) * R, cy + math.sin(a) * R)
        l = (cx + math.cos(a + 0.35) * R * 0.38, cy + math.sin(a + 0.35) * R * 0.38)
        rt = (cx + math.cos(a - 0.35) * R * 0.38, cy + math.sin(a - 0.35) * R * 0.38)
        d.polygon([(cx, cy), l, tip, rt], fill=(96, 56, 36, 255), outline=(58, 32, 22, 255))
        sx, sy = cx + math.cos(a) * R * 0.5, cy + math.sin(a) * R * 0.5
        s = R * 0.11
        d.ellipse([sx - s, sy - s, sx + s, sy + s], fill=(150, 108, 66, 255))
    d.ellipse([cx - R * 0.12, cy - R * 0.12, cx + R * 0.12, cy + R * 0.12], fill=(70, 40, 26, 255))
    return layer.filter(ImageFilter.GaussianBlur(0.4 * K))


def berries(rng, x, y, count=6, spread=14):
    layer = Image.new('RGBA', (SW, SH), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    pts = [(x + rng.uniform(-spread, spread), y + rng.uniform(-spread, spread)) for _ in range(count)]
    for px, py in pts:
        d.line([(x * K, (y + spread * 2.2) * K), (px * K, py * K)], fill=(78, 70, 56, 255), width=max(1, int(1.2 * K)))
    for px, py in pts:
        frosty = rng.random() < 0.45
        base = (206, 208, 214) if frosty else (150, 72, 84)
        ball(layer, px * K, py * K, rng.uniform(4.5, 6.5) * K, base)
    return layer


def build(seed=1204):
    rng = random.Random(seed)
    nrng = np.random.default_rng(seed)
    img = boards(nrng)
    snow_dust(rng, img)

    items = []
    # top-left corner
    items.append(fir_sprig(rng, -20, 10, 0.42, 250, frost=0.40))
    items.append(fir_sprig(rng, -10, 150, -0.15, 150, frost=0.32))
    items.append(pinecone(rng, 92, 62, 86, 0.9, frost=0.5))
    items.append(cotton(rng, 205, 6, 30))
    items.append(star_anise(rng, 30, 232, 17, 0.2))
    # top-right corner
    items.append(fir_sprig(rng, 1046, 30, math.pi - 0.38, 260, frost=0.42))
    items.append(berries(rng, 830, 22, count=7))
    items.append(cotton(rng, 945, 92, 28))
    items.append(cinnamon(1000, 232, 120, 1.48))
    # right edge
    items.append(bauble(982, 345, 22, (196, 202, 210)))
    # bottom edge (below the buttons)
    items.append(cotton(rng, 22, 488, 32))
    items.append(pinecone(rng, 126, 488, 84, -1.3, frost=0.55))
    items.append(cinnamon(318, 500, 150, 0.08))
    items.append(star_anise(rng, 470, 500, 19, 0.5))
    items.append(berries(rng, 610, 490, count=6))
    items.append(pinecone(rng, 762, 494, 76, 1.7, frost=0.6))
    items.append(fir_sprig(rng, 1050, 520, math.pi + 0.35, 230, frost=0.40))
    items.append(star_anise(rng, 905, 478, 15, 1.1))
    for layer in items:
        with_shadow(img, layer)

    # a lighter dusting over everything ties the objects into the scene
    snow_dust(rng, img, count=260)
    out = img.resize((W, H), Image.LANCZOS).convert('RGB')
    return out


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--preview')
    ap.add_argument('--seed', type=int, default=1204)
    args = ap.parse_args()
    img = build(args.seed)
    if args.preview:
        img.save(args.preview)
        return
    OUT.write_bytes(blp_encode(img.convert('RGBA'), 80))
    print('wrote', OUT.relative_to(ROOT))


if __name__ == '__main__':
    main()

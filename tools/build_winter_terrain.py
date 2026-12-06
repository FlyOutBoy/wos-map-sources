"""Generate the winter terrain set from the summer originals (04.12).

Source (never modified):  assets/SummerTerrain/{TerrainArt,ReplaceableTextures}/**
Output:                   assets/WinterTerrain/{TerrainArt,ReplaceableTextures}/**
Season switch:            assets/terrain_season.txt  (winter | summer), read by install_project_assets.py

Every texture keeps the original transition alpha (tile masks) byte-for-byte (upscaled x2 for the
two HD snow layers). Colour is rebuilt per 64/128 px tile: a periodic base layer (identical on all tile
borders, so neighbours stay seamless) plus a per-tile unique layer faded out near the borders, so every
variation tile carries its own details (ripples, hoarfrost, tracks, berries, puddles...).

    python tools/build_winter_terrain.py            # build all + preview PNGs in assets/WinterTerrain/_preview
    python tools/build_winter_terrain.py --only Lords_Grass
"""
from pathlib import Path
from io import BytesIO
import argparse
import math
import struct

import numpy as np
from PIL import Image, ImageChops

ROOT = Path(__file__).resolve().parents[1]
SRC = ROOT / 'assets/SummerTerrain'
DST = ROOT / 'assets/WinterTerrain'
QUALITY = 92

# ----------------------------------------------------------------------------- BLP io

def blp_decode(path):
    d = Path(path).read_bytes()
    magic, comp, abits, w, h, _ptype, _sub = struct.unpack_from('<4s6I', d, 0)
    assert magic == b'BLP1', path
    offs = struct.unpack_from('<16I', d, 28)
    sizes = struct.unpack_from('<16I', d, 92)
    if comp == 0:
        hlen = struct.unpack_from('<I', d, 156)[0]
        im = Image.open(BytesIO(d[160:160 + hlen] + d[offs[0]:offs[0] + sizes[0]]))
        raw = 255 - np.array(im) if im.mode == 'CMYK' else np.array(im.convert('RGBA'))
        b, g, r, a = (raw[..., i] for i in range(4))
        if abits == 0:
            a = np.full_like(a, 255)
        return np.dstack([r, g, b, a]).astype(np.uint8)
    pal = np.frombuffer(d[156:156 + 1024], np.uint8).reshape(256, 4)
    idx = np.frombuffer(d[offs[0]:offs[0] + w * h], np.uint8).reshape(h, w)
    rgb = pal[idx][..., [2, 1, 0]]
    if abits == 8:
        a = np.frombuffer(d[offs[0] + w * h:offs[0] + 2 * w * h], np.uint8).reshape(h, w)
    else:
        a = np.full((h, w), 255, np.uint8)
    return np.dstack([rgb, a]).astype(np.uint8)


def _strip_app14(jpeg):
    out, p = bytearray(jpeg[:2]), 2
    while p < len(jpeg):
        marker = jpeg[p + 1]
        if marker == 0xDA:
            out += jpeg[p:]
            break
        length = struct.unpack_from('>H', jpeg, p + 2)[0]
        if marker != 0xEE:
            out += jpeg[p:p + 2 + length]
        p += 2 + length
    return bytes(out)


def blp_encode(rgba, quality=QUALITY):
    image = Image.fromarray(rgba, 'RGBA')
    levels, level = [], image
    while True:
        r, g, b, a = level.split()
        cmyk = Image.merge('CMYK', [ImageChops.invert(ch) for ch in (b, g, r, a)])
        buf = BytesIO()
        cmyk.save(buf, 'JPEG', quality=quality, subsampling=0)
        levels.append(_strip_app14(buf.getvalue()))
        if level.size == (1, 1) or len(levels) == 16:
            break
        level = level.resize((max(1, level.width // 2), max(1, level.height // 2)), Image.Resampling.LANCZOS)
    offsets, at = [], 160
    for data in levels:
        offsets.append(at)
        at += len(data)
    header = struct.pack('<4s6I', b'BLP1', 0, 8, image.width, image.height, 4, 1)
    header += struct.pack('<16I', *(offsets + [0] * (16 - len(offsets))))
    header += struct.pack('<16I', *([len(x) for x in levels] + [0] * (16 - len(levels))))
    return header + struct.pack('<I', 0) + b''.join(levels)

# ----------------------------------------------------------------------------- math helpers

def smooth(e0, e1, x):
    t = np.clip((x - e0) / (e1 - e0), 0.0, 1.0)
    return t * t * (3 - 2 * t)


def pnoise(n, scale, rng, m=None):
    """Periodic (n x n) gaussian-filtered noise, feature size ~scale px, std 1."""
    m = m or n
    white = rng.standard_normal((m, n))
    fy = np.fft.fftfreq(m)[:, None]
    fx = np.fft.fftfreq(n)[None, :]
    filt = np.exp(-((fx * fx + fy * fy) * (scale * scale) * 2.5))
    out = np.real(np.fft.ifft2(np.fft.fft2(white) * filt))
    return (out - out.mean()) / (out.std() + 1e-9)


def fbm(n, scale, rng, octaves=4, gain=0.5):
    out, amp, total = np.zeros((n, n)), 1.0, 0.0
    for _ in range(octaves):
        out += pnoise(n, scale, rng) * amp
        total += amp
        amp *= gain
        scale = max(scale / 2.0, 0.7)
    return out / total


def blur(a, sigma):
    """Wrap-around gaussian blur (tiles are periodic at their borders)."""
    if sigma <= 0:
        return a
    m, n = a.shape
    fy = np.fft.fftfreq(m)[:, None]
    fx = np.fft.fftfreq(n)[None, :]
    filt = np.exp(-2 * (math.pi ** 2) * (sigma ** 2) * (fx * fx + fy * fy))
    return np.real(np.fft.ifft2(np.fft.fft2(a) * filt))


def window(n, margin):
    x = np.arange(n, dtype=float)
    e = np.minimum(x, n - 1 - x)
    w = smooth(0, margin, e)
    return w[:, None] * w[None, :]


def grid(n):
    y, x = np.mgrid[0:n, 0:n].astype(float)
    return x, y


def seg_dist(x, y, x0, y0, x1, y1):
    dx, dy = x1 - x0, y1 - y0
    L = dx * dx + dy * dy + 1e-9
    t = np.clip(((x - x0) * dx + (y - y0) * dy) / L, 0, 1)
    return np.hypot(x - (x0 + t * dx), y - (y0 + t * dy))


def ellipse(x, y, cx, cy, rx, ry, ang=0.0):
    c, s = math.cos(ang), math.sin(ang)
    u = ((x - cx) * c + (y - cy) * s) / rx
    v = (-(x - cx) * s + (y - cy) * c) / ry
    return np.sqrt(u * u + v * v)


def lum(rgb):
    return rgb[..., 0] * 0.299 + rgb[..., 1] * 0.587 + rgb[..., 2] * 0.114


def mix(a, b, t):
    t = t[..., None] if np.ndim(t) == 2 else t
    return a + (b - a) * t


def shade(h, light=(-0.55, -0.62, 0.56), strength=1.0):
    gx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * 0.5 * strength
    gy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * 0.5 * strength
    nz = 1.0 / np.sqrt(gx * gx + gy * gy + 1)
    nx, ny = -gx * nz, -gy * nz
    lx, ly, lz = light
    ln = math.sqrt(lx * lx + ly * ly + lz * lz)
    d = (nx * lx + ny * ly + nz * lz) / ln
    flat = lz / ln
    return d, flat, (nx, ny, nz)


class Layer:
    """Per-tile accumulation: height, gloss, colour overlays (painted after shading), glints."""

    def __init__(self, n):
        self.n = n
        self.h = np.zeros((n, n))
        self.gloss = np.zeros((n, n))
        self.ice = np.zeros((n, n))        # 0..1 glazed ice tint
        self.soil = np.zeros((n, n))       # 0..1 exposed frozen ground
        self.over = []                     # (alpha map, rgb)
        self.glint = np.zeros((n, n))

    def paint(self, alpha, rgb):
        self.over.append((np.clip(alpha, 0, 1), np.array(rgb, float)))

# ----------------------------------------------------------------------------- feature stamps

def frost_dendrite(L, rng, cx, cy, size, x, y, alpha=0.95):
    """Six-armed hoarfrost crystal with side branches (fern-like)."""
    d = np.full_like(x, 99.0)
    rot = rng.uniform(0, math.pi / 3)
    for k in range(6):
        a = rot + k * math.pi / 3
        ln = size * rng.uniform(0.75, 1.1)
        ex, ey = cx + math.cos(a) * ln, cy + math.sin(a) * ln
        d = np.minimum(d, seg_dist(x, y, cx, cy, ex, ey))
        steps = max(2, int(ln / 3))
        for s in range(1, steps):
            t = s / steps
            bx, by = cx + math.cos(a) * ln * t, cy + math.sin(a) * ln * t
            bl = ln * (1 - t) * 0.55
            for sgn in (-1, 1):
                ba = a + sgn * math.pi / 3
                d = np.minimum(d, seg_dist(x, y, bx, by, bx + math.cos(ba) * bl, by + math.sin(ba) * bl))
    line = smooth(1.15, 0.35, d)
    shadow = smooth(1.6, 0.6, np.roll(np.roll(d, -1, 0), -1, 1))  # (unused offset look) soft blue under-line
    L.paint(shadow * 0.35, (0.56, 0.68, 0.90))
    L.paint(line * alpha, (1.0, 1.0, 1.0))
    L.h += line * 0.25
    L.glint += line * (rng.random(x.shape) > 0.93) * 0.9


def hoarfrost_cluster(L, rng, cx, cy, radius, count, x, y):
    for _ in range(count):
        a, r = rng.uniform(0, 2 * math.pi), radius * math.sqrt(rng.random())
        frost_dendrite(L, rng, cx + math.cos(a) * r, cy + math.sin(a) * r, rng.uniform(3.5, 8.5), x, y)


def ripples(n, rng, k=(7, 4), warp=2.6, scale_px=40):
    x, y = grid(n)
    wv = pnoise(n, scale_px, rng)
    ph = 2 * math.pi * (k[0] * x + k[1] * y) / n + warp * wv
    s = (np.sin(ph) + 1) * 0.5
    return s ** 1.7  # sharp crest, long lee slope


def crust(L, rng, x, y, cx, cy, r, crack_col=(0.55, 0.66, 0.84)):
    n = L.n
    blob = ellipse(x, y, cx, cy, r, r * rng.uniform(0.55, 0.9), rng.uniform(0, math.pi))
    blob = blob + pnoise(n, 7, rng) * 0.18
    m = smooth(1.0, 0.8, blob)
    L.h = L.h * (1 - m * 0.75) + m * 0.15
    L.gloss += m * 0.75
    # cracks: a few random polylines inside the patch
    d = np.full_like(x, 99.0)
    for _ in range(rng.integers(2, 5)):
        px, py = cx + rng.uniform(-r, r) * 0.6, cy + rng.uniform(-r, r) * 0.6
        a = rng.uniform(0, 2 * math.pi)
        for _ in range(rng.integers(3, 6)):
            ln = rng.uniform(3, 8)
            nx, ny = px + math.cos(a) * ln, py + math.sin(a) * ln
            d = np.minimum(d, seg_dist(x, y, px, py, nx, ny))
            px, py, a = nx, ny, a + rng.uniform(-0.9, 0.9)
    c = smooth(1.0, 0.2, d) * m
    L.paint(c * 0.65, crack_col)
    L.paint(smooth(1.8, 0.8, np.roll(d, 1, 1)) * m * (1 - c) * 0.35, (1, 1, 1))
    L.glint += m * (rng.random(x.shape) > 0.985) * 1.0


def hare_tracks(L, rng, x, y, cx, cy, ang):
    c, s = math.cos(ang), math.sin(ang)
    for step in (-0.5, 0.5):
        bx, by = cx + c * step * 17, cy + s * step * 17
        prints = [(-7, -1.5, 2.2, 3.0), (-3, 1.5, 2.2, 3.0), (5, -3.5, 2.6, 6.0), (5, 3.5, 2.6, 6.0)]
        for (u, v, rx, ry) in prints:
            px, py = bx + c * u - s * v, by + s * u + c * v
            e = ellipse(x, y, px, py, ry, rx, ang)
            dimple = smooth(1.0, 0.2, e)
            L.h -= dimple * 1.6
            L.paint(dimple * 0.22, (0.52, 0.62, 0.86))


def bird_tracks(L, rng, x, y, cx, cy, ang):
    c, s = math.cos(ang), math.sin(ang)
    d = np.full_like(x, 99.0)
    for i in range(-2, 3):
        side = 1 if i % 2 else -1
        bx = cx + c * i * 7 - s * side * 2.5
        by = cy + s * i * 7 + c * side * 2.5
        a = ang + rng.uniform(-0.25, 0.25)
        for da in (-0.55, 0.0, 0.55):
            d = np.minimum(d, seg_dist(x, y, bx, by, bx + math.cos(a + da) * 5, by + math.sin(a + da) * 5))
        d = np.minimum(d, seg_dist(x, y, bx, by, bx - math.cos(a) * 3, by - math.sin(a) * 3))
    m = smooth(1.1, 0.3, d)
    L.h -= m * 0.9
    L.paint(m * 0.28, (0.48, 0.58, 0.82))


def boot_prints(L, rng, x, y, cx, cy, ang, count=4):
    c, s = math.cos(ang), math.sin(ang)
    for i in range(count):
        side = 1 if i % 2 else -1
        u = (i - (count - 1) / 2) * 13
        px, py = cx + c * u - s * side * 4, cy + s * u + c * side * 4
        sole = ellipse(x, y, px + c * 2, py + s * 2, 5.0, 2.8, ang)
        heel = ellipse(x, y, px - c * 5, py - s * 5, 2.4, 2.6, ang)
        m = np.maximum(smooth(1.0, 0.55, sole), smooth(1.0, 0.55, heel))
        tread = (np.sin(((x - px) * c + (y - py) * s) * 1.9) > 0.2) * m
        L.h -= m * 1.4 - tread * 0.25
        L.paint(m * 0.25, (0.42, 0.48, 0.62))


def ruts(L, rng, x, y, cx, cy, ang):
    c, s = math.cos(ang), math.sin(ang)
    n = L.n
    dist = -(x - cx) * s + (y - cy) * c
    wob = pnoise(n, 10, rng) * 0.5
    for side in (-1, 1):
        e = np.abs(dist - 5 * side - wob)
        m = smooth(1.8, 0.6, e)
        L.h -= m * 0.9
        L.paint(m * 0.18, (0.40, 0.46, 0.58))


def berries(L, rng, x, y, cx, cy):
    for _ in range(rng.integers(2, 4)):  # leaves under
        a = rng.uniform(0, 2 * math.pi)
        lx, ly = cx + math.cos(a) * 5, cy + math.sin(a) * 5
        e = ellipse(x, y, lx, ly, 6.5, 2.6, a)
        m = smooth(1.0, 0.7, e)
        vein = smooth(0.8, 0.1, np.abs(-(x - lx) * math.sin(a) + (y - ly) * math.cos(a))) * m
        L.paint(m, (0.16, 0.27, 0.17))
        L.paint(vein * 0.5, (0.30, 0.42, 0.26))
        L.h += m * 0.3
    for _ in range(rng.integers(5, 9)):
        bx, by = cx + rng.normal(0, 3.2), cy + rng.normal(0, 3.2)
        rr = rng.uniform(1.9, 2.7)
        e = np.hypot(x - bx, y - by) / rr
        m = smooth(1.05, 0.75, e)
        rim = smooth(0.4, 1.0, e) * m
        L.paint(m, (0.78, 0.06, 0.08))
        L.paint(rim * 0.55, (0.38, 0.02, 0.05))
        hl = smooth(0.55, 0.0, np.hypot(x - bx + rr * 0.35, y - by + rr * 0.35) / rr) * m
        L.paint(hl * 0.9, (1.0, 0.78, 0.74))
        L.h += m * 0.6
    cap = smooth(1.0, 0.6, ellipse(x, y, cx - 2, cy - 3, 7, 3.5, -0.4))
    L.paint(cap * 0.75 * (pnoise(L.n, 2, rng) > -0.2), (0.97, 0.98, 1.0))


def needles(L, rng, x, y, cx, cy, count, spread):
    d = np.full_like(x, 99.0)
    for _ in range(count):
        px, py = cx + rng.normal(0, spread), cy + rng.normal(0, spread)
        a = rng.uniform(0, 2 * math.pi)
        ln = rng.uniform(4, 8)
        d = np.minimum(d, seg_dist(x, y, px, py, px + math.cos(a) * ln, py + math.sin(a) * ln))
    m = smooth(0.9, 0.25, d)
    L.paint(m * 0.95, (0.22, 0.26, 0.14))
    L.h += m * 0.15


def pine_cone(L, rng, x, y, cx, cy):
    a = rng.uniform(0, math.pi)
    e = ellipse(x, y, cx, cy, 9, 5.5, a)
    m = smooth(1.0, 0.8, e)
    u = (x - cx) * math.cos(a) + (y - cy) * math.sin(a)
    v = -(x - cx) * math.sin(a) + (y - cy) * math.cos(a)
    scales = (np.sin(u * 1.4 + np.abs(v) * 1.2) > 0.1)
    L.paint(m, (0.36, 0.22, 0.12))
    L.paint(m * scales * 0.6, (0.22, 0.12, 0.06))
    L.h += m * (1 - e) * 2.2
    snow = m * smooth(0.0, -3.0, u * 0.3 + v * 0.7 - 1)
    L.paint(snow * 0.85, (0.96, 0.97, 1.0))


def twig(L, rng, x, y, cx, cy):
    a = rng.uniform(0, 2 * math.pi)
    ln = rng.uniform(18, 26)
    x0, y0 = cx - math.cos(a) * ln / 2, cy - math.sin(a) * ln / 2
    x1, y1 = cx + math.cos(a) * ln / 2, cy + math.sin(a) * ln / 2
    d = seg_dist(x, y, x0, y0, x1, y1)
    for t in (0.35, 0.65):
        bx, by = x0 + (x1 - x0) * t, y0 + (y1 - y0) * t
        ba = a + rng.choice([-1, 1]) * rng.uniform(0.5, 0.9)
        d = np.minimum(d, seg_dist(x, y, bx, by, bx + math.cos(ba) * 7, by + math.sin(ba) * 7) + 0.25)
    m = smooth(1.3, 0.4, d)
    L.paint(m, (0.24, 0.17, 0.12))
    L.paint(m * smooth(0.0, 1.0, np.roll(d, 1, 0) - d) * 0.8, (0.92, 0.95, 1.0))
    L.h += m * 0.5


def ice_patch(L, rng, x, y, cx, cy, r, leaves=False):
    n = L.n
    e = ellipse(x, y, cx, cy, r, r * rng.uniform(0.6, 0.85), rng.uniform(0, math.pi)) + pnoise(n, 6, rng) * 0.12
    m = smooth(1.0, 0.86, e)
    L.h = L.h * (1 - m) - m * 0.4
    L.ice = np.maximum(L.ice, m)
    L.gloss += m
    if leaves:
        for _ in range(2):
            a = rng.uniform(0, 2 * math.pi)
            lx, ly = cx + rng.uniform(-r, r) * 0.4, cy + rng.uniform(-r, r) * 0.4
            le = smooth(1.0, 0.7, ellipse(x, y, lx, ly, 5.5, 2.8, a))
            L.paint(le * m * 0.55, (0.55, 0.30, 0.12))
    d = np.full_like(x, 99.0)
    for _ in range(3):
        a = rng.uniform(0, 2 * math.pi)
        d = np.minimum(d, seg_dist(x, y, cx, cy, cx + math.cos(a) * r * 0.9, cy + math.sin(a) * r * 0.9))
    L.paint(smooth(0.9, 0.2, d) * m * 0.7, (0.95, 0.98, 1.0))
    rim = m * smooth(0.6, 1.0, e)
    L.paint(rim * 0.5, (1.0, 1.0, 1.0))
    L.glint += m * (rng.random(x.shape) > 0.97)


def stone(L, rng, x, y, cx, cy, r, col=(0.42, 0.42, 0.44)):
    n = L.n
    e = ellipse(x, y, cx, cy, r, r * rng.uniform(0.6, 0.9), rng.uniform(0, math.pi)) + pnoise(n, 3, rng) * 0.08
    m = smooth(1.0, 0.85, e)
    dome = np.clip(1 - e, 0, 1) ** 0.6 * m
    L.h += dome * r * 0.35
    L.paint(m, col)
    # snow cap on the upper-left half
    cap = m * smooth(-0.1, 0.35, (-(x - cx) - (y - cy)) / r + pnoise(n, 3, rng) * 0.25)
    L.paint(cap * 0.95, (0.95, 0.97, 1.0))
    L.paint(m * (pnoise(n, 1.2, rng) > 1.0) * 0.6, (0.85, 0.9, 1.0))

# ----------------------------------------------------------------------------- snow renderer

SNOW = dict(lit=(0.985, 0.99, 1.0), mid=(0.91, 0.935, 0.975), shadow=(0.72, 0.78, 0.90), deep=(0.58, 0.68, 0.90),
            ice=(0.72, 0.86, 0.97), soil=(0.30, 0.27, 0.26), glint_density=0.004)
PACKED = dict(lit=(0.84, 0.88, 0.95), mid=(0.72, 0.78, 0.89), shadow=(0.52, 0.59, 0.75), deep=(0.42, 0.50, 0.70),
              ice=(0.62, 0.76, 0.90), soil=(0.30, 0.26, 0.24), glint_density=0.0022)


def render_snow(L, pal, rng, relief=2.6, W=None):
    h = L.h
    W = np.ones_like(h) if W is None else W
    d, flat, _ = shade(h, strength=relief)
    d = np.clip((d + 0.30) / 1.30, 0, 1)
    rel = d / ((flat + 0.30) / 1.30)          # 1 on flat ground
    cav = h - blur(h, 5.0)
    lit, mid, sh, deep = (np.array(pal[k]) for k in ('lit', 'mid', 'shadow', 'deep'))
    t = np.clip(rel, 0, 1.25)
    rgb = np.where((t < 1)[..., None], mix(sh, mid, t), mix(mid, lit, np.clip((t - 1) * 4, 0, 1)))
    rgb = mix(rgb, deep, np.clip(-cav * 0.45, 0, 0.5))
    soil = np.clip(L.soil, 0, 1)
    if soil.any():
        s_rgb = np.array(pal['soil']) * (0.75 + 0.5 * np.clip(rel, 0, 1.4))[..., None]
        s_rgb = s_rgb * (1 + pnoise(L.n, 1.5, rng)[..., None] * 0.12)
        rgb = mix(rgb, s_rgb, soil)
        rgb = mix(rgb, np.array([0.86, 0.9, 0.98]), soil * (pnoise(L.n, 1.0, rng) > 1.1) * 0.75)
    if L.ice.any():
        ice = np.array(pal['ice']) * (0.85 + 0.25 * np.clip(rel, 0, 1.3))[..., None]
        gx, gy = grid(L.n)
        streak = smooth(0.6, 1.0, np.sin((gx - gy) * 0.12 + pnoise(L.n, 8, rng) * 1.5))
        ice = ice + streak[..., None] * 0.14
        rgb = mix(rgb, ice, np.clip(L.ice, 0, 1) * 0.9)
    for a, col in L.over:
        rgb = mix(rgb, col, a * W)
    _, _, (nx, ny, nz) = shade(h, strength=relief * 2)
    spec = np.clip(-(nx * 0.55 + ny * 0.62) * 2.2 + nz * 0.25 - 0.05, 0, 1) ** 3
    rgb += (spec * np.clip(L.gloss, 0, 1) * 0.35)[..., None]
    # glints: sparse 1 px sparkles, a few with a small 4-ray cross (snow "blestit")
    g = np.clip(L.glint, 0, 1)
    sp = (rng.random(h.shape) < pal['glint_density']) * (rel > 0.92) * rng.uniform(0.35, 1.0, h.shape)
    g = np.maximum(g, sp)
    big = (rng.random(h.shape) < pal['glint_density'] * 0.18) * (rel > 1.0) * (W > 0.99)
    cross = big.astype(float)
    for sh_, f in ((1, 0.6), (2, 0.25)):
        for ax in (0, 1):
            cross = np.maximum(cross, np.roll(big, sh_, ax) * f)
            cross = np.maximum(cross, np.roll(big, -sh_, ax) * f)
    g = np.maximum(g, cross)
    rgb = rgb + g[..., None] * (1.0 - rgb) * 0.95
    return np.clip(rgb, 0, 1)


def dimples(n, rng, count, rx, ry, depth, wrap=True):
    """Random overlapping footprints / dents (trampled snow). wrap=True keeps it periodic."""
    x, y = grid(n)
    h = np.zeros((n, n))
    offs = [(-n, 0), (n, 0), (0, -n), (0, n), (0, 0), (-n, -n), (n, n), (-n, n), (n, -n)] if wrap else [(0, 0)]
    for _ in range(count):
        cx, cy = rng.uniform(0, n, 2)
        a = rng.uniform(0, math.pi)
        r1, r2 = rx * rng.uniform(0.7, 1.3), ry * rng.uniform(0.7, 1.3)
        dep = depth * rng.uniform(0.5, 1.0)
        for ox, oy in offs:
            e = ellipse(x, y, cx + ox, cy + oy, r1, r2, a)
            h -= smooth(1.0, 0.3, e) * dep
    return h


def snow_tile(n, base_h, rng, kind, pal=SNOW, packed=False):
    """kind: feature set of this variation tile. base_h: periodic base height shared by all tiles."""
    L = Layer(n)
    fs = n / 56.0                                  # feature unit -> px (features read at game scale)
    x, y = grid(n)
    x, y = x / fs, y / fs
    W = window(n, 12 * n / 64.0)
    s = n / 64.0
    uniq = fbm(n, 20 * s, rng, 3) * 0.55
    if packed:
        uniq += dimples(n, rng, 10, 5 * s, 2.6 * s, 0.6, wrap=False)
    else:
        rip = ripples(n, rng, k=(int(rng.integers(5, 9)), int(rng.integers(2, 6)) * int(rng.choice([-1, 1]))),
                      warp=2.4, scale_px=26 * s)
        uniq += 0.15 * rip * smooth(0.0, 1.0, pnoise(n, 34 * s, rng))
    L.h = uniq.copy()
    c = 28.0
    pos = lambda j=6: (c + rng.uniform(-j, j), c + rng.uniform(-j, j))
    if packed:
        L.soil = smooth(2.4, 2.8, pnoise(n, 4 * s, rng)) * 0.8
    if kind == 'ripples':
        L.h += ripples(n, rng, k=(7, 3), warp=2.0, scale_px=24 * s) * 0.3
    elif kind == 'sastrugi':
        sharp = ripples(n, rng, k=(3, 5), warp=1.5, scale_px=30 * s) ** 2
        L.h += sharp * 1.1
        L.gloss += sharp * 0.4
    elif kind == 'crystals':
        for _ in range(int(rng.integers(4, 8))):
            px, py = pos(12)
            frost_dendrite(L, rng, px, py, rng.uniform(2.2, 4.2), x, y, alpha=0.85)
    elif kind == 'hoarfrost':
        px, py = pos()
        hoarfrost_cluster(L, rng, px, py, 8, int(rng.integers(6, 10)), x, y)
    elif kind == 'fern':
        px, py = pos()
        hoarfrost_cluster(L, rng, px, py, 6, 3, x, y)
        frost_dendrite(L, rng, px, py, 9, x, y)
    elif kind == 'crust':
        px, py = pos(4)
        crust(L, rng, x, y, px, py, rng.uniform(9, 12))
    elif kind == 'hare':
        px, py = pos(3)
        hare_tracks(L, rng, x, y, px, py, rng.uniform(0, 2 * math.pi))
    elif kind == 'birds':
        px, py = pos(3)
        bird_tracks(L, rng, x, y, px, py, rng.uniform(0, 2 * math.pi))
    elif kind == 'berries':
        px, py = pos()
        berries(L, rng, x, y, px, py)
        frost_dendrite(L, rng, px + 8, py + 6, 3, x, y)
    elif kind == 'needles':
        px, py = pos(4)
        needles(L, rng, x, y, px, py, int(rng.integers(10, 16)), 4.5)
        pine_cone(L, rng, x, y, px + 4, py - 3)
    elif kind == 'twig':
        px, py = pos(3)
        twig(L, rng, x, y, px, py)
        needles(L, rng, x, y, px + 5, py + 4, 6, 2.5)
    elif kind == 'icepatch':
        px, py = pos(4)
        ice_patch(L, rng, x, y, px, py, rng.uniform(8, 11))
    elif kind == 'puddle':
        px, py = pos(4)
        ice_patch(L, rng, x, y, px, py, rng.uniform(9, 12), leaves=True)
    elif kind == 'boots':
        boot_prints(L, rng, x, y, c, c, rng.uniform(0, 2 * math.pi), count=3)
    elif kind == 'ruts':
        ruts(L, rng, x, y, c + rng.uniform(-4, 4), c + rng.uniform(-4, 4), rng.uniform(0, math.pi))
    elif kind == 'stones':
        for _ in range(int(rng.integers(2, 4))):
            px, py = pos(10)
            stone(L, rng, x, y, px, py, rng.uniform(3, 5.5),
                  col=tuple(np.array([0.40, 0.40, 0.42]) * rng.uniform(0.8, 1.15)))
    elif kind == 'bigstone':
        stone(L, rng, x, y, c - 2, c - 1, 10, col=(0.38, 0.39, 0.42))
        stone(L, rng, x, y, c + 9, c + 8, 3.5)
    elif kind == 'soil':
        L.soil = np.maximum(L.soil, smooth(0.7, 1.1, pnoise(n, 8 * s, rng)) * 0.85)
    if kind in ('plain', 'ripples', 'sastrugi', 'soil') and rng.random() < 0.7:
        px, py = pos(12)
        frost_dendrite(L, rng, px, py, rng.uniform(2.0, 3.2), x, y, alpha=0.75)
    L.gloss += smooth(0.8, 1.6, pnoise(n, 12 * s, rng)) * 0.4
    # everything unique fades out towards the tile border -> neighbours stay seamless
    L.h = base_h + W * L.h
    L.gloss *= W
    L.glint *= W
    L.soil *= W
    L.ice *= W
    return L, W


SNOW_KINDS_RIGHT = [  # rows x columns of the 4x4 variation block (column 0 = most common variations)
    ['ripples', 'hoarfrost', 'hare', 'berries'],
    ['plain', 'birds', 'needles', 'twig'],
    ['sastrugi', 'crust', 'icepatch', 'crystals'],
    ['plain', 'crystals', 'fern', 'sastrugi'],
]
PACKED_KINDS_RIGHT = [
    ['plain', 'boots', 'puddle', 'bigstone'],
    ['soil', 'ruts', 'stones', 'puddle'],
    ['plain', 'stones', 'twig', 'boots'],
    ['ruts', 'soil', 'crystals', 'bigstone'],
]
SNOW_KINDS_LEFT = ['plain', 'ripples', 'crystals', 'plain', 'sastrugi', 'plain', 'ripples', 'plain']
PACKED_KINDS_LEFT = ['plain', 'soil', 'plain', 'stones', 'plain', 'boots', 'ruts', 'plain']


def upscale_alpha_tiles(alpha, src_tile, tile):
    """Upscale the transition masks tile by tile (no bleeding across atlas cells)."""
    rows, cols = alpha.shape[0] // src_tile, alpha.shape[1] // src_tile
    out = np.zeros((rows * tile, cols * tile), np.uint8)
    for r in range(rows):
        for c in range(cols):
            t = alpha[r * src_tile:(r + 1) * src_tile, c * src_tile:(c + 1) * src_tile]
            big = Image.fromarray(t).resize((tile, tile), Image.Resampling.BICUBIC)
            out[r * tile:(r + 1) * tile, c * tile:(c + 1) * tile] = np.array(big)
    return out


def edge_lip(alpha_tile, pal):
    """Drift lip on transition edges: bright rim on the upper-left of the mask, blue shade lower-right."""
    a = alpha_tile.astype(float) / 255.0
    gy, gx = np.gradient(blur_edge(a, 1.5))
    gm = np.hypot(*np.gradient(a))
    edge = np.clip(a * (1 - a) * 4, 0, 1) * smooth(0.30, 0.12, gm)
    g = (gx + gy) * 6
    return np.clip(-g, 0, 1) * edge, np.clip(g, 0, 1) * edge


def blur_edge(a, sigma):
    pad = int(sigma * 3) + 1
    p = np.pad(a, pad, mode='edge')
    return blur(p, sigma)[pad:-pad, pad:-pad]


def build_snow_atlas(src, tile, pal, packed, seed):
    rng = np.random.default_rng(seed)
    src_tile = src.shape[0] // 4
    alpha = upscale_alpha_tiles(src[..., 3], src_tile, tile)
    s = tile / 64.0
    base_h = fbm(tile, 18 * s, rng, 4) * 0.7 + pnoise(tile, 1.0, rng) * 0.05
    if packed:
        base_h += dimples(tile, rng, 14, 5 * s, 2.6 * s, 0.5) + pnoise(tile, 1.3, rng) * 0.08
    else:
        base_h += ripples(tile, rng, k=(6, 3), warp=2.2, scale_px=28 * s) * 0.4 * smooth(
            -0.4, 0.8, pnoise(tile, 40 * s, rng))
    rgb = np.zeros((tile * 4, tile * 8, 3))
    kinds_r = PACKED_KINDS_RIGHT if packed else SNOW_KINDS_RIGHT
    kinds_l = PACKED_KINDS_LEFT if packed else SNOW_KINDS_LEFT
    for r in range(4):
        for col in range(8):
            kind = kinds_r[r][col - 4] if col >= 4 else kinds_l[(r * 4 + col) % len(kinds_l)]
            L, W = snow_tile(tile, base_h, rng, kind, pal, packed)
            sl = np.s_[r * tile:(r + 1) * tile, col * tile:(col + 1) * tile]
            t_rgb = render_snow(L, pal, rng, W=W)
            lip, shd = edge_lip(alpha[sl], pal)
            t_rgb = t_rgb + lip[..., None] * 0.08
            t_rgb = mix(t_rgb, np.array(pal['deep']), shd * 0.30)
            rgb[sl] = t_rgb
    return np.dstack([np.clip(rgb * 255 + 0.5, 0, 255).astype(np.uint8), alpha])

# ----------------------------------------------------------------------------- winterize existing art

def tile_field(tile, rows, cols, rng, scale, unique=1.0, margin=14, octaves=4):
    """Periodic fbm tiled over the atlas + per-tile unique part faded at the borders."""
    f = np.tile(fbm(tile, scale, rng, octaves), (rows, cols))
    if unique:
        Wn = window(tile, margin)
        for r in range(rows):
            for c in range(cols):
                f[r * tile:(r + 1) * tile, c * tile:(c + 1) * tile] += Wn * fbm(tile, scale, rng, octaves) * unique
    return f


def repeated_tile(r, c, cols):
    """Tiles the game draws on every full cell: tile 15 (and 0) of a 4x4 atlas, and the common
    first column of the variation block of an extended (8x4) atlas. Unique features there would repeat."""
    if cols == 4:
        return (r, c) in ((3, 3), (0, 0))
    return (c < 4 and (r, c) in ((3, 3), (0, 0))) or c == 4


def drift_patches(tile, rows, cols, rng, s, chance, size, margin):
    """Per-tile soft snow drifts: random presence/position/size, irregular (noise-warped) outline,
    density thin at the rim and thick in the middle. Zero on tile borders (seamless)."""
    out = np.zeros((rows * tile, cols * tile))
    x, y = grid(tile)
    Wn = window(tile, margin)
    for r in range(rows):
        for c in range(cols):
            if repeated_tile(r, c, cols) or rng.random() > chance:
                continue
            acc = np.zeros((tile, tile))
            for _ in range(int(rng.integers(1, 3))):
                cx, cy = rng.uniform(0.32, 0.68, 2) * tile
                rx = size * s * rng.uniform(0.6, 1.25)
                e = ellipse(x, y, cx, cy, rx, rx * rng.uniform(0.45, 0.85), rng.uniform(0, math.pi))
                e = e + fbm(tile, 6 * s, rng, 3) * 0.35
                acc = np.maximum(acc, smooth(1.0, 0.35, e) * rng.uniform(0.6, 0.95))
            out[r * tile:(r + 1) * tile, c * tile:(c + 1) * tile] = acc * Wn
    return out


def winterize(src, tile, seed, joint=0.7, cover=0.5, dust=0.2, desat=0.6, tint=(0.93, 0.97, 1.06),
              bright=1.0, moss_to='snow', gloss=0.0, drift_size=16, joint_sigma=2.0, joint_k=(0.9, 2.0),
              frost_tops=0.35, keep_bright=None, frost_haze=0.0, sparkle=0.004, haze_scale=9):
    """Winter version of an existing terrain texture. Keeps its alpha and its own structure:
    cool desaturated grade, frosted highlights, snow in the clear joints/cracks, a few soft drifts
    on random tiles, light powder, sparkles."""
    rng = np.random.default_rng(seed)
    rgb = src[..., :3].astype(float) / 255.0
    alpha = src[..., 3]
    vis = alpha > 128
    Hh, Ww = alpha.shape
    rows, cols = Hh // tile, Ww // tile
    s = tile / 64.0
    L0 = lum(rgb)
    lo, hi = np.percentile(L0[vis], 4), np.percentile(L0[vis], 96)
    Ln = np.clip((L0 - lo) / (hi - lo + 1e-6), 0, 1)
    gdev = rgb[..., 1] - (rgb[..., 0] + rgb[..., 2]) * 0.5
    med = np.median(gdev[vis])
    green = smooth(med + 0.03, med + 0.10, gdev)
    grey = L0[..., None].repeat(3, -1)
    stone = mix(rgb, grey, np.full(L0.shape, desat)) * np.array(tint) * bright
    # frosted tops: highlights drift towards blue-white, shadows keep the original depth
    stone = stone + (1 - stone) * (smooth(0.45, 0.95, Ln) * frost_tops)[..., None] * np.array([0.92, 0.96, 1.0])
    # snow in the clear joints only (relative to this texture's own contrast)
    hp = L0 - blur(L0, joint_sigma * s)
    sd = hp[vis].std()
    jm = smooth(-joint_k[0] * sd, -joint_k[1] * sd, hp) * joint
    if moss_to == 'snow':
        jm = np.maximum(jm, green * 0.85)
    jm = np.clip(blur(jm, 0.45 * s), 0, 1)
    cov = drift_patches(tile, rows, cols, rng, s, cover, drift_size, 12 * s)
    fine = tile_field(tile, rows, cols, rng, 1.4 * s, unique=0.6, margin=6 * s, octaves=2)
    dustm = smooth(0.6, 2.2, fine) * dust
    snow_amt = np.clip(np.maximum(jm, cov) + dustm * (1 - cov), 0, 1)
    hs = blur(snow_amt, 1.2 * s) * 2.4
    d, flat, _ = shade(hs, strength=2.0)
    rel = np.clip((d + 0.3) / (flat + 0.3), 0.55, 1.25)
    snow_col = mix(np.array([0.70, 0.77, 0.90]), np.array([0.975, 0.985, 1.0]), np.clip(rel - 0.3, 0, 1))
    out = mix(stone, snow_col, snow_amt)
    if moss_to == 'ice':
        ice = np.array([0.60, 0.78, 0.92]) * (0.85 + L0[..., None] * 0.4)
        out = mix(out, ice, green * 0.9)
    if frost_haze:
        haze = smooth(-0.9, 2.0, tile_field(tile, rows, cols, rng, haze_scale * s, unique=0.9, margin=10 * s))
        out = mix(out, np.array([0.82, 0.88, 0.96]), haze * frost_haze)
    if gloss:
        diag = np.arange(Ww)[None, :] - np.arange(Hh)[:, None]
        streak = smooth(0.6, 1.0, np.sin(diag * (0.28 / s) + tile_field(tile, rows, cols, rng, 9 * s, 0) * 1.4))
        out = out + (streak * gloss * (1 - snow_amt))[..., None] * 0.14
    # sparkles on bright snow / frosted highlights
    target = np.maximum(snow_amt, smooth(0.7, 1.0, Ln) * 0.8)
    sp = (rng.random(L0.shape) < sparkle) * smooth(0.4, 0.9, target)
    out = out + sp[..., None] * (1 - out) * 0.95
    if keep_bright is not None:  # keep road markings readable
        m = keep_bright(rgb)
        out = mix(out, np.clip(rgb * np.array([0.97, 0.99, 1.03]) + 0.03, 0, 1), m * 0.85)
    return np.dstack([np.clip(out * 255 + 0.5, 0, 255).astype(np.uint8), alpha])


def build_ice_grass(src, seed):
    """Lords_GrassDark -> frozen grass under clear ice; the blade-shaped fringe becomes rimed frosty grass."""
    rng = np.random.default_rng(seed)
    rgb = src[..., :3].astype(float) / 255.0
    alpha = src[..., 3].astype(float) / 255.0
    Hh, Ww = alpha.shape
    tile = Hh // 4
    rows, cols = Hh // tile, Ww // tile
    s = tile / 64.0
    L0 = lum(rgb)
    detail = L0 - blur(L0, 6 * s)
    under = np.array([0.20, 0.36, 0.42]) + detail[..., None] * np.array([0.7, 1.0, 1.0]) * 1.2
    ice_tone = np.array([0.62, 0.80, 0.92])
    thick = smooth(-1.4, 1.4, tile_field(tile, rows, cols, rng, 18 * s, unique=1.0, margin=14 * s))
    out = mix(under, ice_tone, 0.42 + thick * 0.38)
    # unique cracks (white, with a dark hairline beside) + a few small air bubbles per tile
    cracks = np.zeros((Hh, Ww))
    dark = np.zeros((Hh, Ww))
    bubbles = np.zeros((Hh, Ww))
    x, y = grid(tile)
    for r in range(rows):
        for c in range(cols):
            Wn = window(tile, 16 * s)
            cx, cy = rng.uniform(0.35, 0.65, 2) * tile
            d = np.full((tile, tile), 99.0)
            for _ in range(int(rng.integers(3, 6))):
                a = rng.uniform(0, 2 * math.pi)
                px, py = cx, cy
                for _ in range(4):
                    ln = rng.uniform(6, 13) * s
                    nx, ny = px + math.cos(a) * ln, py + math.sin(a) * ln
                    d = np.minimum(d, seg_dist(x, y, px, py, nx, ny))
                    px, py, a = nx, ny, a + rng.uniform(-0.7, 0.7)
            sl = np.s_[r * tile:(r + 1) * tile, c * tile:(c + 1) * tile]
            if repeated_tile(r, c, cols):
                Wn = Wn * 0.25
            cracks[sl] = smooth(0.9 * s, 0.2, d) * Wn
            dark[sl] = smooth(1.6 * s, 0.9 * s, np.roll(np.roll(d, 1, 0), 1, 1)) * Wn * (1 - cracks[sl])
            b = np.zeros((tile, tile))
            for _ in range(int(rng.integers(2, 6))):
                bx, by = rng.uniform(0.3, 0.7, 2) * tile
                rr = rng.uniform(0.8, 1.8) * s
                b = np.maximum(b, smooth(1.0, 0.2, np.hypot(x - bx, y - by) / rr))
            bubbles[sl] = b * Wn
    out = mix(out, np.array([0.30, 0.45, 0.55]), dark * 0.35)
    out = mix(out, np.array([0.93, 0.97, 1.0]), cracks * 0.8)
    out = mix(out, np.array([0.88, 0.95, 1.0]), bubbles * 0.6)
    diag = np.arange(Ww)[None, :] - np.arange(Hh)[:, None]
    streak = smooth(0.6, 1.0, np.sin(diag * (0.10 / s) + tile_field(tile, rows, cols, rng, 14 * s, 0) * 1.8))
    out = out + streak[..., None] * 0.13
    fringe = smooth(0.98, 0.4, alpha) * smooth(0.02, 0.25, alpha)
    out = mix(out, np.array([0.93, 0.96, 1.0]) * (0.85 + 0.25 * L0[..., None]), np.clip(fringe * 1.2, 0, 1))
    hp = L0 - blur(L0, 1.5 * s)
    out = out + (smooth(0.03, 0.10, hp) * 0.25)[..., None] * (1 - out)
    sp = rng.random(L0.shape) < 0.004
    out = out + sp[..., None] * (1 - out) * 0.9
    return np.dstack([np.clip(out * 255 + 0.5, 0, 255).astype(np.uint8), src[..., 3]])


def build_cliff(src, seed):
    """Cliff1 (grass cliff): grass -> snow like Lords_Grass, rock -> frosted rock, water -> ice."""
    rng = np.random.default_rng(seed)
    rgb = src[..., :3].astype(float) / 255.0
    Hh, Ww = rgb.shape[:2]
    green = smooth(0.03, 0.10, rgb[..., 1] - (rgb[..., 0] + rgb[..., 2]) * 0.5)
    blue = smooth(0.08, 0.2, rgb[..., 2] - (rgb[..., 0] + rgb[..., 1]) * 0.5)
    rock = winterize(src, 64, seed + 1, joint=0.2, cover=0.6, dust=0.0, desat=0.35, bright=1.08,
                     drift_size=17, frost_tops=0.18, joint_sigma=3.0, joint_k=(1.6, 3.0), sparkle=0.002)[..., :3].astype(float) / 255.0
    tile = 64
    L = Layer(tile)
    L.h = fbm(tile, 18, rng, 4) * 0.7 + ripples(tile, rng, k=(6, 3), warp=2.2, scale_px=28) * 0.25
    snow = np.tile(render_snow(L, SNOW, rng), (Hh // tile, Ww // tile, 1))
    L0 = lum(rgb)
    snow = snow * (0.95 + (L0 - blur(L0, 3))[..., None] * 0.6)
    out = mix(rock, snow, green)
    ice = np.array([0.66, 0.83, 0.95]) * (0.9 + L0[..., None] * 0.3)
    out = mix(out, ice, blue)
    return np.dstack([np.clip(out * 255 + 0.5, 0, 255).astype(np.uint8), src[..., 3]])

# ----------------------------------------------------------------------------- main

def asphalt_markings(rgb):
    return smooth(0.50, 0.70, lum(rgb)) * smooth(0.14, 0.05, rgb.max(-1) - rgb.min(-1))


JOBS = {
    'Lords_Grass': ('TerrainArt/LordaeronSummer/Lords_Grass.blp',
                    lambda s: build_snow_atlas(s, 128, SNOW, False, 401)),
    'Lords_Dirt': ('TerrainArt/LordaeronSummer/Lords_Dirt.blp',
                   lambda s: build_snow_atlas(s, 128, PACKED, True, 402)),
    'Lords_GrassDark': ('TerrainArt/LordaeronSummer/Lords_GrassDark.blp', lambda s: build_ice_grass(s, 403)),
    'Lords_DirtRough': ('TerrainArt/LordaeronSummer/Lords_DirtRough.blp',     # mossy bricks
                        lambda s: winterize(s, 64, 404, joint=0.9, cover=0.4, desat=0.72, bright=0.95,
                                            tint=(0.97, 0.98, 1.04), joint_sigma=1.5, frost_tops=0.3)),
    'Lords_DirtGrass': ('TerrainArt/LordaeronSummer/Lords_DirtGrass.blp',     # dark cobbles
                        lambda s: winterize(s, 64, 405, joint=0.9, cover=0.45, desat=0.55, bright=1.15,
                                            joint_sigma=1.8, frost_tops=0.4)),
    'Lords_Rock': ('TerrainArt/LordaeronSummer/Lords_Rock.blp',               # gravel
                   lambda s: winterize(s, 64, 406, joint=0.6, cover=0.4, desat=0.5, bright=1.12,
                                       drift_size=13, frost_tops=0.45)),
    'Ashen_DirtGrass': ('TerrainArt/Ashenvale/Ashen_DirtGrass.blp',           # brown rocks
                        lambda s: winterize(s, 64, 407, joint=0.85, cover=0.45, desat=0.55,
                                            tint=(0.97, 0.97, 1.03), frost_tops=0.35)),
    'Ashen_DirtRough': ('TerrainArt/Ashenvale/Ashen_DirtRough.blp',           # white bricks + cracked slabs
                        lambda s: winterize(s, 64, 408, joint=0.75, cover=0.3, desat=0.3, bright=0.95,
                                            moss_to='ice', gloss=0.6, frost_tops=0.2)),
    'Ashen_Vines': ('TerrainArt/Ashenvale/Ashen_Vines.blp',                   # asphalt: light frost filter
                    lambda s: winterize(s, 64, 409, joint=0.0, cover=0.0, dust=0.06, desat=0.2,
                                        tint=(0.96, 0.99, 1.06), bright=1.06, frost_tops=0.10, frost_haze=0.14,
                                        haze_scale=16,
                                        keep_bright=asphalt_markings, sparkle=0.0012)),
    'Lordw_Dirt': ('TerrainArt/LordaeronWinter/Lordw_Dirt.blp',               # cracked earth -> frozen ground
                   lambda s: winterize(s, 64, 410, joint=1.0, cover=0.35, dust=0.08, desat=0.55, bright=0.92,
                                       tint=(0.9, 0.97, 1.1), joint_sigma=3.0, joint_k=(1.3, 2.6), frost_tops=0.3,
                                       sparkle=0.002)),
    'Lordw_DirtRough': ('TerrainArt/LordaeronWinter/Lordw_DirtRough.blp',     # dark slabs -> glazed slabs
                        lambda s: winterize(s, 128, 411, joint=0.9, cover=0.35, desat=0.4,
                                            tint=(0.93, 0.98, 1.08), bright=1.15, gloss=0.8, frost_tops=0.3)),
    'Cliff1': ('ReplaceableTextures/Cliff/Cliff1.blp', lambda s: build_cliff(s, 412)),
}


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--only', nargs='*')
    ap.add_argument('--no-preview', action='store_true')
    args = ap.parse_args()
    prev = DST / '_preview'
    prev.mkdir(parents=True, exist_ok=True)
    for name, (rel, fn) in JOBS.items():
        if args.only and name not in args.only:
            continue
        src = blp_decode(SRC / rel)
        out = fn(src)
        dst = DST / rel
        dst.parent.mkdir(parents=True, exist_ok=True)
        dst.write_bytes(blp_encode(out))
        back = blp_decode(dst)
        if name not in ('Lords_Grass', 'Lords_Dirt'):
            assert back.shape == src.shape, (name, back.shape, src.shape)
        print(f'{name:16s} {src.shape[1]}x{src.shape[0]} -> {out.shape[1]}x{out.shape[0]}  '
              f'{dst.stat().st_size // 1024} KB  alpha mean {back[..., 3].mean():.1f} (src {src[..., 3].mean():.1f})')
        if not args.no_preview:
            Image.fromarray(out, 'RGBA').save(prev / f'{name}.png')


if __name__ == '__main__':
    main()

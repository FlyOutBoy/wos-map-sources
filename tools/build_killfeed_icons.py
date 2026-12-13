"""Kill feed textures (2026-12-04), HotS-style row "killer [sword] victim" under the WUI feed.

Portraits: every button icon of the minimap table (Systems1.j, WOS_MiniFrom) -> round 256x256 portrait
assets/ReplaceableTextures/WOSKillfeed/<icon name>.blp (same file names as WOSMinimap, KillFeed.j swaps
the folder). Most hero icons in the map are already 256x256; 64x64 ones are upscaled (LANCZOS + unsharp).
Decor: KF_RingAlly/Enemy/Self (coloured rims), KF_Cross (red slash over the victim), KF_Sword,
KF_Slash (white swoosh for the cut), KF_Back (dark strip), KF_Beam (white streak, tinted in game).
Preview: assets/killfeed_preview.png.

    python tools/build_killfeed_icons.py
The files go into the map on BUILD MAIN (tools/install_project_assets.py, assets/ReplaceableTextures).
"""
from pathlib import Path
import json
import math
import re
import sys

from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageEnhance

sys.path.insert(0, str(Path(__file__).resolve().parent))
from build_kusanagi_effects import blp_decode, blp_encode  # noqa: E402
from build_minimap_hero_icons import OVERRIDES, CROP  # noqa: E402

ROOT = Path(__file__).resolve().parents[1]
OUT_REL = 'ReplaceableTextures/WOSKillfeed'
OUT = ROOT / 'assets' / OUT_REL
SIZE = 256
SS = 4
PORTRAIT_R = 112.0
RIM_R = 117.0
QUALITY = 80


def disc(radius, inner=0.0, size=SIZE):
    big = size * SS
    mask = Image.new('L', (big, big), 0)
    d = ImageDraw.Draw(mask)
    c = big / 2
    d.ellipse((c - radius * SS, c - radius * SS, c + radius * SS, c + radius * SS), fill=255)
    if inner > 0:
        d.ellipse((c - inner * SS, c - inner * SS, c + inner * SS, c + inner * SS), fill=0)
    return mask.resize((size, size), Image.Resampling.LANCZOS)


def table_icons():
    text = (ROOT / 'triggers/Systems/Systems1.j').read_bytes().decode('utf-8')
    found = re.findall(r'set WOS_MiniFrom\[n\] = "([^"]+)"\s+set WOS_MiniTo\[n\] = "([^"]+)"', text)
    # Aliases (runtime form icons -> base portrait, build_minimap_hero_icons.RUNTIME_ICON_ALIASES)
    # reuse the base file: KillFeed.j takes the name from WOS_MiniTo.
    return [s.replace('\\\\', '\\') for s, t in found
            if s.rsplit('\\', 1)[-1].casefold() == t.rsplit('\\', 1)[-1].casefold()]


def find_source(map_dir, icon):
    rel = icon.replace('\\', '/')
    path = map_dir / rel
    if path.is_file():
        return path
    name = rel.rsplit('/', 1)[-1].casefold()
    for candidate in (ROOT / 'assets').rglob('*.blp'):
        if candidate.name.casefold() == name and 'CommandButtons' in candidate.parts \
                and 'CommandButtonsDisabled' not in candidate.parts:
            return candidate
    return None


def portrait(path):
    override = OVERRIDES.get(path.name)
    if override:
        image = Image.open(ROOT / override[0]).convert('RGB').crop(override[1])
    else:
        image, _ = blp_decode(path.read_bytes())
        image = image.convert('RGB')
        w, h = image.size
        l, t, r, b = CROP
        image = image.crop((round(l * w), round(t * h), round(r * w), round(b * h)))
    small = image.width < SIZE * 0.6
    image = image.resize((SIZE, SIZE), Image.Resampling.LANCZOS)
    if small:
        image = image.filter(ImageFilter.UnsharpMask(radius=2.2, percent=90, threshold=2))
    image = ImageEnhance.Contrast(image).enhance(1.06)
    # Soft vignette so the face pops inside the ring.
    shade = Image.new('L', (SIZE, SIZE), 0)
    ImageDraw.Draw(shade).ellipse((-40, -40, SIZE + 40, SIZE + 40), fill=0)
    edge = disc(PORTRAIT_R).filter(ImageFilter.GaussianBlur(18))
    dark = Image.new('RGB', (SIZE, SIZE), (8, 6, 10))
    image = Image.composite(image, Image.blend(image, dark, 0.55), edge)
    out = Image.new('RGBA', (SIZE, SIZE), (8, 6, 10, 0))
    out.paste(Image.new('RGBA', (SIZE, SIZE), (10, 8, 12, 255)), (0, 0), disc(RIM_R))
    out.paste(image, (0, 0), disc(PORTRAIT_R))
    return out


def ring(rgb):
    """Coloured rim with a bright inner edge and a soft outer glow."""
    colour = ((rgb >> 16) & 255, (rgb >> 8) & 255, rgb & 255)
    light = tuple(min(255, c + 110) for c in colour)
    out = Image.new('RGBA', (SIZE, SIZE), colour + (0,))
    glow = disc(126.5, 108.0).filter(ImageFilter.GaussianBlur(4))
    glow = glow.point(lambda v: int(v * 0.55))
    out.paste(Image.new('RGBA', (SIZE, SIZE), colour + (255,)), (0, 0), glow)
    out.paste(Image.new('RGBA', (SIZE, SIZE), colour + (255,)), (0, 0), disc(122.0, 112.0))
    out.paste(Image.new('RGBA', (SIZE, SIZE), light + (255,)), (0, 0), disc(115.0, 112.0))
    out.paste(Image.new('RGBA', (SIZE, SIZE), (20, 16, 22, 255)), (0, 0), disc(123.5, 122.0))
    return out


def poly_mask(points, size, blur=0.0):
    big = Image.new('L', (size * SS, size * SS), 0)
    ImageDraw.Draw(big).polygon([(x * SS, y * SS) for x, y in points], fill=255)
    mask = big.resize((size, size), Image.Resampling.LANCZOS)
    if blur:
        mask = mask.filter(ImageFilter.GaussianBlur(blur))
    return mask


def band(x0, y0, x1, y1, half):
    dx, dy = x1 - x0, y1 - y0
    length = math.hypot(dx, dy)
    nx, ny = -dy / length * half, dx / length * half
    return [(x0 + nx, y0 + ny), (x1 + nx, y1 + ny), (x1 - nx, y1 - ny), (x0 - nx, y0 - ny)]


def cross():
    """Red slash from top-right to bottom-left over the dead hero (with a dark outline)."""
    out = Image.new('RGBA', (SIZE, SIZE), (0, 0, 0, 0))
    a, b = (216, 40), (40, 216)
    out.paste(Image.new('RGBA', (SIZE, SIZE), (255, 40, 30, 255)), (0, 0),
              poly_mask(band(*a, *b, 22), SIZE, 6).point(lambda v: int(v * 0.6)))
    out.paste(Image.new('RGBA', (SIZE, SIZE), (25, 4, 4, 255)), (0, 0), poly_mask(band(*a, *b, 15), SIZE))
    out.paste(Image.new('RGBA', (SIZE, SIZE), (232, 28, 22, 255)), (0, 0), poly_mask(band(*a, *b, 10.5), SIZE))
    out.paste(Image.new('RGBA', (SIZE, SIZE), (255, 140, 120, 255)), (0, 0),
              poly_mask(band(a[0] - 2, a[1] - 2, b[0] - 2, b[1] - 2, 2.5), SIZE))
    return out


def sword():
    """Diagonal sword (tip up-right): steel blade, gold guard, dark grip, outlined."""
    size = 128
    out = Image.new('RGBA', (size, size), (0, 0, 0, 0))
    ang = math.radians(45)
    ux, uy = math.cos(ang), -math.sin(ang)       # along the blade (to the tip)
    vx, vy = -uy, ux                              # across the blade
    cx, cy = 58, 70

    def p(along, across):
        return (cx + ux * along + vx * across, cy + uy * along + vy * across)

    blade = [p(-6, -7), p(46, -7), p(62, 0), p(46, 7), p(-6, 7)]
    edge = [p(-6, -2.5), p(48, -2.5), p(58, 0), p(48, 1.0), p(-6, 1.0)]
    guard = [p(-12, -22), p(-5, -22), p(-5, 22), p(-12, 22)]
    grip = [p(-36, -4.5), p(-12, -4.5), p(-12, 4.5), p(-36, 4.5)]
    outline = Image.new('L', (size, size), 0)
    for shape in (blade, guard, grip):
        outline = ImageChops.lighter(outline, poly_mask(shape, size))
    outline = outline.filter(ImageFilter.MaxFilter(5)).filter(ImageFilter.GaussianBlur(0.8))
    out.paste(Image.new('RGBA', (size, size), (12, 10, 14, 235)), (0, 0), outline)
    out.paste(Image.new('RGBA', (size, size), (190, 200, 214, 255)), (0, 0), poly_mask(blade, size))
    out.paste(Image.new('RGBA', (size, size), (250, 252, 255, 255)), (0, 0), poly_mask(edge, size))
    out.paste(Image.new('RGBA', (size, size), (70, 44, 30, 255)), (0, 0), poly_mask(grip, size))
    out.paste(Image.new('RGBA', (size, size), (236, 186, 70, 255)), (0, 0), poly_mask(guard, size))
    pommel = Image.new('L', (size * SS, size * SS), 0)
    px, py = p(-39, 0)
    ImageDraw.Draw(pommel).ellipse(((px - 6) * SS, (py - 6) * SS, (px + 6) * SS, (py + 6) * SS), fill=255)
    pommel = pommel.resize((size, size), Image.Resampling.LANCZOS)
    out.paste(Image.new('RGBA', (size, size), (12, 10, 14, 255)), (0, 0), pommel.filter(ImageFilter.MaxFilter(3)))
    out.paste(Image.new('RGBA', (size, size), (236, 186, 70, 255)), (0, 0), pommel)
    return out


def slash():
    """White-blue crescent swoosh, bright head (top right) fading to the tail (bottom left)."""
    big = SIZE * SS
    mask = Image.new('L', (big, big), 0)
    d = ImageDraw.Draw(mask)
    steps = 90
    c = big / 2
    radius = 150 * SS
    centre = (c - 70 * SS, c - 70 * SS)
    for i in range(steps):
        t = i / (steps - 1)
        a = math.radians(-5 + 100 * t)
        x = centre[0] + math.cos(a) * radius
        y = centre[1] + math.sin(a) * radius
        w = (2 + 16 * math.sin(math.pi * t) ** 0.8) * SS
        alpha = int(255 * (0.15 + 0.85 * (1 - t)))
        d.ellipse((x - w, y - w, x + w, y + w), fill=alpha)
    mask = mask.resize((SIZE, SIZE), Image.Resampling.LANCZOS)
    out = Image.new('RGBA', (SIZE, SIZE), (180, 220, 255, 0))
    out.paste(Image.new('RGBA', (SIZE, SIZE), (150, 205, 255, 255)), (0, 0),
              mask.filter(ImageFilter.GaussianBlur(7)).point(lambda v: int(v * 0.8)))
    core = mask.point(lambda v: 255 if v > 150 else int(v * 1.2))
    out.paste(Image.new('RGBA', (SIZE, SIZE), (255, 255, 255, 255)), (0, 0), core.filter(ImageFilter.GaussianBlur(1.2)))
    return out


def strip(width, height, peak, left_fade, right_fade, rgb):
    """Horizontal strip: alpha rises over left_fade and falls over right_fade (fractions), soft top/bottom."""
    out = Image.new('RGBA', (width, height), rgb + (0,))
    alpha = Image.new('L', (width, height), 0)
    px = alpha.load()
    for x in range(width):
        f = x / (width - 1)
        a = min(1.0, f / left_fade) if left_fade > 0 else 1.0
        a = min(a, (1 - f) / right_fade) if right_fade > 0 else a
        for y in range(height):
            g = abs((y + 0.5) / height - 0.5) * 2
            v = max(0.0, 1 - g ** 3)
            px[x, y] = int(255 * peak * a * v)
    out.putalpha(alpha)
    return out


def main():
    config = json.loads((ROOT / '.vscode/wos-build.json').read_text(encoding='utf-8'))
    map_dir = Path(config['mainMap'])
    OUT.mkdir(parents=True, exist_ok=True)
    done, missing, upscaled = [], [], 0
    seen = set()
    for icon in table_icons():
        name = icon.replace('\\', '/').rsplit('/', 1)[-1]
        if name.casefold() in seen:
            continue
        seen.add(name.casefold())
        src = find_source(map_dir, icon)
        if src is None:
            missing.append(icon)
            continue
        art = portrait(src)
        im, _ = blp_decode(src.read_bytes())
        upscaled += im.width < 128
        (OUT / name).write_bytes(blp_encode(art, quality=QUALITY))
        done.append(art)
    decor = {
        'KF_RingAlly.blp': ring(0x3C9BFF),
        'KF_RingEnemy.blp': ring(0xFF3A2E),
        'KF_RingSelf.blp': ring(0xFFC83C),
        'KF_Cross.blp': cross(),
        'KF_Sword.blp': sword(),
        'KF_Slash.blp': slash(),
        'KF_Back.blp': strip(512, 64, 0.72, 0.18, 0.22, (6, 8, 14)),
        'KF_Beam.blp': strip(512, 32, 1.0, 0.04, 0.85, (255, 255, 255)),
    }
    for name, art in decor.items():
        (OUT / name).write_bytes(blp_encode(art, quality=95))
    # Preview: two rows on a grey background.
    prev = Image.new('RGBA', (900, 260), (70, 74, 80, 255))
    def row(y, killer, victim, ring_k, ring_v):
        prev.alpha_composite(decor['KF_Back.blp'].resize((620, 90)), (20, y - 5))
        beam = decor['KF_Beam.blp'].resize((420, 30))
        tint = Image.new('RGBA', beam.size, (60, 155, 255, 0))
        tint.putalpha(beam.getchannel('A'))
        prev.alpha_composite(tint, (60, y + 25))
        for x, art, rg in ((40, killer, ring_k), (300, victim, ring_v)):
            tile = art.resize((80, 80), Image.Resampling.LANCZOS)
            prev.alpha_composite(tile, (x, y))
            prev.alpha_composite(decor[rg].resize((80, 80), Image.Resampling.LANCZOS), (x, y))
        prev.alpha_composite(decor['KF_Sword.blp'].resize((60, 60), Image.Resampling.LANCZOS), (180, y + 10))
        prev.alpha_composite(decor['KF_Cross.blp'].resize((80, 80), Image.Resampling.LANCZOS), (300, y))
    if len(done) >= 4:
        row(20, done[0], done[1], 'KF_RingAlly.blp', 'KF_RingEnemy.blp')
        row(130, done[2], done[3], 'KF_RingEnemy.blp', 'KF_RingSelf.blp')
    prev.alpha_composite(decor['KF_Slash.blp'].resize((120, 120)), (700, 20))
    prev.save(ROOT / 'assets' / 'killfeed_preview.png')
    print('%d portraits (%d upscaled from 64px), %d decor -> %s' % (len(done), upscaled, len(decor), OUT))
    if missing:
        print('MISSING source icons: ' + ', '.join(missing))


if __name__ == '__main__':
    main()

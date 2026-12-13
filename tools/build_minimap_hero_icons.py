"""Round hero portraits for the minimap (2026-11-12).

For every hero unit in object-data/units.json (rawcode H0xx/N0xx/O0xx/E0xx/U0xx) the button icon is
read from the MAIN map, the stone frame is cropped, and a round 64x64 portrait with a dark rim is written
to assets/ReplaceableTextures/WOSMinimap/<icon name>.blp, plus Ring<0..23>.blp in every player colour
and Dot<0..23>.blp (classic dot mode of the minimap toggle; `--dots` builds only these).
Systems1.j draws them as frames over the native minimap (illusions get exactly the same pair).
The texture table in Systems1.j (block WOS MINIMAP ICONS) is regenerated from the same list.

    python tools/build_minimap_hero_icons.py      # build assets + update Systems1.j
The files go into the map on BUILD MAIN (tools/install_project_assets.py).
"""
from pathlib import Path
import json
import re
import sys

from PIL import Image, ImageDraw

sys.path.insert(0, str(Path(__file__).resolve().parent))
from build_kusanagi_effects import blp_decode, blp_encode  # noqa: E402

ROOT = Path(__file__).resolve().parents[1]
OUT_REL = 'ReplaceableTextures/WOSMinimap'
OUT = ROOT / 'assets' / OUT_REL
SIZE = 64
SS = 4                      # supersampling for anti-aliased circles
PORTRAIT_R = 25.5           # portrait radius
RIM_R = 27.0                # dark rim around the portrait
RING_IN, RING_OUT = 26.5, 31.5
CROP = (0.10, 0.07, 0.90, 0.87)  # inside the stone frame, slightly biased to faces
BEGIN = '// WOS MINIMAP ICONS BEGIN (tools/build_minimap_hero_icons.py)'
END = '// WOS MINIMAP ICONS END'


def disc(radius, inner=0.0):
    big = SIZE * SS
    mask = Image.new('L', (big, big), 0)
    d = ImageDraw.Draw(mask)
    c = big / 2
    d.ellipse((c - radius * SS, c - radius * SS, c + radius * SS, c + radius * SS), fill=255)
    if inner > 0:
        d.ellipse((c - inner * SS, c - inner * SS, c + inner * SS, c + inner * SS), fill=0)
    return mask.resize((SIZE, SIZE), Image.Resampling.LANCZOS)


# Icons whose face sits off the standard crop: round portrait taken from the source picture instead.
OVERRIDES = {
    # Altair: anime frame used for BTNHero_Altair_Icon (tools/build_altair_face_assets.py), box around the face.
    'BTNHero_Altair_Icon.blp': ('assets/altair_icons_src/frames/video_face_12-14-26_t48.png', (440, 175, 910, 645)),
}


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
    image = image.resize((SIZE, SIZE), Image.Resampling.LANCZOS)
    out = Image.new('RGBA', (SIZE, SIZE), (10, 8, 6, 0))
    rim = Image.new('RGBA', (SIZE, SIZE), (12, 10, 8, 255))
    out.paste(rim, (0, 0), disc(RIM_R))
    out.paste(image, (0, 0), disc(PORTRAIT_R))
    return out


# Standard player colours (playercolor index 0..23).
PLAYER_COLORS = [0xFF0303, 0x0042FF, 0x1CE6B9, 0x540081, 0xFFFC00, 0xFE8A0E, 0x20C000, 0xE55BB0,
                 0x959697, 0x7EBFF1, 0x106246, 0x4E2A04, 0x9B0000, 0x0000C3, 0x00EAFF, 0xBE00FE,
                 0xEBCD87, 0xF8A48B, 0xBFFF80, 0xDCB9EB, 0x282828, 0xEBF0FF, 0x00781E, 0xA46F33]


def ring(rgb=0xFFFFFF):
    colour = ((rgb >> 16) & 255, (rgb >> 8) & 255, rgb & 255)
    out = Image.new('RGBA', (SIZE, SIZE), colour + (0,))
    out.paste(Image.new('RGBA', (SIZE, SIZE), colour + (255,)), (0, 0), disc(RING_OUT, RING_IN))
    return out


DOT_R, DOT_RIM = 22.0, 28.0   # classic dot mode (minimap toggle): colour disc with a dark rim


def dot(rgb):
    colour = ((rgb >> 16) & 255, (rgb >> 8) & 255, rgb & 255)
    out = Image.new('RGBA', (SIZE, SIZE), (10, 8, 6, 0))
    out.paste(Image.new('RGBA', (SIZE, SIZE), (10, 8, 6, 255)), (0, 0), disc(DOT_RIM))
    out.paste(Image.new('RGBA', (SIZE, SIZE), colour + (255,)), (0, 0), disc(DOT_R))
    return out


ARROW_SIZE = 32
ARROW_DIRS = 16               # 22.5 degree steps, Arrow0 = east, counter-clockwise (screen up = +90)


def arrow(step):
    """White chevron with a dark rim; the game tints it with the owner colour (BlzFrameSetVertexColor)."""
    import math
    big = ARROW_SIZE * SS
    a = math.radians(step * 360.0 / ARROW_DIRS)
    c = big / 2.0
    # Tip, two back corners and a notch (screen y goes down, hence the minus on sin).
    pts = [(1.0, 0.0), (-0.75, 0.80), (-0.35, 0.0), (-0.75, -0.80)]

    def poly(scale):
        out = []
        for px, py in pts:
            px, py = px * scale, py * scale
            rx = px * math.cos(a) - py * math.sin(a)
            ry = px * math.sin(a) + py * math.cos(a)
            out.append((c + rx * big * 0.42, c - ry * big * 0.42))
        return out

    mask_rim = Image.new('L', (big, big), 0)
    ImageDraw.Draw(mask_rim).polygon(poly(1.0), fill=255)
    mask_fill = Image.new('L', (big, big), 0)
    ImageDraw.Draw(mask_fill).polygon(poly(0.68), fill=255)
    size = (ARROW_SIZE, ARROW_SIZE)
    mask_rim = mask_rim.resize(size, Image.Resampling.LANCZOS)
    mask_fill = mask_fill.resize(size, Image.Resampling.LANCZOS)
    out = Image.new('RGBA', size, (10, 8, 6, 0))
    out.paste(Image.new('RGBA', size, (10, 8, 6, 255)), (0, 0), mask_rim)
    out.paste(Image.new('RGBA', size, (255, 255, 255, 255)), (0, 0), mask_fill)
    return out


def build_self():
    """White own-hero marker (ring + dot) and the direction arrows."""
    OUT.mkdir(parents=True, exist_ok=True)
    (OUT / 'RingWhite.blp').write_bytes(blp_encode(ring(0xFFFFFF), quality=95))
    (OUT / 'DotWhite.blp').write_bytes(blp_encode(dot(0xFFFFFF), quality=95))
    for step in range(ARROW_DIRS):
        (OUT / ('Arrow%d.blp' % step)).write_bytes(blp_encode(arrow(step), quality=95))
    sheet = Image.new('RGBA', (ARROW_SIZE * ARROW_DIRS, ARROW_SIZE), (40, 50, 40, 255))
    for step in range(ARROW_DIRS):
        sheet.alpha_composite(arrow(step), (step * ARROW_SIZE, 0))
    sheet.save(ROOT / 'assets' / 'minimap_arrows_preview.png')
    print('RingWhite/DotWhite/Arrow0..%d.blp -> %s' % (ARROW_DIRS - 1, OUT))


def build_dots():
    OUT.mkdir(parents=True, exist_ok=True)
    for index, rgb in enumerate(PLAYER_COLORS):
        (OUT / ('Dot%d.blp' % index)).write_bytes(blp_encode(dot(rgb), quality=95))
    print('Dot0..%d.blp -> %s' % (len(PLAYER_COLORS) - 1, OUT))
    build_self()


# Hero icons swapped at runtime by BlzSetAbilityIcon(<Hero>_ID, ...) (forms). No unit has them in
# object-data, so without this list the kill feed falls back to the square button icon under the round
# rim (Inori T2 died -> square + ring) and the minimap to the stock marker.
# runtime icon -> base icon whose round portrait is reused (appended to the table as aliases).
RUNTIME_ICON_ALIASES = [
    ('ReplaceableTextures\\CommandButtons\\BTNHero_Inori_T2.blp',
     'ReplaceableTextures\\CommandButtons\\BTNHero_Inori_Icon.blp'),
    ('ReplaceableTextures\\CommandButtons\\BTNHero_Natsu_Icon2.blp',
     'ReplaceableTextures\\CommandButtons\\BTNHero_Natsu_Icon.blp'),
    ('ReplaceableTextures\\CommandButtons\\BTNHero_Raiden_Icon2.blp',
     'ReplaceableTextures\\CommandButtons\\BTNHero_Raiden_Icon.blp'),
]


def hero_icons(map_dir):
    units = json.loads((ROOT / 'object-data/units.json').read_text(encoding='utf-8'))
    icons = {}
    for code, unit in units.items():
        icon = unit.get('icon') or ''
        if code[0] in 'HNOEU' and code[1] == '0' and icon.lower().endswith('.blp'):
            if (map_dir / icon.replace('\\', '/')).is_file():
                icons[icon.casefold()] = icon
    return sorted(icons.values(), key=str.casefold)


def jass_block(pairs):
    lines = [BEGIN,
             'function WOS_MinimapIcons_Init takes nothing returns nothing',
             '    local integer n = 0']
    for source, target in pairs:
        lines.append('    set WOS_MiniFrom[n] = "%s"' % source.replace('\\', '\\\\'))
        lines.append('    set WOS_MiniTo[n] = "%s"' % target.replace('\\', '\\\\'))
        lines.append('    set n = n + 1')
    lines += ['    set WOS_MiniTable = n', 'endfunction', END]
    return '\n'.join(lines)


def build(map_dir):
    OUT.mkdir(parents=True, exist_ok=True)
    old = OUT / 'Ring.blp'
    if old.exists():
        old.unlink()
    for index, rgb in enumerate(PLAYER_COLORS):
        (OUT / ('Ring%d.blp' % index)).write_bytes(blp_encode(ring(rgb), quality=95))
    build_dots()
    pairs = []
    sheet = []
    for icon in hero_icons(map_dir):
        name = icon.replace('\\', '/').rsplit('/', 1)[-1]
        art = portrait(map_dir / icon.replace('\\', '/'))
        (OUT / name).write_bytes(blp_encode(art, quality=92))
        pairs.append((icon, OUT_REL.replace('/', '\\') + '\\' + name))
        sheet.append(art)
    built = {source.casefold(): target for source, target in pairs}
    for runtime, base in RUNTIME_ICON_ALIASES:
        if base.casefold() in built and runtime.casefold() not in built:
            pairs.append((runtime, built[base.casefold()]))
    preview = Image.new('RGBA', (SIZE * 10, SIZE * ((len(sheet) + 9) // 10)), (40, 50, 40, 255))
    for i, art in enumerate(sheet):
        tile = Image.new('RGBA', (SIZE, SIZE), (0, 0, 0, 0))
        tile.alpha_composite(art)
        tile.alpha_composite(ring(PLAYER_COLORS[i % len(PLAYER_COLORS)]))
        preview.alpha_composite(tile, ((i % 10) * SIZE, (i // 10) * SIZE))
    preview.save(ROOT / 'assets' / 'minimap_hero_icons_preview.png')
    systems = ROOT / 'triggers/Systems/Systems1.j'
    text = systems.read_bytes().decode('utf-8')
    nl = '\r\n' if '\r\n' in text else '\n'
    block = jass_block(pairs).replace('\n', nl)
    pattern = re.compile(re.escape(BEGIN) + '.*?' + re.escape(END), re.S)
    if not pattern.search(text):
        raise SystemExit('Systems1.j: block "%s" not found' % BEGIN)
    text = pattern.sub(lambda _: block, text)
    systems.write_bytes(text.encode('utf-8'))
    print('%d portraits + Ring.blp -> %s' % (len(pairs), OUT))


if __name__ == '__main__':
    if '--dots' in sys.argv:  # only the Dot<0..23>.blp set, portraits/table untouched
        build_dots()
        raise SystemExit(0)
    config = json.loads((ROOT / '.vscode/wos-build.json').read_text(encoding='utf-8'))
    build(Path(config['mainMap']))

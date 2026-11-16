"""Minimap textures for the camera areas + Sukuna minimap marker (2026-11-12).

    python tools/build_minimap_areas.py

The native minimap shows the camera bounds plus the map's camera margins (at start: bounds
-5632..17920 x -5888..18176 + margins 512/256 = the whole -6144..18432 map). WOS_MiniSetArea
(Systems1.j) therefore locks the camera to view-minus-margins, so the native minimap shows exactly the
square VIEW of an area, and swaps the terrain picture with BlzChangeMinimapTerrainTex.
VIEW = square around the area rect: side = max(width, height, MIN_SIDE), same centre - must match
WOS_MiniSetArea. The picture is the user's in-game screenshot of the rect (assets/minimap_src/<name>.png),
stretched over the rect's part of the view; the rest is black.

Writes assets/ReplaceableTextures/WOSMinimap/Area_<name>.blp (256x256, like war3mapMapTrue.blp),
Sukuna.blp (round icon, assets/minimap_src/Sukuna.png) and SukunaZone.blp (red ring made from the
ability range preview texture assets/AbilityRange/.../wos_tx-tsqyuanxing2_0.blp).
"""
from pathlib import Path
import sys

from PIL import Image, ImageChops, ImageDraw

sys.path.insert(0, str(Path(__file__).resolve().parent))
from build_kusanagi_effects import blp_encode  # noqa: E402

ROOT = Path(__file__).resolve().parents[1]
SRC = ROOT / 'assets/minimap_src'
OUT = ROOT / 'assets/ReplaceableTextures/WOSMinimap'
RING = ROOT / 'assets/AbilityRange/war3mapImported/WOSRange/wos_tx-tsqyuanxing2_0.blp'
# gg_rct_Arena / gg_rct_Base / gg_rct_Cage. Fallback only: the live rects are read from the MAIN
# map script (15.11: gg_rct_Cage grew from 640x640 to 1920x1952 in WE and the old picture no longer
# matched the view - the floor sat as a small square in the middle with black around it).
AREAS = {
    'Arena': (-4096.0, 6656.0, 7168.0, 16384.0),
    'Base': (14272.0, 14304.0, 16448.0, 16448.0),
    'Cage': (-5760.0, -5664.0, -3840.0, -3712.0),
}


def map_rects():
    import json
    import re
    try:
        cfg = json.loads((ROOT / '.vscode/wos-build.json').read_text('utf-8'))
        script = (Path(cfg['mainMap']) / 'war3map.j').read_text('utf-8', errors='replace')
    except (OSError, KeyError, ValueError):
        return {}
    num = r'(-?\s*[\d.]+)'
    found = {}
    for name in AREAS:
        m = re.search(r'set gg_rct_' + name + r'\s*=\s*Rect\(' + r'\s*,\s*'.join([num] * 4) + r'\)', script)
        if m:
            found[name] = tuple(float(v.replace(' ', '')) for v in m.groups())
    return found
MIN_SIDE = 1280.0  # WOS_MINI_MIN_SIDE: camera margins (512 + 512) must still leave room
SIZE = 256  # the native minimap reads its terrain picture as 256x256 (512 gave stripes in game)


def view(rect):
    x0, y0, x1, y1 = rect
    side = max(x1 - x0, y1 - y0, MIN_SIDE)
    cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
    return cx - side / 2, cy - side / 2, cx + side / 2, cy + side / 2


def area_texture(name, rect):
    vx0, vy0, vx1, vy1 = view(rect)
    side = vx1 - vx0
    x0, y0, x1, y1 = rect
    shot = Image.open(SRC / (name + '.png')).convert('RGB')
    left = round((x0 - vx0) / side * SIZE)
    right = round((x1 - vx0) / side * SIZE)
    top = round((vy1 - y1) / side * SIZE)
    bottom = round((vy1 - y0) / side * SIZE)
    canvas = Image.new('RGB', (SIZE, SIZE), (0, 0, 0))
    canvas.paste(shot.resize((right - left, bottom - top), Image.LANCZOS), (left, top))
    return canvas.convert('RGBA')


def round_icon(path, size=128):
    img = Image.open(path).convert('RGBA').resize((size * 4, size * 4), Image.LANCZOS)
    mask = Image.new('L', img.size, 0)
    ImageDraw.Draw(mask).ellipse([6, 6, img.width - 7, img.height - 7], fill=255)
    img.putalpha(ImageChops.multiply(img.split()[-1], mask))
    return img.resize((size, size), Image.LANCZOS)


def red_ring(size=256):
    # Grey preview ring (white edge, faint inner glow) -> red with alpha = brightness.
    lum = Image.open(RING).convert('L').resize((size, size), Image.LANCZOS)
    ring = Image.new('RGBA', (size, size), (255, 40, 40, 0))
    ring.putalpha(lum.point(lambda v: min(255, round(v * 1.6))))
    # a thicker edge so the circle reads at minimap scale
    ImageDraw.Draw(ring).ellipse([1, 1, size - 2, size - 2], outline=(255, 40, 40, 255), width=4)
    return ring


def build():
    OUT.mkdir(parents=True, exist_ok=True)
    live = map_rects()
    for name, rect in AREAS.items():
        if name in live:
            rect = live[name]
        else:
            print('%-6s rect not found in the map script, fallback %s' % (name, rect))
        (OUT / ('Area_%s.blp' % name)).write_bytes(blp_encode(area_texture(name, rect), quality=90))
        print('%-6s view %s' % (name, tuple(round(v) for v in view(rect))))
    (OUT / 'Sukuna.blp').write_bytes(blp_encode(round_icon(SRC / 'Sukuna.png'), quality=92))
    (OUT / 'SukunaZone.blp').write_bytes(blp_encode(red_ring(), quality=92))
    print('Sukuna.blp, SukunaZone.blp')


if __name__ == '__main__':
    build()

"""Native AoE targeting marker 2026-12-03 (skin PlacementCursor = UI\\WOS\\cast-range-red.blp).

Style of the hover range preview (WOSRange/wos_tx-tsqyuanxing2, tinted red by its GEOA): thin red rim
with a faint inward fade and a small, translucent plus in the centre. The engine stretches the texture so its edge =
the ability AoE, so the rim stays at the texture edge (a bigger ring would lie about the AoE).

    python tools/build_cast_range_marker.py [--install]

Writes assets/UI/WOS/cast-range-red.blp (+ source PNG preview); --install also copies it into the MAIN
map folder (BUILD MAIN installs it from assets anyway via install_wos_ui_assets.py).
"""
from pathlib import Path
import argparse
import json
import math
import shutil

from PIL import Image, ImageDraw

from convert_ui_tga_to_blp import blp_encode

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / 'assets/UI/WOS/cast-range-red.blp'
PREVIEW = ROOT / 'assets/UI/WOS/source/cast-range-red-plus-20261203.png'
SIZE = 512
RED = (255, 62, 62)
RIM_OUTER = 254.0   # px from centre, texture edge = AoE radius
RIM_WIDTH = 5.0     # solid rim, readable when the AoE is small on screen
FADE_PEAK = 72      # inward fade alpha at the rim (preview ring has ~40, a bit stronger on ground)
FADE_LEN = 42.0     # px, exponential falloff of the fade
PLUS_ARM = 20      # half the total span, in px
PLUS_WIDTH = 4     # px


def texture():
    c = SIZE / 2
    alpha = Image.new('L', (SIZE, SIZE), 0)
    px = alpha.load()
    for y in range(SIZE):
        for x in range(SIZE):
            d = math.hypot(x + 0.5 - c, y + 0.5 - c)
            if d > RIM_OUTER + 1:
                continue
            if d >= RIM_OUTER - RIM_WIDTH:
                a = 255 * min(1.0, RIM_OUTER + 1 - d)  # 1 px anti-aliased outer edge
            else:
                a = FADE_PEAK * math.exp(-(RIM_OUTER - RIM_WIDTH - d) / FADE_LEN)
            px[x, y] = int(round(a))
    image = Image.new('RGBA', (SIZE, SIZE), RED + (0,))
    image.putalpha(alpha)

    center = SIZE // 2
    half_width = PLUS_WIDTH // 2
    arm_start, arm_end = center - PLUS_ARM, center + PLUS_ARM - 1
    bar_start, bar_end = center - half_width, center + half_width - 1
    draw = ImageDraw.Draw(image)
    color = RED + (FADE_PEAK,)
    draw.rectangle((arm_start, bar_start, arm_end, bar_end), fill=color)
    draw.rectangle((bar_start, arm_start, bar_end, arm_end), fill=color)
    return image


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--install', action='store_true')
    args = parser.parse_args()
    image = texture()
    PREVIEW.parent.mkdir(parents=True, exist_ok=True)
    image.save(PREVIEW)
    OUT.write_bytes(blp_encode(image, quality=90))
    print('Wrote', OUT)
    if args.install:
        config = json.loads((ROOT / '.vscode/wos-build.json').read_text(encoding='utf-8-sig'))
        target = Path(config['mainMap']) / 'UI/WOS/cast-range-red.blp'
        shutil.copy2(OUT, target)
        print('Installed', target)


if __name__ == '__main__':
    main()

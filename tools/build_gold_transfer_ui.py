"""Textures of the gold transfer window (WOS_Start/GoldTransfer.j), 2026-11-12.

    python tools/build_gold_transfer_ui.py
Writes assets/ReplaceableTextures/WOSGold/*.blp (installed on BUILD MAIN by tools/install_project_assets.py):
send-on.blp (green SEND), send-off.blp (grey, not allowed), row-selected.blp (gold highlight of a chosen ally).
coin-256.blp: the gold icon for the HUD, shop, Quick Buy and gold transfer.
The generator crops the transparent border of assets/gold_src/coin.png.
coin-128.blp keeps the same artwork at the legacy import path.
"""
from pathlib import Path
import sys

from PIL import Image, ImageDraw

sys.path.insert(0, str(Path(__file__).resolve().parent))
from build_kusanagi_effects import blp_encode  # noqa: E402

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / 'assets/ReplaceableTextures/WOSGold'


def gradient(top, bottom, size=(128, 32), border=None, alpha=255, glow=None):
    w, h = size
    img = Image.new('RGBA', size)
    px = img.load()
    for y in range(h):
        t = y / (h - 1)
        c = tuple(round(top[i] + (bottom[i] - top[i]) * t) for i in range(3))
        for x in range(w):
            px[x, y] = c + (alpha,)
    d = ImageDraw.Draw(img)
    if glow:
        # soft inner highlight along the top third
        for y in range(h // 3):
            a = round(60 * (1 - y / (h / 3)))
            d.line([(2, y + 1), (w - 3, y + 1)], fill=glow + (min(255, alpha + a),))
    if border:
        d.rectangle([0, 0, w - 1, h - 1], outline=border + (255,))
        d.rectangle([1, 1, w - 2, h - 2], outline=tuple(round(c * 0.6) for c in border) + (255,))
    return img


def build():
    OUT.mkdir(parents=True, exist_ok=True)
    art = {
        'send-on': gradient((78, 170, 72), (28, 92, 34), border=(150, 220, 120), glow=(170, 240, 150)),
        'send-off': gradient((70, 70, 72), (40, 40, 44), border=(105, 105, 108)),
        'row-selected': gradient((150, 112, 40), (90, 64, 20), border=(255, 214, 120), alpha=110),
    }
    src = ROOT / 'assets/gold_src/coin.png'
    if src.exists():
        coin = Image.open(src).convert('RGBA')
        box = coin.split()[-1].point(lambda v: 255 if v > 16 else 0).getbbox()
        cx, cy = (box[0] + box[2]) / 2, (box[1] + box[3]) / 2
        half = max(box[2] - box[0], box[3] - box[1]) / 2 + 4
        coin = coin.crop((round(cx - half), round(cy - half), round(cx + half), round(cy + half)))
        art['coin-256'] = coin.resize((256, 256), Image.LANCZOS)
        art['coin-128'] = coin.resize((128, 128), Image.LANCZOS)
    for name, img in art.items():
        (OUT / (name + '.blp')).write_bytes(blp_encode(img, quality=95))
    print('%d textures -> %s' % (len(art), OUT))


if __name__ == '__main__':
    build()

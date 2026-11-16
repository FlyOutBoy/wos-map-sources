"""Glyphs for the stock-pause toggle above the ability row (2026-11-15).

glyph-pause-stock-off: four outlined ability cells (ShowCD icons/chains on pause).
glyph-pause-stock-on:  four solid cells (stock black cells on pause).
ability-pause-black:   opaque black cell drawn over every QWERTFG slot while paused.
Writes TGA into assets/UI/WOS; then run tools/convert_ui_tga_to_blp.py (UI is BLP1 JPEG).
"""
from pathlib import Path
from raster import Canvas, box, union, subtract, lerp
from png_tga import write_tga

OUT = Path(__file__).resolve().parents[1] / 'assets/UI/WOS'
NAMES = ['glyph-pause-stock-off', 'glyph-pause-stock-on', 'ability-pause-black']
CELLS = [(21, 21), (43, 21), (21, 43), (43, 43)]


def gold(x, y):
    return lerp((248, 226, 166), (112, 84, 40), (x + y) / 128)


def build():
    off = Canvas(64, 64)
    off.fill(union(*[subtract(box(x, y, 9, 9, 2.5), box(x, y, 5.5, 5.5, 1.0)) for x, y in CELLS]), gold)
    write_tga(off.image(), OUT / 'glyph-pause-stock-off.tga')
    on = Canvas(64, 64)
    cells = union(*[box(x, y, 9, 9, 2.5) for x, y in CELLS])
    on.fill(cells, gold)
    write_tga(on.image(), OUT / 'glyph-pause-stock-on.tga')
    black = Canvas(32, 32)
    black.fill(box(16, 16, 20, 20), (0, 0, 0), feather=0.01)
    write_tga(black.image(), OUT / 'ability-pause-black.tga')


if __name__ == '__main__':
    build()

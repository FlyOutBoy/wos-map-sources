"""Antique-gold glyphs for the minimap hero marker toggle (2026-11-12).

glyph-minimap-icons: round portrait in a ring (round hero icons on the minimap).
glyph-minimap-dots:  three dots (classic coloured dots).
Writes TGA into assets/UI/WOS; then run tools/convert_ui_tga_to_blp.py (UI is BLP1 JPEG).
"""
from pathlib import Path
from raster import Canvas, circle, ring, polygon, union, lerp
from png_tga import write_tga

OUT = Path(__file__).resolve().parents[1] / 'assets/UI/WOS'
NAMES = ['glyph-minimap-icons', 'glyph-minimap-dots']


def gold(x, y):
    return lerp((248, 226, 166), (112, 84, 40), (x + y) / 128)


def build():
    icons = Canvas(64, 64)
    icons.fill(union(ring(32, 32, 25, 3.5), circle(32, 25, 8),
                     polygon([(17, 48), (19, 40), (26, 35), (38, 35), (45, 40), (47, 48), (40, 53), (24, 53)])), gold)
    write_tga(icons.image(), OUT / 'glyph-minimap-icons.tga')
    dots = Canvas(64, 64)
    dots.fill(union(circle(17, 40, 8), circle(36, 20, 8), circle(48, 44, 8)), gold)
    write_tga(dots.image(), OUT / 'glyph-minimap-dots.tga')


if __name__ == '__main__':
    build()

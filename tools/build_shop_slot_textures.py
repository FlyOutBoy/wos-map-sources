"""04.12: textures for the winter/normal HUD inventory slots, shop catalogue cards and gray disabled buttons.

  UI/WOS/slot-frame.blp              empty HUD item/ability cell edge (gold), 4 px line on 128 px:
                                     the shared border.blp has a 1 px line that vanished per cell
                                     (mip/subpixel) at ~47 px on screen
  UI/WOS/Theme/ui_wos_slot-frame.blp the same edge, frost colour (winter theme)
  UI/WOS/shop-card.blp               catalogue cell card (icon + name + price), soft shadow
  UI/WOS/Theme/ui_wos_shop-card.blp  winter card
  UI/WOS/shop-card-wide.blp (+ Theme/ui_wos_shop-card-wide.blp)  shop Inventory cards (icon | name, price)
  UI/WOS/trade-{buy,sell}-disabled.blp  gray versions of trade-{buy,sell}.blp (were only a bit darker)
  UI/WOS/Theme/ui_wos_fill-disabled.blp gray version of the winter fill-normal

    python tools/build_shop_slot_textures.py
"""
from io import BytesIO
from pathlib import Path
import struct

from PIL import Image, ImageDraw, ImageFilter

from convert_ui_tga_to_blp import blp_encode

ROOT = Path(__file__).resolve().parents[1]
NORMAL = ROOT / 'assets/UI/WOS'
WINTER = ROOT / 'assets/ChristmasUI/files/UI/WOS'


def blp_read(path):
    """BLP1 JPEG (B,G,R,A stored as inverted CMYK) -> RGBA, level 0."""
    data = path.read_bytes()
    comp, abits, w, h = struct.unpack('<4I', data[4:20])
    offs = struct.unpack('<16I', data[28:92])
    sizes = struct.unpack('<16I', data[92:156])
    if comp != 0:
        raise ValueError(f'{path}: only JPEG BLP supported')
    hsize = struct.unpack('<I', data[156:160])[0]
    jpeg = data[160:160 + hsize] + data[offs[0]:offs[0] + sizes[0]]
    image = Image.open(BytesIO(jpeg))
    image.load()
    if image.mode != 'CMYK':
        return image.convert('RGBA')
    raw = bytes(255 - v for v in image.tobytes())
    c, m, y, k = Image.frombytes('CMYK', image.size, raw).split()
    rgba = Image.merge('RGBA', (y, m, c, k))
    if abits == 0:
        rgba.putalpha(255)
    return rgba


def save(image, path, quality=90):
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes(blp_encode(image, quality))
    print('wrote', path.relative_to(ROOT), image.size)


def slot_frame(line, glow):
    image = Image.new('RGBA', (128, 128), (0, 0, 0, 0))
    draw = ImageDraw.Draw(image)
    draw.rectangle((1, 1, 126, 126), outline=line, width=4)
    draw.rectangle((6, 6, 121, 121), outline=glow, width=2)
    return image


def card(top, bottom, alpha, edge, highlight, width=128):
    # width 256: the wide inventory card (icon left, name + price right), 2:1 on screen.
    size = 128
    shadow = Image.new('RGBA', (width, size), (0, 0, 0, 0))
    ImageDraw.Draw(shadow).rounded_rectangle((4, 6, width - 4, size - 2), radius=9, fill=(0, 0, 0, 150))
    shadow = shadow.filter(ImageFilter.GaussianBlur(2.5))
    body = Image.new('RGBA', (width, size), (0, 0, 0, 0))
    for y in range(size):
        t = y / (size - 1)
        colour = tuple(round(top[i] + (bottom[i] - top[i]) * t) for i in range(3)) + (alpha,)
        ImageDraw.Draw(body).line((0, y, width, y), fill=colour)
    mask = Image.new('L', (width, size), 0)
    ImageDraw.Draw(mask).rounded_rectangle((4, 3, width - 5, size - 6), radius=8, fill=255)
    clipped = Image.new('RGBA', (width, size), (0, 0, 0, 0))
    clipped.paste(body, (0, 0), mask)
    out = Image.alpha_composite(shadow, clipped)
    draw = ImageDraw.Draw(out)
    draw.rounded_rectangle((4, 3, width - 5, size - 6), radius=8, outline=edge, width=3)
    draw.line((12, 7, width - 13, 7), fill=highlight, width=2)
    return out


def grayed(image, gain, lift, tint=(0.94, 0.96, 1.0)):
    image = image.convert('RGBA')
    r, g, b, a = image.split()
    lum = Image.merge('RGB', (r, g, b)).convert('L')
    lum = lum.point(lambda v: max(0, min(255, round(v * gain + lift))))
    channels = [lum.point(lambda v, f=f: round(v * f)) for f in tint]
    return Image.merge('RGBA', channels + [a])


def to_red(image):
    """Winter blue fill -> muted winter crimson (same gradient and lightness)."""
    image = image.convert('RGBA')
    r, g, b, a = image.split()
    red = b.point(lambda v: min(255, round(v * 1.02)))
    green = g.point(lambda v: round(v * 0.42))
    blue = r.point(lambda v: min(255, round(v * 0.9 + 14)))
    return Image.merge('RGBA', (red, green, blue, a))


def tint_like(image, anchors):
    """Recolour by luminance along anchor colours (lum, (r, g, b)), alpha kept."""
    image = image.convert('RGBA')
    lum = image.convert('L')
    lut = []
    for v in range(256):
        for (l0, c0), (l1, c1) in zip(anchors, anchors[1:]):
            if l0 <= v <= l1:
                t = (v - l0) / max(1, l1 - l0)
                lut.append(tuple(round(x + (y - x) * t) for x, y in zip(c0, c1)))
                break
    chans = [lum.point([c[k] for c in lut]) for k in range(3)]
    return Image.merge('RGBA', chans + [image.getchannel('A')])


def build():
    save(slot_frame((179, 149, 83, 235), (240, 213, 147, 60)), NORMAL / 'slot-frame.blp')
    save(slot_frame((196, 222, 246, 240), (222, 238, 255, 60)), WINTER / 'Theme/ui_wos_slot-frame.blp')
    save(card((40, 40, 46), (17, 17, 21), 225, (176, 146, 84, 210), (240, 213, 147, 70)), NORMAL / 'shop-card.blp')
    save(card((38, 55, 76), (14, 20, 30), 225, (150, 186, 218, 200), (220, 236, 255, 90)), WINTER / 'Theme/ui_wos_shop-card.blp')
    save(card((40, 40, 46), (17, 17, 21), 225, (176, 146, 84, 210), (240, 213, 147, 70), 256), NORMAL / 'shop-card-wide.blp')
    save(card((38, 55, 76), (14, 20, 30), 225, (150, 186, 218, 200), (220, 236, 255, 90), 256), WINTER / 'Theme/ui_wos_shop-card-wide.blp')
    for action in ('buy', 'sell'):
        source = blp_read(WINTER / f'trade-{action}.blp')
        save(grayed(source, 0.80, 6), WINTER / f'trade-{action}-disabled.blp', 85)
    source = blp_read(WINTER / 'Theme/ui_wos_fill-normal.blp')
    save(grayed(source, 1.15, 24), WINTER / 'Theme/ui_wos_fill-disabled.blp', 85)
    # 04.12d: Sell keeps the plain fill style, but red in both themes.
    save(blp_read(NORMAL / 'autobuy-off.blp'), NORMAL / 'sell-fill.blp', 90)
    save(to_red(blp_read(WINTER / 'Theme/ui_wos_autobuy-on.blp')), WINTER / 'Theme/ui_wos_sell-fill.blp', 90)
    # 04.12d: winter WOS App icon in the same blue as the Stats/History/Music glyphs.
    app = blp_read(ROOT / 'assets/ChristmasUI/source/ui_wos_wos-app-link_orig.blp')
    blue = [(0, (4, 10, 20)), (40, (14, 40, 70)), (95, (40, 98, 145)), (150, (78, 148, 200)),
            (205, (150, 200, 238)), (255, (226, 242, 255))]
    save(tint_like(app, blue), WINTER / 'Theme/ui_wos_wos-app-link.blp', 90)


if __name__ == '__main__':
    build()

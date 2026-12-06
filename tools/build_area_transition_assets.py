"""Render the two WOS2 base/arena screen wipes as Warcraft BLP textures."""
from pathlib import Path
import math
import random

from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

from convert_ui_tga_to_blp import ROOT, blp_encode

STANDARD = ROOT / "assets/UI/WOS"
WINTER = ROOT / "assets/ChristmasUI/files/UI/WOS/Theme"
PALETTES = {
    "gold": {
        "base": (17, 14, 16), "lit": (48, 30, 22), "edge": (185, 119, 57),
        "highlight": (255, 237, 188), "mid": (234, 184, 99), "shadow": (145, 76, 34),
    },
    "winter": {
        "base": (9, 17, 28), "lit": (19, 44, 66), "edge": (88, 157, 198),
        "highlight": (236, 250, 255), "mid": (165, 213, 239), "shadow": (81, 138, 191),
    },
}


def bevel_gradient(size, stops):
    width, height = size
    rows = Image.new("RGBA", (1, height))
    for (start, low), (end, high) in zip(stops, stops[1:]):
        for y in range(start, end):
            blend = (y - start) / max(1, end - start - 1)
            rows.putpixel((0, y), tuple(round(a + (b - a) * blend) for a, b in zip(low, high)) + (255,))
    return rows.resize((width, height))


def veil(palette):
    width, height = 1024, 512
    image = Image.new("RGBA", (width, height))
    pixel = image.load()
    rng = random.Random(37)
    base = palette["base"]
    lit = palette["lit"]
    sheen_columns = [math.exp(-((x - width / 2) / 405) ** 2) for x in range(width)]
    for y in range(height):
        side_light = math.exp(-((y - height * 0.43) / 170) ** 2)
        brushed = rng.uniform(-1.0, 1.0)
        for x in range(width):
            inset = 0.13 + 0.79 * sheen_columns[x] * side_light
            grain = brushed + rng.uniform(-1.6, 1.6)
            rgb = tuple(round(a + (b - a) * inset + grain) for a, b in zip(base, lit))
            pixel[x, y] = (*rgb, 241)

    return image


def rim(palette):
    width, height = 128, 256
    image = Image.new("RGBA", (width, height))
    draw = ImageDraw.Draw(image)
    for x in range(width):
        distance = x - width / 2
        shine = math.exp(-(distance / 3.8) ** 2)
        spill = math.exp(-(distance / 19) ** 2)
        alpha = round(210 * shine + 35 * spill)
        rgb = palette["highlight"] if abs(distance) < 2 else palette["mid"] if abs(distance) < 6 else palette["edge"]
        draw.line((x, 0, x, height), fill=(*rgb, alpha))
    draw.line((57, 0, 57, height), fill=(*palette["edge"], 170))
    draw.line((71, 0, 71, height), fill=(*palette["edge"], 125))
    return image


def wordmark(palette):
    size = (1024, 512)
    image = Image.new("RGBA", size)
    system_font = Path("C:/Windows/Fonts/bahnschrift.ttf")
    if system_font.exists():
        face = ImageFont.truetype(str(system_font), 312)
        face.set_variation_by_name("Bold SemiCondensed")
    else:
        face = ImageFont.truetype("DejaVuSans-Bold.ttf", 288)

    lettering = Image.new("L", size)
    ImageDraw.Draw(lettering).text((512, 256), "WOS2", font=face, anchor="mm", fill=255)
    bounds = lettering.getbbox()
    if bounds[0] < 52 or bounds[2] > 972:
        cropped = lettering.crop(bounds)
        cropped.thumbnail((920, 230), Image.Resampling.LANCZOS)
        lettering = Image.new("L", size)
        lettering.paste(cropped, ((size[0] - cropped.width) // 2, (size[1] - cropped.height) // 2))

    def color_layer(color, mask, offset=(0, 0)):
        layer = Image.new("RGBA", size, (*color, 255))
        layer.putalpha(mask)
        image.alpha_composite(layer, offset)

    outline = lettering.filter(ImageFilter.MaxFilter(7))
    color_layer(palette["base"], outline.filter(ImageFilter.GaussianBlur(8)), (0, 8))
    color_layer(palette["shadow"], outline, (0, 4))

    _, top, _, bottom = lettering.getbbox()
    span = bottom - top
    surface = bevel_gradient(size, [
        (0, palette["highlight"]),
        (top, palette["highlight"]),
        (top + round(span * 0.42), palette["mid"]),
        (top + round(span * 0.48), palette["highlight"]),
        (bottom, palette["mid"]),
        (size[1], palette["mid"]),
    ])
    surface.putalpha(lettering)
    image.alpha_composite(surface)
    bevel = ImageChops.subtract(lettering, ImageChops.offset(lettering, 0, 3))
    color_layer(palette["highlight"], bevel)

    return image

def main():
    for style, palette in PALETTES.items():
        for name, paint in (("veil", veil), ("rim", rim), ("logo", wordmark)):
            filename = f"arena-wipe-{name}.blp"
            path = STANDARD / filename if style == "gold" else WINTER / f"ui_wos_{filename}"
            path.write_bytes(blp_encode(paint(palette), quality=91))


if __name__ == "__main__":
    main()

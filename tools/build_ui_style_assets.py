"""Build the UI menu glyph, notification badges and in-game theme preview textures."""
from pathlib import Path

from PIL import Image, ImageDraw, ImageEnhance, ImageFont, ImageOps

from build_shop_slot_textures import NORMAL, WINTER, ROOT, blp_read
from convert_ui_tga_to_blp import blp_encode


def write(image, path):
    path.write_bytes(blp_encode(image, quality=89))


def glyph(winter):
    """Two stacked interface panels; match the metal of the top-action icons."""
    image = Image.new("RGBA", (128, 128))
    draw = ImageDraw.Draw(image)
    light, mid, dark = (
        ("#d2f1ff", "#78c2ed", "#1e577d") if winter else ("#ffe0a0", "#c99c51", "#6c471e")
    )
    draw.rounded_rectangle((13, 27, 105, 109), 8, fill="#080d13", outline="#121515", width=6)
    draw.rounded_rectangle((29, 19, 113, 94), 7, fill=dark, outline=mid, width=4)
    draw.rounded_rectangle((14, 35, 97, 108), 7, fill="#11202e", outline=mid, width=5)
    draw.line((21, 41, 88, 41), fill=light, width=3)
    draw.rectangle((24, 49, 87, 59), fill=mid)
    draw.rectangle((24, 66, 42, 95), fill=dark, outline=mid, width=2)
    draw.line((49, 69, 85, 69), fill=light, width=3)
    draw.line((49, 79, 85, 79), fill=mid, width=3)
    draw.line((49, 89, 76, 89), fill=mid, width=3)
    return image


def notice(gold):
    image = Image.new("RGBA", (96, 96))
    draw = ImageDraw.Draw(image)
    outline, light, fill = ("#ffde7a", "#fff7d5", "#7e4d11") if gold else ("#ff9b94", "#fff2ed", "#9b2630")
    draw.ellipse((7, 7, 89, 89), fill="#101017", outline="#0b0e16", width=4)
    draw.ellipse((12, 12, 84, 84), fill=fill, outline=outline, width=4)
    draw.rounded_rectangle((43, 26, 53, 53), radius=3, fill=light)
    draw.ellipse((43, 61, 53, 71), fill=light)
    return image


def preview(winter):
    accent = "#a6c9df" if winter else "#b99961"
    font_file = Path("C:/Windows/Fonts/georgia.ttf")
    font = ImageFont.truetype(str(font_file), 11) if font_file.is_file() else ImageFont.load_default()

    def art(key):
        path = WINTER / "Theme" / f"ui_wos_{key}.blp" if winter else NORMAL / f"{key}.blp"
        return blp_read(path)

    terrain = Image.open(ROOT / "assets/minimap_src/Arena.png").convert("RGBA")
    screen = ImageOps.fit(terrain.convert("RGB"), (512, 320)).convert("RGBA")
    screen = ImageEnhance.Brightness(screen).enhance(0.58)

    def put(texture, x, y, w, h):
        screen.alpha_composite(texture.resize((w, h), Image.Resampling.LANCZOS), (x, y))

    def panel(x, y, w, h, hud="panel"):
        put(art(hud if winter else "panel"), x, y, w, h)
        ImageDraw.Draw(screen).rectangle((x, y, x + w - 1, y + h - 1), outline=accent, width=1)

    def portrait(asset, x, y, size):
        data = asset.read_bytes()
        # Some portrait art uses indexed BLP1, supported by Pillow.
        picture = blp_read(asset) if data[4:8] == b"\0\0\0\0" else Image.open(asset).convert("RGBA")
        put(picture, x, y, size, size)
        put(art("slot-frame"), x, y, size, size)

    draw = ImageDraw.Draw(screen)
    panel(94, 32, 307, 205)
    for corner, x, y in (("tl", 89, 27), ("tr", 378, 27), ("bl", 89, 213), ("br", 378, 213)):
        put(art("ornate-" + corner), x, y, 29, 29)
    for i, label in enumerate(("HOME", "HEROES", "STYLES")):
        x = 114 + i * 56
        put(art("fill-normal"), x, 46, 52, 17)
        draw.text((x + 26, 54), label, fill="#edf2f5", font=font, anchor="mm")
    put(art("fill-normal"), 117, 75, 260, 8)
    draw.rectangle((118, 76, 299, 81), fill="#64abdf" if winter else "#cfa253")
    for x in (117, 253):
        put(art("panel-soft"), x, 94, 124, 82)
        put(art("fill-normal"), x, 94, 124, 10)
        for row in range(3):
            draw.line((x + 12, 123 + row * 12, x + 59, 123 + row * 12), fill=accent, width=2)
    icons = ROOT / "assets/ReplaceableTextures/WOSMinimap"
    frost = ROOT / "assets/FrostnovaRelease/files/ReplaceableTextures/CommandButtons"
    portrait(frost / "BTNHero_Frostnova_Icon.blp", 330, 113, 35)
    put(art("fill-normal"), 117, 181, 260, 8)
    for i, path in enumerate((icons / "BTNHero_Inori_Icon.blp", frost / "BTNHero_Frostnova_Icon.blp",
                               icons / "BTNHero_Kirito_Icon.blp")):
        portrait(path, 164 + i * 62, 197, 27)

    panel(407, 11, 94, 31)
    for i, key in enumerate(("glyph-stats", "glyph-ui", "wos-app-link", "glyph-music")):
        put(art(key), 412 + 22 * i, 15, 19, 19)
    panel(9, 235, 76, 76, "hud-minimap-christmas")
    put(terrain, 16, 242, 61, 61)
    panel(120, 249, 282, 62, "hud-christmas")
    portrait(frost / "BTNHero_Frostnova_Icon.blp", 134, 259, 42)
    draw.rectangle((185, 259, 379, 264), fill="#76ba7d")
    draw.rectangle((185, 268, 379, 273), fill="#689ccf")
    for i, slot in enumerate(("Q", "W", "E", "R", "T", "F")):
        portrait(frost / f"BTNHero_Frostnova_{slot}.blp", 185 + i * 30, 279, 25)
    panel(414, 249, 87, 62, "hud-side-christmas")
    for i in range(6):
        put(art("slot-frame"), 425 + (i % 3) * 22, 259 + (i // 3) * 22, 20, 20)
    portrait(ROOT / "assets/Snowball/ReplaceableTextures/CommandButtons/BTNItem_Snowball.blp", 425, 259, 20)
    return screen


def main():
    write(glyph(False), NORMAL / "glyph-ui.blp")
    write(glyph(True), WINTER / "Theme/ui_wos_glyph-ui.blp")
    write(notice(False), NORMAL / "ui-notice-red.blp")
    write(notice(True), NORMAL / "ui-notice-gold.blp")
    for winter, theme in ((False, "gold"), (True, "winter")):
        # Store power-of-two textures. The frame displays the composition at 512:320.
        image = preview(winter)
        write(image.resize((512, 256), Image.Resampling.LANCZOS), NORMAL / f"ui-preview-{theme}.blp")


if __name__ == "__main__":
    main()

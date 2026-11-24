"""Build lightweight application/reaction signs from the MAIN Dendro sign."""

import argparse
from pathlib import Path
import struct

from PIL import Image, ImageDraw

from build_dendro_assets import extent, geoset, track
from build_kusanagi_effects import blp_decode, blp_encode, mdx_retexture
from fix_frostnova_model import records
from mdx800 import Node, chunk, pack_bones, read_chunks, write_chunks


ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "assets/effects/war3mapImported"
SOURCE = ROOT / "assets/NahidaTest/war3mapImported"
EMBLEM = "wos_Dendro_Sign.blp"
GLYPH_SOURCE = ROOT / "assets/nahida_icons_src"
GLYPHS = {"Fire": "Element_Pyro_256.png", "Water": "Element_Hydro.png",
          "Lightning": "Element_Electro.png"}
COLORS = {
    "Fire": (255, 106, 39),
    "Water": (59, 180, 255),
    "Lightning": (180, 111, 255),
    "Dendro": (148, 233, 87),
}
REACTIONS = {
    "Steam": ("Fire", "Water"),
    "Overload": ("Fire", "Lightning"),
    "Electrized": ("Water", "Lightning"),
    "Burning": ("Dendro", "Fire"),
    "Bloom": ("Dendro", "Water"),
    "Quicken": ("Dendro", "Lightning"),
}


def crop_glyph(image):
    alpha = image.getchannel("A")
    bounds = alpha.point(lambda value: 255 if value >= 24 else 0).getbbox()
    if bounds is None:
        raise ValueError("Element glyph has no visible pixels")
    x0, y0, x1, y1 = bounds
    return image.crop((max(0, x0 - 2), max(0, y0 - 2), min(image.width, x1 + 2), min(image.height, y1 + 2)))


def sized_glyph(image, extent):
    glyph = crop_glyph(image)
    factor = extent / max(glyph.size)
    size = tuple(round(dim * factor) for dim in glyph.size)
    return glyph.resize(size, Image.Resampling.LANCZOS)


def single_texture(image):
    canvas = Image.new("RGBA", (256, 256))
    glyph = sized_glyph(image, 224)
    canvas.alpha_composite(glyph, ((256 - glyph.width) // 2, (256 - glyph.height) // 2))
    return canvas


def reaction_texture(images, pair):
    canvas = Image.new("RGBA", (512, 256))
    for name, center_x in zip(pair, (126, 386), strict=True):
        glyph = sized_glyph(images[name], 200)
        canvas.alpha_composite(glyph, (center_x - glyph.width // 2, (256 - glyph.height) // 2))
    draw = ImageDraw.Draw(canvas)
    draw.line((232, 128, 280, 128), fill=(250, 251, 255, 255), width=12)
    draw.line((256, 104, 256, 152), fill=(250, 251, 255, 255), width=12)
    return canvas


def reaction_model(texture):
    # A wide billboard with an opaque Stand sequence, independent of the short
    # legacy application animation. Death fades the two glyphs together.
    vertices = [(0, -168, 46), (0, 168, 46), (0, 168, 214), (0, -168, 214)]
    bounds = extent(vertices)
    sequences = bytearray()
    for name, start, end, nonloop in (("Stand", 0, 1500, 0), ("Death", 2000, 2200, 1)):
        sequences.extend(name.encode().ljust(80, b"\0"))
        sequences.extend(struct.pack("<IIfIfI", start, end, 0.0, nonloop, 0.0, 0))
        sequences.extend(bounds)
    layer = struct.pack("<IIIIiIf", 28, 2, 0xD1, 0, -1, 0, 1.0)
    material = struct.pack("<IiI4sI", 20 + len(layer), 0, 0, b"LAYS", 1) + layer
    alpha = track(b"KGAO", [(0, (1.0,)), (1500, (1.0,)), (2000, (1.0,)), (2200, (0.0,))]).pack()
    animation = struct.pack("<IfI3fI", 28 + len(alpha), 1.0, 0, 1.0, 1.0, 1.0, 0) + alpha
    name = b"Elemental Reaction".ljust(340, b"\0")
    return write_chunks([
        (b"VERS", struct.pack("<I", 800)),
        (b"MODL", name + bounds + struct.pack("<I", 100)),
        (b"SEQS", sequences),
        (b"TEXS", struct.pack("<I", 0) + texture.encode().ljust(260, b"\0") + struct.pack("<I", 0)),
        (b"MTLS", material),
        (b"GEOS", geoset(vertices, [(0, 1), (1, 1), (1, 0), (0, 0)],
                         [(0, 1, 2), (0, 2, 3)], 0, bounds, 2)),
        (b"GEOA", animation),
        (b"BONE", pack_bones([[Node("Sign Billboard", 0, -1, 0x108, []), -1, -1]])),
        (b"PIVT", struct.pack("<3f", 0, 0, 130)),
    ])


def recolor_emitters(model, colors):
    chunks = read_chunks(model)
    emitters = chunk(chunks, b"PRE2")
    out = bytearray()
    for index, record in enumerate(records(emitters[1])):
        node_end = 4 + struct.unpack_from("<I", record, 4)[0]
        item = bytearray(record)
        rate = struct.unpack_from("<f", item, node_end + 20)[0]
        struct.pack_into("<f", item, node_end + 20, rate * 0.55)
        track = item.find(b"KP2E", node_end + 171)
        if track < 0:
            raise ValueError("Expected animated Dendro sign emission track")
        count, interpolation = struct.unpack_from("<2I", item, track + 4)
        if interpolation not in (0, 1):
            raise ValueError("Review emission tangents before lowering the rate")
        for key in range(count):
            at = track + 20 + key * 8
            value = struct.unpack_from("<f", item, at)[0]
            struct.pack_into("<f", item, at, value * 0.55)
        rgb = tuple(c / 255.0 for c in colors[index % len(colors)])
        for stage in range(3):
            power = (1.0, 0.68, 0.35)[stage]
            struct.pack_into("<3f", item, node_end + 56 + stage * 12, *(v * power for v in rgb))
        out.extend(item)
    emitters[1] = out
    return write_chunks(chunks)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--source", type=Path, default=SOURCE, help="Original Dendro sign folder (before optimization)")
    args = parser.parse_args()
    template = (args.source / "wos_Dendro_Sign.mdx").read_bytes()
    dendro, _ = blp_decode((args.source / EMBLEM).read_bytes())
    images = {"Dendro": dendro}
    for name, filename in GLYPHS.items():
        with Image.open(GLYPH_SOURCE / filename) as image:
            images[name] = image.convert("RGBA")
    cases = {name: (name,) for name in COLORS}
    cases.update(REACTIONS)
    for name, pair in cases.items():
        # Neuvillette's spell uses the map's existing wos_Water_Sign.
        stem = "wos_Element_Water_Sign" if name == "Water" else f"wos_{name}_Sign"
        if len(pair) == 1:
            image = single_texture(images[name])
            model = recolor_emitters(template, [COLORS[name]])
            model = mdx_retexture(model, {EMBLEM: stem + ".blp"})
        else:
            image = reaction_texture(images, pair)
            model = reaction_model(f"war3mapImported\\{stem}.blp")
        (OUT / (stem + ".mdx")).write_bytes(model)
        (OUT / (stem + ".blp")).write_bytes(blp_encode(image, quality=96))
    print(f"Built {len(COLORS)} elemental signs and {len(REACTIONS)} wide reaction signs")


if __name__ == "__main__":
    main()

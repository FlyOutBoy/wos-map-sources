"""Pack individual item cutouts onto overhead Hiraishin billboards."""

import argparse
import json
import math
import struct
from pathlib import Path

from PIL import Image

from build_kusanagi_effects import blp_encode, mdx_retexture
from fix_frostnova_model import encode_geoset, parse_geoset, records
from integrate_crocodile_main_objects import set_field
from mdx800 import SEQ_SIZE, chunk, read_chunks, write_chunks
import war3_object_data as raw
import war3_object_workspace as objects


ROOT = Path(__file__).resolve().parents[1]
PROP_TEXTURES = ROOT / "assets/item_buff_textures"
NATIVE = {
    "WitchSin": ("B001",),
    "KanshoBakuya": ("B002",),
    "KazekageHat": ("B003",),
    "TrueZangetsu": ("B00R",),
    "NichirinSwordWhip": ("B00S",),
    "FrozenHeart": ("B00T", "B040"),
    "HolyGrail": ("B013",),
    "DarkGrail": ("B01P", "B01Q"),
    "Chogurt": ("B02Q",),
    "ChogurtEvolved": ("B02Y", "B05E"),
    "GutsArmor": ("B02D",),
    "SesshouSakura": ("B038",),
    "Murasame": ("B03C",),
    "ShunShunRikka": ("B03F",),
    "AshisogiJizo": ("B041",),
    "ArmamentHaki": ("B057",),
    "FiveElementsSeal": ("B059",),
    "WillOfD": ("B05B",),
    "Kairoseki": ("B05C",),
    "SukunaFinger": ("B058",),
    "PhilosopherStone": ("B060",),
    "Emberbreaker": ("B069", "B072"),
    "ThunderVerdict": ("B06A",),
    "ThunderBastion": ("B06B",),
    "CinderFang": ("B06C",),
    "MirrorTide": ("B06D",),
    "VoltThread": ("B06E",),
    "PhoenixSeal": ("B06F", "B073"),
    "SirenTear": ("B070",),
    "ConstellationCoil": ("B071",),
    "InvertedSpear": ("B074",),
    "Samehada": ("B07C",),
}
SCRIPTED = (
    "ThousandFloatingDreams", "ThousandFloatingDreamsEvolved", "DeepwoodMemories",
    "FlowerOfParadiseLost", "DreamsOfWisdom", "IrminsulBranch", "AkashaTerminal",
    "SeedOfSkandha", "IrminsulMemory",
)
REPLACED_TARGET_ART = {"B058": r"war3mapImported\wos_file00003018.mdx"}


def pack_cutout(label):
    with Image.open(PROP_TEXTURES / f"{label}.png") as source:
        texture = source.convert("RGBA")
    alpha = texture.getchannel("A")
    bounds = alpha.point(lambda value: 255 if value >= 16 else 0).getbbox()
    if bounds is None or alpha.getextrema()[0] == 255:
        raise ValueError(f"{label} needs a visible prop on a transparent background")
    texture = texture.crop(bounds)
    texture.thumbnail((116, 116), Image.Resampling.LANCZOS)
    result = Image.new("RGBA", (256, 256))
    # Center the sprite in the UV rectangle sampled by Hiraishin's plane.
    result.paste(texture, (118 - texture.width // 2, 132 - texture.height // 2))
    return result


def enlarge_billboard(template, scale, height=200.0):
    chunks = read_chunks(template)
    geos = chunk(chunks, b"GEOS")
    (record,) = records(geos[1])
    mesh = parse_geoset(record)
    vertices = [struct.unpack("<3f", v) for v in mesh.vertices]
    center = tuple(sum(axis) / len(vertices) for axis in zip(*vertices))
    anchor = (center[0], center[1], center[2] + height)
    transformed = [
        tuple(pivot + (value - original) * scale for pivot, value, original in zip(anchor, v, center))
        for v in vertices
    ]
    mesh.vertices = [struct.pack("<3f", *v) for v in transformed]
    axes = list(zip(*transformed))
    extent = struct.pack("<7f", max(math.dist(anchor, v) for v in transformed),
                         *(min(axis) for axis in axes), *(max(axis) for axis in axes))
    metadata = bytearray(mesh.metadata)
    for offset in (12, *range(44, len(metadata), 28)):
        metadata[offset:offset + 28] = extent
    mesh.metadata = bytes(metadata)
    geos[1] = encode_geoset(mesh)
    chunk(chunks, b"PIVT")[1] = struct.pack("<3f", *anchor)
    chunk(chunks, b"MODL")[1][340:368] = extent
    sequences = chunk(chunks, b"SEQS")[1]
    for offset in range(104, len(sequences), SEQ_SIZE):
        sequences[offset:offset + 28] = extent
    return write_chunks(chunks)


def stage(map_path, stage_objects):
    editable, raw_dir = ROOT / "object-data", ROOT / ".object-data-raw"
    labels = (*NATIVE, *SCRIPTED)
    missing = [label for label in labels if not (PROP_TEXTURES / f"{label}.png").is_file()]
    if missing:
        raise ValueError("Missing alpha cutouts: " + ", ".join(missing))
    original = (map_path / "war3mapImported/wos_kunaimark.mdx").read_bytes()
    scale = 3.0 * 0.85
    template = enlarge_billboard(original, scale)
    stone_template = enlarge_billboard(original, scale * 0.85, 300.0)
    textures = {label: blp_encode(pack_cutout(label)) for label in labels}
    output = ROOT / "assets/effects/war3mapImported"
    for label in labels:
        stem = f"wos_mark_{label}"
        base = stone_template if label == "PhilosopherStone" else template
        model = mdx_retexture(base, {"wos_kunaimark.blp": stem + ".blp"})
        if model == base:
            raise ValueError("The Hiraishin model no longer references wos_kunaimark.blp")
        (output / (stem + ".mdx")).write_bytes(model)
        (output / (stem + ".blp")).write_bytes(textures[label])
    if stage_objects:
        buffs = json.loads((editable / "buffs.json").read_text(encoding="utf-8-sig"))
        documents, _ = objects.prepare_documents(editable, raw_dir)
        skin = next(doc for doc in documents if doc["source_file"] == "war3mapSkin.w3h")
        by_id = {objects.object_id(obj): obj for obj in skin["custom_objects"]}
        for label, codes in NATIVE.items():
            for code in codes:
                target = buffs[code].get("target_art", "")
                path = f"war3mapImported\\wos_mark_{label}.mdx"
                allowed = (path, REPLACED_TARGET_ART.get(code, ""))
                if "war3mapimported" in target.lower() and target.casefold() not in {art.casefold() for art in allowed}:
                    raise ValueError(f"{code} already has custom target art: {target}")
                set_field(by_id[code], "ftat", path, leveled=False)
                set_field(by_id[code], "fta0", "overhead", leveled=False)
                set_field(by_id[code], "ftac", 1, "int", leveled=False)
        raw.encode_object_file(skin, skin["source_file"])
        view, metadata = objects.views_from_raw(documents, ROOT / "libs/common.j")["buffs"]
        raw.dump_json(raw_dir / raw.OUTPUT_NAMES[skin["source_file"]], skin)
        raw.dump_json(editable / "buffs.json", view)
        raw.dump_json(raw_dir / "workspace-meta/buffs.json", metadata)
    print(f"{len(labels)} Hiraishin mark model/texture pairs generated")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--map", type=Path, required=True)
    parser.add_argument("--stage-objects", action="store_true")
    args = parser.parse_args()
    stage(args.map, args.stage_objects)

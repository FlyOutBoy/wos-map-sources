"""Ricardo TEST assets (2026-11-23) -> assets/RicardoTest (imported into Heroes/Ricardo.w3x by ricardo_test_archive.py).
Sources: the user's folder Desktop/RIcardo (Ricardo.mdx + war3mapimported textures) and the Limbus Company wiki
art in assets/ricardo_icons_src (skill icons composed on their sin frame in the browser, 64x64 JPEG; portrait 256):
  * wos_Ricardo.mdx = Ricardo.mdx, textures renamed to wos_Ricardo_Detail/Gear.blp and reduced to 512x512;
  * BTNHero_Ricardo_Icon.blp 256x256 with the BTNBASE frame + DISBTN 64x64 (like Nahida);
  * spell icons Q W E R T TT(T2) F G -> Button Manager Clear (BTN + DISBTN);
  * buff icons BTNRicardo_Bleed / BTNRicardo_Vendetta / BTNRicardo_Tattoo (no Button Manager frame).
Voices are built by build_ricardo_sounds.py and kept. Imported effect models/textures and
the Ricardo Charge/Impact/Sparks animation variants are preserved when rebuilding hero art.

    python tools/build_ricardo_assets.py [--button-manager "D:/WoS Requirment/Button Manager Clear"]
"""
from pathlib import Path
import argparse
import hashlib
import json
import shutil
import sys
from PIL import Image, ImageEnhance, ImageOps

sys.path.insert(0, str(Path(__file__).resolve().parent))
from build_kusanagi_effects import blp_decode, blp_encode  # noqa: E402
import build_nahida_assets as nahida  # noqa: E402
import mdx800  # noqa: E402
import build_ricardo_effects  # noqa: E402

ROOT = Path(__file__).resolve().parents[1]
SRC = Path(r'C:\Users\Gear\Desktop\RIcardo')
OUT = ROOT/'assets/RicardoTest'
ICON_SRC = ROOT/'assets/ricardo_icons_src'
BS = '\\'
TEXTURES = {'war3mapImported\\Ricardo_Detail.blp': 'war3mapImported\\wos_Ricardo_Detail.blp',
            'war3mapImported\\Ricardo_Gear.blp': 'war3mapImported\\wos_Ricardo_Gear.blp'}
SPELLS = ['Q', 'W', 'E', 'R', 'T', 'TT', 'F', 'G']  # TT = T2 (COMPLETE AND TOTAL EXTERMINATION!!!)
SPELL_ART = {'TT': 'T2'}  # slot -> source picture name in ICON_SRC
BUFFS = {'Bleed': 'Bleed', 'Vendetta': 'F', 'Tattoo': 'Tattoo'}


def build_model(packet):
    data = (SRC/'Ricardo.mdx').read_bytes()
    chunks = mdx800.read_chunks(data)
    body = mdx800.chunk(chunks, b'TEXS')[1]  # [tag, bytearray], edited in place
    for i in range(0, len(body), 268):
        old = bytes(body[i+4:i+264]).split(b'\0')[0].decode('latin1')
        new = next((v for k, v in TEXTURES.items() if k.casefold() == old.casefold()), None)
        if new is None:
            raise SystemExit(f'unexpected texture {old}')
        body[i+4:i+264] = new.encode('latin1').ljust(260, b'\0')
    packet.put(f'war3mapImported{BS}wos_Ricardo.mdx', mdx800.write_chunks(chunks))
    for old, new in TEXTURES.items():
        image, alpha_bits = blp_decode((SRC/'war3mapimported'/Path(old.replace(BS, '/')).name).read_bytes())
        image = image.resize((512, 512), Image.Resampling.LANCZOS)
        packet.put(new, blp_encode(image, alpha_bits=alpha_bits or 8, quality=88))


def build_face(packet):
    face = Image.open(ICON_SRC/'Icon256.jpg').convert('RGB')
    face = ImageEnhance.Contrast(face).enhance(1.05)
    icon = nahida.framed(face, 256)
    grey = ImageEnhance.Brightness(ImageOps.grayscale(face).convert('RGB')).enhance(0.55)
    packet.put(f'ReplaceableTextures{BS}CommandButtons{BS}BTNHero_Ricardo_Icon.blp', blp_encode(icon, quality=92))
    packet.put(f'ReplaceableTextures{BS}CommandButtonsDisabled{BS}DISBTNHero_Ricardo_Icon.blp',
               blp_encode(nahida.framed(grey, 64), quality=92))


def build_buffs(packet):
    for name, art in BUFFS.items():
        image = Image.open(ICON_SRC/f'{art}.jpg').convert('RGBA')
        grey = ImageEnhance.Brightness(ImageOps.grayscale(image.convert('RGB')).convert('RGB')).enhance(0.6)
        packet.put(f'ReplaceableTextures{BS}CommandButtons{BS}BTNRicardo_{name}.blp', blp_encode(image, quality=92))
        packet.put(f'ReplaceableTextures{BS}CommandButtonsDisabled{BS}DISBTNRicardo_{name}.blp',
                   blp_encode(grey.convert('RGBA'), quality=92))


def spell_art():
    out = {}
    for slot in SPELLS:
        path = ICON_SRC/f'Hero_Ricardo_{slot}.tga'
        Image.open(ICON_SRC/f'{SPELL_ART.get(slot, slot)}.jpg').convert('RGB').resize((64, 64)).save(path)
        out[slot] = path
    return out


def main():
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument('--button-manager', type=Path, default=Path(r'D:\WoS Requirment\Button Manager Clear'))
    args = ap.parse_args()
    nahida.ICON_SRC = ICON_SRC  # Button Manager preview goes next to the Ricardo sources
    packet = nahida.Packet()
    build_model(packet)
    build_face(packet)
    build_buffs(packet)
    nahida.button_manager(args.button_manager, packet, spell_art())
    imp = OUT/'war3mapImported'
    voices = {f'war3mapImported{BS}{p.name}': p.read_bytes() for p in imp.glob('*.mp3') if p.name.startswith('Hero_Ricardo_')}
    # Effect imports are owned by this packet, and survive a hero/icon rebuild.
    effects = {f'war3mapImported{BS}{p.name}': p.read_bytes() for p in imp.iterdir()
               if p.suffix.lower() in ('.mdx', '.blp', '.tga')
               and p.name not in ('wos_Ricardo.mdx', 'wos_Ricardo_Detail.blp', 'wos_Ricardo_Gear.blp')}
    packet.files.update(effects)
    packet.files.update(build_ricardo_effects.files())
    for folder in ('war3mapImported', 'ReplaceableTextures'):
        if (OUT/folder).exists():
            shutil.rmtree(OUT/folder)
    packet.files.update(voices)
    manifest = []
    for name, data in sorted(packet.files.items()):
        path = OUT/name.replace(BS, '/')
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_bytes(data)
        manifest.append({'path': name, 'bytes': len(data), 'sha256': hashlib.sha256(data).hexdigest()})
    (OUT/'manifest.json').write_text(json.dumps({'imports': manifest}, ensure_ascii=False, indent=1), 'utf8')
    print(f'RicardoTest: {len(manifest)} files, {sum(m["bytes"] for m in manifest)/1048576:.1f} MB -> {OUT}')


if __name__ == '__main__':
    main()

"""Altair face assets for MAIN (2026-11-15).

Source: anime screen recording C:/Users/Gear/Videos/Altair/2026-10-26 12-14-26.mp4 at 48 s
(player area 1344x756 cropped from the 2560x1440 capture), saved as
assets/altair_icons_src/frames/video_face_12-14-26_t48.png.

Builds the packet assets/AltairFace (installed with
`python tools/install_frostnova_release_assets.py --map <MAIN> --packet assets/AltairFace`):
  - BTNHero_Altair_Icon.blp 256x256 with the BTNBASE.png frame (Desktop/WOS) on top;
  - DISBTNHero_Altair_Icon.blp 64x64 (grey, dark, same frame);
  - war3mapImported/wos_Altair_port.blp 512x512 picture portrait;
  - war3mapImported/wos_Altair_Portrait.mdx = the Kenjaku picture-plane portrait with its texture
    pointed at wos_Altair_port.blp (the unit model wos_Altair.mdx keeps its own body textures);
  - war3mapImported/Hero_Altair_Q5.mp3 (Q gunfire, only in the TEST map until now) when
    --q5 <file> is given.
The minimap round icon is made afterwards by tools/build_minimap_hero_icons.py from the new icon.
"""
from pathlib import Path
import argparse
import hashlib
import json
import shutil
import sys

from PIL import Image, ImageEnhance, ImageOps

sys.path.insert(0, str(Path(__file__).resolve().parent))
from build_kusanagi_effects import blp_encode  # noqa: E402

ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT/'assets/altair_icons_src/frames/video_face_12-14-26_t48.png'
FRAME = Path(r'C:/Users/Gear/Desktop/WOS/BTNBASE.png')
PACKET = ROOT/'assets/AltairFace'
KENJAKU_PORTRAIT = 'war3mapImported/wos_[By XeSHTeG]Kenjaku_Portrait.mdx'
OLD_TEXTURE = b'war3mapimported\\wos_Kenjaku_port.blp'
NEW_TEXTURE = b'war3mapImported\\wos_Altair_port.blp'
ICON_BOX = (370, 45, 980, 655)     # eyes, cap and mouth; above the subtitle line (y > 670)
PORTRAIT_BOX = (300, 0, 970, 670)    # head and shoulders, like wos_Kenjaku_port


def tune(image):
    image = ImageEnhance.Contrast(image).enhance(1.12)
    return ImageEnhance.Color(image).enhance(1.10)


def framed(face, size):
    frame = Image.open(FRAME).convert('RGBA').resize((size, size), Image.Resampling.LANCZOS)
    out = face.convert('RGBA').resize((size, size), Image.Resampling.LANCZOS)
    out.alpha_composite(frame)
    return out


def build(main, q5):
    if PACKET.exists():
        shutil.rmtree(PACKET)
    files = PACKET/'files'
    src = tune(Image.open(SOURCE).convert('RGB'))
    face = src.crop(ICON_BOX)
    icon = framed(face, 256)
    grey = ImageEnhance.Brightness(ImageOps.grayscale(face).convert('RGB')).enhance(0.55)
    disabled = framed(grey, 64)
    disabled = ImageEnhance.Brightness(disabled.convert('RGB')).enhance(0.85).convert('RGBA')
    portrait = src.crop(PORTRAIT_BOX).resize((512, 512), Image.Resampling.LANCZOS)
    model = (Path(main)/KENJAKU_PORTRAIT).read_bytes()
    if model.count(OLD_TEXTURE) != 1:
        raise SystemExit('Kenjaku portrait texture path not found once')
    model = model.replace(OLD_TEXTURE, NEW_TEXTURE + b'\0'*(len(OLD_TEXTURE)-len(NEW_TEXTURE)))
    out = {
        'ReplaceableTextures\\CommandButtons\\BTNHero_Altair_Icon.blp': blp_encode(icon, quality=92),
        'ReplaceableTextures\\CommandButtonsDisabled\\DISBTNHero_Altair_Icon.blp': blp_encode(disabled, quality=92),
        'war3mapImported\\wos_Altair_port.blp': blp_encode(portrait.convert('RGBA'), quality=90),
        'war3mapImported\\wos_Altair_Portrait.mdx': model,
    }
    if q5:
        out['war3mapImported\\Hero_Altair_Q5.mp3'] = Path(q5).read_bytes()
    imports = []
    for name, data in out.items():
        target = files/name.replace('\\', '/')
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_bytes(data)
        imports.append({'path': name, 'sha256': hashlib.sha256(data).hexdigest()})
    preview = Image.new('RGBA', (256+64+512+24, 512), (30, 30, 30, 255))
    preview.alpha_composite(icon, (0, 0))
    preview.alpha_composite(disabled, (264, 0))
    preview.alpha_composite(portrait.convert('RGBA'), (344, 0))
    preview.save(PACKET/'preview.png')
    (PACKET/'manifest.json').write_text(json.dumps({'source': str(SOURCE.relative_to(ROOT)), 'imports': imports},
                                                   indent=2) + '\n', encoding='utf8')
    print('AltairFace packet:', len(imports), 'files ->', PACKET)


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--q5', help='Hero_Altair_Q5.mp3 extracted from the TEST map')
    args = parser.parse_args()
    config = json.loads((ROOT/'.vscode/wos-build.json').read_text('utf-8-sig'))
    build(config['mainMap'], args.q5)

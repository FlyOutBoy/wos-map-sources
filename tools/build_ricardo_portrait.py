"""Ricardo portrait for the TEST packet assets/RicardoTest (2026-12-02), like the other heroes:

  * war3mapImported/wos_Ricardo_Portrait.mdx = the Kenjaku picture-plane portrait from the MAIN folder map
    (wos_[By XeSHTeG]Kenjaku_Portrait.mdx) with its texture pointed at wos_Ricardo_port.blp.
    The unit model is wos_Ricardo.mdx, so the game picks <model>_Portrait.mdx automatically.
  * war3mapImported/wos_Ricardo_port.blp = Limbus Company wiki Ricardo_Announcer.png (512x512, head and shoulders),
    source kept in assets/ricardo_icons_src/portrait/Ricardo_Announcer.jpg.

Updates assets/RicardoTest/manifest.json (path / bytes / sha256). Then: python tools/ricardo_test_archive.py

    python tools/build_ricardo_portrait.py
"""
from pathlib import Path
import hashlib
import json
import sys

from PIL import Image, ImageEnhance

sys.path.insert(0, str(Path(__file__).resolve().parent))
from build_kusanagi_effects import blp_encode  # noqa: E402

ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT/'assets/ricardo_icons_src/portrait/Ricardo_Announcer.jpg'
PACKET = ROOT/'assets/RicardoTest'
KENJAKU_PORTRAIT = 'war3mapImported/wos_[By XeSHTeG]Kenjaku_Portrait.mdx'
OLD_TEXTURE = b'war3mapimported\\wos_Kenjaku_port.blp'
NEW_TEXTURE = b'war3mapImported\\wos_Ricardo_port.blp'
SIZE = 512


def main():
    config = json.loads((ROOT/'.vscode/wos-build.json').read_text('utf-8-sig'))
    model = (Path(config['mainMap'])/KENJAKU_PORTRAIT).read_bytes()
    if model.count(OLD_TEXTURE) != 1 or len(NEW_TEXTURE) > len(OLD_TEXTURE):
        raise SystemExit('Kenjaku portrait texture path not found once')
    model = model.replace(OLD_TEXTURE, NEW_TEXTURE + b'\0'*(len(OLD_TEXTURE)-len(NEW_TEXTURE)))
    image = Image.open(SOURCE).convert('RGB').resize((SIZE, SIZE), Image.Resampling.LANCZOS)
    image = ImageEnhance.Contrast(image).enhance(1.05)
    out = {
        'war3mapImported\\wos_Ricardo_port.blp': blp_encode(image.convert('RGBA'), quality=90),
        'war3mapImported\\wos_Ricardo_Portrait.mdx': model,
    }
    manifest_path = PACKET/'manifest.json'
    manifest = json.loads(manifest_path.read_text('utf-8'))
    entries = {e['path'].casefold(): e for e in manifest['imports']}
    for name, data in out.items():
        target = PACKET/name.replace('\\', '/')
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_bytes(data)
        entry = {'path': name, 'bytes': len(data), 'sha256': hashlib.sha256(data).hexdigest()}
        if name.casefold() in entries:
            entries[name.casefold()].update(entry)
        else:
            manifest['imports'].append(entry)
        print(name, len(data))
    manifest_path.write_text(json.dumps(manifest, indent=1, ensure_ascii=False) + '\n', encoding='utf-8')


if __name__ == '__main__':
    main()

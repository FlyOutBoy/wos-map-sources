"""Stock textures missing in Reforged turn particles into flat coloured squares:
  Textures\\E_Smoke_Anim256 - absent in both SD and HD CASC,
  Textures\\Clouds8x8       - absent in SD (classic graphics) CASC.
Rewrites those TEXS paths to Textures\\Clouds8x8Fade.blp (present in SD and HD,
same 8x8 sheet) in the MAIN map models and their same-named copies in
assets/ and the _retail_ local-file folders (WE save would revert otherwise).
Originals are copied to <backup>/models/ first. Idempotent. 2026-11-26."""
from pathlib import Path
import shutil
import struct
import sys

ROOT = Path(__file__).resolve().parents[1]
MAP = Path(r'C:\Users\Gear\Documents\Warcraft III\Maps\WoS\Anime_WOS2_0.32.w3x')
EXTRA_ROOTS = [ROOT / 'assets', Path(r'E:\WAR3REF\Warcraft III\_retail_')]
BAD = {b'textures\\e_smoke_anim256.blp', b'textures\\clouds8x8.blp'}
NEW = b'Textures\\Clouds8x8Fade.blp'


def patch(data):
    if data[:4] != b'MDLX':
        return None, 0
    out = bytearray(data)
    count = 0
    i = 4
    while i + 8 <= len(data):
        tag = data[i:i+4]
        size = struct.unpack('<I', data[i+4:i+8])[0]
        if tag == b'TEXS':
            for k in range(i + 8, i + 8 + size - 267, 268):
                p = data[k+4:k+264].split(b'\x00')[0]
                if p.lower() in BAD:
                    out[k+4:k+264] = NEW.ljust(260, b'\x00')
                    count += 1
        i += 8 + size
    return bytes(out), count


def main(backup):
    backup = Path(backup) / 'models'
    names = set()
    targets = []
    for path in MAP.rglob('*.mdx'):
        data = path.read_bytes()
        if patch(data)[1]:
            names.add(path.name.lower())
            targets.append(path)
    for root in EXTRA_ROOTS:
        if root.exists():
            for path in root.rglob('*.mdx'):
                if path.name.lower() in names:
                    targets.append(path)
    total = 0
    for n, path in enumerate(targets):
        data = path.read_bytes()
        new, count = patch(data)
        if not count:
            continue
        dst = backup / f'{n:03d}_{path.name}'
        dst.parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(path, dst)
        (backup / 'index.txt').open('a', encoding='utf-8').write(f'{dst.name}\t{path}\n')
        path.write_bytes(new)
        total += 1
        print(f'{count} refs  {path}')
    print(f'{total} files patched')


if __name__ == '__main__':
    main(sys.argv[1])

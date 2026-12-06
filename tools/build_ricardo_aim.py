"""Ricardo T2 landing aim 2026-12-03: the hover range-preview ring (WOSRange/wos_tx-tsqyuanxing2) with a big plus inside.

The ring model is a flat plane, radius 512 at scale 1 (AbilityRangePreview: scale = radius / 512), texture drawn
additively (black = transparent). Output: assets/ricardo_aim/war3mapImported/wos_RicardoAim.mdx + wos_RicardoAim_0.blp;
--install copies both into the MAIN map folder and registers them in war3map.imp.

    python tools/build_ricardo_aim.py [--install]
"""
from pathlib import Path
import argparse
import json
import shutil
import struct
from datetime import datetime

from PIL import Image, ImageDraw, ImageFilter

from build_kusanagi_effects import blp_encode

ROOT = Path(__file__).resolve().parents[1]
SRC = ROOT / 'assets/AbilityRange/war3mapImported/WOSRange'
OUT = ROOT / 'assets/ricardo_aim'
FILES = ['war3mapImported/wos_RicardoAim.mdx', 'war3mapImported/wos_RicardoAim_0.blp']
ARM = 0.32  # plus arm length as a share of the ring radius (04.12: 0.5 -> 0.32, smaller plus)
WIDTH = 10  # plus thickness, px of a 512 texture (04.12: 14 -> 10)
DEATH_MS = 400  # 04.12: Death sequence - geoset alpha 1 -> 0 (no Death = the engine kept the ring ~2 s)


def texture():
    ring = Image.open(SRC / 'wos_tx-tsqyuanxing2_0.blp').convert('RGBA')
    size = ring.width
    c, arm = size / 2, size / 2 * ARM
    plus = Image.new('L', ring.size, 0)
    draw = ImageDraw.Draw(plus)
    draw.rectangle((c - arm, c - WIDTH / 2, c + arm, c + WIDTH / 2), fill=255)
    draw.rectangle((c - WIDTH / 2, c - arm, c + WIDTH / 2, c + arm), fill=255)
    glow = plus.filter(ImageFilter.GaussianBlur(8)).point(lambda v: min(255, v * 2))
    layer = Image.eval(Image.composite(plus, glow, plus), lambda v: v)
    rgb = Image.merge('RGB', [Image.eval(ch, lambda v: v) for ch in ring.convert('RGB').split()])
    out = Image.composite(Image.new('RGB', ring.size, (255, 255, 255)), rgb, layer)
    out.save(OUT / 'preview.png')
    return out.convert('RGBA')


def model():
    data = bytes((SRC / 'wos_tx-tsqyuanxing2.mdx').read_bytes())
    out = bytearray(data[:4])
    pos = 4
    stand_end = 0
    while pos < len(data):
        tag, size = struct.unpack_from('<4sI', data, pos)
        body = bytearray(data[pos + 8:pos + 8 + size])
        if tag == b'TEXS':
            for t in range(0, size, 268):
                body[t + 4:t + 264] = b'war3mapImported\\wos_RicardoAim_0.blp'.ljust(260, b'\0')
        elif tag == b'SEQS':
            assert size == 132, 'expected a single Stand sequence'
            stand_end = struct.unpack_from('<I', body, 84)[0]
            death = bytearray(body)
            death[0:80] = b'Death'.ljust(80, b'\0')
            struct.pack_into('<II', death, 80, stand_end + 100, stand_end + 100 + DEATH_MS)
            struct.pack_into('<I', death, 92, 1)  # NonLooping
            body += death
        elif tag == b'GEOA':
            assert size == 28 and struct.unpack_from('<I', body, 0)[0] == 28, 'GEOA already animated'
            start = stand_end + 100
            keys = [(0, 1.0), (stand_end, 1.0), (start, 1.0), (start + DEATH_MS, 0.0)]
            track = b'KGAO' + struct.pack('<IIi', len(keys), 1, -1) + b''.join(struct.pack('<If', f, v) for f, v in keys)
            body += track
            struct.pack_into('<I', body, 0, len(body))
        out += tag + struct.pack('<I', len(body)) + body
        pos += 8 + size
    return bytes(out)


def install(map_dir):
    imp = map_dir / 'war3map.imp'
    original = imp.read_bytes()
    version, count = struct.unpack_from('<II', original)
    offset, registered = 8, set()
    for _ in range(count):
        end = original.index(0, offset + 1)
        name = original[offset + 1:end].decode('utf-8')
        if original[offset] in (5, 8):
            name = 'war3mapImported\\' + name
        registered.add(name.replace('\\', '/').casefold())
        offset = end + 1
    if version not in (1, 2) or offset != len(original):
        raise ValueError('Invalid war3map.imp; installation stopped')
    backup = ROOT / 'backups/item-icons' / ('ricardo-aim-' + datetime.now().strftime('%Y%m%d-%H%M%S'))
    backup.mkdir(parents=True)
    shutil.copy2(imp, backup / imp.name)
    additions = [p for p in FILES if p.casefold() not in registered]
    for path in FILES:
        (map_dir / path).parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(OUT / path, map_dir / path)
    if additions:
        imp.write_bytes(struct.pack('<II', version, count + len(additions)) + original[8:] +
                        b''.join(b'\x0d' + p.replace('/', '\\').encode('utf-8') + b'\0' for p in additions))
    print('Installed %d files (%d new imports); imp backup: %s' % (len(FILES), len(additions), backup))


def build():
    (OUT / 'war3mapImported').mkdir(parents=True, exist_ok=True)
    (OUT / FILES[1]).write_bytes(blp_encode(texture(), quality=90))
    (OUT / FILES[0]).write_bytes(model())


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--install', action='store_true')
    args = parser.parse_args()
    build()
    if args.install:
        config = json.loads((ROOT / '.vscode/wos-build.json').read_text(encoding='utf-8-sig'))
        install(Path(config['mainMap']))

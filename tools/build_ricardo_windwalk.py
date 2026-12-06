"""Ricardo: dark-purple copy of Okarun F attachment wos_Windwalk Blood.mdx (2026-11-30).

One-to-one copy of the model; only colours change and the whole model is lifted by LIFT (attachment higher):
  * every texture -> war3mapImported\\wos_RicardoWW_<name>.blp; the stock textures (BloodWhiteSmall,
    Shockwave1White, Dust3, BloodSplash, Flare) are the original classic SD ones from the game CASC
    (E:\\WOS1_work\\tex_sd_dds, see casc_tex_sd.lua) recoloured by brightness onto a dark-purple ramp;
  * tint colours (PRE2 segments, GEOA, RIBB + tracks) neutralised to grey (build_inori_red_effects),
    so the purple comes only from the textures;
  * vertices, pivots and extents moved up by LIFT (rigid translation, animation is relative).

    python tools/build_ricardo_windwalk.py      # writes assets/RicardoTest/war3mapImported
The TEST archive takes it from assets/RicardoTest (tools/ricardo_test_archive.py).
"""
from pathlib import Path
import hashlib
import json
import struct
import sys

from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parent))
from build_kusanagi_effects import blp_encode  # noqa: E402
from build_inori_red_effects import chunks, neutralise_colours  # noqa: E402

ROOT = Path(__file__).resolve().parents[1]
PACKET = ROOT/'assets/RicardoTest'
OUT = PACKET/'war3mapImported'
SD = Path(r'E:\WOS1_work\tex_sd_dds\textures')
SOURCE = 'wos_Windwalk Blood.mdx'
TARGET = 'wos_RicardoWindwalk.mdx'
PREFIX = 'wos_RicardoWW_'
LIFT = 0.0  # 2026-11-30b: was 250 (too high on origin); now flattened to 0 and attached to 'chest'
FADE = 300  # ms: Death hides the ribbons/particles this fast
MARK_LIFT = 280.0  # Vendetta mark height in the model; x effect scale 0.66..1.2 -> ~185..335 (250 at 5 marks)

# Ricardo violet (147, 20, 255) darkened; brightest texels lean to a pale lilac
DARK = (0.40, 0.06, 0.72)
HOT = (0.86, 0.62, 1.00)


def ramp(v):
    if v <= 0.8:
        return tuple(c*v for c in DARK)
    t = (v-0.8)/0.2*0.5
    return tuple((c*v)*(1-t) + h*t for c, h in zip(DARK, HOT))


def recolour(image):
    image = image.convert('RGBA')
    if image.width < 64:  # tiny stock textures: keep the look, avoid 16px BLP mip issues
        image = image.resize((64, 64), Image.LANCZOS)
    r, g, b, a = image.split()
    value = Image.merge('RGB', (r, g, b)).convert('HSV').split()[2]
    tables = [[int(round(255*ramp(i/255.0)[ch])) for i in range(256)] for ch in range(3)]
    return Image.merge('RGBA', [value.point(t) for t in tables] + [a])


def lift_extent(d, off, amount):
    """extent = radius, min xyz, max xyz"""
    for o in (off + 12, off + 24):
        z = struct.unpack_from('<f', d, o)[0]
        struct.pack_into('<f', d, o, z + amount)


def lift(d, amount=LIFT):
    LIFT = amount  # noqa: N806 (the geoset loop below uses it)
    for tag, off, size in list(chunks(d)):
        if tag == 'MODL':
            lift_extent(d, off + 80 + 260, LIFT)
        elif tag == 'SEQS':
            for s in range(off, off + size, 132):
                lift_extent(d, s + 80 + 8 + 4 + 4 + 4 + 4, LIFT)
        elif tag == 'PIVT':
            for o in range(off, off + size, 12):
                z = struct.unpack_from('<f', d, o + 8)[0]
                struct.pack_into('<f', d, o + 8, z + LIFT)
        elif tag == 'GEOS':
            p = off
            while p < off + size:
                isz = struct.unpack_from('<I', d, p)[0]
                q = p + 4
                assert bytes(d[q:q+4]) == b'VRTX'
                n = struct.unpack_from('<I', d, q + 4)[0]
                for k in range(n):
                    o = q + 8 + 12*k + 8
                    struct.pack_into('<f', d, o, struct.unpack_from('<f', d, o)[0] + LIFT)
                q += 8 + 12*n
                # NRMS, PTYP, PCNT, PVTX, GNDX, MTGC, MATS: tag + count + items
                for tag2, item in (('NRMS', 12), ('PTYP', 4), ('PCNT', 4), ('PVTX', 2), ('GNDX', 1), ('MTGC', 4), ('MATS', 4)):
                    assert bytes(d[q:q+4]).decode('latin1') == tag2, tag2
                    q += 8 + item*struct.unpack_from('<I', d, q + 4)[0]
                q += 12  # material id, selection group, selection flags
                lift_extent(d, q, LIFT)
                cnt = struct.unpack_from('<I', d, q + 28)[0]
                for k in range(cnt):
                    lift_extent(d, q + 32 + 28*k, LIFT)
                p += isz


def sequence_starts(d):
    """{name: (start, end)} of SEQS"""
    out = {}
    for tag, off, size in chunks(d):
        if tag == 'SEQS':
            for s in range(off, off + size, 132):
                out[bytes(d[s:s+80]).split(b'\0')[0].decode('latin1')] = struct.unpack_from('<II', d, s + 80)
    return out


def float_track(tag, keys, interp):
    body = struct.pack('<4sIIi', tag, len(keys), interp, -1)
    return body + b''.join(struct.pack('<If', t, v) for t, v in keys)


def fast_death(d):
    """2026-11-30b: the stock Death (0.4 s) left the ribbons emitting/fading for ~2 s after DestroyEffect.
    Ribbons: alpha 1 -> 0 over the first FADE ms of Death (KRAL) + invisible after (KRVS); particle emitters stop
    at the start of Death (KP2V). Other sequences keep visibility/alpha 1."""
    seqs = sequence_starts(d)
    death = seqs['Death'][0]
    others = sorted(s for name, (s, e) in seqs.items() if name != 'Death')
    ones = [(t, 1.0) for t in others]
    kral = float_track(b'KRAL', ones + [(death, 1.0), (death + FADE, 0.0)], 1)
    krvs = float_track(b'KRVS', ones + [(death, 1.0), (death + FADE, 0.0)], 0)
    kp2v = float_track(b'KP2V', ones + [(death, 0.0)], 0)
    out = bytearray(b'MDLX')
    for tag, off, size in chunks(d):
        body = bytes(d[off:off + size])
        if tag in ('RIBB', 'PRE2'):
            assert b'KRAL' not in body and b'KRVS' not in body and b'KP2V' not in body, 'already patched'
            extra = kral + krvs if tag == 'RIBB' else kp2v
            new = bytearray()
            p = 0
            while p < size:
                isz = struct.unpack_from('<I', body, p)[0]
                obj = bytearray(body[p:p + isz]) + extra
                struct.pack_into('<I', obj, 0, len(obj))
                new += obj
                p += isz
            body = bytes(new)
        out += tag.encode('latin1') + struct.pack('<I', len(body)) + body
    return out


def mark_lift():
    """2026-11-30b: Vendetta mark (F stacks, attached to 'overhead', effect scale 0.66..1.2 by marks) lifted so the
    sign floats ~250 above the head at 5 marks: model height MARK_LIFT (pivots of the billboard bones move too,
    so it still turns around its own centre). Idempotent: the shift is MARK_LIFT minus the current pivot height."""
    path = OUT/'wos_RicardoVFX_VendettaMark.mdx'
    d = bytearray(path.read_bytes())
    pivot = next(struct.unpack_from('<f', d, off + 8)[0] for tag, off, size in chunks(d) if tag == 'PIVT')
    if abs(MARK_LIFT - pivot) > 0.01:
        lift(d, MARK_LIFT - pivot)
    return path.name, bytes(d)


def flatten(d):
    """2026-11-30b: the whole effect at height 0 (it is attached to 'chest'): the root bone's +80 translation
    (KGTR) and the +66 helper pivots are zeroed, so every emitter/ribbon starts at the attachment point."""
    i = 0
    while True:
        i = d.find(b'KGTR', i)
        if i < 0:
            return
        n, interp = struct.unpack_from('<II', d, i + 4)
        p = i + 16
        for k in range(n):
            struct.pack_into('<f', d, p + 12, 0.0)
            if interp > 1:
                struct.pack_into('<f', d, p + 24, 0.0)
                struct.pack_into('<f', d, p + 36, 0.0)
            p += 16 + (24 if interp > 1 else 0)
        i = p


def flatten_pivots(d):
    for tag, off, size in list(chunks(d)):
        if tag == 'PIVT':
            for o in range(off, off + size, 12):
                struct.pack_into('<f', d, o + 8, 0.0)


def retexture(d):
    names = []
    for tag, off, size in list(chunks(d)):
        if tag != 'TEXS':
            continue
        for t in range(off, off + size, 268):
            path = bytes(d[t + 4:t + 264]).split(b'\0')[0].decode('latin1')
            if not path:
                continue
            name = path.replace('\\', '/').split('/')[-1].rsplit('.', 1)[0]
            names.append(name)
            new = ('war3mapImported\\' + PREFIX + name + '.blp').encode('ascii')
            d[t + 4:t + 264] = new.ljust(260, b'\0')
    return names


def main():
    config = json.loads((ROOT/'.vscode/wos-build.json').read_text('utf-8-sig'))
    src = Path(config['mainMap'])/'war3mapImported'/SOURCE
    data = src.read_bytes()
    assert struct.unpack_from('<I', data, 12)[0] == 800, 'MDX v800 expected'
    d = bytearray(data)
    names = retexture(d)
    neutralise_colours(d)
    flatten(d)
    flatten_pivots(d)
    if LIFT:
        lift(d)
    d = fast_death(d)
    OUT.mkdir(parents=True, exist_ok=True)
    written = {TARGET: bytes(d)}
    name, blob = mark_lift()
    written[name] = blob
    for name in names:
        image = Image.open(SD/(name.lower() + '.dds'))
        written[PREFIX + name + '.blp'] = blp_encode(recolour(image), 8, quality=90)
    manifest_path = PACKET/'manifest.json'
    manifest = json.loads(manifest_path.read_text('utf-8-sig'))
    entries = {i['path']: i for i in manifest['imports']}
    for file, blob in written.items():
        (OUT/file).write_bytes(blob)
        key = 'war3mapImported\\' + file
        entries[key] = {'path': key, 'bytes': len(blob), 'sha256': hashlib.sha256(blob).hexdigest()}
        print(file, len(blob))
    manifest['imports'] = list(entries.values())
    manifest_path.write_text(json.dumps(manifest, indent=1, ensure_ascii=False) + '\n', encoding='utf-8')


if __name__ == '__main__':
    main()

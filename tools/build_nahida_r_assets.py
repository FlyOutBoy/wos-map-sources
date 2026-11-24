"""Nahida R (Samsara) visuals, 2026-11-17 (MAIN).

  * wos_NahidaR_Ground.mdx + wos_NahidaR_Ground.blp - NEW: a flat Tri-Karma sign lying on the floor at the target's
    origin (horizontal quad, z = 3): outer double ring, the Tri-Karma clover in the middle and three seeds at 120 deg.
    Additive, unshaded, two sided. Birth 0.4 s (grows 0.4 -> 1.0, fades in), Stand 6 s loop (one slow turn,
    soft pulse), Death 0.4 s (fades, grows to 1.15). Code: NahidaR_Start attaches it to "origin" for the Samsara time.
  * wos_NahidaR_Samsara.blp - the overhead sign (hand-made model, assets/NahidaManual) with thicker lines:
    the line mask is dilated (MaxFilter) once from the ORIGINAL (kept as assets/nahida_icons_src/wos_NahidaR_Samsara_thin.png),
    so running the tool again does not keep thickening.

Writes into assets/NahidaManual/war3mapImported and assets/NahidaTest/war3mapImported (the release packet is built
from NahidaTest by tools/prepare_nahida_release_assets.py).

    python tools/build_nahida_r_assets.py
"""
from pathlib import Path
import math
import struct
import sys

from PIL import Image, ImageDraw, ImageFilter, ImageChops

sys.path.insert(0, str(Path(__file__).resolve().parent))
from build_kusanagi_effects import blp_decode, blp_encode  # noqa: E402
from build_dendro_assets import extent, geoset, track, quat_z  # noqa: E402
import mdx800  # noqa: E402

ROOT = Path(__file__).resolve().parents[1]
BS = '\\'
OUTS = [ROOT/'assets/NahidaManual/war3mapImported', ROOT/'assets/NahidaTest/war3mapImported']
GROUND_MODEL = 'wos_NahidaR_Ground.mdx'
GROUND_TEX = 'war3mapImported' + BS + 'wos_NahidaR_Ground.blp'
SAMSARA = 'wos_NahidaR_Samsara.blp'
SIZE = 512            # drawing size, saved at 256
HALF = 95.0           # quad half size in game units (sign diameter ~190, under a hero's feet)
BIRTH, STAND, DEATH = (0, 400), (1000, 7000), (8000, 8400)
GREEN = (120, 255, 90)
THICKEN = 3           # MaxFilter size for the Samsara lines (~2x thicker at 256)


def ground_texture():
    img = Image.new('RGBA', (SIZE, SIZE), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    c = SIZE/2
    for r, w in ((236, 10), (214, 5)):
        d.ellipse((c-r, c-r, c+r, c+r), outline=GREEN + (255,), width=w)
    # three seeds (Tri-Karma) between the rings and the clover
    for k in range(3):
        a = math.radians(90 + 120*k)
        x, y = c + 172*math.cos(a), c - 172*math.sin(a)
        s = 22
        d.polygon([(x, y-s), (x+s*0.6, y), (x, y+s), (x-s*0.6, y)], fill=GREEN + (255,))
    # clover: the W Tri-Karma clover texture, centred
    clover, _ = blp_decode((ROOT/'assets/NahidaManual/war3mapImported/wos_NahidaW_TriKarma_Clover.blp').read_bytes())
    clover = clover.resize((300, 300), Image.LANCZOS)
    img.alpha_composite(clover, (int(c-150), int(c-150)))
    # soft glow under the lines
    glow = img.filter(ImageFilter.GaussianBlur(10))
    out = Image.alpha_composite(glow, img)
    return out.resize((256, 256), Image.LANCZOS)


def thick_samsara(out_dir):
    thin = ROOT/'assets/nahida_icons_src/wos_NahidaR_Samsara_thin.png'
    if not thin.exists():
        img, _ = blp_decode((out_dir/SAMSARA).read_bytes())
        img.save(thin)
    img = Image.open(thin).convert('RGBA')
    a = img.split()[3]
    # Transparent pixels carry garbage colour: paint the widened lines with the mean colour of the opaque ones.
    px = [p for p in img.get_flattened_data() if p[3] > 200]
    line = tuple(min(255, int(sum(p[i] for p in px)/len(px)*1.2)) for i in range(3))
    a2 = a.filter(ImageFilter.MaxFilter(THICKEN)).filter(ImageFilter.GaussianBlur(0.6))
    out = Image.new('RGBA', img.size, line + (0,))
    out.putalpha(a2)
    return blp_encode(out)


def ground_model():
    z = 3.0
    verts = [(-HALF, -HALF, z), (HALF, -HALF, z), (HALF, HALF, z), (-HALF, HALF, z)]
    uvs = [(0.0, 1.0), (1.0, 1.0), (1.0, 0.0), (0.0, 0.0)]
    faces = [(0, 1, 2), (0, 2, 3)]
    ext = extent([(x*1.2, y*1.2, z + (8 if i else -2)) for i, (x, y, _) in enumerate(verts)])
    seqs = [('Birth', BIRTH, 1), ('Stand', STAND, 0), ('Death', DEATH, 1)]
    chunks = [[b'VERS', bytearray(struct.pack('<I', 800))]]
    chunks.append([b'MODL', bytearray(b'NahidaRGround'.ljust(80, b'\0') + b''.ljust(260, b'\0') + ext + struct.pack('<I', 150))])
    seq_body = bytearray()
    for name, (s, e), nonloop in seqs:
        seq_body += name.encode().ljust(80, b'\0') + struct.pack('<IIfIfI', s, e, 0.0, nonloop, 0.0, 0) + ext
    chunks.append([b'SEQS', seq_body])
    chunks.append([b'TEXS', bytearray(struct.pack('<I', 0) + GROUND_TEX.encode('latin1').ljust(260, b'\0') + struct.pack('<I', 3))])
    layer = struct.pack('<IIIIiIf', 28, 3, 0x01 | 0x10 | 0x80, 0, -1, 0, 1.0)  # additive, unshaded, two sided, no depth set
    mat = struct.pack('<iI', 0, 0) + b'LAYS' + struct.pack('<I', 1) + layer
    chunks.append([b'MTLS', bytearray(struct.pack('<I', len(mat)+4) + mat)])
    chunks.append([b'GEOS', bytearray(geoset(verts, uvs, faces, 0, ext, len(seqs)))])
    b0, b1 = BIRTH
    s0, s1 = STAND
    d0, d1 = DEATH
    alpha = [(b0, (0.0,)), (b1, (1.0,)), (s0, (1.0,)), ((s0+s1)//2, (0.7,)), (s1, (1.0,)), (d0, (1.0,)), (d1, (0.0,))]
    tr = track(b'KGAO', alpha).pack()
    body = struct.pack('<fI3fI', 1.0, 0, 1.0, 1.0, 1.0, 0) + tr
    chunks.append([b'GEOA', bytearray(struct.pack('<I', len(body)+4) + body)])
    rot = [(b0, quat_z(0)), (b1, quat_z(0)), (d0, quat_z(0)), (d1, quat_z(0))]
    for i in range(5):
        rot.append((s0 + (s1-s0)*i//4, quat_z(-90*i)))
    rot.sort(key=lambda k: k[0])
    scale = [(b0, (0.4,)*3), (b1, (1.0,)*3), (s0, (1.0,)*3), (s1, (1.0,)*3), (d0, (1.0,)*3), (d1, (1.15,)*3)]
    bone = mdx800.Node('Sign', 0, -1, 0x100, [track(b'KGRT', rot), track(b'KGSC', scale)])
    chunks.append([b'BONE', mdx800.pack_bones([[bone, -1, -1]])])
    chunks.append([b'PIVT', bytearray(struct.pack('<3f', 0.0, 0.0, 0.0))])
    return mdx800.write_chunks(chunks)


def main():
    model, tex = ground_model(), blp_encode(ground_texture())
    for out in OUTS:
        out.mkdir(parents=True, exist_ok=True)
        (out/GROUND_MODEL).write_bytes(model)
        (out/GROUND_TEX.split(BS)[-1]).write_bytes(tex)
    samsara = thick_samsara(OUTS[0])
    for out in OUTS:
        (out/SAMSARA).write_bytes(samsara)
    print('written', GROUND_MODEL, len(model), 'texture', len(tex), 'samsara', len(samsara))


if __name__ == '__main__':
    main()

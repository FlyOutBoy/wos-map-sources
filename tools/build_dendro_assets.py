"""Dendro assets for the Nahida TEST (2026-11-17), called by tools/build_nahida_assets.py.

  * wos_Dendro_Sign.mdx  = the "pyro sign" overhead model of the source folder with the Dendro emblem
    (Genshin Impact wiki, File:Element_Dendro.svg rendered 256x256 -> assets/nahida_icons_src/Element_Dendro_256.png)
    instead of the Pyro emblem; the red geoset-animation colours of the glow copies are reset to white;
  * wos_Dendro_Core.mdx  = Dendro Core (Bloom) built from scratch, MDX v800:
      Birth 0.5 s  - grows from 10% to full size (small overshoot), fades in;
      Stand 2.0 s  - turns once around its own vertical axis (loop), slight bob;
      Death 0.45 s - pops: grows to 140% and fades out.
    Geometry: a six-lobed faceted seed (lathe), unshaded blend texture with the shading painted in (rotation-invariant
    vertical gradient + bright lobe ridges, so the turn is visible) and an additive billboard glow.

    python tools/build_dendro_assets.py [out_dir]   - writes the files for a quick look (mdx800_render sheet)
"""
from io import BytesIO
from pathlib import Path
import math
import struct
import sys

from PIL import Image, ImageEnhance, ImageFilter

sys.path.insert(0, str(Path(__file__).resolve().parent))
from build_kusanagi_effects import blp_encode  # noqa: E402
import mdx800  # noqa: E402

ROOT = Path(__file__).resolve().parents[1]
EMBLEM = ROOT/'assets/nahida_icons_src/Element_Dendro_256.png'
BS = '\\'
CORE_MODEL = 'wos_Dendro_Core.mdx'
CORE_TEX = f'war3mapImported{BS}wos_Dendro_Core.blp'
GLOW_TEX = f'war3mapImported{BS}wos_Dendro_CoreGlow.blp'
SIGN_TEX = f'war3mapImported{BS}wos_Dendro_Sign.blp'

# sequences (ms)
BIRTH = (0, 500)
STAND = (1000, 3000)
DEATH = (4000, 4450)
CENTER_Z = 70.0      # core centre above the ground
HEIGHT = 74.0        # bottom tip -> top tip
RADIUS = 27.0
LOBES = 6
SEGMENTS = 36        # around (multiple of LOBES)
# lathe profile: (fraction of height from the bottom tip, radius fraction)
PROFILE = [(0.00, 0.0), (0.07, 0.34), (0.17, 0.62), (0.29, 0.86), (0.41, 0.98), (0.51, 1.0), (0.61, 0.93),
           (0.71, 0.76), (0.79, 0.56), (0.85, 0.37), (0.89, 0.22), (0.93, 0.27), (0.965, 0.17), (1.0, 0.0)]
GLOW_SIZE = 112.0


# ---------------------------------------------------------------- Dendro sign
def sign_texture():
    """Dendro emblem 256x256 BLP (alpha kept), slightly brighter than the wiki colour."""
    image = Image.open(EMBLEM).convert('RGBA').resize((256, 256), Image.Resampling.LANCZOS)
    r, g, b, a = image.split()
    rgb = ImageEnhance.Brightness(Image.merge('RGB', (r, g, b))).enhance(1.12)
    rgb = ImageEnhance.Color(rgb).enhance(1.1)
    image = Image.merge('RGBA', (*rgb.split(), a))
    return blp_encode(image, alpha_bits=8, quality=92)


def sign_model(model):
    """Reset GEOA colours (Pyro red glow copies) to white: the texture carries the Dendro green."""
    chunks = mdx800.read_chunks(model)
    geoa = mdx800.chunk(chunks, b'GEOA')
    if geoa is not None:
        body = geoa[1]
        pos = 0
        while pos < len(body):
            size = struct.unpack_from('<I', body, pos)[0]
            struct.pack_into('<3f', body, pos+12, 1.0, 1.0, 1.0)
            pos += size
    return mdx800.write_chunks(chunks)


# ---------------------------------------------------------------- Dendro core textures
def lerp(a, b, t):
    return tuple(int(a[i]+(b[i]-a[i])*t) for i in range(len(a)))


def core_texture():
    """u = angle around (LOBES ridges), v = height (0 top row = model top)."""
    w = h = 128
    img = Image.new('RGBA', (w, h))
    px = img.load()
    low, mid, high = (38, 110, 18), (128, 214, 44), (226, 255, 132)
    for y in range(h):
        t = 1.0 - y/(h-1)            # 0 bottom .. 1 top
        if t < 0.55:
            base = lerp(low, mid, (t/0.55)**0.8)
        else:
            base = lerp(mid, high, (t-0.55)/0.45)
        for x in range(w):
            ang = 2*math.pi*x/w
            ridge = abs(math.cos(LOBES/2*ang))          # 1 on the lobe middle, 0 on the seam
            light = 0.62+0.48*ridge**1.6
            col = [min(255, int(c*light)) for c in base]
            if ridge < 0.12:                            # dark seam between lobes
                col = [int(c*0.55) for c in col]
            if 0.88 < t < 0.95:                         # bright ring under the stem
                col = [min(255, c+70) for c in col]
            # vein glints along the lobe middle
            if ridge > 0.985 and 0.15 < t < 0.85:
                col = [min(255, c+60) for c in col]
            px[x, y] = (*col, 255)
    img = img.filter(ImageFilter.GaussianBlur(0.6))
    return blp_encode(img, alpha_bits=8, quality=92)


def glow_texture():
    s = 64
    img = Image.new('RGBA', (s, s))
    px = img.load()
    for y in range(s):
        for x in range(s):
            d = math.hypot(x-(s-1)/2, y-(s-1)/2)/(s/2)
            a = max(0.0, 1.0-d)**2.2
            px[x, y] = (150, 255, 70, int(255*a))
    return blp_encode(img, alpha_bits=8, quality=92)


# ---------------------------------------------------------------- Dendro core geometry
def lathe():
    verts, uvs, faces = [], [], []
    rows = len(PROFILE)
    for ri, (hf, rf) in enumerate(PROFILE):
        z = CENTER_Z-HEIGHT/2+HEIGHT*hf
        for si in range(SEGMENTS+1):
            ang = 2*math.pi*si/SEGMENTS
            lobe = 0.80+0.20*abs(math.cos(LOBES/2*ang))**0.7
            r = RADIUS*rf*lobe
            verts.append((r*math.cos(ang), r*math.sin(ang), z))
            uvs.append((si/SEGMENTS, 1.0-hf))
    cols = SEGMENTS+1
    for ri in range(rows-1):
        for si in range(SEGMENTS):
            a = ri*cols+si
            b = a+1
            c = a+cols
            d = c+1
            faces += [(a, c, b), (b, c, d)]
    return verts, uvs, faces


def normals(verts, faces):
    acc = [[0.0, 0.0, 0.0] for _ in verts]
    for a, b, c in faces:
        p, q, r = verts[a], verts[b], verts[c]
        u = [q[i]-p[i] for i in range(3)]
        v = [r[i]-p[i] for i in range(3)]
        n = (u[1]*v[2]-u[2]*v[1], u[2]*v[0]-u[0]*v[2], u[0]*v[1]-u[1]*v[0])
        for i in (a, b, c):
            for k in range(3):
                acc[i][k] += n[k]
    out = []
    for n in acc:
        ln = math.sqrt(sum(x*x for x in n)) or 1.0
        out.append(tuple(x/ln for x in n))
    return out


def extent(points):
    mn = [min(p[i] for p in points) for i in range(3)]
    mx = [max(p[i] for p in points) for i in range(3)]
    radius = max(math.sqrt(sum(c*c for c in p)) for p in points)
    return struct.pack('<7f', radius, *mn, *mx)


def geoset(verts, uvs, faces, material, ext, nseq):
    def arr(tag, rows):
        return tag+struct.pack('<I', len(rows))+b''.join(rows)
    norms = normals(verts, faces)
    idx = [struct.pack('<H', v) for f in faces for v in f]
    body = b''.join((
        arr(b'VRTX', [struct.pack('<3f', *v) for v in verts]),
        arr(b'NRMS', [struct.pack('<3f', *n) for n in norms]),
        arr(b'PTYP', [struct.pack('<I', 4)]),
        arr(b'PCNT', [struct.pack('<I', len(idx))]),
        arr(b'PVTX', idx),
        arr(b'GNDX', [b'\0']*len(verts)),
        arr(b'MTGC', [struct.pack('<I', 1)]),
        arr(b'MATS', [struct.pack('<I', material)]),     # vertex group 0 -> bone object id == material index here
        struct.pack('<III', material, 0, 0), ext, struct.pack('<I', nseq), ext*nseq,
        b'UVAS'+struct.pack('<I', 1),
        arr(b'UVBS', [struct.pack('<2f', *uv) for uv in uvs]),
    ))
    return struct.pack('<I', len(body)+4)+body


def track(tag, keys, interp=1):
    return mdx800.Track(tag, interp, -1, [[t, v, None, None] for t, v in keys])


def quat_z(deg):
    a = math.radians(deg)/2
    return (0.0, 0.0, math.sin(a), math.cos(a))


def scale_keys(base=1.0):
    s = base
    b0, b1 = BIRTH
    d0, d1 = DEATH
    return [(b0, (0.1*s,)*3), (b0+380, (1.1*s,)*3), (b1, (s,)*3),
            (STAND[0], (s,)*3), (STAND[1], (s,)*3),
            (d0, (s,)*3), (d1, (1.4*s,)*3)]


def alpha_keys():
    b0, b1 = BIRTH
    d0, d1 = DEATH
    return [(b0, (0.0,)), (b0+160, (1.0,)), (b1, (1.0,)), (STAND[0], (1.0,)), (STAND[1], (1.0,)),
            (d0, (1.0,)), (d1-80, (0.15,)), (d1, (0.0,))]


def core_model():
    verts, uvs, faces = lathe()
    half = GLOW_SIZE/2
    gv = [(0.0, -half, CENTER_Z-half), (0.0, half, CENTER_Z-half), (0.0, half, CENTER_Z+half), (0.0, -half, CENTER_Z+half)]
    guv = [(0.0, 1.0), (1.0, 1.0), (1.0, 0.0), (0.0, 0.0)]
    gf = [(0, 1, 2), (0, 2, 3)]
    allpts = verts+gv
    ext_body = extent([(x*1.4, y*1.4, z*1.15) for x, y, z in allpts])
    seqs = [('Birth', BIRTH, 1), ('Stand', STAND, 0), ('Death', DEATH, 1)]
    chunks = []
    chunks.append([b'VERS', bytearray(struct.pack('<I', 800))])
    modl = b'DendroCore'.ljust(80, b'\0')+b''.ljust(260, b'\0')+ext_body+struct.pack('<I', 150)
    chunks.append([b'MODL', bytearray(modl)])
    seq_body = bytearray()
    for name, (s, e), nonloop in seqs:
        seq_body += name.encode().ljust(80, b'\0')+struct.pack('<IIfIfI', s, e, 0.0, nonloop, 0.0, 0)+ext_body
    chunks.append([b'SEQS', seq_body])
    texs = bytearray()
    for path in (CORE_TEX, GLOW_TEX):
        texs += struct.pack('<I', 0)+path.encode('latin1').ljust(260, b'\0')+struct.pack('<I', 3)
    chunks.append([b'TEXS', texs])

    def material(filter_mode, shading, tex):
        layer = struct.pack('<IIIIiIf', 28, filter_mode, shading, tex, -1, 0, 1.0)
        body = struct.pack('<iI', 0, 0)+b'LAYS'+struct.pack('<I', 1)+layer
        return struct.pack('<I', len(body)+4)+body
    # body: blend, unshaded; glow: additive, unshaded, two sided, no depth set
    chunks.append([b'MTLS', bytearray(material(2, 0x01, 0)+material(3, 0x01 | 0x10 | 0x80, 1))])
    chunks.append([b'GEOS', bytearray(geoset(verts, uvs, faces, 0, ext_body, len(seqs)) +
                                       geoset(gv, guv, gf, 1, ext_body, len(seqs)))])
    geoa = bytearray()
    for gid, peak in ((0, 1.0), (1, 0.85)):
        tr = track(b'KGAO', [(t, (v[0]*peak,)) for t, v in alpha_keys()]).pack()
        body = struct.pack('<fI3fI', 1.0, 0, 1.0, 1.0, 1.0, gid)+tr
        geoa += struct.pack('<I', len(body)+4)+body
    chunks.append([b'GEOA', geoa])
    # bones: 0 Core (turns, bobs, scales), 1 Glow (billboard, scales)
    rot = []
    for t0, t1 in (BIRTH, DEATH):
        rot += [(t0, quat_z(0)), (t1, quat_z(0))]
    st0, st1 = STAND
    for i in range(5):
        rot.append((st0+(st1-st0)*i//4, quat_z(90*i)))
    rot.sort(key=lambda k: k[0])
    bob = [(BIRTH[0], (0.0, 0.0, 0.0)), (BIRTH[1], (0.0, 0.0, 0.0)),
           (st0, (0.0, 0.0, 0.0)), ((st0+st1)//2, (0.0, 0.0, 6.0)), (st1, (0.0, 0.0, 0.0)),
           (DEATH[0], (0.0, 0.0, 0.0)), (DEATH[1], (0.0, 0.0, 0.0))]
    core = mdx800.Node('Core', 0, -1, 0x100, [track(b'KGTR', bob), track(b'KGRT', rot), track(b'KGSC', scale_keys())])
    glow = mdx800.Node('Glow', 1, -1, 0x100 | 0x8, [track(b'KGTR', bob), track(b'KGSC', scale_keys())])
    chunks.append([b'BONE', mdx800.pack_bones([[core, -1, -1], [glow, -1, -1]])])
    chunks.append([b'PIVT', bytearray(struct.pack('<6f', 0.0, 0.0, CENTER_Z, 0.0, 0.0, CENTER_Z))])
    return mdx800.write_chunks(chunks)


def files():
    """archive name -> bytes (the sign model itself is produced by build_nahida_assets from the pyro sign)."""
    return {f'war3mapImported{BS}{CORE_MODEL}': core_model(), CORE_TEX: core_texture(), GLOW_TEX: glow_texture(),
            SIGN_TEX: sign_texture()}


if __name__ == '__main__':
    out = Path(sys.argv[1] if len(sys.argv) > 1 else ROOT/'_build/dendro_preview')
    out.mkdir(parents=True, exist_ok=True)
    for name, data in files().items():
        (out/name.split(BS)[-1]).write_bytes(data)
    print('written', out)

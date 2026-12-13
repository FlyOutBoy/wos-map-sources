"""Overhead debuff icons (DebuffBars.j): square ability-style icons with a cooldown sweep and a countdown.

Built from scratch (MDX v800), camera-facing billboards for AddSpecialEffectTarget(model, unit, "origin").
Three fixed slots in a row above the HP bar (~350) and below the "Shielded"/"Invul" titles (~590..740):
ROOTED left, STUNNED centre, SILENCED right; icon centre Z = ICON_Z.

  wos_dbar_icon_<type>.mdx   stock command icon + dark frame + cooldown sweep.
      "Stand" 0..10 s (non-looping): the dark overlay opens clockwise from 12 o'clock like the
      command-card cooldown (48 wedges, each hidden by geoset alpha at its time).
      JASS: freeze playback and seek to 10 * elapsed/total on each game-clock update.
      Unknown duration: time 10 (overlay gone), time scale 0.
  wos_dbar_timer_<type>.mdx  countdown "50.0" .. "0.0" centred on that icon; one digit geoset per value
      and position shown by geoset alpha. "Stand" 0..50 s: animation time a shows ceil((50 - a)*10)/10.
      JASS: select the digit pose from game-clock time remaining.
  Both have a 0.1 s "Death" with every geoset at alpha 0, so DestroyEffect hides them at once.

The icon itself is drawn opaque (first, under everything); overlay and digits are blended.
Output goes to assets/effects/war3mapImported (installed by the MAIN build, tools/install_project_assets.py).
Older wos_dbar_* files that are no longer produced are listed by --prune (and removed from the project
assets and, with --map, from a folder map + war3map.imp with a backup).

    python tools/build_debuff_bar_models.py [--prune [--map <folder .w3x>]]
"""
from pathlib import Path
from bisect import bisect_right
from datetime import datetime
import argparse
import math
import shutil
import struct
import sys

from PIL import Image, ImageDraw, ImageFont

sys.path.insert(0, str(Path(__file__).resolve().parent))
from build_shield_bar_asset import read_imports, write_blp1_alpha  # noqa: E402
from mdx800 import Node, Track, pack_bones, write_chunks  # noqa: E402

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / 'assets/effects/war3mapImported'
PREVIEW = ROOT / '_build/debuff-bars'
IMPORTED = 'war3mapImported\\'

# 09.12e: icons 10 % larger (slot spacing too, so they do not overlap) and 20 higher (was 515).
SIZE = 1.10

# type -> (slot centre on screen-right axis, stock icon)
TYPES = {
    'rooted': (-128.0 * SIZE, 'ReplaceableTextures\\CommandButtons\\BTNEntanglingRoots.blp'),
    'stunned': (0.0, 'ReplaceableTextures\\CommandButtons\\BTNStormBolt.blp'),
    'silenced': (128.0 * SIZE, 'ReplaceableTextures\\CommandButtons\\BTNSilence.blp'),
}

# World units. Billboard local axes: +Y = screen right, +Z = up.
ICON_Z = 535.0          # icon centre above origin
ICON = 112.0 * SIZE     # icon side
FRAME = 4.0 * SIZE      # dark frame around the icon
WEDGES = 48             # multiple of 8: square corners fall on wedge edges
DIGIT_W, DIGIT_H = 23.5 * SIZE, 49.0 * SIZE
DOT_W = 10.0 * SIZE

SWEEP_SEQ = 10000
TIMER_SEQ = 50000
DEATH_GAP, DEATH_LEN = 1000, 100
TIMER_MAX = 500  # tenths

FONT = Path(r'C:\Windows\Fonts\arialbd.ttf')

SHADING = 0x1 | 0x10 | 0x20 | 0x40 | 0x80   # unshaded, two-sided, unfogged, no depth test, no depth set
FILTER_NONE, FILTER_BLEND = 0, 2
BONE = 0x100
BILLBOARD = 0x8


# ----------------------------------------------------------------- textures

def outlined_text(text, size, fill, canvas, stroke, align_to=None):
    """Centred outlined text; align_to: centre vertically by this text's box (shared baseline)."""
    font = ImageFont.truetype(str(FONT), size)
    image = Image.new('RGBA', canvas, (0, 0, 0, 0))
    draw = ImageDraw.Draw(image)
    box = draw.textbbox((0, 0), text, font=font, stroke_width=stroke)
    vbox = draw.textbbox((0, 0), align_to, font=font, stroke_width=stroke) if align_to else box
    x = (canvas[0] - (box[2] - box[0])) // 2 - box[0]
    y = (canvas[1] - (vbox[3] - vbox[1])) // 2 - vbox[1]
    draw.text((x, y), text, font=font, fill=fill + (255,), stroke_width=stroke, stroke_fill=(0, 0, 0, 255))
    return image


def digit_atlas():
    """1024x128: cells of 64 px, digits 0-9 in cells 0-9, the dot in cell 10."""
    atlas = Image.new('RGBA', (1024, 128), (0, 0, 0, 0))
    for index, glyph in enumerate('0123456789.'):
        cell = outlined_text(glyph, 88, (255, 255, 255), (64, 128), 7, align_to='0')
        box = cell.getchannel('A').getbbox()
        if box[0] < 1 or box[2] > 63:
            raise ValueError(f'digit {glyph!r} does not fit its cell')
        atlas.alpha_composite(cell, (index * 64, 0))
    return atlas


def solid(rgba):
    return Image.new('RGBA', (8, 8), rgba)


# ----------------------------------------------------------------- MDX helpers

def extent(points):
    mn = [min(p[i] for p in points) for i in range(3)]
    mx = [max(p[i] for p in points) for i in range(3)]
    radius = max(math.sqrt(sum(c * c for c in p)) for p in points)
    return struct.pack('<7f', radius, *mn, *mx)


def quad(y0, y1, z0, z1, u0=0.0, u1=1.0, v0=0.0, v1=1.0):
    """Quad in the billboard plane (x = 0) facing +X; texture top (v0) at z1."""
    verts = [(0.0, y0, z0), (0.0, y1, z0), (0.0, y1, z1), (0.0, y0, z1)]
    uvs = [(u0, v1), (u1, v1), (u1, v0), (u0, v0)]
    return verts, uvs, [(0, 1, 2), (0, 2, 3)]


def geoset(mesh, material, nseq=2):
    verts, uvs, faces = mesh

    def arr(tag, rows):
        return tag + struct.pack('<I', len(rows)) + b''.join(rows)
    idx = [struct.pack('<H', v) for f in faces for v in f]
    ext = extent(verts)
    body = b''.join((
        arr(b'VRTX', [struct.pack('<3f', *v) for v in verts]),
        arr(b'NRMS', [struct.pack('<3f', 1.0, 0.0, 0.0)] * len(verts)),
        arr(b'PTYP', [struct.pack('<I', 4)]),
        arr(b'PCNT', [struct.pack('<I', len(idx))]),
        arr(b'PVTX', idx),
        arr(b'GNDX', [b'\0'] * len(verts)),
        arr(b'MTGC', [struct.pack('<I', 1)]),
        arr(b'MATS', [struct.pack('<I', 0)]),
        struct.pack('<III', material, 0, 0), ext, struct.pack('<I', nseq), ext * nseq,
        b'UVAS' + struct.pack('<I', 1),
        arr(b'UVBS', [struct.pack('<2f', *uv) for uv in uvs]),
    ))
    return struct.pack('<I', len(body) + 4) + body


def material(texture_id, priority, filter_mode=FILTER_BLEND):
    layer = struct.pack('<IIIIiIf', 28, filter_mode, SHADING, texture_id, -1, 0, 1.0)
    return struct.pack('<IiI4sI', 20 + len(layer), priority, 0, b'LAYS', 1) + layer


def textures(paths):
    return b''.join(struct.pack('<I', 0) + p.encode('ascii').ljust(260, b'\0') + struct.pack('<I', 0) for p in paths)


def geoset_anim(geoset_id, keys):
    alpha = Track(b'KGAO', 0, -1, [[t, (v,), None, None] for t, v in keys]).pack()
    return struct.pack('<IfI3fI', 28 + len(alpha), 1.0, 0, 1.0, 1.0, 1.0, geoset_id) + alpha


def model(name, seq_end, texture_paths, materials, geosets, geoset_anims, pivot_z, points):
    bounds = extent(points)
    death = seq_end + DEATH_GAP
    seqs = b''
    for seq_name, start, end in (('Stand', 0, seq_end), ('Death', death, death + DEATH_LEN)):
        seqs += seq_name.encode('ascii').ljust(80, b'\0') + struct.pack('<IIfIfI', start, end, 0.0, 1, 0.0, 0) + bounds
    return write_chunks([
        (b'VERS', struct.pack('<I', 800)),
        (b'MODL', name.encode('ascii').ljust(340, b'\0') + bounds + struct.pack('<I', 150)),
        (b'SEQS', seqs),
        (b'TEXS', textures(texture_paths)),
        (b'MTLS', b''.join(materials)),
        (b'GEOS', b''.join(geosets)),
        (b'GEOA', b''.join(geoset_anims)),
        (b'BONE', pack_bones([[Node('Debuff Billboard', 0, -1, BONE | BILLBOARD, []), -1, -1]])),
        (b'PIVT', struct.pack('<3f', 0.0, 0.0, pivot_z)),
    ])


# ----------------------------------------------------------------- models

def square_point(cy, cz, half, theta):
    """Point of the square (centre cy, cz) in direction theta, clockwise from 12 o'clock."""
    dy, dz = math.sin(theta), math.cos(theta)
    k = half / max(abs(dy), abs(dz))
    return (0.0, cy + dy * k, cz + dz * k)


def wedge_hide_time(index):
    """Wedge index (clockwise from 12) disappears when this share of the sweep has passed."""
    return round((index + 0.5) / WEDGES * SWEEP_SEQ)


def icon_model(kind):
    cy, icon_path = TYPES[kind]
    half = ICON / 2
    y0, y1, z0, z1 = cy - half, cy + half, ICON_Z - half, ICON_Z + half
    meshes = [(quad(y0, y1, z0, z1), 0)]  # icon, opaque
    f = FRAME
    meshes += [(quad(y0 - f, y1 + f, z1, z1 + f), 1), (quad(y0 - f, y1 + f, z0 - f, z0), 1),
               (quad(y0 - f, y0, z0, z1), 1), (quad(y1, y1 + f, z0, z1), 1)]
    death = SWEEP_SEQ + DEATH_GAP
    anims = [geoset_anim(i, [(0, 1.0), (death, 0.0)]) for i in range(len(meshes))]
    for index in range(WEDGES):
        a0 = index * 2 * math.pi / WEDGES
        a1 = (index + 1) * 2 * math.pi / WEDGES
        verts = [(0.0, cy, ICON_Z), square_point(cy, ICON_Z, half, a0), square_point(cy, ICON_Z, half, a1)]
        anims.append(geoset_anim(len(meshes), [(0, 1.0), (wedge_hide_time(index), 0.0), (death, 0.0)]))
        meshes.append(((verts, [(0.5, 0.5)] * 3, [(0, 1, 2)]), 2))
    geos = [geoset(mesh, mat) for mesh, mat in meshes]
    mats = [material(0, 0, FILTER_NONE), material(1, 1, FILTER_NONE), material(2, 2)]
    paths = [icon_path, IMPORTED + 'wos_dbar_black.blp', IMPORTED + 'wos_dbar_shade.blp']
    points = [(0.0, y0 - f, z0 - f), (0.0, y1 + f, z1 + f)]
    return model(f'Debuff icon {kind}', SWEEP_SEQ, paths, mats, geos, anims, ICON_Z, points)


def timer_digits(tenths):
    """Glyph indices, including the decimal point. No tens glyph below 10 seconds."""
    tens = tenths // 100
    return (tens or None, (tenths // 10) % 10, 10, tenths % 10)


def timer_value(step):
    """Shown value in tenths during [step*100, step*100+100) ms of the animation."""
    return TIMER_MAX - step if step < TIMER_MAX else 0


def timer_spans(cy, wide):
    """Centre the full timer string on the icon for either digit count."""
    left = cy - ((3 if wide else 2) * DIGIT_W + DOT_W) / 2
    tens = (left, left + DIGIT_W) if wide else None
    if tens is not None:
        left = tens[1]
    units = (left, left + DIGIT_W)
    dot = (units[1], units[1] + DOT_W)
    tenths = (dot[1], dot[1] + DIGIT_W)
    return tens, units, dot, tenths


def timer_model(kind):
    cy = TYPES[kind][0]
    zr = (ICON_Z - DIGIT_H / 2, ICON_Z + DIGIT_H / 2)
    cell = 1 / 16
    death = TIMER_SEQ + DEATH_GAP
    entries = []
    geos, anims = [], []
    for wide in (False, True):
        for position, (span, glyphs) in enumerate(zip(
            timer_spans(cy, wide), (range(1, TIMER_MAX // 100 + 1), range(10), (10,), range(10))
        )):
            if span is None:
                continue
            for glyph in glyphs:
                inset = cell / 4 if glyph == 10 else 0.0
                mesh = quad(*span, *zr, glyph * cell + inset, (glyph + 1) * cell - inset)
                keys, last = [], None
                for step in range(TIMER_MAX + 1):
                    value = timer_value(step)
                    shown = (value >= 100) == wide and timer_digits(value)[position] == glyph
                    if shown != last:
                        keys.append((step * 100, 1.0 if shown else 0.0))
                        last = shown
                keys.append((death, 0.0))
                anims.append(geoset_anim(len(geos), keys))
                geos.append(geoset(mesh, 0))
                entries.append((position, glyph, mesh, keys))
    points = [point for _, _, mesh, _ in entries for point in mesh[0]]
    check_timer(cy, entries)
    return model(f'Debuff timer {kind}', TIMER_SEQ, [IMPORTED + 'wos_dbar_digits.blp'], [material(0, 3)],
                 geos, anims, ICON_Z, points)


# ----------------------------------------------------------------- self-check / preview

def check_timer(cy, entries):
    for step in range(TIMER_MAX + 1):
        visible = [
            (position, glyph, mesh)
            for position, glyph, mesh, keys in entries
            if keys[bisect_right(keys, (step * 100, 1.0)) - 1][1] == 1.0
        ]
        expected = [(p, glyph) for p, glyph in enumerate(timer_digits(timer_value(step))) if glyph is not None]
        if [(p, glyph) for p, glyph, _ in visible] != expected:
            raise AssertionError(f'step {step}: incorrect countdown glyphs')
        ys = [point[1] for _, _, mesh in visible for point in mesh[0]]
        if not math.isclose((min(ys) + max(ys)) / 2, cy, abs_tol=1e-6):
            raise AssertionError(f'step {step}: countdown is not centred')


def preview(digits):
    """Three icons (placeholder colours) at sweep 30/60/100 %, timers 2.4 / 12.3 / none; Shielded and HP marks."""
    px = 1.0
    width, top, bottom = 420, 760, 320
    sheet = Image.new('RGBA', (width, top - bottom), (70, 90, 70, 255))
    draw = ImageDraw.Draw(sheet)
    cx = width / 2

    def to_px(y, z):
        return (cx + y) * px, (top - z) * px

    draw.rectangle((*to_px(-150, 352), *to_px(150, 345)), fill=(200, 40, 40, 255))          # HP bar ~350
    draw.rectangle((*to_px(-160, 743), *to_px(160, 587)), outline=(120, 170, 255, 255))      # Shielded title
    colours = {'rooted': (60, 140, 50), 'stunned': (190, 170, 60), 'silenced': (110, 70, 170)}
    states = {'rooted': (0.3, 24), 'stunned': (0.6, 123), 'silenced': (1.0, None)}
    for kind, (cy, _) in TYPES.items():
        half = ICON / 2
        draw.rectangle((*to_px(cy - half - FRAME, ICON_Z + half + FRAME), *to_px(cy + half + FRAME, ICON_Z - half - FRAME)),
                       fill=(0, 0, 0, 255))
        draw.rectangle((*to_px(cy - half, ICON_Z + half), *to_px(cy + half, ICON_Z - half)), fill=colours[kind] + (255,))
        shade = Image.new('RGBA', sheet.size, (0, 0, 0, 0))
        sd = ImageDraw.Draw(shade)
        passed, tenths = states[kind]
        for index in range(WEDGES):
            if wedge_hide_time(index) > passed * SWEEP_SEQ:
                a0, a1 = index * 2 * math.pi / WEDGES, (index + 1) * 2 * math.pi / WEDGES
                pts = [(cy, ICON_Z), square_point(cy, ICON_Z, half, a0)[1:], square_point(cy, ICON_Z, half, a1)[1:]]
                sd.polygon([to_px(y, z) for y, z in pts], fill=(0, 0, 0, 150))
        sheet.alpha_composite(shade)
        if tenths is not None:
            for span, glyph in zip(timer_spans(cy, tenths >= 100), timer_digits(tenths)):
                if glyph is None:
                    continue
                u0 = glyph * 64 + (16 if glyph == 10 else 0)
                u1 = (glyph + 1) * 64 - (16 if glyph == 10 else 0)
                img = digits.crop((u0, 0, u1, 128)).resize((int(span[1] - span[0]), int(DIGIT_H)), Image.Resampling.LANCZOS)
                x, y = to_px(span[0], ICON_Z + DIGIT_H / 2)
                sheet.alpha_composite(img, (int(x), int(y)))
    return sheet


def produced():
    names = ['wos_dbar_digits.blp', 'wos_dbar_black.blp', 'wos_dbar_shade.blp']
    for kind in TYPES:
        names += [f'wos_dbar_icon_{kind}.mdx', f'wos_dbar_timer_{kind}.mdx']
    return names


def prune(map_dir):
    keep = {n.casefold() for n in produced()}
    stale = sorted(p.name for p in OUT.glob('wos_dbar_*') if p.name.casefold() not in keep)
    for name in stale:
        (OUT / name).unlink()
    print(f'pruned {len(stale)} obsolete project files')
    if map_dir is None:
        return
    imp = map_dir / 'war3map.imp'
    backup = ROOT / 'backups/debuff-bars' / datetime.now().strftime('%Y%m%d-%H%M%S')
    (backup / 'war3mapImported').mkdir(parents=True)
    shutil.copy2(imp, backup / imp.name)
    version, entries = read_imports(imp)

    def is_stale(flag, raw):
        name = raw.decode('utf-8').replace('/', '\\')
        base = name.split('\\')[-1]
        return base.casefold().startswith('wos_dbar_') and base.casefold() not in keep

    kept = [(f, n) for f, n in entries if not is_stale(f, n)]
    moved = 0
    for path in (map_dir / 'war3mapImported').glob('wos_dbar_*'):
        if path.name.casefold() not in keep:
            shutil.move(str(path), backup / 'war3mapImported' / path.name)
            moved += 1
    imp.write_bytes(struct.pack('<II', version, len(kept)) + b''.join(bytes([f]) + n + b'\0' for f, n in kept))
    print(f'map: {moved} files moved out, {len(entries) - len(kept)} imports removed; backup: {backup}')


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--prune', action='store_true')
    parser.add_argument('--map', type=Path)
    args = parser.parse_args()
    OUT.mkdir(parents=True, exist_ok=True)
    PREVIEW.mkdir(parents=True, exist_ok=True)
    digits = digit_atlas()
    write_blp1_alpha(digits, OUT / 'wos_dbar_digits.blp')
    write_blp1_alpha(solid((0, 0, 0, 255)), OUT / 'wos_dbar_black.blp')
    write_blp1_alpha(solid((0, 0, 0, 150)), OUT / 'wos_dbar_shade.blp')
    for kind in TYPES:
        (OUT / f'wos_dbar_icon_{kind}.mdx').write_bytes(icon_model(kind))
        (OUT / f'wos_dbar_timer_{kind}.mdx').write_bytes(timer_model(kind))
    preview(digits).save(PREVIEW / 'preview.png')
    print(f'{len(produced())} files -> {OUT}; preview: {PREVIEW / "preview.png"}')
    if args.prune:
        prune(args.map)


if __name__ == '__main__':
    main()

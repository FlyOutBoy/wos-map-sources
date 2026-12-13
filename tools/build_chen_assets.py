"""Ch'en TEST assets (2026-12-06) -> assets/ChenTest (imported into Heroes/Chen.w3x by chen_test_archive.py).

Sources (kept in the project):
  assets/chen_models_src/hero        Hero_Shio_Chen_2.mdx + Shio_*.blp (Downloads/chen_Arknights-E00D7.zip)
  assets/chen_models_src/fx/<Tag>    downloaded dragon effects (Downloads; T, and E/F/G accents)
  assets/chen_models_src/altair      blue slashes taken from the Altair TEST map
  assets/chen_icons_src/wiki         PRTS wiki art (skill icons S1-S3, avatar, E0/E2 art)
Output (everything wos_-prefixed):
  * wos_Chen.mdx + wos_Chen_<Part>.blp (<=512): bone keys reduced, the empty "QQ" sequence dropped, so the
    sequence indices used by Chen.j are
      0 Stand  1 Walk  2 Attack  3 Spell 1 (aim)  4 Spell 2-1 (leap)  5 Spell 2-2 (landing slash)
      6 Spell 3-1 (dash)  7 Spell 3-2 (dash end slash)  8 Spell 4 (slashes)  9 Spell 5 (vanish, lunge)
      10 Spell 6-1 (windup)  11 Spell 6-2 (thrust)  12 Death  13 Spell 7-1 (iaido)  14 Spell 7-2 (lunge slash)
      15 Spell 8 (double slash);
  * wos_Chen_<Tag>.mdx effects: optimize_model_pack steps (decimation, bone keys, particles), textures
    JPEG <=256 renamed wos_Chen_<Tag>_*.blp, colours (textures, GEOA, PRE2, RIBB) moved into the azure
    palette; G has three variants by damage type: G_Phys white, G_Mag azure, G_Pure crimson;
  * wos_Chen_Portrait.mdx (Kenjaku picture plane) + wos_Chen_port.blp 512;
  * BTNHero_Chen_Icon 256 + DISBTN; spell icons Q W W2 E R R2 T F G via Button Manager Clear; buff icons.
Voices made by build_chen_sounds.py (Hero_Chen_*.mp3) already in the packet are kept.

    python tools/build_chen_assets.py [--button-manager "D:/WoS Requirment/Button Manager Clear"]
"""
from pathlib import Path
import argparse
import colorsys
import hashlib
import json
import re
import shutil
import struct
import sys

from PIL import Image, ImageChops, ImageEnhance, ImageFilter, ImageOps

sys.path.insert(0, str(Path(__file__).resolve().parent))
from build_kusanagi_effects import blp_encode  # noqa: E402
import build_nahida_assets as nahida  # noqa: E402
import build_winter_terrain  # noqa: E402
import mdx800  # noqa: E402
import mdx800_keyreduce as kr  # noqa: E402
import optimize_model_pack as opt  # noqa: E402

ROOT = Path(__file__).resolve().parents[1]
SRC = ROOT/'assets/chen_models_src'
ICON_SRC = ROOT/'assets/chen_icons_src'
WIKI = ICON_SRC/'wiki'
OUT = ROOT/'assets/ChenTest'
BS = '\\'
IMP = 'war3mapImported'
KENJAKU_PORTRAIT = 'war3mapImported/wos_[By XeSHTeG]Kenjaku_Portrait.mdx'
OLD_PORT = b'war3mapimported\\wos_Kenjaku_port.blp'
NEW_PORT = b'war3mapImported\\wos_Chen_port.blp'

HERO_TEXTURES = {'Shio_Chen_1': 'Body', 'Shio_Rhodes_1': 'Coat', 'Shio_Rhodes_3': 'Gear',
                 'Shio_ChiXiao_2': 'Sheath', 'Shio_ChiXiao_1': 'ChiXiao'}
HUES = {'azure': 0.575, 'crimson': 0.985}
# output tag: (source folder, model, colour mode, triangle budget)
# fx/T_Aura (gh (4).mdx, triple dragon aura) is kept as a source only: 14k triangles and 58k bone keys
# that do not reduce (1.6 MB after optimisation) - too heavy for a T cast effect.
EFFECTS = {
    'T_Dragon': ('fx/T_Dragon', 'DragonTobirama.mdx', 'azure', 3000),
    'T_Impact': ('fx/T_Impact', 'a017.mdx', 'azure', 1500),
    'T_Rise': ('fx/T_Rise', '5_tx_shenglong.mdx', 'azure', 1500),
    'T_Missile': ('fx/T_Missile', 'file00003281.mdx', 'azure', 1500),
    'T_Final': ('fx/T_Final', 'file00006763.mdx', 'azure', 2500),
    'E_Glaive': ('fx/E_Glaive', 'tx_qinglongjineng.mdx', 'azure', 1500),
    'E_Dash': ('fx/E_Dash', 'file00003674.mdx', 'azure', 1500),
    'W_Dash': ('fx/W_Dash', 'dragon-daoguang.mdx', 'azure', 1500),
    'F_Guard': ('fx/F_Guard', 'guanghuansj01.mdx', 'azure', 1500),
    'G_Phys': ('fx/G_Slash', 'file00004321.mdx', 'white', 1500),
    'G_Mag': ('fx/G_Slash', 'file00004321.mdx', 'azure', 1500),
    'G_Pure': ('fx/G_Slash', 'file00004321.mdx', 'crimson', 1500),
    # Altair blue slashes: colours kept, only renamed and textures optimised
    'SlashCross': ('altair', 'wos_ZK_ZS_LXY_XZ.mdx', None, 1500),
    'SlashDiag': ('altair', 'wos_ZK_ZS_LXY_XZ8.mdx', None, 1500),
    'SlashArc': ('altair', 'wos_ZK_BL_DG_R.mdx', None, 1500),
    'SlashLine': ('altair', 'wos_YC_CartethyiaSlash2.mdx', None, 1500),
    'SlashCrescent': ('altair', 'wos_YC_HiyukiSlash.mdx', None, 1500),
    'SlashLines': ('altair', 'wos_YC_PentagramSlash.mdx', None, 1500),
    'SlashBurst': ('altair', 'wos_YC_YeShunguangSlash.mdx', None, 1500),
    'Ranbu': ('altair', 'wos_Effect Blue Ranbu.mdx', None, 1500),
}


# ---------------------------------------------------------------- colours
def recolor_rgb(rgb, mode):
    h, s, v = colorsys.rgb_to_hsv(*[min(1.0, max(0.0, c)) for c in rgb])
    if mode == 'white':
        h, s = HUES['azure'], s*0.12
    elif s > 0.12:
        h = HUES[mode]
    return colorsys.hsv_to_rgb(h, s, v)


def recolor_image(image, mode):
    rgba = image.convert('RGBA')
    alpha = rgba.getchannel('A')
    h, s, v = rgba.convert('RGB').convert('HSV').split()
    if mode == 'white':
        s = s.point(lambda x: int(x*0.12))
        h = Image.new('L', h.size, int(HUES['azure']*255))
    else:
        mask = s.point(lambda x: 255 if x > 30 else 0)
        h = Image.composite(Image.new('L', h.size, int(HUES[mode]*255)), h, mask)
    out = Image.merge('HSV', (h, s, v)).convert('RGB')
    out.putalpha(alpha)
    return out


def _bgr(buf, pos, mode):
    b, g, r = struct.unpack_from('<3f', buf, pos)
    r, g, b = recolor_rgb((r, g, b), mode)
    struct.pack_into('<3f', buf, pos, b, g, r)


def _tracks(buf, q, end, colour_tag, mode):
    """Walk the KXXX tracks of one object; recolour the keys of colour_tag (3 floats, BGR)."""
    while q < end:
        tag = bytes(buf[q:q+4])
        n, interp = struct.unpack_from('<II', buf, q+4)
        comps = 3 if tag in (b'KGAC', b'KRCO', b'KGTR', b'KGSC', b'KLAC', b'KLBC') else (4 if tag == b'KGRT' else 1)
        size = 4 + comps*4*(3 if interp > 1 else 1)
        r = q + 16
        for _ in range(n):
            if tag == colour_tag:
                for k in range(3 if interp > 1 else 1):
                    _bgr(buf, r + 4 + 12*k, mode)
            r += size
        q = r


def recolor_model(data, mode):
    """Colours stored in the model (MDX keeps them as B, G, R floats): GEOA, PRE2 segments, RIBB."""
    chunks = mdx800.read_chunks(data)
    for tag, body in chunks:
        p = 0
        while tag in (b'GEOA', b'PRE2', b'RIBB') and p < len(body):
            size = struct.unpack_from('<I', body, p)[0]
            if tag == b'GEOA':
                _bgr(body, p + 12, mode)
                _tracks(body, p + 28, p + size, b'KGAC', mode)
            else:
                q = p + 4 + struct.unpack_from('<I', body, p + 4)[0]   # after the node
                if tag == b'PRE2':
                    for i in range(3):
                        _bgr(body, q + 56 + 12*i, mode)
                else:
                    _bgr(body, q + 12, mode)
                    _tracks(body, q + 52, p + size, b'KRCO', mode)
            p += size
    return mdx800.write_chunks(chunks)


# ---------------------------------------------------------------- model helpers
def extents_pos(raw):
    """Position of the extents count inside one geoset (raw includes its inclusive size)."""
    q = 4
    while q < len(raw):
        tag = raw[q:q+4]
        n = struct.unpack_from('<I', raw, q+4)[0]
        unit = {b'VRTX': 12, b'NRMS': 12, b'PTYP': 4, b'PCNT': 4, b'PVTX': 2, b'GNDX': 1}.get(bytes(tag))
        if unit:
            q += 8 + unit*n
        elif tag == b'MTGC':
            q += 8 + 4*n
            n2 = struct.unpack_from('<I', raw, q+4)[0]
            return q + 8 + 4*n2 + 12 + 28
        else:
            raise ValueError(f'geoset tag {tag!r}')
    raise ValueError('no MTGC')


def junk_sequence(name, start, end):
    return 'QQ' in name or 'model by' in name.lower() or any(ord(c) > 126 for c in name) or start > 0x7FFFFFFF


def drop_sequences(data):
    """Remove advertisement / broken sequences (and their geoset extents)."""
    chunks = mdx800.read_chunks(data)
    seqc = mdx800.chunk(chunks, b'SEQS')
    if seqc is None:
        return data, []
    seqs = mdx800.parse_seqs(seqc[1])
    drop = [i for i, s in enumerate(seqs) if junk_sequence(*s[:3])]
    if not drop:
        return data, []
    seqc[1] = bytearray(mdx800.pack_seqs([s for i, s in enumerate(seqs) if i not in drop]))
    geos = mdx800.chunk(chunks, b'GEOS')
    if geos:
        out, p = bytearray(), 0
        while p < len(geos[1]):
            size = struct.unpack_from('<I', geos[1], p)[0]
            raw = bytearray(geos[1][p:p+size])
            e = extents_pos(raw)
            ne = struct.unpack_from('<I', raw, e)[0]
            if ne == len(seqs):
                for i in sorted(drop, reverse=True):
                    del raw[e+4+28*i:e+4+28*(i+1)]
                struct.pack_into('<I', raw, e, ne - len(drop))
                struct.pack_into('<I', raw, 0, len(raw))
            out += raw
            p += size
        geos[1] = out
    return mdx800.write_chunks(chunks), [seqs[i][0] for i in drop]


def non_looping(data):
    """Birth*/Death* sequences of effects -> NonLooping (flag 1): an effect is removed only after its Death ends,
    a looping Death leaves an invisible ghost forever (tools/fix_looping_death.py). Stand loops stay looping."""
    chunks = mdx800.read_chunks(data)
    seqc = mdx800.chunk(chunks, b'SEQS')
    for i in range(len(seqc[1])//132):
        name = bytes(seqc[1][i*132:i*132+80]).split(b'\0')[0].decode('latin1').lower()
        if name.startswith(('birth', 'death')):
            struct.pack_into('<I', seqc[1], i*132 + 92, 1)
    return mdx800.write_chunks(chunks)


def load_any(file):
    try:
        return opt.load_image(file)
    except Exception:
        return Image.fromarray(build_winter_terrain.blp_decode(file), 'RGBA')


def encode(image, max_side, quality):
    w, h = image.size
    scale = min(1.0, max_side/max(w, h))
    if scale < 1.0:
        image = image.resize((max(1, round(w*scale)), max(1, round(h*scale))), Image.Resampling.LANCZOS)
    opaque = image.getchannel('A').getextrema()[0] == 255
    return blp_encode(image, alpha_bits=0 if opaque else 8, quality=quality), image.size


def retexture(packet, buf, model_dir, group_dir, prefix, mode, max_side, quality, cache, log):
    for pos, path in opt.texture_entries(buf):
        if not path:
            continue
        file = opt.find_texture(path, model_dir, group_dir)
        if file is None:
            log.append(f'    stock {path}')
            continue
        key = (hashlib.sha256(file.read_bytes()).hexdigest(), mode)
        if key not in cache:
            image = load_any(file)
            if mode:
                image = recolor_image(image, mode)
            stem = opt.clean(file.stem.replace('wos_', ''))
            name = f'{IMP}{BS}{prefix}_{stem}.blp'
            n = 2
            while name in packet.files:
                name, n = f'{IMP}{BS}{prefix}_{stem}{n}.blp', n + 1
            blp, size = encode(image, max_side, quality)
            packet.put(name, blp)
            cache[key] = name
            log.append(f'    tex {file.name} -> {name.split(BS)[-1]} {size[0]}x{size[1]} {len(blp)//1024} KB')
        buf[pos+4:pos+264] = cache[key].encode('latin1').ljust(260, b'\0')
    return buf


# ---------------------------------------------------------------- hero model
def build_hero(packet, log):
    src = SRC/'hero'/'Hero_Shio_Chen_2.mdx'
    data = src.read_bytes()
    data, dropped = drop_sequences(data)
    data, removed, total = kr.reduce_model(data)
    buf = bytearray(data)
    for pos, path in opt.texture_entries(buf):
        stem = Path(path.replace(BS, '/')).stem
        image = load_any(SRC/'hero'/f'{stem}.blp')
        name = f'{IMP}{BS}wos_Chen_{HERO_TEXTURES[stem]}.blp'
        if name not in packet.files:
            w, h = image.size
            scale = min(1.0, 512/max(w, h))
            if scale < 1.0:
                image = image.resize((round(w*scale), round(h*scale)), Image.Resampling.LANCZOS)
            opaque = image.getchannel('A').getextrema()[0] == 255
            packet.put(name, blp_encode(image, alpha_bits=0 if opaque else 8, quality=88))
        buf[pos+4:pos+264] = name.encode('latin1').ljust(260, b'\0')
    packet.put(f'{IMP}{BS}wos_Chen.mdx', bytes(buf))
    log.append(f'wos_Chen.mdx {src.stat().st_size//1024} -> {len(buf)//1024} KB; keys {total} -> {total-removed};'
               f' dropped sequences {dropped}')
    seqs = mdx800.parse_seqs(mdx800.chunk(mdx800.read_chunks(bytes(buf)), b'SEQS')[1])
    log.append('    ' + ' '.join(f'{i}:{s[0]}' for i, s in enumerate(seqs)))


def build_effects(packet, log, tmp):
    cache = {}
    for tag, (folder, model, mode, budget) in EFFECTS.items():
        group = SRC/folder
        file = next(f for f in group.rglob('*.mdx') if f.name == model)
        data = file.read_bytes()
        notes = []
        data, dropped = drop_sequences(data)
        if dropped:
            notes.append(f'dropped sequences {dropped}')
        steps = [lambda d: opt.decimate(d, budget, 0.25), opt.reduce_keys]
        if any(t in (b'PRE2', b'PREM') for t, _, _ in opt.chunks(data)):
            steps.append(lambda d: opt.particle_pass(d, tmp))
        for step in steps:
            try:
                res = step(data)
                data = res[0]
                if res[-1]:
                    notes.append(res[-1])
            except Exception as exc:
                notes.append(f'step skipped: {type(exc).__name__}: {exc}')
        if mode:
            data = recolor_model(data, mode)
        data = non_looping(data)
        log.append(f'wos_Chen_{tag}.mdx <- {folder}/{model} {file.stat().st_size//1024} KB ({mode or "colours kept"})')
        buf = retexture(packet, bytearray(data), file.parent, group, f'wos_Chen_{tag.split("_")[0] if folder == "fx/G_Slash" else tag}'
                        + (f'_{mode}' if folder == 'fx/G_Slash' else ''), mode, 256, 75, cache, log)
        packet.put(f'{IMP}{BS}wos_Chen_{tag}.mdx', bytes(buf))
        log.append(f'    -> {len(buf)//1024} KB; ' + '; '.join(notes))
    tmp.unlink(missing_ok=True)


# ---------------------------------------------------------------- icons / portrait
def crop(name, box):
    image = Image.open(WIKI/name).convert('RGBA')
    bg = Image.new('RGBA', image.size, (14, 18, 30, 255))
    bg.alpha_composite(image)
    return bg.convert('RGB').crop(box)


def night(image):
    """Fleeting Night: white parts become a navy gradient, reds stay."""
    h, s, v = image.convert('HSV').split()
    rgb = image.convert('RGB')
    navy = Image.merge('HSV', (Image.new('L', h.size, int(0.62*255)), Image.new('L', h.size, 190),
                               v.point(lambda x: int(40 + x*0.45)))).convert('RGB')
    mask = s.point(lambda x: 255 if x < 70 else 0).filter(ImageFilter.GaussianBlur(1))
    return Image.composite(navy, rgb, mask)


def spell_faces():
    E0, E2 = 'char_010_chen_1.png', 'char_010_chen_2.png'
    faces = {
        'Q': crop('skill_icon_skchr_chen_2.png', (0, 0, 128, 128)),
        'W': crop('skill_icon_skchr_chen_1.png', (0, 0, 128, 128)),
        'R': crop('skill_icon_skchr_chen_3.png', (0, 0, 128, 128)),
        'E': crop(E0, (180, 620, 420, 860)).rotate(90),
        'T': crop(E2, (600, 400, 960, 760)),
        'F': crop('char_010_chen.png', (48, 62, 140, 154)),
        'G': crop(E2, (1110, 810, 1510, 1210)),
    }
    faces['W2'] = night(faces['W'])
    faces['R2'] = recolor_image(faces['R'], 'azure').convert('RGB')
    rise = Image.linear_gradient('L').resize(faces['E'].size)          # azure glow from the bottom: ascending
    glow = Image.composite(Image.new('RGB', faces['E'].size, (40, 150, 255)), Image.new('RGB', faces['E'].size, 0), rise)
    faces['E'] = ImageChops.screen(ImageEnhance.Brightness(faces['E']).enhance(1.5), glow)
    faces['E'] = ImageEnhance.Contrast(faces['E']).enhance(1.2)
    faces['F'] = ImageChops.screen(faces['F'], Image.new('RGB', faces['F'].size, (0, 30, 70)))
    faces['T'] = ImageEnhance.Contrast(ImageEnhance.Brightness(faces['T']).enhance(1.35)).enhance(1.2)
    faces['G'] = ImageEnhance.Contrast(faces['G']).enhance(1.15)
    return faces


def build_faces(packet, main, button_dir):
    face = Image.open(WIKI/'char_010_chen.png').convert('RGBA')
    bg = Image.new('RGBA', face.size, (16, 22, 40, 255))
    bg.alpha_composite(face)
    face = ImageEnhance.Contrast(bg.convert('RGB')).enhance(1.05)
    icon = nahida.framed(face, 256)
    grey = ImageEnhance.Brightness(ImageOps.grayscale(face).convert('RGB')).enhance(0.55)
    packet.put(f'ReplaceableTextures{BS}CommandButtons{BS}BTNHero_Chen_Icon.blp', blp_encode(icon, quality=92))
    packet.put(f'ReplaceableTextures{BS}CommandButtonsDisabled{BS}DISBTNHero_Chen_Icon.blp',
               blp_encode(nahida.framed(grey, 64), quality=92))
    portrait = crop('char_010_chen_1.png', (421, 30, 761, 370)).resize((512, 512), Image.Resampling.LANCZOS)
    portrait = ImageEnhance.Contrast(portrait).enhance(1.05)
    model = (Path(main)/KENJAKU_PORTRAIT).read_bytes()
    if model.count(OLD_PORT) != 1 or len(NEW_PORT) > len(OLD_PORT):
        raise SystemExit('Kenjaku portrait texture path not found once')
    packet.put(f'{IMP}{BS}wos_Chen_Portrait.mdx', model.replace(OLD_PORT, NEW_PORT + b'\0'*(len(OLD_PORT)-len(NEW_PORT))))
    packet.put(f'{IMP}{BS}wos_Chen_port.blp', blp_encode(portrait.convert('RGBA'), quality=90))
    faces = spell_faces()
    for name, art in (('Regen', faces['F']), ('Guard', faces['T'])):  # buff icons, no Button Manager frame
        art = art.resize((64, 64), Image.Resampling.LANCZOS)
        dis = ImageEnhance.Brightness(ImageOps.grayscale(art).convert('RGB')).enhance(0.6)
        packet.put(f'ReplaceableTextures{BS}CommandButtons{BS}BTNChen_{name}.blp', blp_encode(art.convert('RGBA'), quality=92))
        packet.put(f'ReplaceableTextures{BS}CommandButtonsDisabled{BS}DISBTNChen_{name}.blp',
                   blp_encode(dis.convert('RGBA'), quality=92))
    preview = Image.new('RGB', (256 + 8 + 512 + 8 + 9*72, 512), (30, 30, 30))
    preview.paste(icon.convert('RGB'), (0, 0))
    preview.paste(portrait, (264, 0))
    arts = {}
    for i, (slot, art) in enumerate(faces.items()):
        art = art.resize((64, 64), Image.Resampling.LANCZOS)
        preview.paste(art, (784 + i*72, 0))
        path = ICON_SRC/f'Hero_Chen_{slot}.tga'
        art.save(path)
        arts[slot] = path
    preview.save(ICON_SRC/'face_preview.png')
    if button_dir:
        nahida.ICON_SRC = ICON_SRC
        nahida.button_manager(button_dir, packet, arts)


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument('--button-manager', type=Path, default=Path(r'D:\WoS Requirment\Button Manager Clear'))
    ap.add_argument('--no-button-manager', action='store_true', help='only write the icon preview / TGA sources')
    args = ap.parse_args()
    config = json.loads((ROOT/'.vscode/wos-build.json').read_text('utf-8-sig'))
    packet, log = nahida.Packet(), []
    build_hero(packet, log)
    OUT.mkdir(parents=True, exist_ok=True)
    build_effects(packet, log, OUT/'_tmp_particles.mdx')
    build_faces(packet, config['mainMap'], None if args.no_button_manager else args.button_manager)
    imp = OUT/IMP
    voices = {f'{IMP}{BS}{p.name}': p.read_bytes() for p in imp.glob('Hero_Chen_*.mp3')} if imp.exists() else {}
    if args.no_button_manager:  # keep the previous Button Manager output
        for p in (OUT/'ReplaceableTextures').rglob('*BTNHero_Chen_*.blp') if (OUT/'ReplaceableTextures').exists() else []:
            name = str(p.relative_to(OUT)).replace('/', BS)
            packet.files.setdefault(name, p.read_bytes())
    for folder in (IMP, 'ReplaceableTextures'):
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
    log.append(f'ChenTest: {len(manifest)} files, {sum(m["bytes"] for m in manifest)/1048576:.2f} MB -> {OUT}')
    (OUT/'report.txt').write_text('\n'.join(log) + '\n', encoding='utf-8')
    print('\n'.join(log))


if __name__ == '__main__':
    main()

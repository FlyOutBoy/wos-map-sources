"""Unpacked third-party model pack -> map-ready wos_ models (2026-12-04, winter trees from Desktop\\111111).

Every sub-folder of SRC is one group (one downloaded archive). For each MDX of a group:
  * model name  wos_<tag>_<stem>   (wos_<tag> when the group has a single model);
  * texture     wos_<tag>_<stem>.blp, TEXS path rewritten to war3mapImported\\wos_....blp
    (replaceable textures with an empty path stay as they are; byte-identical sources are shared);
  * textures: TGA/BLP -> BLP1 JPEG, longest side <= --max-tex (256), quality --quality (75),
    alpha bits 0 when the image is fully opaque;
  * geometry: models above --tri-budget triangles are decimated (UV seams kept, open borders locked)
    down to the budget, but never below --min-ratio of the original;
  * bone/helper keys: redundant linear keys dropped (mdx800_keyreduce);
  * particles: the 'effect' tier of tools/particle_opt (as for Ricardo's release assets).

    python tools/optimize_model_pack.py "C:\\Users\\Gear\\Desktop\\111111\\_src" "C:\\Users\\Gear\\Desktop\\111111\\wos_ready"

Output: <OUT>\\war3mapImported\\*.mdx|*.blp + <OUT>\\report.txt. Sources are never modified.
"""
from io import BytesIO
from pathlib import Path
import argparse
import hashlib
import re
import struct
import sys

from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT/'tools'))
sys.path.insert(0, str(ROOT/'tools/particle_opt'))
from build_kusanagi_effects import blp_decode, blp_encode  # noqa: E402
import mdx800_decimate as dz  # noqa: E402
import mdx800_keyreduce as kr  # noqa: E402

BS = '\\'
# archive folder -> short tag (anything else: sanitised folder name without the "-ABCDE" download suffix)
TAGS = {
    '337-5CF7E': 'snowtree337',
    '787-309C4': 'ornament787',
    'christmas tree': 'xmastree',
    'magical_tree-1E15D': 'magictree',
    'pine tree pack': 'pine',
    'snow_tree2-B96E6': 'snowtree2',
    'snowy tree + dead tree': 'deadtree',
    'snowy trees and plants': 'snowplant',
    'th_snowtree-BB3D1': 'thsnow',
    'winter_snow_trees-21992': 'wintertree',
}
TIER = (250.0, 10.0, 0.40, 0.55, True, 8)  # particle_opt build_optimized2.TIERS['effect']


def clean(name):
    name = re.sub(r'[^0-9A-Za-z]+', '_', name).strip('_')
    return name or 'x'


def group_tag(folder):
    return TAGS.get(folder.name) or clean(re.sub(r'-[0-9A-F]{5}$', '', folder.name)).lower()


def chunks(data):
    p = 4
    while p + 8 <= len(data):
        tag, size = struct.unpack_from('<4sI', data, p)
        yield tag, p + 8, size
        p += 8 + size


def texture_entries(data):
    out = []
    for tag, p, size in chunks(data):
        if tag == b'TEXS':
            for t in range(p, p + size, 268):
                out.append((t, bytes(data[t+4:t+264]).split(b'\0')[0].decode('latin1')))
    return out


def triangles(data):
    total = 0
    for tag, p, size in chunks(data):
        if tag == b'GEOS':
            q = p
            while q < p + size:
                gsize = struct.unpack_from('<I', data, q)[0]
                g = data[q:q+gsize]
                i = g.find(b'PVTX')
                if i >= 0:
                    total += struct.unpack_from('<I', g, i + 4)[0] // 3
                q += gsize
    return total


def find_texture(path, model_dir, group_dir):
    rel = Path(path.replace(BS, '/'))
    for base in (model_dir, group_dir):
        if (base/rel).is_file():
            return base/rel
    want = rel.name.casefold()
    hits = [f for f in group_dir.rglob('*') if f.is_file() and f.name.casefold() == want]
    if not hits and rel.suffix.lower() == '.blp':  # some packs ship TGA under a .blp reference or vice versa
        alt = rel.with_suffix('.tga').name.casefold()
        hits = [f for f in group_dir.rglob('*') if f.is_file() and f.name.casefold() == alt]
    return hits[0] if hits else None


def load_image(file):
    data = file.read_bytes()
    if data[:4] == b'BLP1' and struct.unpack_from('<I', data, 4)[0] == 0:
        return blp_decode(data)[0]
    return Image.open(BytesIO(data)).convert('RGBA')


def encode_texture(file, max_side, quality):
    image = load_image(file)
    w, h = image.size
    scale = min(1.0, max_side / max(w, h))
    if scale < 1.0:
        image = image.resize((max(1, round(w * scale)), max(1, round(h * scale))), Image.Resampling.LANCZOS)
    opaque = image.getchannel('A').getextrema()[0] == 255
    return blp_encode(image, alpha_bits=0 if opaque else 8, quality=quality), (w, h), image.size


def particle_pass(data, tmp):
    import mdx
    import optimize
    import sim
    tmp.write_bytes(data)
    info, _ = mdx.analyze(str(tmp))
    peak, fill = sim.model_peak(info)[:2]
    cap, fcap, floor, ffloor, comp, minalive = TIER
    f1 = cap / peak if peak > cap else 1.0
    f2 = max(ffloor, fcap / fill) if fill > fcap and peak >= 3 * minalive else 1.0
    f = max(floor, min(f1, f2))
    if f > 0.9:
        return data, None
    optimize.MIN_EMITTER_ALIVE = minalive
    new, touched = optimize.apply_factor(data, info, f, comp and f1 <= f2)
    if not touched:
        return data, None
    tmp.write_bytes(new)
    after = sim.model_peak(mdx.analyze(str(tmp))[0])[0]
    return new, f'particles x{f:.2f} peak {peak:.0f} -> {after:.0f}'


def decimate(data, budget, min_ratio):
    tris = triangles(data)
    if tris <= budget:
        return data, None
    ratio = max(min_ratio, budget / tris)
    orig = dz.decimate_wedges

    def locked_borders(*a, **k):
        return orig(*a, slide_borders=False, **k)
    dz.decimate_wedges = locked_borders
    try:
        new, rep = dz.decimate_model(data, ratio, wedges=True)
    finally:
        dz.decimate_wedges = orig
    return new, f'triangles {tris} -> {triangles(new)}'


def reduce_keys(data):
    if not any(t == b'SEQS' for t, _, _ in chunks(data)):
        return data, None
    new, removed, total = kr.reduce_model(data)
    return new, (f'bone keys {total} -> {total - removed}' if removed else None)


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument('src', type=Path)
    ap.add_argument('out', type=Path)
    ap.add_argument('--max-tex', type=int, default=256)
    ap.add_argument('--quality', type=int, default=75)
    ap.add_argument('--tri-budget', type=int, default=1500)
    ap.add_argument('--min-ratio', type=float, default=0.25)
    a = ap.parse_args()
    imp = a.out/'war3mapImported'
    imp.mkdir(parents=True, exist_ok=True)
    tmp = a.out/'_tmp_particles.mdx'
    log, by_hash, src_bytes, out_bytes = [], {}, 0, 0
    for group in sorted(p for p in a.src.iterdir() if p.is_dir()):
        tag = group_tag(group)
        models = sorted(f for f in group.rglob('*') if f.suffix.lower() == '.mdx')
        for model in models:
            name = f'wos_{tag}' if len(models) == 1 else f'wos_{tag}_{clean(model.stem)}'
            data = model.read_bytes()
            src_bytes += len(data)
            notes = []
            for step in (lambda d: decimate(d, a.tri_budget, a.min_ratio),
                         reduce_keys,
                         lambda d: particle_pass(d, tmp) if any(t in (b'PRE2', b'PREM') for t, _, _ in chunks(d)) else (d, None)):
                try:
                    res = step(data)
                    data, note = res[0], res[-1]
                    if note:
                        notes.append(note)
                except Exception as exc:  # keep the previous stage on a codec limit
                    notes.append(f'step skipped: {type(exc).__name__}: {exc}')
            buf = bytearray(data)
            for pos, path in texture_entries(buf):
                if not path:
                    continue
                file = find_texture(path, model.parent, group)
                if file is None:
                    notes.append(f'MISSING texture {path}')
                    continue
                raw = file.read_bytes()
                key = hashlib.sha256(raw).hexdigest()
                if key not in by_hash:
                    tex_name = f'wos_{tag}_{clean(file.stem)}.blp'
                    blp, before, after = encode_texture(file, a.max_tex, a.quality)
                    if before == after and raw[:4] == b'BLP1' and len(blp) >= len(raw):
                        blp = raw  # already small and compact: re-encoding would only grow it
                    (imp/tex_name).write_bytes(blp)
                    src_bytes += len(raw)
                    out_bytes += len(blp)
                    by_hash[key] = tex_name
                    log.append(f'  tex {file.relative_to(a.src)} {before[0]}x{before[1]} {len(raw)//1024} KB'
                               f' -> {tex_name} {after[0]}x{after[1]} {len(blp)//1024} KB')
                new_path = 'war3mapImported' + BS + by_hash[key]
                buf[pos+4:pos+264] = new_path.encode('latin1').ljust(260, b'\0')
                notes.append(f'{path} -> {new_path}')
            (imp/f'{name}.mdx').write_bytes(bytes(buf))
            out_bytes += len(buf)
            log.append(f'{model.relative_to(a.src)} -> {name}.mdx {model.stat().st_size//1024} -> {len(buf)//1024} KB')
            log += [f'    {n}' for n in notes]
    tmp.unlink(missing_ok=True)
    log.append(f'TOTAL {src_bytes/1048576:.2f} MB -> {out_bytes/1048576:.2f} MB')
    (a.out/'report.txt').write_text('\n'.join(log) + '\n', encoding='utf-8')
    print('\n'.join(log))


if __name__ == '__main__':
    main()

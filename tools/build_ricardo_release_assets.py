"""Ricardo assets -> wos_ names in the project packet, optimized for the MAIN transfer (2026-12-02).

  * models that existed only in the local E:\\WAR3REF\\...\\_retail_ folder (other players would not see them) are copied
    into assets/RicardoTest/war3mapImported as wos_<name>.mdx; the bare-name KOF textures of wos_0718.mdx likewise
    (wos_0718.mdx itself is copied from the MAIN folder map and retextured);
  * packet files without the wos_ prefix are renamed (Ricardo_T1.mdx, Ricardo_T1_Lite.blp, root mirrorzi_*.blp),
    model texture paths follow the new names;
  * Textures\\E_Smoke_Anim256 (absent from the Reforged CASC -> squares) -> Textures\\Clouds8x8Fade;
  * TGA -> BLP1 JPEG; JPEG BLPs re-encoded (hero model/portrait q85, effects q80) when that saves >= 15%;
  * particle pass from tools/particle_opt, tier 'effect' (peak 250 alive / fill 10M, floor x0.4, size compensation);
  * manifest.json rewritten (path / bytes / sha256).

Code strings are not touched: test_map/heroes/Ricardo.j names the new files itself.

    python tools/build_ricardo_release_assets.py [--dry-run]
"""
from io import BytesIO
from pathlib import Path
import argparse
import hashlib
import json
import struct
import sys

from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT/'tools'))
sys.path.insert(0, str(ROOT/'tools/particle_opt'))
from build_kusanagi_effects import blp_decode, blp_encode  # noqa: E402
import mdx  # noqa: E402
import optimize  # noqa: E402
import sim  # noqa: E402

BS = '\\'
PACKET = ROOT/'assets/RicardoTest'
IMP = PACKET/'war3mapImported'
RETAIL = Path(r'E:\WAR3REF\Warcraft III\_retail_')
MAIN = Path(json.loads((ROOT/'.vscode/wos-build.json').read_text('utf-8-sig'))['mainMap'])
# packet name -> new packet name
RENAME = {
    r'war3mapImported\Ricardo_T1.mdx': r'war3mapImported\wos_Ricardo_T1.mdx',
    r'war3mapImported\Ricardo_T1_Lite.blp': r'war3mapImported\wos_Ricardo_T1_Lite.blp',
    **{f'mirrorzi_effect_ansekuosanbo0{i}.blp': f'war3mapImported\\wos_mirrorzi_effect_ansekuosanbo0{i}.blp' for i in range(1, 5)},
}
# outside file -> packet name
BRING = {
    RETAIL/'1baise_4p1.mdx': r'war3mapImported\wos_1baise_4p1.mdx',
    RETAIL/'EnergyBurstb.mdx': r'war3mapImported\wos_EnergyBurstb.mdx',
    # not in MAIN: only in the TEST archive (copied from Nahida/Altair); taken once from its extract
    ROOT/'_build/ricardo-inspect2/full/war3mapImported/wos_0718.mdx': r'war3mapImported\wos_0718.mdx',
    **{RETAIL/f'{n}.blp': f'war3mapImported\\wos_{n}.blp' for n in (
        'BY_Wood_Effect_KOF_Sequence_Hit_1_4x4', 'BY_Wood_Effect_KOF_Sequence_Hit_2_4x4',
        'BY_Wood_Effect_KOF_Sequence_Hit_3_4x4', 'BY_Wood_Effect_Texture_Integration_Lightning_2',
        'BY_Wood_Effect_Texture_Unusual_Kof_Integration_Glow_1')},
}
# texture path in a model (case-insensitive) -> new path
RETEX = {
    'ricardo_t1_lite.blp': r'war3mapImported\wos_Ricardo_T1_Lite.blp',
    r'war3mapimported\ricardo_t1_lite.blp': r'war3mapImported\wos_Ricardo_T1_Lite.blp',
    r'textures\e_smoke_anim256.blp': r'Textures\Clouds8x8Fade.blp',
    **{f'mirrorzi_effect_ansekuosanbo0{i}.blp': f'war3mapImported\\wos_mirrorzi_effect_ansekuosanbo0{i}.blp' for i in range(1, 5)},
    **{f'{n}.blp'.casefold(): f'war3mapImported\\wos_{n}.blp' for n in (
        'BY_Wood_Effect_KOF_Sequence_Hit_1_4x4', 'BY_Wood_Effect_KOF_Sequence_Hit_2_4x4',
        'BY_Wood_Effect_KOF_Sequence_Hit_3_4x4', 'BY_Wood_Effect_Texture_Integration_Lightning_2',
        'BY_Wood_Effect_Texture_Unusual_Kof_Integration_Glow_1')},
}
HERO_TEXTURES = {'wos_ricardo_detail.blp', 'wos_ricardo_gear.blp', 'wos_ricardo_port.blp'}
NO_PARTICLE_PASS = {'wos_ricardo.mdx', 'wos_ricardo_portrait.mdx'}
TIER = (250.0, 10.0, 0.40, 0.55, True, 8)  # build_optimized2.TIERS['effect']


def retexture(data, mapping):
    """Rewrite TEXS paths (fixed 260-byte fields); mapping keys are casefolded paths."""
    data, changed, pos = bytearray(data), [], 4
    while pos + 8 <= len(data):
        tag, size = struct.unpack_from('<4sI', data, pos)
        if tag == b'TEXS':
            for t in range(pos + 8, pos + 8 + size, 268):
                path = bytes(data[t+4:t+264]).split(b'\0')[0].decode('latin1')
                new = mapping.get(path.replace('/', BS).casefold())
                if new and new != path:
                    data[t+4:t+264] = new.encode('latin1').ljust(260, b'\0')
                    changed.append(f'{path} -> {new}')
        pos += 8 + size
    return bytes(data), changed


def texture_paths(data):
    out, pos = [], 4
    while pos + 8 <= len(data):
        tag, size = struct.unpack_from('<4sI', data, pos)
        if tag == b'TEXS':
            out += [bytes(data[t+4:t+264]).split(b'\0')[0].decode('latin1') for t in range(pos+8, pos+8+size, 268)]
        pos += 8 + size
    return out


def tga_to_rgba(data):
    return Image.open(BytesIO(data)).convert('RGBA')


def particle_pass(data, tmp):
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
    return new, f'x{f:.2f} peak {peak:.0f} -> {after:.0f}, fill {fill:.1f}M'


def main(dry_run):
    files = {str(p.relative_to(PACKET)).replace('/', BS): p.read_bytes()
             for p in PACKET.rglob('*') if p.is_file() and p.name != 'manifest.json'}
    # files this tool already wrote keep their sha in the manifest with "optimized": a rerun must not cut twice
    done = {e['sha256'] for e in json.loads((PACKET/'manifest.json').read_text('utf-8'))['imports'] if e.get('optimized')}
    is_done = lambda data: hashlib.sha256(data).hexdigest() in done  # noqa: E731
    log = []
    for old, new in RENAME.items():
        if old in files:
            files[new] = files.pop(old)
            log.append(f'rename {old} -> {new}')
    for src, new in BRING.items():
        if new not in files:
            files[new] = src.read_bytes()
            log.append(f'bring {src} -> {new}')
    # TGA -> BLP
    for name in [n for n in files if n.casefold().endswith('.tga')]:
        new = name[:-4] + '.blp'
        files[new] = blp_encode(tga_to_rgba(files.pop(name)), quality=80)
        RETEX[name.casefold()] = new
        log.append(f'tga->blp {name}')
    tmp = ROOT/'_build/ricardo-release-tmp.mdx'
    tmp.parent.mkdir(exist_ok=True)
    for name in [n for n in files if n.casefold().endswith('.mdx')]:
        skip = is_done(files[name])
        data, changed = retexture(files[name], RETEX)
        log += [f'retex {name}: {c}' for c in changed]
        if not skip and Path(name.replace(BS, '/')).name.casefold() not in NO_PARTICLE_PASS:
            try:
                data, note = particle_pass(data, tmp)
            except Exception as error:  # noqa: BLE001 - unusual MDX layouts stay as they are
                note = f'skipped ({error!r})'
            if note:
                log.append(f'particles {name}: {note}')
        files[name] = data
    tmp.unlink(missing_ok=True)
    # JPEG BLP re-encode
    saved = 0
    for name in [n for n in files if n.casefold().endswith('.blp')]:
        data = files[name]
        if is_done(data) or data[:4] != b'BLP1' or struct.unpack_from('<I', data, 4)[0] != 0:
            continue
        image, alpha_bits = blp_decode(data)
        base = Path(name.replace(BS, '/')).name.casefold()
        q = 85 if base in HERO_TEXTURES else 80
        new = blp_encode(image, alpha_bits=alpha_bits, quality=q)
        if len(new) <= len(data) * 0.85:
            saved += len(data) - len(new)
            files[name] = new
            log.append(f'blp q{q} {name}: {len(data)//1024} -> {len(new)//1024} KB')
    # every model texture outside Textures\ / ReplaceableTextures\ / Buildings\ must exist in the packet
    keys = {k.casefold() for k in files}
    missing = []
    for name in [n for n in files if n.casefold().endswith('.mdx')]:
        for t in texture_paths(files[name]):
            k = t.replace('/', BS).casefold()
            if k.split(BS)[0] in ('textures', 'replaceabletextures', 'buildings', 'abilities', 'units', 'environment', 'ui', 'doodads'):
                continue
            if k not in keys and not (MAIN/k.replace(BS, '/')).exists():
                missing.append(f'{name}: {t}')
    print('\n'.join(log))
    print(f'blp re-encode saved {saved/1048576:.2f} MB; missing textures: {missing or "none"}')
    total = sum(len(d) for d in files.values())
    print(f'packet {len(files)} files, {total/1048576:.1f} MB')
    if dry_run:
        return
    for p in PACKET.rglob('*'):
        if p.is_file() and p.name != 'manifest.json':
            p.unlink()
    for name, data in files.items():
        target = PACKET/name.replace(BS, '/')
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_bytes(data)
    manifest = {'imports': [{'path': n, 'bytes': len(d), 'sha256': hashlib.sha256(d).hexdigest(), 'optimized': 1}
                            for n, d in sorted(files.items(), key=lambda x: x[0].casefold())]}
    (PACKET/'manifest.json').write_text(json.dumps(manifest, indent=1, ensure_ascii=False) + '\n', encoding='utf-8')
    for p in sorted(PACKET.rglob('*'), reverse=True):
        if p.is_dir() and not any(p.iterdir()):
            p.rmdir()
    print('written')


if __name__ == '__main__':
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument('--dry-run', action='store_true')
    main(ap.parse_args().dry_run)

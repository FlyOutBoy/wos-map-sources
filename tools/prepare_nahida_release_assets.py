"""Nahida MAIN release packet (2026-11-17) for install_frostnova_release_assets.py --packet assets/NahidaRelease.

Only files the hero really uses are staged (from assets/NahidaTest):
  * strings of test_map/heroes/Nahida.j / triggers/Heroes/Nahida.j and DecorDestroy_and_Erza_Debuff.j (Dendro),
    dynamic voice names (Pick1-5, Death, W_Catch_Eff1-3), the portrait model + wos_Nahida_port.blp (pick card),
    files named by the Nahida objects (TEST profile), DISBTN of every used BTN, textures of every used model;
  * files MAIN already has with the same bytes are skipped; same-named textures that differ only by
    compression keep MAIN's copy; textures whose picture differs (CONFLICT) get a _nh name and the
    models of the packet are patched to it;
  * Splats/LightningData.slk = MAIN's file + the NHW1 row (Nahida W link).
Nothing is written to the map.

    python tools/prepare_nahida_release_assets.py
"""
from pathlib import Path
import hashlib
import json
import re
import shutil
import sys

sys.path.insert(0, str(Path(__file__).resolve().parent))
import mdx800  # noqa: E402

ROOT = Path(__file__).resolve().parents[1]
MAIN = Path(r'C:\Users\Gear\Documents\Warcraft III\Maps\WoS\Anime_WOS2_0.32.w3x')
SRC = ROOT/'assets/NahidaTest'
OUT = ROOT/'assets/NahidaRelease'
BS = '\\'
# Same name in MAIN, different picture (mean RGB difference 30-90): Nahida gets her own copy.
CONFLICT = {'wos_mh-508169223.blp': 'wos_MH-508169223_nh.blp',
            'wos_zk_airflow_24.blp': 'wos_ZK_airflow_24_nh.blp',
            'wos_zk_light_69.blp': 'wos_ZK_light_69_nh.blp'}
EXTRA = ['war3mapImported\\Hero_Nahida_' + n + '.mp3' for n in
         ('Pick1', 'Pick2', 'Pick3', 'Pick4', 'Pick5', 'Death', 'W_Catch_Eff1', 'W_Catch_Eff2', 'W_Catch_Eff3')] + [
         'war3mapImported\\wos_Nahida_Portrait.mdx', 'war3mapImported\\wos_Nahida_port.blp',
         'war3mapImported\\wos_NahidaW_Link.blp']
OBJECT_IDS = ['H005', 'A18C', 'A18D', 'A18E', 'A18F', 'A18G', 'A18H', 'A18I', 'A190', 'A191', 'A192',
              'B080', 'B081', 'B082', 'B083', 'B084', 'B085', 'B086', 'h0DC']


def find_main(rel):
    node = MAIN
    for part in rel.split(BS):
        if not node.is_dir():
            return None
        node = next((x for x in node.iterdir() if x.name.casefold() == part.casefold()), None)
        if node is None:
            return None
    return node


def textures(data):
    body = mdx800.chunk(mdx800.read_chunks(data), b'TEXS')
    if not body:
        return []
    b = body[1]
    return [b[i+4:i+264].split(b'\0')[0].decode('latin1') for i in range(0, len(b), 268)]


def main():
    import war3_object_data as raw
    files = {str(p.relative_to(SRC)).replace('/', BS).casefold(): p for p in SRC.rglob('*')
             if p.is_file() and p.name != 'manifest.json'}
    refs = set()

    def add(s):
        s = s.replace('/', BS).strip()
        low = s.casefold()
        if low.endswith('.mdl'):
            low = low[:-4] + '.mdx'
        if low in files:
            refs.add(low)
            return
        for k in files:
            if k.rsplit('.', 1)[0] == low:
                refs.add(k)

    code = ROOT/'triggers/Heroes/Nahida.j'
    if not code.exists():
        code = ROOT/'test_map/heroes/Nahida.j'
    for path in (code, ROOT/'triggers/Systems/DecorDestroy_and_Erza_Debuff.j'):
        for m in re.finditer(r'"([^"\n]*)"', path.read_text('utf8')):
            add(m.group(1).replace(BS+BS, BS))
    for e in EXTRA:
        add(e)
    unpacked = ROOT/'test_map/profiles/Nahida/unpacked'
    strings = raw.parse_wts(unpacked/'war3map.wts')
    for p in unpacked.glob('*.w3*'):
        if p.suffix not in raw.FORMAT_BY_EXTENSION:
            continue
        doc = raw.parse_object_file(p.read_bytes(), p.name, *raw.FORMAT_BY_EXTENSION[p.suffix], strings)
        for o in doc['custom_objects']:
            if (o['new_id']['text'] or o['old_id']['text']) in OBJECT_IDS:
                for m in o['modifications']:
                    v = m['data'].get('value')
                    if isinstance(v, str):
                        for part in v.split(','):
                            add(part)
    for k in list(refs):
        if 'commandbuttons'+BS+'btn' in k:
            add(k.replace('commandbuttons'+BS+'btn', 'commandbuttonsdisabled'+BS+'disbtn'))
    todo = [k for k in refs if k.endswith('.mdx')]
    while todo:
        for name in textures(files[todo.pop()].read_bytes()):
            add(name)

    if OUT.exists():
        shutil.rmtree(OUT)
    manifest, skipped = [], []
    for k in sorted(refs):
        if k == 'splats'+BS+'lightningdata.slk':
            continue
        src = files[k]
        rel = str(src.relative_to(SRC)).replace('/', BS)
        data = src.read_bytes()
        base = src.name.casefold()
        if base in CONFLICT:
            rel = rel.rsplit(BS, 1)[0] + BS + CONFLICT[base]
        else:
            existing = find_main(rel)
            # Nahida's own files (name contains "nahida") are always staged: the installer replaces MAIN's copy
            # (backup kept) when they changed, e.g. the thicker R Samsara texture.
            if existing is not None and 'nahida' in base and existing.read_bytes() != data:
                existing = None
            if existing is not None:
                skipped.append((rel, 'same' if existing.read_bytes() == data else 'MAIN copy kept'))
                continue
        if rel.casefold().endswith('.mdx'):
            for old, new in CONFLICT.items():
                # Inside the null-padded 260-byte field: name + 3 padding bytes -> name + '_nh'.
                pad = b'\0' * (len(new) - len(old))
                data = re.sub(re.escape(old.encode()) + pad, new.encode(), data, flags=re.I)
            # TEXS names are fixed 260-byte fields: a longer name must not shift the chunk.
            if len(data) != len(src.read_bytes()):
                raise ValueError('model size changed: ' + rel)
        target = OUT/'files'/rel.replace(BS, '/')
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_bytes(data)
        manifest.append({'path': rel, 'sha256': hashlib.sha256(data).hexdigest()})

    # LightningData: MAIN + NHW1.
    main_slk = (MAIN/'Splats/LightningData.slk').read_bytes().decode('latin1')
    if '"NHW1"' not in main_slk:
        nl = '\r\n' if '\r\n' in main_slk else '\n'
        lines = main_slk.split(nl)
        dim = next(i for i, l in enumerate(lines) if l.startswith('B;Y'))
        rows = int(re.match(r'B;Y(\d+)', lines[dim]).group(1))
        lines[dim] = re.sub(r'B;Y\d+', 'B;Y%d' % (rows+1), lines[dim])
        lines[dim] = re.sub(r'D0 0 \d+ ', 'D0 0 %d ' % rows, lines[dim])
        end = max(i for i, l in enumerate(lines) if l.startswith('C;'))
        new = ['C;Y%d;X1;K"NHW1"' % (rows+1), 'C;X2;K"Nahida W"', 'C;X3;K"war3mapImported"', 'C;X4;K"wos_NahidaW_Link"',
               'C;X5;K64', 'C;X6;K34', 'C;X7;K255', 'C;X8;K255', 'C;X9;K255', 'C;X10;K255', 'C;X11;K0', 'C;X12;K0.75',
               'C;X13;K2', 'C;X14;K0']
        lines[end+1:end+1] = new
        data = nl.join(lines).encode('latin1')
        target = OUT/'files/Splats/LightningData.slk'
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_bytes(data)
        manifest.append({'path': 'Splats\\LightningData.slk', 'sha256': hashlib.sha256(data).hexdigest()})
    (OUT/'manifest.json').write_text(json.dumps({'imports': manifest, 'skipped': skipped}, indent=1) + '\n')
    print(len(manifest), 'files staged,', len(skipped), 'skipped (already in MAIN)')
    for rel, why in skipped:
        print('  skip', why.ljust(15), rel)


if __name__ == '__main__':
    main()

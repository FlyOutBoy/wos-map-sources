"""Rebuild the imports of the TEST archive Heroes/Nahida.w3x (2026-11-17).

The archive started as a copy of Altair.w3x. This tool:
  * removes the decor (land_wos/*), the Altair/Frostnova icons, textures, sounds and effects and every other
    war3mapImported asset that nothing in the Nahida TEST build references any more (compiled TEST sources
    except the Altair/Frostnova companions + profile objects except Altair/Frostnova/decor objects);
    textures of kept models are kept;
  * adds assets/NahidaTest (model, portrait, icons, effects, voices) and, from the MAIN folder map, the effect
    models (+ custom textures) and BTNElem icons the element system needs (TEST had none of them);
  * rewrites war3map.imp and (listfile), repacks the archive (backup in backups/test-maps/Nahida/<time>).

    python tools/nahida_test_archive.py [--dry-run]
"""
from pathlib import Path
from datetime import datetime
import argparse
import json
import re
import shutil
import struct
import subprocess
import sys
import tempfile

sys.path.insert(0, str(Path(__file__).resolve().parent))
import mdx800  # noqa: E402

ROOT = Path(__file__).resolve().parents[1]
BS = '\\'
PACKET = ROOT/'assets/NahidaTest'
PROFILE = ROOT/'test_map/profiles/Nahida'
OLD_HEROES = ('altair', 'frostnova')
# Element system + Nahida: MAIN files whose models / icons TEST needs.
MAIN_SOURCES = [ROOT/'triggers/Systems/DecorDestroy_and_Erza_Debuff.j', ROOT/'test_map/heroes/Nahida.j']
MAIN_EXTRA = ['war3mapImported\\wos_mr_war3_sxxq3.mdx'] + [
    f'ReplaceableTextures\\CommandButtons\\BTNElem_{n}.blp' for n in ('Fire', 'Water', 'Lightning', 'Wape', 'Overload', 'Electrized')] + [
    'ReplaceableTextures\\CommandButtonsDisabled\\DISBTNElem_Water.blp']


def key(name):
    return name.replace('/', BS).casefold()


def run_archive(mode, archive, directory, names, library, lenient=False):
    cmd = ['powershell', '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', str(ROOT/'.vscode/test-map-archive.ps1'),
           '-Mode', mode, '-Map', str(archive), '-Directory', str(directory), '-Library', str(library), '-NamesFile', str(names)]
    if lenient:
        cmd.append('-Lenient')
    subprocess.run(cmd, check=True, stdout=subprocess.DEVNULL)


def model_textures(data):
    try:
        c = mdx800.read_chunks(data)
    except Exception:
        return []
    body = mdx800.chunk(c, b'TEXS')
    if not body:
        return []
    body = body[1]
    return [bytes(body[i+4:i+264]).split(b'\0')[0].decode('latin1') for i in range(0, len(body), 268)]


def keep_text():
    """Text that may reference imports: TEST sources except old heroes + profile objects except old heroes/decor."""
    parts = []
    for path in (ROOT/'_build/test-sources').rglob('*.j'):
        rel = path.relative_to(ROOT/'_build/test-sources').as_posix().casefold()
        if any(h in Path(rel).name for h in OLD_HEROES) and ('heroes' in rel or 'compatibility' in rel):
            continue
        parts.append(path.read_text(encoding='utf-8-sig', errors='replace'))
    altair_ids = set(json.loads((ROOT/'object-data/altair-ids.json').read_text()).values())
    for name in ('abilities', 'units', 'buffs', 'items', 'upgrades'):
        data = json.loads((PROFILE/'object-data'/f'{name}.json').read_text(encoding='utf-8-sig'))
        for identity, obj in data.items():
            text = json.dumps(obj, ensure_ascii=False)
            if identity in altair_ids or any(h in text.casefold() for h in OLD_HEROES) or identity in ('h00G', 'h02N'):
                continue
            parts.append(text)
    text = '\n'.join(parts).replace('\\\\', '\\')
    return text.casefold()


def referenced(name, text, prefixes):
    stem = Path(name.replace(BS, '/')).stem.casefold()
    if stem and stem in text:
        return True
    return any(stem.startswith(p) for p in prefixes)


def plan(stage_names, read, main_dir):
    text = keep_text()
    # dynamic names: "war3mapImported\\Hero_X_Q" + I2S(...)
    prefixes = {m.casefold() for m in re.findall(r'\\([^"\\]+)"\s*\+', text)}
    remove, keep_models = set(), set()
    for name in stage_names:
        k = key(name)
        low = Path(k).name
        hero_asset = any(h in low for h in OLD_HEROES) or k.startswith('land_wos' + BS) or 'acientapparition' in low \
            or k.startswith('abilities' + BS + 'custom' + BS + 'ancientapparition')
        if k.startswith('war3mapimported' + BS) or hero_asset:
            if low.endswith(('.mdx', '.mdl')):
                if not hero_asset and referenced(name, text, prefixes):
                    keep_models.add(name)
                else:
                    remove.add(name)
            elif low.endswith(('.mp3', '.wav', '.flac', '.ogg')):
                if hero_asset or not referenced(name, text, prefixes):
                    remove.add(name)
            elif hero_asset:
                remove.add(name)
    # textures: kept when a kept model or the text uses them
    used_textures = set()
    for name in keep_models:
        for tex in model_textures(read(name)):
            used_textures.add(key(tex))
    for name in stage_names:
        k = key(name)
        if k.startswith('war3mapimported' + BS) and k.endswith(('.blp', '.tga', '.dds')) and name not in remove:
            if k in used_textures or (not any(h in k for h in OLD_HEROES) and referenced(name, text, prefixes)):
                continue
            remove.add(name)
    # additions from MAIN: models / icons the element system and Nahida reference, with their textures
    present = {key(n) for n in stage_names} - {key(n) for n in remove}
    packet = {str(p.relative_to(PACKET/'files' if (PACKET/'files').is_dir() else PACKET)).replace('/', BS): p
              for p in PACKET.rglob('*') if p.is_file() and p.name != 'manifest.json'}
    present |= {key(n) for n in packet}
    main_index = {key(str(p.relative_to(main_dir))): p for p in main_dir.rglob('*') if p.is_file()}
    wanted = list(MAIN_EXTRA)
    for source in MAIN_SOURCES:
        for literal in re.findall(r'"(war3map[Ii]mported\\\\[^"]+?)"', source.read_text(encoding='utf-8-sig')):
            wanted.append(literal.replace('\\\\', '\\'))
    add_main = {}
    for name in wanted:
        k = key(name)
        candidates = [k] + ([k[:-4] + '.mdx'] if k.endswith('.mdl') else [])
        hit = next((c for c in candidates if c in main_index), None)
        if hit is None or hit in present or hit in add_main:
            continue
        add_main[hit] = main_index[hit]
        if hit.endswith('.mdx'):
            for tex in model_textures(main_index[hit].read_bytes()):
                t = key(tex)
                if t in main_index and t not in present:
                    add_main[t] = main_index[t]
    return sorted(remove), packet, add_main


def install(dry_run):
    config = json.loads((ROOT/'.vscode/wos-build.json').read_text('utf-8-sig'))
    if config.get('testHero') != 'Nahida':
        raise SystemExit('Select testHero Nahida first')
    if subprocess.run(['powershell', '-NoProfile', '-Command',
                       "if (Get-Process -Name 'World Editor','WorldEditorTESH' -ErrorAction SilentlyContinue) {exit 1}"]).returncode:
        raise SystemExit('Close World Editor first')
    archive = Path(config['testMapsDir'])/'Nahida.w3x'
    library = (ROOT/config['jassHelper']).parent/'sfmpq.dll'
    main_dir = Path(config['mainMap'])
    (ROOT/'_build').mkdir(exist_ok=True)
    with tempfile.TemporaryDirectory(prefix='nahida-archive-', dir=ROOT/'_build') as tmp:
        stage = Path(tmp)
        (stage/'n.json').write_text(json.dumps(['(listfile)', 'war3map.imp']), encoding='utf8')
        run_archive('Extract', archive, stage, stage/'n.json', library)
        listed = [l.strip() for l in (stage/'(listfile)').read_text('utf8', 'replace').splitlines() if l.strip()]
        full = stage/'full'
        names = sorted({n for n in listed + ['war3map.imp', 'war3map.w3r', 'war3map.w3i', 'war3map.j']
                        if n.casefold() not in ('(listfile)', '(attributes)', '(signature)')})
        (stage/'full.json').write_text(json.dumps(names, ensure_ascii=False), encoding='utf8')
        run_archive('Extract', archive, full, stage/'full.json', library, lenient=True)
        files = {n: full/n.replace(BS, '/') for n in names if (full/n.replace(BS, '/')).is_file()}
        remove, packet, add_main = plan(list(files), lambda n: files[n].read_bytes(), main_dir)
        size = lambda ps: sum(p.stat().st_size for p in ps) / 1048576
        print(f'archive {len(files)} files; remove {len(remove)} ({size([files[n] for n in remove]):.1f} MB); '
              f'add NahidaTest {len(packet)} ({size(packet.values()):.1f} MB); add from MAIN {len(add_main)} '
              f'({size(add_main.values()):.1f} MB)')
        (ROOT/'_build/nahida-archive-plan.json').write_text(json.dumps(
            {'remove': remove, 'add_packet': sorted(packet), 'add_main': sorted(add_main)}, ensure_ascii=False, indent=1), 'utf8')
        if dry_run:
            return
        backup = ROOT/'backups/test-maps/Nahida'/datetime.now().strftime('%Y%m%d-%H%M%S-assets')
        backup.mkdir(parents=True)
        shutil.copy2(archive, backup/archive.name)
        for n in remove:
            files[n].unlink()
            del files[n]
        added = []
        for name, src in list(packet.items()) + [(n, p) for n, p in add_main.items()]:
            # keep the MAIN spelling of the path (case) for MAIN files
            if src.is_relative_to(main_dir):
                name = str(src.relative_to(main_dir)).replace('/', BS)
            target = full/name.replace(BS, '/')
            target.parent.mkdir(parents=True, exist_ok=True)
            shutil.copy2(src, target)
            files[name] = target
            added.append(name)
        # war3map.imp: drop removed entries, append new ones (flag 13 = full path)
        imp = (full/'war3map.imp').read_bytes()
        version, count = struct.unpack_from('<II', imp)
        offset, entries = 8, []
        for _ in range(count):
            end = imp.index(0, offset+1)
            flag, entry = imp[offset], imp[offset+1:end].decode('utf8')
            full_name = entry if flag not in (5, 8) else 'war3mapImported' + BS + entry
            entries.append((flag, entry, full_name))
            offset = end+1
        removed = {key(n) for n in remove}
        entries = [e for e in entries if key(e[2]) not in removed]
        known = {key(e[2]) for e in entries}
        for name in added:
            if key(name) not in known:
                entries.append((13, name, name))
                known.add(key(name))
        (full/'war3map.imp').write_bytes(struct.pack('<II', version, len(entries)) +
                                         b''.join(bytes([f]) + e.encode('utf8') + b'\0' for f, e, _ in entries))
        packed = sorted(p.relative_to(full).as_posix() for p in full.rglob('*') if p.is_file())
        (stage/'pack.json').write_text(json.dumps(packed, ensure_ascii=False), encoding='utf8')
        output = stage/'Nahida.packed.w3x'
        run_archive('Pack', output, full, stage/'pack.json', library)
        shutil.copy2(output, archive)
        print(f'Nahida.w3x rebuilt: {len(packed)} files, {archive.stat().st_size/1048576:.1f} MB; backup {backup}')


if __name__ == '__main__':
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument('--dry-run', action='store_true')
    install(ap.parse_args().dry_run)

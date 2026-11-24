"""Rebuild the imports of the TEST archive Heroes/Ricardo.w3x (2026-11-23).

The archive started as a copy of Nahida.w3x (itself a copy of Altair.w3x). Same procedure as nahida_test_archive.py:
  * removes the Altair/Frostnova/Nahida assets (icons, portraits, voices, effects) and every other war3mapImported
    asset that nothing in the Ricardo TEST build references (compiled TEST sources except the old heroes +
    profile objects except the old heroes' objects); textures of kept models are kept;
  * adds assets/RicardoTest (model, icons, voices, soundtrack) and, from the MAIN folder map, the effect models
    (+ their custom textures) that test_map/heroes/Ricardo.j names;
  * rewrites war3map.imp and (listfile), repacks the archive (backup in backups/test-maps/Ricardo/<time>).

    python tools/build_ricardo_sounds.py && python tools/build_ricardo_assets.py   (assets first)
    python tools/ricardo_test_archive.py [--dry-run]
"""
from pathlib import Path
from datetime import datetime
import argparse
import json
import shutil
import struct
import subprocess
import sys
import tempfile

sys.path.insert(0, str(Path(__file__).resolve().parent))
import nahida_test_archive as base  # noqa: E402

ROOT = Path(__file__).resolve().parents[1]
BS = '\\'
base.PACKET = ROOT/'assets/RicardoTest'
base.PROFILE = ROOT/'test_map/profiles/Ricardo'
base.OLD_HEROES = ('altair', 'frostnova', 'nahida')
base.MAIN_SOURCES = [ROOT/'test_map/heroes/Ricardo.j']
base.MAIN_EXTRA = []
OLD_IDS = ('altair-ids.json', 'frostnova-ids.json', 'nahida-ids.json')


def keep_text():
    """Text that may reference imports: TEST sources except old heroes + profile objects except old heroes."""
    parts = []
    for path in (ROOT/'_build/test-sources').rglob('*.j'):
        rel = path.relative_to(ROOT/'_build/test-sources').as_posix().casefold()
        if any(h in Path(rel).name for h in base.OLD_HEROES) and ('heroes' in rel or 'compatibility' in rel):
            continue
        parts.append(path.read_text(encoding='utf-8-sig', errors='replace'))
    old_ids = set()
    for name in OLD_IDS:
        data = json.loads((ROOT/'object-data'/name).read_text(encoding='utf-8-sig'))
        old_ids |= {v for v in data.values() if isinstance(v, str)}
    for name in ('abilities', 'units', 'buffs', 'items', 'upgrades'):
        data = json.loads((base.PROFILE/'object-data'/f'{name}.json').read_text(encoding='utf-8-sig'))
        for identity, obj in data.items():
            text = json.dumps(obj, ensure_ascii=False)
            if identity in old_ids or any(h in text.casefold() for h in base.OLD_HEROES) or identity in ('h00G', 'h02N'):
                continue
            parts.append(text)
    return '\n'.join(parts).replace('\\\\', '\\').casefold()


base.keep_text = keep_text


def install(dry_run):
    config = json.loads((ROOT/'.vscode/wos-build.json').read_text('utf-8-sig'))
    if config.get('testHero') != 'Ricardo':
        raise SystemExit('Select testHero Ricardo first')
    if subprocess.run(['powershell', '-NoProfile', '-Command',
                       "if (Get-Process -Name 'World Editor','WorldEditorTESH' -ErrorAction SilentlyContinue) {exit 1}"]).returncode:
        raise SystemExit('Close World Editor first')
    archive = Path(config['testMapsDir'])/'Ricardo.w3x'
    library = (ROOT/config['jassHelper']).parent/'sfmpq.dll'
    main_dir = Path(config['mainMap'])
    (ROOT/'_build').mkdir(exist_ok=True)
    with tempfile.TemporaryDirectory(prefix='ricardo-archive-', dir=ROOT/'_build') as tmp:
        stage = Path(tmp)
        (stage/'n.json').write_text(json.dumps(['(listfile)', 'war3map.imp']), encoding='utf8')
        base.run_archive('Extract', archive, stage, stage/'n.json', library)
        listed = [l.strip() for l in (stage/'(listfile)').read_text('utf8', 'replace').splitlines() if l.strip()]
        full = stage/'full'
        names = sorted({n for n in listed + ['war3map.imp', 'war3map.w3r', 'war3map.w3i', 'war3map.j']
                        if n.casefold() not in ('(listfile)', '(attributes)', '(signature)')})
        (stage/'full.json').write_text(json.dumps(names, ensure_ascii=False), encoding='utf8')
        base.run_archive('Extract', archive, full, stage/'full.json', library, lenient=True)
        files = {n: full/n.replace(BS, '/') for n in names if (full/n.replace(BS, '/')).is_file()}
        remove, packet, add_main = base.plan(list(files), lambda n: files[n].read_bytes(), main_dir)
        size = lambda ps: sum(p.stat().st_size for p in ps) / 1048576
        print(f'archive {len(files)} files; remove {len(remove)} ({size([files[n] for n in remove]):.1f} MB); '
              f'add RicardoTest {len(packet)} ({size(packet.values()):.1f} MB); add from MAIN {len(add_main)} '
              f'({size(add_main.values()):.1f} MB)')
        (ROOT/'_build/ricardo-archive-plan.json').write_text(json.dumps(
            {'remove': remove, 'add_packet': sorted(packet), 'add_main': sorted(add_main)}, ensure_ascii=False, indent=1), 'utf8')
        if dry_run:
            return
        backup = ROOT/'backups/test-maps/Ricardo'/datetime.now().strftime('%Y%m%d-%H%M%S-assets')
        backup.mkdir(parents=True)
        shutil.copy2(archive, backup/archive.name)
        for n in remove:
            files[n].unlink()
            del files[n]
        added = []
        for name, src in list(packet.items()) + [(n, p) for n, p in add_main.items()]:
            if src.is_relative_to(main_dir):
                name = str(src.relative_to(main_dir)).replace('/', BS)
            target = full/name.replace(BS, '/')
            target.parent.mkdir(parents=True, exist_ok=True)
            shutil.copy2(src, target)
            files[name] = target
            added.append(name)
        imp = (full/'war3map.imp').read_bytes()
        version, count = struct.unpack_from('<II', imp)
        offset, entries = 8, []
        for _ in range(count):
            end = imp.index(0, offset+1)
            flag, entry = imp[offset], imp[offset+1:end].decode('utf8')
            full_name = entry if flag not in (5, 8) else 'war3mapImported' + BS + entry
            entries.append((flag, entry, full_name))
            offset = end+1
        removed = {base.key(n) for n in remove}
        entries = [e for e in entries if base.key(e[2]) not in removed]
        known = {base.key(e[2]) for e in entries}
        for name in added:
            if base.key(name) not in known:
                entries.append((13, name, name))
                known.add(base.key(name))
        (full/'war3map.imp').write_bytes(struct.pack('<II', version, len(entries)) +
                                         b''.join(bytes([f]) + e.encode('utf8') + b'\0' for f, e, _ in entries))
        packed = sorted(p.relative_to(full).as_posix() for p in full.rglob('*') if p.is_file())
        (stage/'pack.json').write_text(json.dumps(packed, ensure_ascii=False), encoding='utf8')
        output = stage/'Ricardo.packed.w3x'
        base.run_archive('Pack', output, full, stage/'pack.json', library)
        shutil.copy2(output, archive)
        print(f'Ricardo.w3x rebuilt: {len(packed)} files, {archive.stat().st_size/1048576:.1f} MB; backup {backup}')


if __name__ == '__main__':
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument('--dry-run', action='store_true')
    install(ap.parse_args().dry_run)

"""Rebuild the imports of the TEST archive Heroes/Chen.w3x (2026-12-06).

The archive started as a copy of Ricardo.w3x (itself Nahida <- Altair). Same procedure as ricardo_test_archive.py:
  * removes the Altair/Frostnova/Nahida/Ricardo assets (icons, portraits, voices, effects) and every other
    war3mapImported asset that nothing in the Ch'en TEST build references (compiled TEST sources except the old
    heroes + profile objects except the old heroes' objects); textures of kept models are kept;
  * adds assets/ChenTest (model, portrait, icons, voices, effects) and, from the MAIN folder map, the effect models
    (+ their custom textures) and the sounds that test_map/heroes/Chen.j names. MakeSound literals have no extension
    ("war3mapImported\\Hero_Kirito_Q2"), so they are looked up as .mp3 / .wav (MAIN_EXTRA);
  * rewrites war3map.imp and (listfile), repacks the archive (backup in backups/test-maps/Chen/<time>).

Needs the staged TEST sources of the Chen profile (_build/test-sources): run the TEST preparation first
(.vscode/build-run-w3-map.ps1 -Target Test -PrepareOnly) with testHero = Chen.

    python tools/build_chen_sounds.py && python tools/build_chen_assets.py   (assets first)
    python tools/chen_test_archive.py [--dry-run]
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
import ricardo_test_archive as ricardo  # noqa: E402  (configures nahida_test_archive for the shared helpers)

base = ricardo.base
ROOT = ricardo.ROOT
BS = ricardo.BS
HERO_FILE = ROOT/'test_map/heroes/Chen.j'
base.PACKET = ROOT/'assets/ChenTest'
base.PROFILE = ROOT/'test_map/profiles/Chen'
base.OLD_HEROES = ('altair', 'frostnova', 'nahida', 'ricardo')
base.MAIN_SOURCES = [HERO_FILE]
ricardo.OLD_IDS = ('altair-ids.json', 'frostnova-ids.json', 'nahida-ids.json', 'ricardo-ids.json')
ricardo.RENAMED_OLD = set()


def sound_extra(main_dir):
    """MakeSound("war3mapImported\\X") from Chen.j -> the X.mp3 / X.wav of the MAIN folder map (not the packet)."""
    names = []
    packet = {p.name.casefold() for p in base.PACKET.rglob('*') if p.is_file()}
    for literal in re.findall(r'MakeSound\("(war3map[Ii]mported\\\\[^"]+)"\)', HERO_FILE.read_text(encoding='utf-8-sig')):
        stem = literal.replace('\\\\', '\\')
        for ext in ('.mp3', '.wav'):
            if (stem.split(BS)[-1] + ext).casefold() in packet:
                break
            if (main_dir/(stem.replace(BS, '/') + ext)).is_file():
                names.append(stem + ext)
                break
        else:
            if not any((stem.split(BS)[-1] + ext).casefold() in packet for ext in ('.mp3', '.wav')):
                print(f'WARNING: sound not found in MAIN or packet: {stem}')
    return sorted(set(names))


def install(dry_run):
    config = json.loads((ROOT/'.vscode/wos-build.json').read_text('utf-8-sig'))
    if config.get('testHero') != 'Chen':
        raise SystemExit('Select testHero Chen first')
    if not (ROOT/'_build/test-sources/TEST_Compatibility/heroes/Chen.j').is_file():
        raise SystemExit('Stage the Chen TEST sources first: .vscode/build-run-w3-map.ps1 -Target Test -PrepareOnly')
    if subprocess.run(['powershell', '-NoProfile', '-Command',
                       "if (Get-Process -Name 'World Editor','WorldEditorTESH' -ErrorAction SilentlyContinue) {exit 1}"]).returncode:
        raise SystemExit('Close World Editor first')
    archive = Path(config['testMapsDir'])/'Chen.w3x'
    library = (ROOT/config['jassHelper']).parent/'sfmpq.dll'
    main_dir = Path(config['mainMap'])
    base.MAIN_EXTRA = sound_extra(main_dir)
    (ROOT/'_build').mkdir(exist_ok=True)
    with tempfile.TemporaryDirectory(prefix='chen-archive-', dir=ROOT/'_build') as tmp:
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
        ricardo.archive_text(files)
        remove, packet, add_main = base.plan(list(files), lambda n: files[n].read_bytes(), main_dir)
        extra = ricardo.root_unused(list(files), lambda n: files[n].read_bytes(), remove, packet)
        print(f'root/Textures textures unused: {len(extra)}')
        remove = sorted(set(remove) | set(extra))
        size = lambda ps: sum(p.stat().st_size for p in ps) / 1048576
        print(f'archive {len(files)} files; remove {len(remove)} ({size([files[n] for n in remove]):.1f} MB); '
              f'add ChenTest {len(packet)} ({size(packet.values()):.1f} MB); add from MAIN {len(add_main)} '
              f'({size(add_main.values()):.1f} MB)')
        (ROOT/'_build/chen-archive-plan.json').write_text(json.dumps(
            {'remove': remove, 'add_packet': sorted(packet), 'add_main': sorted(add_main)}, ensure_ascii=False, indent=1), 'utf8')
        if dry_run:
            return
        backup = ROOT/'backups/test-maps/Chen'/datetime.now().strftime('%Y%m%d-%H%M%S-assets')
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
        output = stage/'Chen.packed.w3x'
        base.run_archive('Pack', output, full, stage/'pack.json', library)
        shutil.copy2(output, archive)
        print(f'Chen.w3x rebuilt: {len(packed)} files, {archive.stat().st_size/1048576:.1f} MB; backup {backup}')


if __name__ == '__main__':
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument('--dry-run', action='store_true')
    install(ap.parse_args().dry_run)

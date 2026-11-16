"""Report imported files of the folder MAIN map that nothing references. DRY RUN: never deletes.

Lessons from the 2026-11-06 "unused assets" cleanup (backups/unused-assets_2026-11-06):
  * Splats/LightningData.slk references lightning textures by BARE NAME, often WITHOUT an extension
    (K"wos_LightningYellow2"): the cleanup deleted all 7 of them (restored in assets/Lightning, 2026-11-12).
    -> every *.slk / *.txt in the map is read, and matching is also done by file stem.
  * Files that override stock game paths have no references at all (ReplaceableTextures\\Cliff\\Cliff1.blp,
    TerrainArt\\*, UI\\..., Splats\\...): they are never reported (PROTECTED_TOP / PROTECTED_PREFIXES).
  * Code uses .mdl while the file is .mdx; .tga and .blp of the same stem are treated as one asset.

Reference sources (all case-insensitive):
  - project code and objects: triggers/**/*.j, object-data/*.json, assets/**/*.fdf|*.toc
  - the map: war3map.* binaries/text (j, wts, w3i, w3s, w3u/w3a/... skin files), *.txt, *.slk, *.fdf, *.toc
  - every model inside the map (.mdx/.mdl): texture and model paths stored in the file

    python tools/find_unused_assets.py [--map <folder map>] [--out _build/unused-assets-report.txt]
"""
from pathlib import Path
import argparse
import json
import re

ROOT = Path(__file__).resolve().parents[1]
ASSET_EXT = ('.blp', '.tga', '.dds', '.mdx', '.mdl', '.mp3', '.wav', '.flac', '.ogg')
TEXT_EXT = ('.j', '.json', '.txt', '.slk', '.fdf', '.toc', '.wts', '.ini')
# Folders whose files override stock game files by path: never "unused".
PROTECTED_TOP = {'replaceabletextures', 'terrainart', 'splats', 'ui', 'textures', 'units', 'abilities',
                 'buildings', 'doodads', 'environment', 'objects', 'sound', 'sharedmodels', 'fonts', '_locales'}
# Inside a protected top folder these are still our own imports and may be reported.
OWN_PREFIXES = ('replaceabletextures\\commandbuttons\\btnitem_', 'replaceabletextures\\commandbuttonsdisabled\\disbtnitem_',
                'replaceabletextures\\wosminimap\\', 'replaceabletextures\\wosgold\\', 'ui\\wos\\')
PATH_RE = re.compile(rb'[A-Za-z0-9_\\/ .()\-\[\]#&+,!~]{2,259}\.(?:blp|tga|dds|mdx|mdl|mp3|wav|flac|ogg)', re.I)
SLK_VALUE_RE = re.compile(rb'K"([^"\r\n]{2,259})"')


def norm(path):
    return path.replace('/', '\\').strip().strip('"').lower()


def stem(path):
    name = norm(path).rsplit('\\', 1)[-1]
    return name.rsplit('.', 1)[0] if '.' in name else name


def scan_bytes(data, refs, stems, slk=False):
    for match in PATH_RE.finditer(data):
        text = match.group(0).decode('latin-1')
        refs.add(norm(text))
        stems.add(stem(text))
    if slk:  # bare names without extension (LightningData.slk texture column)
        for match in SLK_VALUE_RE.finditer(data):
            stems.add(stem(match.group(1).decode('latin-1')))


def main_map():
    config = json.loads((ROOT / '.vscode/wos-build.json').read_text(encoding='utf-8-sig'))
    return Path(config['mainMap'])


def collect(map_dir):
    refs, stems = set(), set()
    project = [p for p in (ROOT / 'triggers').rglob('*.j')]
    project += list((ROOT / 'object-data').glob('*.json'))
    project += [p for p in (ROOT / 'assets').rglob('*') if p.suffix.lower() in ('.fdf', '.toc')]
    for path in project:
        scan_bytes(path.read_bytes(), refs, stems)
    assets = []
    for path in map_dir.rglob('*'):
        if not path.is_file():
            continue
        suffix = path.suffix.lower()
        relative = norm(str(path.relative_to(map_dir)))
        if path.parent == map_dir and path.name.lower().startswith('war3map'):
            scan_bytes(path.read_bytes(), refs, stems, slk=False)
        elif suffix in TEXT_EXT:
            scan_bytes(path.read_bytes(), refs, stems, slk=suffix == '.slk')
        if suffix in ('.mdx', '.mdl'):
            scan_bytes(path.read_bytes(), refs, stems)
        if suffix in ASSET_EXT:
            assets.append((relative, path))
    return refs, stems, assets


def is_protected(relative):
    top = relative.split('\\', 1)[0]
    if '\\' not in relative and relative.startswith('war3map'):
        return True  # war3mapMap.blp, war3mapPreview.tga: read by the game by name
    if top == 'war3mapimported' or relative.startswith(OWN_PREFIXES):
        return False
    return top in PROTECTED_TOP


def is_referenced(relative, refs, stems):
    candidates = {relative}
    if relative.startswith('war3mapimported\\'):
        candidates.add(relative[len('war3mapimported\\'):])
    for c in list(candidates):
        base = c.rsplit('.', 1)[0]
        candidates.update(base + ext for ext in ('.mdx', '.mdl', '.blp', '.tga', '.dds'))
    return bool(candidates & refs) or stem(relative) in stems


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument('--map', type=Path, default=None)
    parser.add_argument('--out', type=Path, default=ROOT / '_build/unused-assets-report.txt')
    args = parser.parse_args()
    map_dir = args.map or main_map()
    refs, stems, assets = collect(map_dir)
    unused, protected = [], 0
    for relative, path in sorted(assets):
        if is_protected(relative):
            protected += 1
        elif not is_referenced(relative, refs, stems):
            unused.append((relative, path.stat().st_size))
    args.out.parent.mkdir(parents=True, exist_ok=True)
    total = sum(size for _, size in unused)
    lines = [f'# {len(unused)} unreferenced of {len(assets)} assets ({total / 1048576:.1f} MB); '
             f'{protected} protected game-path overrides skipped. Review by hand before deleting anything.']
    lines += [f'{size:>10}  {relative}' for relative, size in unused]
    args.out.write_text('\n'.join(lines) + '\n', encoding='utf-8')
    print(lines[0])
    print(f'report: {args.out}')


if __name__ == '__main__':
    main()

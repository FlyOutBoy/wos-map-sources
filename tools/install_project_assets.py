"""Copy prebuilt project assets into a folder map and register them in war3map.imp.

Covers files that are generated once and kept in the project:
  assets/ReplaceableTextures/**      item icons (tools/build_item_icons.py)
  assets/effects/war3mapImported/**  Kusanagi copies and the repaired Ashen Crossfire model
  assets/FrostnovaRelease/files/war3mapImported/**  reviewed Frostnova models/textures/audio
  assets/RicardoMain/**              Ricardo models, effects, portraits, icons and audio from the saved TEST
  assets/Lightning/**                 LightningData.slk and its seven custom textures
  assets/ChristmasUI/files/**        switchable winter UI (-ui1/-ui2): UI/WOS/Theme/*, trade-*.blp (BLP1 JPEG q80).
  assets/{Winter,Summer}Terrain/{TerrainArt,ReplaceableTextures/Cliff}/**  ground tiles + grass cliff;
      season chosen by assets/terrain_season.txt (winter | summer). Winter set: tools/build_winter_terrain.py.
  assets/Christmas/files/**        archived seasonal landscape and UI resources.
  assets/WinterDecor/{land_wos,war3mapImported}/**  04.12 winter trees/plants + textures taken from _retail_
  assets/Snowball/**                 snowball item models, burst, icons (tools/build_snowball_assets.py)
  assets/ricardo_aim/war3mapImported/**  Ricardo T2 aim (tools/build_ricardo_aim.py)
  assets/Cosmetics/war3mapImported/**  hat, previews, achievement bars, train warning (tools/build_cosmetics_assets.py)
  assets/optimized/{war3mapImported,land_wos}/**  particle-reduced copies of map models (2026-10-24);
      kept here because a World Editor re-save rewrites war3mapImported with older copies
Idempotent: identical files are skipped, registered imports are not duplicated.
Called by .vscode/build-run-w3-map.ps1 (MAIN) before packing.

    python tools/install_project_assets.py --map <folder map .w3x>
"""
from pathlib import Path
import argparse
import shutil
import struct
from datetime import datetime

ROOT = Path(__file__).resolve().parents[1]
# Terrain season switch (04.12): assets/terrain_season.txt = winter | summer.
# winter -> assets/WinterTerrain (tools/build_winter_terrain.py), summer -> assets/SummerTerrain (original textures).
_SEASON_FILE = ROOT / 'assets/terrain_season.txt'
TERRAIN_SEASON = _SEASON_FILE.read_text(encoding='utf-8').strip().lower() if _SEASON_FILE.exists() else 'winter'
if TERRAIN_SEASON not in ('winter', 'summer'):
    raise ValueError(f'{_SEASON_FILE}: expected winter or summer, got {TERRAIN_SEASON!r}')
TERRAIN_DIR = ROOT / ('assets/WinterTerrain' if TERRAIN_SEASON == 'winter' else 'assets/SummerTerrain')
SOURCES = [
    (ROOT / 'assets', 'ReplaceableTextures'),
    (ROOT / 'assets/effects', 'war3mapImported'),
    (ROOT / 'assets/FrostnovaRelease/files', 'war3mapImported'),
    (ROOT / 'assets/RicardoMain', 'ReplaceableTextures'),
    (ROOT / 'assets/RicardoMain', 'war3mapImported'),
    (ROOT / 'assets/optimized', 'war3mapImported'),
    (ROOT / 'assets/optimized', 'land_wos'),
    # Stock cooldown sprite shrunk x0.88 to the HUD icon size (resize_frostnova_te_model.resized);
    # overrides the game path for command and item buttons alike.
    (ROOT / 'assets/CooldownModel', 'UI'),
    (ROOT / 'assets/Lightning', 'Splats'),
    (ROOT / 'assets/Lightning', 'war3mapImported'),
    # 04.12: winter trees/plants placed in WE (were only in _retail_), snowball item, Ricardo T2 aim (Death 0.4 s).
    (ROOT / 'assets/WinterDecor', 'land_wos'),
    (ROOT / 'assets/WinterDecor', 'war3mapImported'),
    # Ground tiles + grass cliff (Cliff1 overrides the stock path), see TERRAIN_SEASON.
    (TERRAIN_DIR, 'TerrainArt'),
    (TERRAIN_DIR, 'ReplaceableTextures'),   # + WOSMinimap/Area_*.blp (tools/build_minimap_areas.py --season winter)
    (TERRAIN_DIR, 'war3mapImported'),       # war3mapMapTrue.blp: whole-map minimap picture (area 0)
    (ROOT / 'assets/Snowball', 'war3mapImported'),
    (ROOT / 'assets/Snowball', 'ReplaceableTextures'),
    (ROOT / 'assets/ricardo_aim', 'war3mapImported'),
    # 09.12e: New Year Hat, STYLES previews, achievement bars, train warning (tools/build_cosmetics_assets.py).
    (ROOT / 'assets/Cosmetics', 'war3mapImported'),
]


def collect():
    # Later sources override earlier ones for the same Warcraft import path.
    files = {}
    for base, folder in SOURCES:
        root = base / folder
        if root.is_dir():
            for path in sorted(root.rglob('*')):
                if path.is_file() and path.suffix.lower() in ('.blp', '.mdx', '.mdl', '.tga', '.mp3', '.slk'):
                    relative = path.relative_to(base).as_posix()
                    files[relative.casefold()] = (path, relative)
    christmas = ROOT / 'assets/ChristmasUI/files'
    for path in sorted(christmas.rglob('*')):
        if path.is_file() and path.suffix.lower() in ('.blp', '.dds', '.mdx', '.tga'):
            relative = path.relative_to(christmas).as_posix()
            files[relative.casefold()] = (path, relative)
    return list(files.values())


def install(map_dir):
    imp = map_dir / 'war3map.imp'
    original = imp.read_bytes()
    version, count = struct.unpack_from('<II', original)
    offset, registered = 8, set()
    for _ in range(count):
        end = original.index(0, offset + 1)
        name = original[offset + 1:end].decode('utf-8')
        if original[offset] in (5, 8):
            name = 'war3mapImported\\' + name
        registered.add(name.replace('\\', '/').casefold())
        offset = end + 1
    if version not in (1, 2) or offset != len(original):
        raise ValueError('Invalid war3map.imp; project asset installation stopped')
    files = collect()
    changed = [(src, rel) for src, rel in files
               if not (map_dir / rel).exists() or (map_dir / rel).read_bytes() != src.read_bytes()]
    additions = [rel for _, rel in files
                 if rel.casefold() not in registered and rel.casefold() != 'war3mapmap.blp']
    if not changed and not additions:
        print(f'Project assets already match the map ({len(files)} files)')
        return
    backup = ROOT / 'backups/project-assets' / datetime.now().strftime('%Y%m%d-%H%M%S-%f')
    backup.mkdir(parents=True)
    shutil.copy2(imp, backup / imp.name)
    for src, rel in changed:
        destination = map_dir / rel
        if destination.exists():
            saved = backup / rel
            saved.parent.mkdir(parents=True, exist_ok=True)
            shutil.copy2(destination, saved)
        destination.parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(src, destination)
    if additions:
        imp.write_bytes(struct.pack('<II', version, count + len(additions)) + original[8:] +
                        b''.join(b'\x0d' + rel.replace('/', '\\').encode('utf-8') + b'\0' for rel in additions))
    print(f'Project assets: {len(changed)} copied, {len(additions)} new imports; backup: {backup}')


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--map', required=True, type=Path)
    install(parser.parse_args().map.resolve())

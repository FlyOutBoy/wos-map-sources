"""Stage Altair's MAIN release assets (packet for install_frostnova_release_assets.py --packet).

Only what the hero really uses is staged:
  * models referenced by live code in test_map/heroes/Altair.j and by Altair objects (unit, buffs),
    except models MAIN already has under the same name (MAIN's copy is what the game loads anyway);
  * the textures those models reference, with the wos_ prefix (paths remapped inside the models);
  * wos_Altair_Portrait.mdx (copy of the hero model) - the hero texture is renamed wos_Altair_body.blp
    and shared by the model and the portrait;
  * BTN/DISBTN icons of the Altair objects and the Hero_Altair_*.mp3 voice lines.
Textures: the hero textures keep their size; every other texture is reduced so its short side is
at most 256 and its long side at most 512 (256x256, 256x512 ...). JPEG BLP is decoded and re-encoded
like Photoshop "save for web" (quality WEB_QUALITY, mips w>>lv; kept only when smaller); paletted BLP
goes through the user's FULL_AUTO converter; non-power-of-two BLP is left untouched (they broke before);
TGA losslessly. Models get the particle budget
of tune_model (prepare_frostnova_release_assets). Nothing is written to maps.

    python tools/prepare_altair_release_assets.py --test <extracted TEST archive> [--main <MAIN folder>]
"""
from pathlib import Path
import argparse
import io
import json
import re
import shutil
import struct
import subprocess

from prepare_frostnova_release_assets import digest, textures, tune_model
from build_kusanagi_effects import blp_decode, blp_encode

ROOT = Path(__file__).resolve().parents[1]
BS = '\\'
HERO_MODEL = 'war3mapImported' + BS + 'wos_Altair.mdx'
PORTRAIT = 'war3mapImported' + BS + 'wos_Altair_Portrait.mdx'
HERO_TEXTURES = {  # hero texture -> release name (kept at full size)
    'wos_altair_a.blp': 'wos_Altair_body.blp',
    'wos_altair_b.blp': 'wos_altair_b.blp',
}
BUILTIN_PREFIXES = ('textures' + BS, 'abilities' + BS, 'replaceabletextures' + BS, 'ui' + BS, 'units' + BS,
                    'doodads' + BS, 'environment' + BS, 'objects' + BS, 'buildings' + BS, 'sharedmodels' + BS)
OTHER_SHORT, OTHER_LONG, OTHER_BYTES = 256, 512, 102400
WEB_QUALITY = 65


def power_of_two(value):
    return value > 0 and value & (value - 1) == 0


def web_blp(data, factor):
    """JPEG BLP1 -> resized by factor, re-encoded at WEB_QUALITY; None when not a POT JPEG BLP."""
    from PIL import Image
    if data[:4] != b'BLP1' or struct.unpack_from('<I', data, 4)[0] != 0:
        return None
    width, height = struct.unpack_from('<2I', data, 12)
    if not (power_of_two(width) and power_of_two(height)):
        return None
    image, alpha_bits = blp_decode(data)
    if factor < 1:
        image = image.resize((max(1, round(width*factor)), max(1, round(height*factor))), Image.Resampling.LANCZOS)
    result = blp_encode(image, alpha_bits=alpha_bits, quality=WEB_QUALITY)
    return result if factor < 1 or len(result) < len(data) else data


def key(name):
    return name.replace('/', BS).casefold()


def index(folder):
    return {key(str(p.relative_to(folder))): p for p in folder.rglob('*') if p.is_file()}


def used_models(hero, objects, ids):
    names = set()
    for line in hero.read_text(encoding='utf-8').split('\n'):
        if line.strip().startswith('//'):
            continue
        for match in re.findall(r'"([^"\n]+\.(?:mdx|mdl))"', line, re.I):
            names.add(match.replace(BS + BS, BS))
    for category in ('abilities', 'units', 'buffs'):
        data = json.loads((objects/(category+'.json')).read_text(encoding='utf-8'))
        for identity, fields in data.items():
            if identity in ids:
                for value in fields.values():
                    if isinstance(value, str) and re.search(r'\.(mdx|mdl)$', value, re.I):
                        names.add(value)
    return sorted(names)


def prepare(args):
    ids = set(json.loads((ROOT/'object-data/altair-ids.json').read_text()).values())
    sources = [index(args.test), index(ROOT/'assets/AltairTest')]
    main = index(args.main)
    output = args.output/'files'
    if output.exists():
        shutil.rmtree(output)
    output.mkdir(parents=True)
    report = dict(models=[], textures=[], reused_main=[], skipped_main_models=[], builtin=[], imports=[])

    def locate(name):
        alternatives = [key(name)]
        if alternatives[0].endswith('.mdl'):
            alternatives.append(alternatives[0][:-4]+'.mdx')
        for lookup in sources:
            for alternative in alternatives:
                if alternative in lookup:
                    return lookup[alternative]
        return None

    def in_main(name):
        k = key(name)
        return k in main or (k.endswith('.mdl') and k[:-4]+'.mdx' in main)

    def put(name, data):
        destination = output/Path(name.replace(BS, '/'))
        destination.parent.mkdir(parents=True, exist_ok=True)
        if destination.exists() and destination.read_bytes() != data:
            raise ValueError('Packet collision: '+name)
        destination.write_bytes(data)

    converter = args.converter.read_text('utf-8-sig')
    match = re.search(r"\$converter\w*\s*=\s*@'\r?\n(.*?)\r?\n'@", converter, re.S)
    java = Path(re.search(r"\$fixedJava\s*=\s*'([^']+)'", converter)[1])
    js = args.output/'blp-converter.js'
    js.write_text(match[1], encoding='utf8')
    classpath = str(java.parent.parent/'lib/*')

    def shrink_blp(path, data, width, height, factor, budget):
        temporary = args.output/(path.name+'.converted.blp')
        subprocess.run([str(java), '-Dwos.input='+str(path.resolve()), '-Dwos.output='+str(temporary.resolve()),
                        '-Dwos.width='+str(max(1, round(width*factor))), '-Dwos.height='+str(max(1, round(height*factor))),
                        '-Dwos.maxbytes='+str(budget), '--class-path', classpath, 'org.openjdk.nashorn.tools.Shell',
                        str(js.resolve())], check=True, capture_output=True, creationflags=0x08000000)
        result = temporary.read_bytes()
        temporary.unlink()
        return result if factor < 1 or len(result) < len(data) else data

    mapping = {}

    def texture(name):
        if key(name) in mapping:
            return mapping[key(name)]
        base = name.replace('/', BS).split(BS)[-1]
        hero_name = HERO_TEXTURES.get(base.casefold())
        release = hero_name or (base if base.lower().startswith('wos_') else 'wos_'+base)
        target = 'war3mapImported' + BS + release
        path = locate(name)
        if path is None:
            if key(name).startswith(BUILTIN_PREFIXES) or key(target) in main:
                result = name if key(name).startswith(BUILTIN_PREFIXES) and key(target) not in main else target
                report['builtin' if result == name else 'reused_main'].append(result)
                mapping[key(name)] = result
                return result
            raise ValueError('Missing texture: '+name)
        data = path.read_bytes()
        if hero_name is None and key(target) in main:
            # Same texture already shipped by MAIN (often already optimized): reuse it.
            report['reused_main'].append(target)
            mapping[key(name)] = target
            return target
        before = len(data)
        if path.suffix.lower() == '.blp' and hero_name is None:
            width, height = struct.unpack_from('<2I', data, 12)
            factor = min(1.0, OTHER_SHORT/min(width, height), OTHER_LONG/max(width, height))
            web = web_blp(data, factor)
            if web is not None:
                data = web
            elif struct.unpack_from('<I', data, 4)[0] != 0 and (factor < 1 or len(data) > OTHER_BYTES):
                data = shrink_blp(path, data, width, height, factor, OTHER_BYTES)
        elif path.suffix.lower() == '.tga':
            from PIL import Image
            image = Image.open(io.BytesIO(data))
            factor = 1.0 if hero_name else min(1.0, OTHER_SHORT/min(image.size), OTHER_LONG/max(image.size))
            if factor < 1:
                image = image.resize((max(1, round(image.width*factor)), max(1, round(image.height*factor))), Image.Resampling.LANCZOS)
            buffer = io.BytesIO()
            image.save(buffer, format='TGA', compression='tga_rle')
            if factor < 1 or len(buffer.getvalue()) < len(data):
                data = buffer.getvalue()
        put(target, data)
        mapping[key(name)] = target
        report['textures'].append(dict(source=str(path), target=target, before=before, after=len(data)))
        return target

    models = used_models(args.hero, ROOT/'test_map/profiles/Altair/object-data', ids)
    done = set()
    for name in models:
        if key(name).startswith(BUILTIN_PREFIXES):
            report['builtin'].append(name)
            continue
        if in_main(name):
            report['skipped_main_models'].append(name)
            continue
        path = locate(name)
        if path is None:
            raise ValueError('Missing model: '+name)
        base = path.with_suffix('.mdx').name
        if not base.lower().startswith('wos_'):
            raise ValueError('Code references a model without wos_ prefix: '+name)
        target = 'war3mapImported' + BS + base
        if key(target) in done:
            continue
        done.add(key(target))
        original = path.read_bytes()
        texture_map = {key(t): texture(t) for t in textures(original) if t}
        optimized, particles = tune_model(original, texture_map)
        put(target, optimized)
        report['models'].append(dict(source=str(path), target=target, before=len(original), after=len(optimized),
                                     particles=particles))
        if key(target) == key(HERO_MODEL):
            put(PORTRAIT, optimized)
            report['models'].append(dict(source=str(path), target=PORTRAIT, before=len(original), after=len(optimized)))
    # Icons of the Altair objects and the voice lines.
    for folder in ('CommandButtons', 'CommandButtonsDisabled'):
        for path in (ROOT/'assets/AltairTest/ReplaceableTextures'/folder).glob('*Hero_Altair_*.blp'):
            put('ReplaceableTextures' + BS + folder + BS + path.name, path.read_bytes())
    for path in (ROOT/'assets/AltairTest/war3mapImported').glob('Hero_Altair_*.mp3'):
        put('war3mapImported' + BS + path.name, path.read_bytes())
    for path in sorted(output.rglob('*')):
        if path.is_file():
            name = str(path.relative_to(output)).replace('/', BS)
            report['imports'].append(dict(path=name, bytes=path.stat().st_size, sha256=digest(path.read_bytes())))
    for field in ('reused_main', 'builtin', 'skipped_main_models'):
        report[field] = sorted(set(report[field]))
    (args.output/'manifest.json').write_text(json.dumps(report, indent=2, ensure_ascii=False)+'\n', encoding='utf8')
    js.unlink()
    total = sum(item['bytes'] for item in report['imports'])
    print(f"Prepared {len(report['models'])} models, {len(report['textures'])} textures, "
          f"{len(report['imports'])} payloads ({total/1048576:.1f} MB); {len(report['skipped_main_models'])} models and "
          f"{len(report['reused_main'])} textures already in MAIN")


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--test', type=Path, required=True, help='Extracted TEST Altair.w3x archive')
    parser.add_argument('--main', type=Path, default=Path(r'C:\Users\Gear\Documents\Warcraft III\Maps\WoS\Anime_WOS2_0.32.w3x'))
    parser.add_argument('--hero', type=Path, default=ROOT/'test_map/heroes/Altair.j')
    parser.add_argument('--converter', type=Path, default=Path.home()/'Documents/wos_FULL_AUTO_ONE_FILE.cmd')
    parser.add_argument('--output', type=Path, default=ROOT/'assets/AltairRelease')
    prepare(parser.parse_args())

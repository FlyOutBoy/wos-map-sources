"""Nahida TEST assets (2026-11-17) -> assets/NahidaTest (imported into Heroes/Nahida.w3x by nahida_test_archive.py).

Sources: the user's folder "Desktop/Новая папка (14)" (archives unpacked into _x/), wiki art in
"Desktop/Nahida Sounds/web/img" (Genshin Impact wiki: talent/constellation icons, Nahida_Icon, Character_Nahida_Game).

  * wos_Nahida.mdx       = file00002163.mdx + swing idle "Stand 2" from caoshen.mdx (tools/build_nahida_model.py);
  * wos_Nahida_Portrait.mdx = Kenjaku picture-plane portrait (MAIN) pointed at wos_Nahida_port.blp (512x512,
    Character_Nahida_Game head crop) - a different picture than the 256x256 icon (Nahida_Icon);
  * BTNHero_Nahida_Icon.blp 256x256 with the BTNBASE frame + DISBTN 64x64 (like AltairFace);
  * spell icons 64x64: wiki talent glyph on a Dendro background -> Button Manager Clear (BTN + DISBTN);
  * effect models of the folder: wos_<name>.mdx, custom textures wos_<name>.blp (paths rewritten in the models),
    particle budget of tune_model (prepare_frostnova_release_assets).
Textures: every texture is reduced to at most 256 on its long side keeping the aspect ratio (256x256, 256x128 ...);
the picture portrait wos_Nahida_port.blp is 512x512.

    python tools/build_nahida_assets.py [--button-manager "D:/WoS Requirment/Button Manager Clear"]
"""
from pathlib import Path
import argparse
import hashlib
import json
import re
import shutil
import struct
import subprocess
import sys
import tempfile
import time

from PIL import Image, ImageEnhance, ImageOps, ImageFilter, ImageDraw

sys.path.insert(0, str(Path(__file__).resolve().parent))
from build_kusanagi_effects import blp_decode, blp_encode  # noqa: E402
from prepare_frostnova_release_assets import tune_model  # noqa: E402
import build_nahida_model  # noqa: E402
import build_dendro_assets  # noqa: E402
import build_nahida_w  # noqa: E402
import build_nahida_t_shrine  # noqa: E402
import build_nahida_g_branch  # noqa: E402
import build_nahida_attack  # noqa: E402
import build_nahida_g_roots_burst  # noqa: E402
import mdx800  # noqa: E402

ROOT = Path(__file__).resolve().parents[1]
SRC = Path(r'C:\Users\Gear\Desktop\Новая папка (14)')
ART = Path(r'C:\Users\Gear\Desktop\Nahida Sounds\web\img')
OUT = ROOT/'assets/NahidaTest'
IMP = OUT/'war3mapImported'
MANUAL = ROOT/'assets/NahidaManual'  # hand-made imports, copied over the generated ones
ICON_SRC = ROOT/'assets/nahida_icons_src'
FRAME = Path(r'C:/Users/Gear/Desktop/WOS/BTNBASE.png')
KENJAKU_PORTRAIT = 'war3mapImported/wos_[By XeSHTeG]Kenjaku_Portrait.mdx'
OLD_PORT = b'war3mapimported\\wos_Kenjaku_port.blp'
NEW_PORT = b'war3mapImported\\wos_Nahida_port.blp'
BS = '\\'
MAX_SIDE = 256

# effect model (relative to SRC) -> imported name
EFFECTS = {
    '_x/nahida green box impact/nahida green box impact/nahidaeff8.mdx': 'wos_Nahida_GreenBox.mdx',
    '_x/vines enxtend (1)/vines enxtend/efect369.mdx': 'wos_Nahida_Vines.mdx',
    '_x/entangle (1)/entangle/seed inside classic.mdx': 'wos_Nahida_Seed.mdx',
    '_x/green aura (1)/green aura/a (168).mdx': 'wos_Nahida_GreenAura.mdx',
    '_x/green energy aura/green energy aura/zk_mutsumi_zhendi.mdx': 'wos_Nahida_EnergyAura.mdx',
    '_x/green flames and bits aura/green flames and bits aura/firefly-rsfx-2.mdx': 'wos_Nahida_Flames.mdx',
    '_x/green healing effect fairies circling/green healing effect fairies circling/healing surge.mdx': 'wos_Nahida_HealSurge.mdx',
    '_x/green leaf aura/green leaf aura/wggh-1.mdx': 'wos_Nahida_LeafAura.mdx',
    '_x/green leaves structure shield/green leaves structure shield/file00001254.mdx': 'wos_Nahida_LeafShield.mdx',
    '_x/green particles aura/green particles aura/[sz]cuilvzhidie2.mdx': 'wos_Nahida_Particles.mdx',
    '_x/rotating green energy aura (1)/rotating green energy aura/firefly-rsfx-3.mdx': 'wos_Nahida_RotAura.mdx',
    '_x/blue or green squares aura/blue or green squares aura/me_buff02.mdx': 'wos_Nahida_Squares.mdx',
    '_x/blue or green squares aura/blue or green squares aura/me_buff03.mdx': 'wos_Nahida_Squares2.mdx',
    '_x/Wisps_circling-957EE/Wisps circling/deco_7.mdx': 'wos_Nahida_Wisps.mdx',
    '_x/Effect-238-78A8F (1)/Effect-237.mdx': 'wos_Nahida_Effect237.mdx',
    '_x/Effect-238-78A8F (1)/Effect-238.mdx': 'wos_Nahida_Effect238.mdx',
    # 17.11: Dendro emblem instead of the Pyro one (build_dendro_assets.py), the old wos_Nahida_Sign.mdx is gone.
    '_x/pyro_sign-6FC57/pyro sign.mdx': 'wos_Dendro_Sign.mdx',
    'green_bloom-019FF.mdx': 'wos_Nahida_Bloom.mdx',
    'root_barrier-CBA1D.mdx': 'wos_Nahida_RootBarrier.mdx',
}
# hero model textures -> imported names
HERO_TEXTURES = {
    'war3mapImported\\Nahida_Shio1.blp': 'wos_Nahida_Shio1.blp',
    'war3mapImported\\Nahida_Shio2.blp': 'wos_Nahida_Shio2.blp',
    'war3mapImported\\Nahida_Shio3.blp': 'wos_Nahida_Shio3.blp',
    build_nahida_model.SWING_TEXTURE: 'wos_Nahida_swing.blp',
}
SWING_SOURCE = SRC/'nahida/CaoShen4.blp'
# slot -> wiki image (talent glyphs)
SPELL_ICONS = {
    'Q': 'Talent Akara.png',
    'W': 'Talent All Schemes to Know.png',
    'E': 'Talent On All Things Meditated.png',
    'R': 'Constellation The Root of All Fullness.png',
    'T': 'Talent Illusory Heart.png',
    'F': 'Talent Compassion Illuminated.png',
    'G': 'Constellation The Fruit of Reasons Culmination.png',
}


def shrink(data, limit=MAX_SIDE):
    image, alpha_bits = blp_decode(data)
    w, h = image.size
    scale = min(1.0, limit/max(w, h))
    if scale >= 1.0 and (w & (w-1)) == 0 and (h & (h-1)) == 0:
        return data, image.size
    nw = max(1, 1 << (round(w*scale)-1).bit_length()) if w*scale > 1 else 1
    nh = max(1, 1 << (round(h*scale)-1).bit_length()) if h*scale > 1 else 1
    nw, nh = min(nw, limit), min(nh, limit)
    image = image.resize((nw, nh), Image.Resampling.LANCZOS)
    out = blp_encode(image, alpha_bits=alpha_bits or 8, quality=88)
    return (out if len(out) < len(data) or (w, h) != (nw, nh) else data), (nw, nh)


class Packet:
    def __init__(self):
        self.files = {}      # archive name -> bytes
        self.by_hash = {}    # texture hash -> archive name
        self.report = []

    def put(self, name, data):
        if name in self.files and self.files[name] != data:
            raise ValueError(f'name clash {name}')
        self.files[name] = data

    def texture(self, source, base):
        """Add a custom texture once (same bytes share the name); returns its archive path."""
        data = source.read_bytes()
        digest = hashlib.sha256(data).hexdigest()
        if digest in self.by_hash:
            return self.by_hash[digest]
        stem = 'wos_' + re.sub(r'[^\w.\-]+', '_', Path(base).stem)
        name = f'war3mapImported{BS}{stem}.blp'
        n = 2
        while name in self.files:
            name = f'war3mapImported{BS}{stem}_{n}.blp'
            n += 1
        small, size = shrink(data)
        self.put(name, small)
        self.by_hash[digest] = name
        self.report.append(f'{source.name} -> {name} {size[0]}x{size[1]}')
        return name


def model_textures(data):
    body = mdx800.chunk(mdx800.read_chunks(data), b'TEXS')
    if not body:
        return []
    body = body[1]
    return [bytes(body[i+4:i+264]).split(b'\0')[0].decode('latin1') for i in range(0, len(body), 268)]


def find_local(model_path, texture):
    """A texture shipped next to the model (any sub folder) is custom; otherwise a game built-in."""
    base = texture.replace('/', BS).split(BS)[-1].casefold()
    folder = model_path.parent
    for candidate in folder.rglob('*'):
        if candidate.is_file() and candidate.name.casefold() == base:
            return candidate
    return None


def build_models(packet, scratch):
    hero = scratch/'nahida_merged.mdx'
    build_nahida_model.build(SRC/'nahida', hero)
    data = hero.read_bytes()
    mapping = {}
    for tex in model_textures(data):
        if tex == build_nahida_model.SWING_TEXTURE:
            src = SWING_SOURCE
        else:
            src = SRC/'nahida'/tex.replace(BS, '/')
        small, size = shrink(src.read_bytes())
        name = f'war3mapImported{BS}{HERO_TEXTURES[tex]}'
        packet.put(name, small)
        packet.report.append(f'{src.name} -> {name} {size[0]}x{size[1]}')
        mapping[tex.casefold()] = name
    model, _ = tune_model(data, mapping)
    packet.put(f'war3mapImported{BS}wos_Nahida.mdx', model)
    # A/B (17.11): the untouched source model with the same textures, for the TEST comparison unit H006.
    plain, _ = tune_model((SRC/'nahida/file00002163.mdx').read_bytes(), mapping)
    packet.put(f'war3mapImported{BS}wos_Nahida_Orig.mdx', plain)
    for rel, target in EFFECTS.items():
        path = SRC/rel
        data = path.read_bytes()
        mapping = {}
        for tex in model_textures(data):
            if target == 'wos_Dendro_Sign.mdx' and tex.casefold() == 'p] ora 103-1.blp':
                mapping[tex.casefold()] = build_dendro_assets.SIGN_TEX  # Dendro emblem (added below)
                continue
            local = find_local(path, tex)
            if local is not None:
                mapping[tex.casefold()] = packet.texture(local, local.name)
        if target == 'wos_Dendro_Sign.mdx':
            data = build_dendro_assets.sign_model(data)
        model, particles = tune_model(data, mapping)
        if target == build_nahida_t_shrine.TARGET:
            model = build_nahida_t_shrine.shrine_model(model)  # T temple: Blend layers 25% see-through
        packet.put(f'war3mapImported{BS}{target}', model)
        packet.report.append(f'{rel} -> {target} textures {len(mapping)} particles {particles}')
    # Dendro Core (Bloom) model + textures and the Dendro sign emblem (tools/build_dendro_assets.py).
    for name, data in build_dendro_assets.files().items():
        packet.put(name, data)
        packet.report.append(f'build_dendro_assets -> {name}')
    sign = packet.files[f'war3mapImported{BS}wos_Dendro_Sign.mdx']
    for name, data in build_nahida_w.files(sign).items():
        packet.put(name, data)
        packet.report.append(f'build_nahida_w -> {name}')
    for name, data in build_nahida_g_branch.files().items():  # G: branch of Irminsul on the ally
        packet.put(name, data)
        packet.report.append(f'build_nahida_g_branch -> {name}')
    for name, data in build_nahida_attack.files().items():  # auto-attack missile (W/Dendro textures)
        packet.put(name, data)
        packet.report.append(f'build_nahida_attack -> {name}')
    for name, data in build_nahida_g_roots_burst.files().items():  # G roots aura + Dendro Core burst (17.11)
        packet.put(name, data)
        packet.report.append(f'build_nahida_g_roots_burst -> {name}')
    # Hand-made models/textures (E Akasha, R Samsara, W Tri-Karma hit, edited GreenAura ...): assets/NahidaManual
    # wins over the generated files, otherwise this rebuild (rmtree of war3mapImported) loses them (17.11).
    for path in sorted(MANUAL.rglob('*')):
        if path.is_file():
            name = path.relative_to(MANUAL).as_posix().replace('/', BS)
            packet.files[name] = path.read_bytes()
            packet.report.append(f'NahidaManual -> {name}')
    lightning = OUT/'Splats/LightningData.slk'
    packet.put(build_nahida_w.LIGHTNING_DATA, build_nahida_w.add_lightning_row(lightning.read_bytes()))


def framed(face, size):
    frame = Image.open(FRAME).convert('RGBA').resize((size, size), Image.Resampling.LANCZOS)
    out = face.convert('RGBA').resize((size, size), Image.Resampling.LANCZOS)
    out.alpha_composite(frame)
    return out


def build_face(packet, main):
    icon_src = Image.open(ART/'Nahida Icon.png').convert('RGBA')
    bg = Image.new('RGBA', icon_src.size, (24, 48, 30, 255))
    bg.alpha_composite(icon_src)
    face = ImageEnhance.Contrast(bg.convert('RGB')).enhance(1.08)
    icon = framed(face, 256)
    grey = ImageEnhance.Brightness(ImageOps.grayscale(face).convert('RGB')).enhance(0.55)
    disabled = framed(grey, 64)
    game = Image.open(ART/'Character Nahida Game.png').convert('RGB')
    w = game.width
    portrait = game.crop((int(w*0.18), int(game.height*0.03), int(w*0.82), int(game.height*0.03)+int(w*0.64)))
    portrait = ImageEnhance.Color(portrait).enhance(1.08).resize((512, 512), Image.Resampling.LANCZOS)
    model = (Path(main)/KENJAKU_PORTRAIT).read_bytes()
    if model.count(OLD_PORT) != 1:
        raise SystemExit('Kenjaku portrait texture path not found once')
    model = model.replace(OLD_PORT, NEW_PORT + b'\0'*(len(OLD_PORT)-len(NEW_PORT)))
    packet.put(f'ReplaceableTextures{BS}CommandButtons{BS}BTNHero_Nahida_Icon.blp', blp_encode(icon, quality=92))
    packet.put(f'ReplaceableTextures{BS}CommandButtonsDisabled{BS}DISBTNHero_Nahida_Icon.blp', blp_encode(disabled, quality=92))
    packet.put(f'war3mapImported{BS}wos_Nahida_port.blp', blp_encode(portrait.convert('RGBA'), quality=90))
    packet.put(f'war3mapImported{BS}wos_Nahida_Portrait.mdx', model)
    ICON_SRC.mkdir(parents=True, exist_ok=True)
    preview = Image.new('RGBA', (256+64+512+24, 512), (30, 30, 30, 255))
    preview.alpha_composite(icon, (0, 0))
    preview.alpha_composite(disabled.convert('RGBA'), (264, 0))
    preview.alpha_composite(portrait.convert('RGBA'), (344, 0))
    preview.save(ICON_SRC/'face_preview.png')


def spell_art():
    """64x64 TGA: dark Dendro radial background + the wiki talent glyph."""
    ICON_SRC.mkdir(parents=True, exist_ok=True)
    wish = Image.open(ART/'Character Nahida Full Wish.png').convert('RGB')
    texture = wish.crop((300, 80, 900, 680)).resize((64, 64), Image.Resampling.LANCZOS).filter(ImageFilter.GaussianBlur(2))
    texture = ImageEnhance.Brightness(texture).enhance(0.45)
    out = {}
    for slot, name in SPELL_ICONS.items():
        art = texture.convert('RGBA')
        glyph = Image.open(ART/name).convert('RGBA').resize((70, 70), Image.Resampling.LANCZOS)
        art.alpha_composite(glyph, (-3, -3))
        art = ImageEnhance.Contrast(art.convert('RGB')).enhance(1.15)
        path = ICON_SRC/f'Hero_Nahida_{slot}.tga'
        art.save(path)
        out[slot] = path
    return out


def button_manager(directory, packet, arts):
    """Private configuration copy (as build_altair_icons); never changes the user's app settings."""
    (ROOT/'_build').mkdir(exist_ok=True)
    app = Path(tempfile.mkdtemp(prefix='nahida-button-manager-', dir=ROOT/'_build'))
    try:
        for source in directory.iterdir():
            if source.is_file():
                shutil.copy2(source, app/source.name)
        for name in ('standard', 'custom'):
            if (directory/name).is_dir():
                shutil.copytree(directory/name, app/name, dirs_exist_ok=True)
        config = app/'ButtonManager.ini'
        settings = config.read_bytes().decode('cp1251')
        for key, value in {'AutoBorder': '1', 'AndSave': '1', 'AutoCreateDis': '1',
                           'AddBorderTags': '1', 'BorderType': '0', 'DefFormat': '3',
                           'BorderFolder': str(app/'custom')+'\\'}.items():
            settings, count = re.subn(r'(?m)^'+key+r'=.*$', lambda _: key+'='+value, settings)
            if count != 1:
                raise ValueError(f'Unexpected Button Manager configuration: {key}')
        config.write_bytes(settings.encode('cp1251'))
        expected = {slot: [path.with_name(prefix+path.stem+'.blp') for prefix in ('BTN', 'DISBTN')] for slot, path in arts.items()}
        for paths in expected.values():
            for p in paths:
                p.unlink(missing_ok=True)
        startup = subprocess.STARTUPINFO()
        startup.dwFlags |= subprocess.STARTF_USESHOWWINDOW
        startup.wShowWindow = 0
        processes = [subprocess.Popen([str(app/'ButtonManager.exe'), str(path)], cwd=app, startupinfo=startup)
                     for path in arts.values()]
        deadline = time.monotonic()+60
        while not all(p.exists() and p.stat().st_size > 128 for ps in expected.values() for p in ps):
            if time.monotonic() >= deadline:
                raise RuntimeError('Button Manager did not produce all BTN/DISBTN icons')
            time.sleep(.1)
        time.sleep(.5)
        for proc in processes:
            if proc.poll() is None:
                proc.terminate()
                proc.wait(timeout=5)
        preview = Image.new('RGB', (80*len(arts), 190), '#101a24')
        draw = ImageDraw.Draw(preview)
        for i, (slot, (btn, dis)) in enumerate(expected.items()):
            draw.text((i*80+4, 4), slot, fill='white')
            for path, folder, y in ((btn, 'CommandButtons', 24), (dis, 'CommandButtonsDisabled', 108)):
                with Image.open(path) as art:
                    if art.size != (64, 64):
                        raise ValueError(f'Unexpected icon size: {path}')
                    preview.paste(art.convert('RGB'), (i*80+8, y))
                packet.put(f'ReplaceableTextures{BS}{folder}{BS}{path.name}', path.read_bytes())
        preview.save(ICON_SRC/'spell_preview.png')
    finally:
        if app.resolve().is_relative_to((ROOT/'_build').resolve()):
            shutil.rmtree(app, ignore_errors=True)


ELEMENT_ICONS = {  # buff icon -> (MAIN element icon used as the base, tint, wiki glyphs)
    'Dendro': ('Wape', (90, 200, 70), ['Element_Dendro.png']),
    'Burning': ('Fire', (120, 210, 60), ['Element_Dendro.png', 'Element_Pyro.png']),
    'Bloom': ('Water', (90, 220, 120), ['Element_Dendro.png', 'Element_Hydro.png']),
    'Quicken': ('Lightning', (140, 200, 90), ['Element_Dendro.png', 'Element_Electro.png']),
}


def build_element_icons(packet, main):
    """Buff icons in the style of MAIN BTNElem_*: the MAIN silhouette icon tinted green + element glyphs."""
    folder = Path(main)/'ReplaceableTextures/CommandButtons'
    sheet = Image.new('RGBA', (70*len(ELEMENT_ICONS), 70), (30, 30, 30, 255))
    for i, (name, (base, tint, glyphs)) in enumerate(ELEMENT_ICONS.items()):
        data = (folder/f'BTNElem_{base}.blp').read_bytes()
        try:
            image, _ = blp_decode(data)
        except AssertionError:  # paletted BLP
            image = Image.open(folder/f'BTNElem_{base}.blp')
        image = image.convert('RGBA').resize((64, 64))
        tinted = Image.blend(image.convert('RGB'), Image.new('RGB', (64, 64), tint), 0.35).convert('RGBA')
        size = 30 if len(glyphs) == 1 else 26
        for k, glyph in enumerate(glyphs):
            art = Image.open(ART/glyph).convert('RGBA').resize((size, size), Image.Resampling.LANCZOS)
            tinted.alpha_composite(art, (64-size-3, 3) if k == 0 else (3, 64-size-3))
        grey = ImageEnhance.Brightness(ImageOps.grayscale(tinted.convert('RGB')).convert('RGB')).enhance(0.6)
        packet.put(f'ReplaceableTextures{BS}CommandButtons{BS}BTNElem_{name}.blp', blp_encode(tinted, quality=92))
        packet.put(f'ReplaceableTextures{BS}CommandButtonsDisabled{BS}DISBTNElem_{name}.blp', blp_encode(grey.convert('RGBA'), quality=92))
        sheet.alpha_composite(tinted, (i*70, 3))
    sheet.save(ICON_SRC/'element_preview.png')


def main():
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument('--button-manager', type=Path, default=Path(r'D:\WoS Requirment\Button Manager Clear'))
    args = ap.parse_args()
    config = json.loads((ROOT/'.vscode/wos-build.json').read_text('utf-8-sig'))
    packet = Packet()
    with tempfile.TemporaryDirectory(prefix='nahida-assets-', dir=ROOT/'_build') as tmp:
        build_models(packet, Path(tmp))
    build_face(packet, config['mainMap'])
    build_element_icons(packet, config['mainMap'])
    button_manager(args.button_manager, packet, spell_art())
    # keep voices built by build_nahida_sounds.py
    voices = {f'war3mapImported{BS}{p.name}': p.read_bytes() for p in IMP.glob('Hero_Nahida_*.mp3')}
    for folder in ('war3mapImported', 'ReplaceableTextures'):
        target = OUT/folder
        if target.exists():
            shutil.rmtree(target)
    packet.files.update(voices)
    manifest = []
    for name, data in sorted(packet.files.items()):
        path = OUT/name.replace(BS, '/')
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_bytes(data)
        manifest.append({'path': name, 'bytes': len(data), 'sha256': hashlib.sha256(data).hexdigest()})
    (OUT/'manifest.json').write_text(json.dumps({'imports': manifest, 'log': packet.report}, ensure_ascii=False, indent=1), 'utf8')
    total = sum(m['bytes'] for m in manifest)
    print(f'NahidaTest: {len(manifest)} files, {total/1024/1024:.1f} MB -> {OUT}')


if __name__ == '__main__':
    main()

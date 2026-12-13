"""Altair decor (prop) icons: BTN with border + DISBTN through Button Manager Clear.

The decor buff icons (AltairDecor(..., "BTNAltairPropBxxx"), shown by
MyFrameTimedText as ReplaceableTextures\\CommandButtons\\<icon>.blp) were plain
32x32 / 64x64 pictures without a button border and without a DISBTN.

Step 1 (once):  --extract <dir with the original BTNAltairProp*.blp>
    decodes the original paletted BLP1 files (no Pillow needed), resamples them
    to 64x64 and keeps them as sources: assets/altair_prop_icons_src/AltairPropBxxx.tga
Step 2:         --button-manager "<Button Manager Clear dir>"
    runs ButtonManager.exe on every source with a private ini copy (AutoBorder,
    AutoCreateDis, AndSave; the user's own settings are never touched) and copies
    BTNAltairPropBxxx.blp -> assets/ReplaceableTextures/CommandButtons
    DISBTNAltairPropBxxx.blp -> assets/ReplaceableTextures/CommandButtonsDisabled
"""
from pathlib import Path
import argparse
import re
import shutil
import struct
import subprocess
import tempfile
import time

ROOT = Path(__file__).resolve().parents[1]
SRC = ROOT/'assets/altair_prop_icons_src'
BTN_DIR = ROOT/'assets/ReplaceableTextures/CommandButtons'
DIS_DIR = ROOT/'assets/ReplaceableTextures/CommandButtonsDisabled'
BATCH = 6


def read_blp1(path):
    """Paletted BLP1 -> (w, h, [(r, g, b, a)])."""
    data = Path(path).read_bytes()
    if data[:4] != b'BLP1':
        raise ValueError(f'not BLP1: {path}')
    comp, alphabits, w, h = struct.unpack('<4I', data[4:20])
    offset = struct.unpack('<16I', data[28:92])[0]
    if comp != 1:
        raise ValueError(f'not a paletted BLP1: {path}')
    palette = data[156:156 + 1024]
    index = data[offset:offset + w*h]
    alpha = data[offset + w*h:offset + w*h*2] if alphabits == 8 else None
    pixels = []
    for i in range(w*h):
        p = index[i]*4
        pixels.append((palette[p + 2], palette[p + 1], palette[p], alpha[i] if alpha else 255))
    return w, h, pixels


def resample(w, h, pixels, size):
    """Bilinear resample to size x size."""
    if (w, h) == (size, size):
        return pixels
    out = []
    for y in range(size):
        fy = (y + 0.5)*h/size - 0.5
        y0 = max(0, min(h - 1, int(fy)))
        y1 = min(h - 1, y0 + 1)
        ty = min(1.0, max(0.0, fy - y0))
        for x in range(size):
            fx = (x + 0.5)*w/size - 0.5
            x0 = max(0, min(w - 1, int(fx)))
            x1 = min(w - 1, x0 + 1)
            tx = min(1.0, max(0.0, fx - x0))
            a, b, c, d = pixels[y0*w + x0], pixels[y0*w + x1], pixels[y1*w + x0], pixels[y1*w + x1]
            out.append(tuple(int(round((a[k]*(1 - tx) + b[k]*tx)*(1 - ty) + (c[k]*(1 - tx) + d[k]*tx)*ty))
                             for k in range(4)))
    return out


def write_tga(path, w, h, pixels):
    header = struct.pack('<BBBHHBHHHHBB', 0, 0, 2, 0, 0, 0, 0, 0, w, h, 32, 8 | 0x20)
    Path(path).write_bytes(header + bytes(v for (r, g, b, a) in pixels for v in (b, g, r, a)))


def extract(source_dir):
    SRC.mkdir(parents=True, exist_ok=True)
    files = sorted(Path(source_dir).glob('BTNAltairProp*.blp'))
    if not files:
        raise SystemExit(f'No BTNAltairProp*.blp in {source_dir}')
    for path in files:
        w, h, pixels = read_blp1(path)
        write_tga(SRC/(path.stem[3:] + '.tga'), 64, 64, resample(w, h, pixels, 64))
    print(f'{len(files)} sources written to {SRC}')


def private_app(directory):
    """Copy of Button Manager Clear with its own ini (the user's settings stay as they are)."""
    (ROOT/'_build').mkdir(exist_ok=True)
    app = Path(tempfile.mkdtemp(prefix='altair-prop-button-manager-', dir=ROOT/'_build'))
    for source in directory.iterdir():
        if source.is_file():
            shutil.copy2(source, app/source.name)
    for name in ('standard', 'custom'):
        shutil.copytree(directory/name, app/name, dirs_exist_ok=True)
    config = app/'ButtonManager.ini'
    settings = config.read_bytes().decode('cp1251')
    for key, value in {'AutoBorder': '1', 'AndSave': '1', 'AutoCreateDis': '1',
                       'AddBorderTags': '1', 'BorderType': '0', 'DefFormat': '3',
                       'BorderFolder': str(app/'custom') + '\\'}.items():
        settings, count = re.subn(r'(?m)^' + key + r'=.*$', lambda _: key + '=' + value, settings)
        if count != 1:
            raise ValueError(f'Unexpected Button Manager configuration: {key}')
    config.write_bytes(settings.encode('cp1251'))
    return app


def run_batch(app, sources):
    expected = [s.with_name(prefix + s.stem + '.blp') for s in sources for prefix in ('BTN', 'DISBTN')]
    for path in expected:
        path.unlink(missing_ok=True)
    startup = subprocess.STARTUPINFO()
    startup.dwFlags |= subprocess.STARTF_USESHOWWINDOW
    startup.wShowWindow = 0
    processes = [subprocess.Popen([str(app/'ButtonManager.exe'), str(s)], cwd=app, startupinfo=startup)
                 for s in sources]
    try:
        deadline = time.monotonic() + 60
        while not all(p.exists() and p.stat().st_size > 128 for p in expected):
            if time.monotonic() >= deadline:
                missing = [p.name for p in expected if not p.exists()]
                raise RuntimeError(f'Button Manager did not produce: {missing}')
            time.sleep(.1)
        time.sleep(.5)  # let the auto-save finish
    finally:
        for process in processes:
            if process.poll() is None:
                process.terminate()
                process.wait(timeout=5)
    return expected


def button_manager(directory):
    sources = sorted(SRC.glob('AltairProp*.tga'))
    if not sources:
        raise SystemExit(f'No sources in {SRC}: run --extract first')
    app = private_app(Path(directory).resolve())
    work = Path(tempfile.mkdtemp(prefix='altair-prop-icons-', dir=ROOT/'_build'))
    try:
        staged = []
        for source in sources:
            shutil.copy2(source, work/source.name)
            staged.append(work/source.name)
        produced = []
        for i in range(0, len(staged), BATCH):
            produced += run_batch(app, staged[i:i + BATCH])
        BTN_DIR.mkdir(parents=True, exist_ok=True)
        DIS_DIR.mkdir(parents=True, exist_ok=True)
        for path in produced:
            shutil.copy2(path, (DIS_DIR if path.name.startswith('DISBTN') else BTN_DIR)/path.name)
        print(f'Button Manager Clear: {len(produced)} BLP icons ({len(sources)} BTN + {len(sources)} DISBTN) saved')
    finally:
        for folder in (app, work):
            if folder.resolve().is_relative_to((ROOT/'_build').resolve()):
                shutil.rmtree(folder, ignore_errors=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument('--extract', type=Path, help='Directory with the original BTNAltairProp*.blp')
    parser.add_argument('--button-manager', type=Path, help='Button Manager Clear directory')
    args = parser.parse_args()
    if not args.extract and not args.button_manager:
        parser.error('give --extract and/or --button-manager')
    if args.extract:
        extract(args.extract)
    if args.button_manager:
        button_manager(args.button_manager)


if __name__ == '__main__':
    main()

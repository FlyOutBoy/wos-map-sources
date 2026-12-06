"""Multikill banner + announcer (2026-12-04), shown only to the killer (KillFeed.j).

Textures -> assets/ReplaceableTextures/WOSKillfeed/:
  KF_Multi2..5.blp (1024x256): DOUBLE KILL / TRIPLE KILL / ULTRA KILL / RAMPAGE, Impact, gradient fill,
  dark outline, coloured glow; KF_Burst.blp (radial rays, white - tinted in game); KF_Flare.blp (lens streak).
Sounds -> assets/effects/war3mapImported/wos_multikill_<2..5>.mp3:
  if assets/multikill_voice/<2..5>.(mp3|wav|ogg) exists it is used as the voice (your own files),
  otherwise Windows TTS (Zira) pitched down. Every voice gets a low "boom" hit + reverb and is levelled to -12 LUFS.
Preview: assets/multikill_preview.png.

    python tools/build_multikill_assets.py
"""
from pathlib import Path
import math
import subprocess
import sys

from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

sys.path.insert(0, str(Path(__file__).resolve().parent))
from build_kusanagi_effects import blp_encode  # noqa: E402

ROOT = Path(__file__).resolve().parents[1]
TEX = ROOT / 'assets/ReplaceableTextures/WOSKillfeed'
SND = ROOT / 'assets/effects/war3mapImported'
VOICE = ROOT / 'assets/multikill_voice'
FF = Path.home() / '.cache/frostnova-audio/ffmpeg.exe'
TMP = ROOT / '_build/multikill'
FONT = 'C:/Windows/Fonts/impact.ttf'

LEVELS = {
    2: ('DOUBLE KILL', (90, 200, 255), 'Double kill!'),
    3: ('TRIPLE KILL', (190, 110, 255), 'Triple kill!'),
    4: ('ULTRA KILL', (255, 150, 40), 'Ultra kill!'),
    5: ('RAMPAGE', (255, 45, 45), 'Rampage!'),
}


def banner(text, colour):
    w, h = 1024, 256
    font = ImageFont.truetype(FONT, 150)
    box = font.getbbox(text)
    tw, th = box[2] - box[0], box[3] - box[1]
    if tw > w - 80:
        font = ImageFont.truetype(FONT, int(150 * (w - 80) / tw))
        box = font.getbbox(text)
        tw, th = box[2] - box[0], box[3] - box[1]
    pos = ((w - tw) // 2 - box[0], (h - th) // 2 - box[1])
    mask = Image.new('L', (w, h), 0)
    ImageDraw.Draw(mask).text(pos, text, font=font, fill=255)
    out = Image.new('RGBA', (w, h), colour + (0,))
    glow = mask.filter(ImageFilter.MaxFilter(9)).filter(ImageFilter.GaussianBlur(14))
    out.paste(Image.new('RGBA', (w, h), colour + (255,)), (0, 0), glow.point(lambda v: int(v * 0.85)))
    outline = mask.filter(ImageFilter.MaxFilter(11)).filter(ImageFilter.GaussianBlur(1))
    out.paste(Image.new('RGBA', (w, h), (14, 8, 10, 255)), (0, 0), outline)
    # Vertical gradient: white top -> level colour -> darker bottom.
    grad = Image.new('RGBA', (w, h))
    gp = ImageDraw.Draw(grad)
    top, bottom = pos[1] + box[1], pos[1] + box[3]
    for y in range(h):
        t = min(1.0, max(0.0, (y - top) / max(1, bottom - top)))
        if t < 0.45:
            k = t / 0.45
            c = tuple(int(255 + (colour[i] - 255) * k * 0.75) for i in range(3))
        else:
            k = (t - 0.45) / 0.55
            base = tuple(int(255 + (colour[i] - 255) * 0.75) for i in range(3))
            c = tuple(int(base[i] + (colour[i] * 0.55 - base[i]) * k) for i in range(3))
        gp.line([(0, y), (w, y)], fill=c + (255,))
    out.paste(grad, (0, 0), mask)
    # Thin white shine on the upper half of the letters.
    shine = ImageChops.multiply(mask, Image.linear_gradient('L').rotate(180).resize((w, h)).point(
        lambda v: 255 if v > 150 else 0))
    out.paste(Image.new('RGBA', (w, h), (255, 255, 255, 255)), (0, 0), shine.point(lambda v: int(v * 0.25)))
    return out


def burst():
    size = 512
    big = size * 2
    mask = Image.new('L', (big, big), 0)
    d = ImageDraw.Draw(mask)
    c = big / 2
    rays = 28
    for i in range(rays):
        a = 2 * math.pi * i / rays + (0.06 if i % 2 else 0)
        length = c * (0.98 if i % 2 == 0 else 0.7)
        half = 0.035 if i % 2 == 0 else 0.022
        pts = [(c, c), (c + math.cos(a - half) * length, c + math.sin(a - half) * length),
               (c + math.cos(a + half) * length, c + math.sin(a + half) * length)]
        d.polygon(pts, fill=150 if i % 2 else 220)
    mask = mask.resize((size, size), Image.Resampling.LANCZOS).filter(ImageFilter.GaussianBlur(2))
    radial = Image.radial_gradient('L').resize((size, size)).point(lambda v: max(0, 255 - v))
    mask = ImageChops.multiply(mask, radial)
    core = Image.radial_gradient('L').resize((size, size)).point(lambda v: max(0, int((1 - v / 255) ** 3 * 255)))
    mask = ImageChops.lighter(mask, core)
    out = Image.new('RGBA', (size, size), (255, 255, 255, 0))
    out.putalpha(mask)
    return out


def flare():
    w, h = 1024, 64
    out = Image.new('RGBA', (w, h), (255, 255, 255, 0))
    alpha = Image.new('L', (w, h), 0)
    px = alpha.load()
    for x in range(w):
        fx = 1 - abs(x / (w - 1) - 0.5) * 2
        for y in range(h):
            fy = 1 - abs((y + 0.5) / h - 0.5) * 2
            px[x, y] = int(255 * (fx ** 1.6) * (fy ** 5))
    out.putalpha(alpha)
    return out


def ffmpeg(*args):
    subprocess.run([str(FF), '-v', 'error', '-nostdin', '-y', *args], check=True)


def tts(text, dst):
    script = TMP / 'tts.ps1'
    script.write_text(
        'Add-Type -AssemblyName System.Speech\r\n'
        '$s = New-Object System.Speech.Synthesis.SpeechSynthesizer\r\n'
        '$s.SelectVoice("Microsoft Zira Desktop")\r\n'
        '$s.Rate = -2\r\n'
        '$s.SetOutputToWaveFile($args[1])\r\n'
        '$s.Speak($args[0])\r\n'
        '$s.Dispose()\r\n', encoding='utf-8')
    subprocess.run(['powershell', '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', str(script), text, str(dst)],
                   check=True)


def sound(level, phrase):
    TMP.mkdir(parents=True, exist_ok=True)
    own = [p for ext in ('mp3', 'wav', 'ogg') for p in [VOICE / f'{level}.{ext}'] if p.is_file()]
    voice = TMP / f'voice{level}.wav'
    if own:
        ffmpeg('-i', str(own[0]), '-ac', '1', '-ar', '44100', str(voice))
        shape = 'anull'
    else:
        raw = TMP / f'tts{level}.wav'
        tts(phrase, raw)
        ffmpeg('-i', str(raw), '-ac', '1', '-ar', '44100', str(voice))
        # Deeper announcer: pitch x0.78 (tempo kept), presence and low body.
        shape = ('asetrate=44100*0.78,aresample=44100,atempo=1.12,'
                 'equalizer=f=140:t=q:w=1:g=5,equalizer=f=3000:t=q:w=1.2:g=4')
    hit = TMP / f'hit{level}.wav'
    # Low boom + short noise crack, bigger for higher levels.
    depth = 0.55 + 0.12 * (level - 2)
    ffmpeg('-f', 'lavfi', '-i',
           f"aevalsrc='{depth}*sin(2*PI*(38+70*exp(-t*9))*t)*exp(-t*4.5)+0.35*(random(0)*2-1)*exp(-t*28)':s=44100:d=1.2",
           '-ac', '1', str(hit))
    mix = TMP / f'mix{level}.wav'
    ffmpeg('-i', str(voice), '-i', str(hit), '-filter_complex',
           f'[0:a]{shape},silenceremove=start_periods=1:start_threshold=-45dB,adelay=90,'
           'aecho=0.8:0.6:60|140:0.35|0.22[v];'
           '[1:a]lowpass=f=900[h];[v][h]amix=inputs=2:duration=longest:normalize=0,'
           'loudnorm=I=-12:TP=-1.0:LRA=7,afade=t=out:st=1.9:d=0.5,atrim=0:2.4', '-ar', '44100', str(mix))
    dst = SND / f'wos_multikill_{level}.mp3'
    ffmpeg('-i', str(mix), '-ac', '1', '-c:a', 'libmp3lame', '-b:a', '96k', str(dst))
    return dst, bool(own)


def main():
    TEX.mkdir(parents=True, exist_ok=True)
    TMP.mkdir(parents=True, exist_ok=True)
    prev = Image.new('RGBA', (1024, 128 * 4 + 140), (60, 64, 70, 255))
    for i, (level, (text, colour, phrase)) in enumerate(LEVELS.items()):
        art = banner(text, colour)
        (TEX / f'KF_Multi{level}.blp').write_bytes(blp_encode(art, quality=88))
        prev.alpha_composite(art.resize((512, 128)), (0, i * 128))
        dst, own = sound(level, phrase)
        print(f'{text}: {dst.name} ({"own voice" if own else "TTS"})')
    b, f = burst(), flare()
    (TEX / 'KF_Burst.blp').write_bytes(blp_encode(b, quality=90))
    (TEX / 'KF_Flare.blp').write_bytes(blp_encode(f, quality=90))
    tinted = Image.new('RGBA', b.size, (255, 150, 40, 0))
    tinted.putalpha(b.getchannel('A'))
    prev.alpha_composite(tinted.resize((256, 256)), (640, 40))
    prev.alpha_composite(f.resize((512, 32)), (0, 128 * 4 + 50))
    prev.save(ROOT / 'assets' / 'multikill_preview.png')


if __name__ == '__main__':
    main()

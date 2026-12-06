"""Ricardo voices and ability sounds (2026-11-23): WAV from the user's folder Desktop/RIcardo -> MP3 in
assets/RicardoTest/war3mapImported (imported into Heroes/Ricardo.w3x by ricardo_test_archive.py).

Names (02.12): Hero_Ricardo_<slot><N>.mp3 (prefix like Tomioka), T2 ability = Hero_Ricardo_T2_<N>.mp3 (MAP slot "TT<N>") - voice lines first,
then the ability effects of that slot. Unused ones live in assets/ricardo_sounds_unused (not in the TEST map).
  voices  -8.5 LUFS mono 128k (loudest MAIN heroes ~ -8.8);
  effects -10 LUFS mono 128k (MAIN median);
  T passive soundtrack Hero_Ricardo_Music1.mp3 -10 LUFS stereo 160k, first 30 s with a fade-out.
There is no death line in the folder: Hero_Ricardo_Death is the short "hmph" of RicardoT2-1.wav.

    python tools/build_ricardo_sounds.py
"""
from pathlib import Path
import re
import subprocess
import sys
import time

ROOT = Path(__file__).resolve().parents[1]
SRC = Path(r'C:\Users\Gear\Desktop\RIcardo')
OUT = ROOT/'assets/RicardoTest/war3mapImported'
FF = Path.home()/'.cache/frostnova-audio/ffmpeg.exe'
VOICE, SFX, MUSIC = -8.5, -10, -10  # 2026-11-30: louder (other heroes: median -10, voices up to -8.8)
MUSIC_LEN, MUSIC_FADE = 30.0, 2.5  # BGM: first 30 s, fade-out over the last 2.5 s
# target name -> (source wav, loudness)
MAP = {
    'Q1': ('RicardoQ', VOICE), 'Q2': ('RicardoQ1sfx', SFX), 'Q3': ('RicardoQ2sfx', SFX), 'Q4': ('RicardoQ3sfx', SFX),
    'W1': ('RicardoW', VOICE), 'W2': ('RicardoW1sfx', SFX), 'W3': ('RicardoW2sfx', SFX), 'W4': ('RicardoW3sfx', SFX),
    'E1': ('RicardoE1', VOICE), 'E2': ('RicardoE2', VOICE), 'E3': ('RicardoEsfx1', SFX), 'E4': ('RicardoEsfx2', SFX),
    'E5': ('RicardoEsfx3', SFX),
    'R1': ('RicardoR', VOICE), 'R2': ('RicardoR1sfx', SFX), 'R3': ('RicardoR2sfx', SFX), 'R4': ('RicardoR3sfx', SFX),
    'T1': ('RicardoT1', VOICE), 'T2': ('RicardoT1-1sfx', SFX), 'T3': ('RicardoT1-2sfx', SFX),
    # T2 (COMPLETE AND TOTAL EXTERMINATION!!!) = slot "TT": 2 voices, 5 effects
    'TT1': ('RicardoT2-1', VOICE), 'TT2': ('RicardoT2-4', VOICE), 'TT3': ('RicardoT2-1sfx', SFX),
    'TT4': ('RicardoT2-2sfx', SFX), 'TT5': ('RicardoT2-3sfx', SFX), 'TT6': ('RicardoT2-4sfx', SFX),
    'TT7': ('RicardoT2-5sfx', SFX),
    'G1': ('RicardoG', VOICE), 'G2': ('RicardoG1sfx', SFX), 'G3': ('RicardoG2sfx', SFX),
    # 2026-11-29: pick lines = Ricardo voicelines from limbuscompany.wiki.gg (Category:Ricardo_Voiceline_Files),
    # saved to Desktop/RIcardo/wiki_voices; the old RicardoIntro1..5 are no longer used.
    'Pick1': ('wiki_voices/7SV-022', VOICE), 'Pick2': ('wiki_voices/7SV-025', VOICE),
    'Pick3': ('wiki_voices/7SV-024-3', VOICE), 'Pick4': ('wiki_voices/7SV-023-1', VOICE),
    'Pick5': ('wiki_voices/7SV-023-2', VOICE),
    'Death': ('RicardoT2-1', VOICE),
    # 2026-11-29: Limbus UI sounds from the user's downloads (copied to Desktop/RIcardo/downloads):
    'T4': ('downloads/stagger-limbus-company.mp3', SFX),   # T landing (instead of T3)
    'G4': ('downloads/parry-win-limbus.mp3', SFX),         # G counter triggered
    'F1': ('downloads/limbus-company-coin.mp3', SFX),      # +1 Vendetta mark
    'TT8': ('downloads/middle-toujou.mp3', SFX),           # T2 cast
}
# 2026-12-02: long voice files split into separate phrases (source, loudness, start, end in s; end None = to the end).
# R (RicardoR, 3 phrases): R1 kick, R5 throw down, R6 final stomp.
# RicardoT2-1: TT1 short "hmph", TT9 the phrase (T passive window opens). RicardoT2-4: TT2 first half, TT10 second.
PHRASES = {
    'R1': ('RicardoR', VOICE, 0.0, 1.05), 'R5': ('RicardoR', VOICE, 1.08, 2.05), 'R6': ('RicardoR', VOICE, 2.45, None),
    'TT1': ('RicardoT2-1', VOICE, 0.55, 1.25), 'TT9': ('RicardoT2-1', VOICE, 1.40, None),
    'TT2': ('RicardoT2-4', VOICE, 0.0, 0.66), 'TT10': ('RicardoT2-4', VOICE, 0.72, None),
}
for _slot, (_name, _loud, _a, _b) in PHRASES.items():
    MAP[_slot] = (_name, _loud, _a, _b)


def measure(src, pre):
    """Integrated loudness (LUFS) of src after the pre-filter chain."""
    r = subprocess.run([str(FF), '-hide_banner', '-nostdin', '-i', str(src), '-af', f'{pre}ebur128', '-f', 'null', '-'],
                       capture_output=True, text=True, errors='replace')
    return float(re.findall(r'I:\s+(-?[\d.]+) LUFS', r.stderr)[-1])


def convert(src, dst, loudness, stereo=False, bitrate='128k', trim=None):
    # 2026-11-30: linear gain to the target + limiter (loudnorm on short clips undershot by 3-6 dB:
    # Ricardo was -13..-15 LUFS vs -10 median of the other heroes); BGM cut to MUSIC_LEN s with a fade-out.
    if loudness == MUSIC:
        pre = f'atrim=0:{MUSIC_LEN},afade=t=out:st={MUSIC_LEN - MUSIC_FADE}:d={MUSIC_FADE},'
    else:
        pre = 'silenceremove=start_periods=1:start_threshold=-50dB,'
    if trim:
        a, b = trim
        pre = (f'atrim=start={a}' + (f':end={b}' if b else '') + ',asetpts=PTS-STARTPTS,'
               'afade=t=in:d=0.015,areverse,afade=t=in:d=0.04,areverse,' + pre)
    gain = loudness - measure(src, pre)
    for attempt in range(4):  # the limiter eats transients of short hits: top up by the measured shortfall
        tmp = dst.with_name(f'{dst.stem}.tmp{attempt}.mp3')  # fresh file each pass (Windows keeps the last one busy)
        subprocess.run([str(FF), '-v', 'error', '-nostdin', '-y', '-i', str(src), '-af',
                        f'{pre}volume={gain:.2f}dB,alimiter=limit=0.89:level=false', '-ar', '44100',
                        '-ac', '2' if stereo else '1', '-c:a', 'libmp3lame', '-b:a', bitrate, str(tmp)], check=True)
        short = loudness - measure(tmp, '')
        best = tmp
        if short < 0.4 or gain > 24:
            break
        gain += short * 1.3
    for attempt in range(20):
        try:
            best.replace(dst)
            break
        except PermissionError:
            time.sleep(0.25)
    for left in dst.parent.glob(f'{dst.stem}.tmp*.mp3'):
        try:
            left.unlink()
        except OSError:
            pass


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    only = set(sys.argv[1:])  # optional: rebuild only these slots (e.g. R1 R5 R6)
    for slot, (name, loudness, *trim) in MAP.items():
        if only and slot not in only:
            continue
        name = f'T2_{slot[2:]}' if slot.startswith('TT') else slot
        dst = OUT/f'Hero_Ricardo_{name}.mp3'
        convert(SRC/(name if '.' in Path(name).name else f'{name}.wav'), dst, loudness, trim=tuple(trim) or None)
        print(dst.name, dst.stat().st_size)
    if only:
        return
    dst = OUT/'Hero_Ricardo_Music1.mp3'
    convert(SRC/'RicardoT2BGM.wav', dst, MUSIC, stereo=True, bitrate='160k')
    print(dst.name, dst.stat().st_size)


if __name__ == '__main__':
    main()

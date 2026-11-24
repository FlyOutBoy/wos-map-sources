"""Ricardo voices and ability sounds (2026-11-23): WAV from the user's folder Desktop/RIcardo -> MP3 in
assets/RicardoTest/war3mapImported (imported into Heroes/Ricardo.w3x by ricardo_test_archive.py).

Names: Hero_Ricardo_<slot><N>.mp3 - voice lines first, then the ability effects of that slot.
  voices  -9 LUFS mono 128k (as Altair/Nahida voices, MAIN ~ -8.8);
  effects -12 LUFS mono 128k;
  T passive soundtrack Hero_Ricardo_Music1.mp3 -16 LUFS stereo 160k.
There is no death line in the folder: Hero_Ricardo_Death is the short "hmph" of RicardoT2-1.wav.

    python tools/build_ricardo_sounds.py
"""
from pathlib import Path
import subprocess

ROOT = Path(__file__).resolve().parents[1]
SRC = Path(r'C:\Users\Gear\Desktop\RIcardo')
OUT = ROOT/'assets/RicardoTest/war3mapImported'
FF = Path.home()/'.cache/frostnova-audio/ffmpeg.exe'
VOICE, SFX, MUSIC = -9, -12, -16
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
    'Pick1': ('RicardoIntro1', VOICE), 'Pick2': ('RicardoIntro2', VOICE), 'Pick3': ('RicardoIntro3', VOICE),
    'Pick4': ('RicardoIntro4', VOICE), 'Pick5': ('RicardoIntro5', VOICE),
    'Death': ('RicardoT2-1', VOICE),
}


def convert(src, dst, loudness, stereo=False, bitrate='128k'):
    trim = 'silenceremove=start_periods=1:start_threshold=-50dB,' if loudness != MUSIC else ''
    subprocess.run([str(FF), '-v', 'error', '-nostdin', '-y', '-i', str(src), '-af',
                    f'{trim}loudnorm=I={loudness}:TP=-1:LRA=11', '-ar', '44100', '-ac', '2' if stereo else '1',
                    '-c:a', 'libmp3lame', '-b:a', bitrate, str(dst)], check=True)


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    for slot, (name, loudness) in MAP.items():
        dst = OUT/f'Hero_Ricardo_{slot}.mp3'
        convert(SRC/f'{name}.wav', dst, loudness)
        print(dst.name, dst.stat().st_size)
    dst = OUT/'Hero_Ricardo_Music1.mp3'
    convert(SRC/'RicardoT2BGM.wav', dst, MUSIC, stereo=True, bitrate='160k')
    print(dst.name, dst.stat().st_size)


if __name__ == '__main__':
    main()

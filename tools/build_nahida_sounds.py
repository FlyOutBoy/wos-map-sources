"""Nahida voice lines (2026-11-17): Japanese VO from the Genshin Impact wiki (Nahida/Voice-Overs/Japanese),
downloaded to Desktop/Nahida Sounds/web/ogg, converted to MP3 at -9 LUFS (like the Altair voices, MAIN ~-8.8).

    python tools/build_nahida_sounds.py
    python tools/build_nahida_sounds.py --sfx-from PATH_TO_GAMEPLAY_CLIP

The SFX timestamps refer to the 1:38 gameplay preview at https://streamable.com/nckpur
(audio track also at https://v.redd.it/f8jo6flisnq91/DASH_audio.mp4).
"""
import argparse
from pathlib import Path
import re
import subprocess

ROOT = Path(__file__).resolve().parents[1]
SRC = Path(r'C:\Users\Gear\Desktop\Nahida Sounds\web\ogg')
OUT = ROOT/'assets/NahidaTest/war3mapImported'
FF = Path.home()/'.cache/frostnova-audio/ffmpeg.exe'
MAP = {
    'Q1': 'Elemental_Skill_1_02',   # 蔓延りなさい。
    'Q2': 'Elemental_Skill_1_03',   # 痛くしちゃうかも。
    'Q3': 'Elemental_Skill_1_04',   # ふふっ！
    'W1': 'Elemental_Skill_1_01',   # 覚えたわよ。
    'W2': 'Elemental_Skill_1_06',   # ぜんぶ丸見えね。
    'E1': 'Elemental_Skill_1_05',   # 手をつなぎましょう～
    'R1': 'Elemental_Burst_02',     # 知識を、あなたにも。
    'T1': 'Elemental_Burst_01',     # 私のおうちにいらっしゃい。
    'T2': 'Elemental_Burst_03',     # これこそが知恵の殿堂――
    'G1': 'Ally_at_Low_HP_01',      # 私が何とかするわ。
    'G2': 'Ally_at_Low_HP_02',      # やせ我慢しないで。
    'Pick1': 'Joining_Party_01',
    'Pick2': 'Joining_Party_02',
    'Pick3': 'Joining_Party_03',
    'Pick4': 'Chat_-_Invitation',   # することがないなら、私が遊びに連れていってあげましょうか？ (MAIN 17.11)
    'Pick5': 'Chat_-_Concerns',     # 何か悩み事？一緒に考えてあげるわ。 (MAIN 17.11)
    'Death': 'Fallen_01',
}

# Start and end timestamps (seconds) in the gameplay preview, then output peak (dBFS).
SFX = {
    'Q': (61.98, 63.23, -7),       # Akara's final strike
    'W': (65.19, 66.25, -9),       # All Schemes to Know enters aiming mode
    'E': (69.80, 70.59, -10),      # Aiming release and link flash
    'R': (57.72, 58.86, -9),       # Dendro sweep
    'T': (74.38, 77.43, -8),       # Illusory Heart opens the Shrine of Maya
    'F': (44.01, 44.56, -14),      # Short Akara hit
    'G': (45.17, 45.72, -12),      # Light Dendro pulse
    'Rescue': (47.70, 48.64, -10), # Dendro pulse and bloom
}


def build_sfx(source, output):
    output.mkdir(parents=True, exist_ok=True)
    for cue, (start, end, peak) in SFX.items():
        destination = output/f'NahidaSfx_{cue}.mp3'
        duration = end-start
        fade_out = min(0.29, duration*0.26)
        filters = (f'pan=mono|c0=0.5*c0+0.5*c1,highpass=f=95,afade=t=in:d=0.018,'
                   f'afade=t=out:st={duration-fade_out:.3f}:d={fade_out:.3f}')
        segment = [str(FF), '-hide_banner', '-nostdin', '-ss', str(start), '-i', str(source),
                   '-t', f'{duration:.3f}', '-map', '0:a:0']
        analysis = subprocess.run([*segment, '-af', filters+',volumedetect', '-f', 'null', '-'],
                                  check=True, capture_output=True, text=True)
        maximum = re.search(r'max_volume: ([-\d.]+) dB', analysis.stderr)
        if maximum is None or float(maximum[1]) < -42.0:
            raise ValueError(f'{cue}: the expected game sound is missing from the source')
        gain = peak-float(maximum[1])
        subprocess.run([*segment, '-v', 'error', '-y', '-af', f'{filters},volume={gain:.1f}dB',
                        '-ar', '44100', '-c:a', 'libmp3lame', '-b:a', '96k', str(destination)], check=True)
        print(destination.name, destination.stat().st_size)


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    for slot, name in MAP.items():
        src = SRC/f'VO_JA_Nahida_{name}.ogg'
        dst = OUT/f'Hero_Nahida_{slot}.mp3'
        subprocess.run([str(FF), '-v', 'error', '-nostdin', '-y', '-i', str(src), '-af',
                        'silenceremove=start_periods=1:start_threshold=-50dB,loudnorm=I=-9:TP=-1:LRA=11',
                        '-ar', '44100', '-ac', '1', '-c:a', 'libmp3lame', '-b:a', '128k', str(dst)], check=True)
        print(dst.name, dst.stat().st_size)


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--sfx-from', type=Path, help='Extract ability sounds from the gameplay preview')
    parser.add_argument('--output', type=Path, default=OUT)
    args = parser.parse_args()
    if args.sfx_from:
        build_sfx(args.sfx_from, args.output)
    else:
        main()

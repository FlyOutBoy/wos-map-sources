"""Ricardo sounds cut from the YouTube skills showcase (2026-12-02), user request.

Video: "The Middle Big Brother Ricardo (Nocturnal Sweeping) - Skills Showcase | Limbus Company" (UgoaZElQoIM).
The audio has game BGM under everything, so the clips are cut around the events that rise above the music bed
(3 s running median + 6 dB), 0.2 s before / 0.5 s after each event, peak-normalised to -1 dBFS, MP3 mono 128k.
Skill boundaries come from a frame contact sheet of the video (skill name shown on screen).

Outputs:
  Desktop/Ricardo_YouTube_Sounds/<NN>_<Skill>_<k>.mp3   and  <NN>_<Skill>_FULL.mp3 (whole skill)
  assets/RicardoTest/war3mapImported/Hero_Ricardo_YT_<Skill>_<k>.mp3 (imported by ricardo_test_archive.py)

    python tools/cut_ricardo_youtube.py <video.wav>
"""
from pathlib import Path
import subprocess
import sys
import numpy as np
import imageio_ffmpeg

ROOT = Path(__file__).resolve().parents[1]
FF = imageio_ffmpeg.get_ffmpeg_exe()
DESK = Path.home()/'Desktop/Ricardo_YouTube_Sounds'
ASSETS = ROOT/'assets/ricardo_sounds_unused'  # 02.12: clips are not used by the code — kept out of the TEST packet
SR = 16000
# skill name, start, end (s) — from the contact sheet
SKILLS = [
    ('Punching', 19.5, 29.6),
    ('Kicking', 29.6, 35.5),
    ('Payback', 35.5, 45.5),
    ('WatchYourBack', 45.5, 55.6),
    ('Assemble', 55.6, 65.0),
    ('NoMoreTests', 65.0, 77.5),
    ('PromisedSuffering', 77.5, 96.5),
    ('EnoughGames', 96.5, 101.5),
    ('CompleteAndTotalExtermination', 101.5, 121.0),
]
PRE, POST = 0.2, 0.5


def envelope(src):
    raw = subprocess.run([FF, '-loglevel', 'error', '-i', str(src), '-ac', '1', '-ar', str(SR), '-f', 's16le', '-'],
                         capture_output=True, check=True).stdout
    a = np.frombuffer(raw, np.int16).astype(np.float32)/32768
    n = len(a)//160
    return 20*np.log10(np.sqrt((a[:n*160].reshape(n, 160)**2).mean(1))+1e-9)


def events(db):
    pad = np.pad(db, 150, mode='edge')
    base = np.array([np.median(pad[i:i+301]) for i in range(len(db))])
    on = db - base > 6
    segs, s, gap = [], None, 0
    for i, v in enumerate(on):
        if v:
            s = i if s is None else s
            gap, e = 0, i
        elif s is not None:
            gap += 1
            if gap >= 25:
                segs.append((s/100, e/100))
                s = None
    return [(s, e) for s, e in segs if e - s >= 0.05]


def cut(src, start, end, dst):
    dst.parent.mkdir(parents=True, exist_ok=True)
    fade = min(0.08, (end - start)/4)
    af = f'afade=t=in:d=0.02,afade=t=out:st={end - start - fade:.3f}:d={fade:.3f}'
    peak = subprocess.run([FF, '-hide_banner', '-nostdin', '-ss', f'{start:.3f}', '-to', f'{end:.3f}', '-i', str(src),
                           '-af', af + ',volumedetect', '-f', 'null', '-'], capture_output=True, text=True, errors='replace')
    mx = float(peak.stderr.split('max_volume:')[1].split('dB')[0])
    subprocess.run([FF, '-v', 'error', '-nostdin', '-y', '-ss', f'{start:.3f}', '-to', f'{end:.3f}', '-i', str(src),
                    '-af', f'{af},volume={-1.0 - mx:.2f}dB', '-ar', '44100', '-ac', '1', '-c:a', 'libmp3lame',
                    '-b:a', '128k', str(dst)], check=True)


def main(src):
    src = Path(src)
    evs = events(envelope(src))
    total = 0
    for n, (name, a, b) in enumerate(SKILLS, 1):
        cut(src, a, b, DESK/f'{n:02d}_{name}_FULL.mp3')
        k = 0
        for s, e in evs:
            if a <= s < b:
                k += 1
                start, end = max(a, s - PRE), min(b + POST, e + POST)
                cut(src, start, end, DESK/f'{n:02d}_{name}_{k}.mp3')
                cut(src, start, end, ASSETS/f'Hero_Ricardo_YT_{name}_{k}.mp3')
                total += 1
        print(f'{n:02d} {name}: {k} clips')
    print(f'{total} clips -> {DESK} and {ASSETS}')


if __name__ == '__main__':
    main(sys.argv[1])

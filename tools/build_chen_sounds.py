"""Ch'en voices (2026-12-06): Arknights JP voice lines (PRTS wiki, torappu.prts.wiki/assets/audio/voice/char_010_chen/
cn_NNN.wav, saved to assets/chen_sounds_src/prts_jp) -> MP3 in assets/ChenTest/war3mapImported (imported into
Heroes/Chen.w3x by chen_test_archive.py). Same loudness as the other heroes (build_ricardo_sounds.convert):
voices -8.5 LUFS mono 128k. Sword / impact effects are MAIN sounds referenced from Chen.j directly.

  Pick1 cn_021 "Kochira Chen."           Pick2 cn_022 "Itsudemo ikeru."     Pick3 cn_017 "Mou man tai."
  Pick4 cn_042 "Mu, Doctor ka."           Pick5 cn_019 "Souin, sentou junbi."
  Q1 cn_025 "Zan!"   W1 cn_026 "Sen!"   W2 cn_027 "Buki wo orose!" (Fleeting Night, silence)
  E1 cn_023 "Iku zo."  E2 cn_024 "Sugu ni katazukeru."   R1 cn_028 "Nameru na yo."
  T1 cn_030 (who gave you the confidence to face me?)   T2 cn_020 (ready? then, as planned)
  F1 cn_034 "Oi! Nani wo suru!" (guard after a hit)     Death cn_032 (retreat in order, keep the formation)

    python tools/build_chen_sounds.py [slot ...]
"""
from pathlib import Path
import sys

sys.path.insert(0, str(Path(__file__).resolve().parent))
from build_ricardo_sounds import VOICE, convert  # noqa: E402

ROOT = Path(__file__).resolve().parents[1]
SRC = ROOT/'assets/chen_sounds_src/prts_jp'
OUT = ROOT/'assets/ChenTest/war3mapImported'
MAP = {
    'Pick1': 'cn_021', 'Pick2': 'cn_022', 'Pick3': 'cn_017', 'Pick4': 'cn_042', 'Pick5': 'cn_019',
    'Q1': 'cn_025', 'W1': 'cn_026', 'W2': 'cn_027', 'E1': 'cn_023', 'E2': 'cn_024', 'R1': 'cn_028',
    'T1': 'cn_030', 'T2': 'cn_020', 'F1': 'cn_034', 'Death': 'cn_032',
}


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    only = set(sys.argv[1:])
    for slot, name in MAP.items():
        if only and slot not in only:
            continue
        dst = OUT/f'Hero_Chen_{slot}.mp3'
        convert(SRC/f'{name}.wav', dst, VOICE)
        print(dst.name, dst.stat().st_size)


if __name__ == '__main__':
    main()

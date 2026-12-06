"""Drop redundant keys of linear bone tracks in MDX v800 (baked per-frame animations of ripped models, 2026-12-02).

A key is removed only when linear interpolation (slerp for rotations) between the kept neighbours reproduces it within
the tolerance. Per sequence: the first and last key inside [start, end] are always kept, keys outside every sequence
and global-sequence / non-linear tracks are left as they are.

    python tools/mdx800_keyreduce.py in.mdx out.mdx [--rot 0.0035] [--tr 0.05] [--sc 0.001]
"""
import argparse
import sys
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parent))
import mdx800 as m  # noqa: E402


def slerp(a, b, t):
    a, b = np.asarray(a, float), np.asarray(b, float)
    d = float(a @ b)
    if d < 0:
        b, d = -b, -d
    if d > 0.9995:
        q = a + (b - a) * t
        return q / np.linalg.norm(q)
    th = np.arccos(min(1.0, d))
    return (np.sin((1 - t) * th) * a + np.sin(t * th) * b) / np.sin(th)


def err(tag, a, b, t, v):
    if tag == b'KGRT':
        q = slerp(a, b, t)
        v = np.asarray(v, float)
        return 2 * np.arccos(min(1.0, abs(float(q @ v)) / max(1e-12, np.linalg.norm(v))))
    a, b, v = np.asarray(a, float), np.asarray(b, float), np.asarray(v, float)
    return float(np.max(np.abs(a + (b - a) * t - v)))


def reduce_run(tag, keys, tol):
    """keys: list of [time, value, ...] inside one sequence; greedy longest segments."""
    if len(keys) <= 2:
        return keys
    out, a = [keys[0]], 0
    while a < len(keys) - 1:
        b = a + 1
        while b + 1 < len(keys):
            c = b + 1
            ta, tc = keys[a][0], keys[c][0]
            if all(err(tag, keys[a][1], keys[c][1], (keys[i][0] - ta) / max(1, tc - ta), keys[i][1]) <= tol
                   for i in range(a + 1, c)):
                b = c
            else:
                break
        out.append(keys[b])
        a = b
    return out


def reduce_track(tr, seqs, tols):
    if tr.interp != 1 or tr.gseq != -1 or tr.tag not in tols:
        return 0
    before = len(tr.keys)
    keep, used = [], set()
    for s, e in seqs:
        run = [k for k in tr.keys if s <= k[0] <= e]
        used.update(id(k) for k in run)
        keep += reduce_run(tr.tag, run, tols[tr.tag])
    keep += [k for k in tr.keys if id(k) not in used]
    uniq = {}
    for k in keep:
        uniq.setdefault(k[0], k)
    tr.keys = [uniq[t] for t in sorted(uniq)]
    return before - len(tr.keys)


def reduce_model(data, rot=0.0035, tr=0.05, sc=0.001):
    chunks = m.read_chunks(data)
    seqs = [(s[1], s[2]) for s in m.parse_seqs(m.chunk(chunks, b'SEQS')[1])]
    tols = {b'KGRT': rot, b'KGTR': tr, b'KGSC': sc}
    removed = total = 0
    for chunk in chunks:
        if chunk[0] == b'BONE':
            bones = m.parse_bones(chunk[1])
            for node, *_ in bones:
                for t in node.tracks:
                    total += len(t.keys)
                    removed += reduce_track(t, seqs, tols)
            chunk[1] = bytearray(m.pack_bones(bones))
        elif chunk[0] == b'HELP':
            helpers = m.parse_helpers(chunk[1])
            for node in helpers:
                for t in node.tracks:
                    total += len(t.keys)
                    removed += reduce_track(t, seqs, tols)
            chunk[1] = bytearray(m.pack_helpers(helpers))
    return m.write_chunks(chunks), removed, total


if __name__ == '__main__':
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument('src')
    ap.add_argument('dst')
    ap.add_argument('--rot', type=float, default=0.0035)
    ap.add_argument('--tr', type=float, default=0.05)
    ap.add_argument('--sc', type=float, default=0.001)
    a = ap.parse_args()
    new, removed, total = reduce_model(Path(a.src).read_bytes(), a.rot, a.tr, a.sc)
    Path(a.dst).write_bytes(new)
    print(f'keys {total} -> {total - removed}; {len(Path(a.src).read_bytes())} -> {len(new)} bytes')

"""Geometry reduction for MDX v800 models without moving vertices (2026-12-02).

Half-edge collapse by quadric error (Garland-Heckbert): a vertex is merged INTO a neighbour, so every kept vertex
keeps its own position, normal, UV and bone group - skinning and texturing of what remains are untouched.
Constraints: seam/border vertices (edge with != 2 faces: UV seams, hard edges, open borders) never move, both ends
must share the vertex group (GNDX) and roughly the normal, no triangle may flip, the link condition keeps the mesh
manifold. Non-triangle geosets are left as they are.

    python tools/mdx800_decimate.py in.mdx out.mdx 0.5 [--min-faces 60]
"""
from collections import defaultdict
import argparse
import heapq
import struct
import sys
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parent))
import mdx800 as m  # noqa: E402


def parse_geoset(raw):
    """raw = one geoset including its inclusive size. Returns dict with arrays + the untouched MTGC..extents block."""
    g, q, end = {'uvs': []}, 4, len(raw)
    while q < end:
        tag = raw[q:q+4]
        n = struct.unpack_from('<I', raw, q+4)[0]
        if tag in (b'VRTX', b'NRMS'):
            g[tag] = np.frombuffer(raw[q+8:q+8+12*n], '<f4').reshape(-1, 3).copy()
            q += 8 + 12*n
        elif tag in (b'PTYP', b'PCNT'):
            g[tag] = struct.unpack_from('<%dI' % n, raw, q+8)
            q += 8 + 4*n
        elif tag == b'PVTX':
            g[tag] = np.frombuffer(raw[q+8:q+8+2*n], '<u2').copy()
            q += 8 + 2*n
        elif tag == b'GNDX':
            g[tag] = np.frombuffer(raw[q+8:q+8+n], 'u1').copy()
            q += 8 + n
        elif tag == b'MTGC':
            start = q
            q += 8 + 4*n
            n2 = struct.unpack_from('<I', raw, q+4)[0]   # MATS
            q += 8 + 4*n2 + 12 + 28                       # MATS, material/selection group/flags, bounds
            ne = struct.unpack_from('<I', raw, q)[0]
            q += 4 + 28*ne
            g['block'] = raw[start:q]
        elif tag == b'UVAS':
            q += 8
        elif tag == b'UVBS':
            g['uvs'].append(np.frombuffer(raw[q+8:q+8+8*n], '<f4').reshape(-1, 2).copy())
            q += 8 + 8*n
        else:
            raise ValueError(f'unknown geoset tag {tag!r}')
    return g


def pack_geoset(g):
    body = bytearray()
    body += b'VRTX' + struct.pack('<I', len(g[b'VRTX'])) + g[b'VRTX'].astype('<f4').tobytes()
    body += b'NRMS' + struct.pack('<I', len(g[b'NRMS'])) + g[b'NRMS'].astype('<f4').tobytes()
    body += b'PTYP' + struct.pack('<I', len(g[b'PTYP'])) + struct.pack('<%dI' % len(g[b'PTYP']), *g[b'PTYP'])
    body += b'PCNT' + struct.pack('<I', len(g[b'PCNT'])) + struct.pack('<%dI' % len(g[b'PCNT']), *g[b'PCNT'])
    body += b'PVTX' + struct.pack('<I', len(g[b'PVTX'])) + g[b'PVTX'].astype('<u2').tobytes()
    body += b'GNDX' + struct.pack('<I', len(g[b'GNDX'])) + g[b'GNDX'].astype('u1').tobytes()
    body += g['block']
    body += b'UVAS' + struct.pack('<I', len(g['uvs']))
    for uv in g['uvs']:
        body += b'UVBS' + struct.pack('<I', len(uv)) + uv.astype('<f4').tobytes()
    return struct.pack('<I', len(body) + 4) + bytes(body)


def split_geosets(body):
    out, p = [], 0
    while p < len(body):
        size = struct.unpack_from('<I', body, p)[0]
        out.append(bytes(body[p:p+size]))
        p += size
    return out


def decimate(P, F, group, normals, ratio, min_faces=60, normal_dot=0.5, flip_dot=0.2):
    """P (n,3), F (m,3) int. Returns kept faces (k,3) in old vertex indices."""
    n, m = len(P), len(F)
    target = max(min_faces, int(m * ratio))
    if m <= target:
        return F
    faces = F.astype(np.int64).copy()
    alive_f = np.ones(m, bool)
    vf = [set() for _ in range(n)]
    for i, f in enumerate(faces):
        for v in f:
            vf[v].add(i)
    Q = np.zeros((n, 4, 4))
    fn = np.cross(P[faces[:, 1]] - P[faces[:, 0]], P[faces[:, 2]] - P[faces[:, 0]])
    area = np.linalg.norm(fn, axis=1)
    ok = area > 1e-12
    unit = np.zeros_like(fn)
    unit[ok] = fn[ok] / area[ok, None]
    d = -np.einsum('ij,ij->i', unit, P[faces[:, 0]])
    planes = np.c_[unit, d]
    K = np.einsum('i,ij,ik->ijk', area * 0.5, planes, planes)
    for c in range(3):
        np.add.at(Q, faces[:, c], K)
    ecount = defaultdict(int)
    for f in faces:
        for a, b in ((f[0], f[1]), (f[1], f[2]), (f[2], f[0])):
            ecount[(min(a, b), max(a, b))] += 1
    locked = np.zeros(n, bool)
    for (a, b), c in ecount.items():
        if c != 2:
            locked[a] = locked[b] = True
    nrm = normals / np.maximum(np.linalg.norm(normals, axis=1, keepdims=True), 1e-12)
    alive = np.ones(n, bool)
    version = np.zeros(n, np.int64)
    hom = np.c_[P, np.ones(n)]

    def neighbours(u):
        s = set()
        for f in vf[u]:
            s.update(faces[f].tolist())
        s.discard(u)
        return s

    def best(u):
        if locked[u] or not alive[u] or not vf[u]:
            return None
        cand = None
        for v in neighbours(u):
            if group[v] != group[u] or float(nrm[u] @ nrm[v]) < normal_dot:
                continue
            q = Q[u] + Q[v]
            cost = float(hom[v] @ q @ hom[v])
            if cand is None or cost < cand[0]:
                cand = (cost, v)
        return cand

    heap = []
    for u in range(n):
        c = best(u)
        if c:
            heap.append((c[0], u, c[1], 0))
    heapq.heapify(heap)
    nfaces = int(alive_f.sum())
    while heap and nfaces > target:
        cost, u, v, ver = heapq.heappop(heap)
        if not alive[u] or not alive[v] or ver != version[u]:
            continue
        shared = [f for f in vf[u] if v in faces[f]]
        if not shared:
            continue
        opposite = set()
        for f in shared:
            opposite.update(x for x in faces[f].tolist() if x not in (u, v))
        if neighbours(u) & neighbours(v) != opposite:
            version[u] += 1
            continue
        flip = False
        for f in vf[u]:
            if f in shared:
                continue
            tri = faces[f].copy()
            old = np.cross(P[tri[1]] - P[tri[0]], P[tri[2]] - P[tri[0]])
            tri[tri == u] = v
            new = np.cross(P[tri[1]] - P[tri[0]], P[tri[2]] - P[tri[0]])
            ln, lo = np.linalg.norm(new), np.linalg.norm(old)
            if ln < 1e-12 or float(old @ new) < flip_dot * ln * lo:
                flip = True
                break
        if flip:
            version[u] += 1
            continue
        for f in shared:
            alive_f[f] = False
            nfaces -= 1
            for x in faces[f]:
                vf[x].discard(f)
        for f in list(vf[u]):
            faces[f][faces[f] == u] = v
            vf[v].add(f)
        vf[u] = set()
        alive[u] = False
        Q[v] += Q[u]
        for w in neighbours(v) | {v}:
            version[w] += 1
            c = best(w)
            if c:
                heapq.heappush(heap, (c[0], w, c[1], version[w]))
    return faces[alive_f]


def decimate_wedges(P, F, group, normals, ratio, min_faces=60, normal_dot=0.5, flip_dot=0.2, same_group=False,
                    border_weight=4.0, slide_borders=True):
    """Seam-aware variant for meshes split at UV seams (every corner its own vertex, e.g. ripped hero models).
    Vertices with the same position/group/normal are one topological vertex with several wedges (UV copies).
    u -> v is allowed only when every wedge of u lies in a face removed by the collapse together with exactly one
    wedge of v (same UV island); that wedge replaces it. Open borders (by position) stay locked."""
    n, m = len(P), len(F)
    target = max(min_faces, int(m * ratio))
    if m <= target:
        return F
    key = {}
    pid = np.empty(n, np.int64)
    for i in range(n):
        k = P[i].tobytes() + bytes([int(group[i])]) + normals[i].tobytes()
        pid[i] = key.setdefault(k, len(key))
    npos = len(key)
    rep = np.zeros(npos, np.int64)
    rep[pid] = np.arange(n)
    PP = P[rep]
    faces = F.astype(np.int64).copy()          # wedge indices
    alive_f = np.ones(m, bool)
    vf = [set() for _ in range(npos)]
    for i, f in enumerate(faces):
        for w in f:
            vf[pid[w]].add(i)
    pf = pid[faces]
    fn = np.cross(PP[pf[:, 1]] - PP[pf[:, 0]], PP[pf[:, 2]] - PP[pf[:, 0]])
    area = np.linalg.norm(fn, axis=1)
    ok = area > 1e-12
    unit = np.zeros_like(fn)
    unit[ok] = fn[ok] / area[ok, None]
    planes = np.c_[unit, -np.einsum('ij,ij->i', unit, PP[pf[:, 0]])]
    Q = np.zeros((npos, 4, 4))
    K = np.einsum('i,ij,ik->ijk', area * 0.5, planes, planes)
    for c in range(3):
        np.add.at(Q, pf[:, c], K)
    ecount, eface = defaultdict(int), {}
    for i, f in enumerate(pf):
        for a, b in ((f[0], f[1]), (f[1], f[2]), (f[2], f[0])):
            ecount[(min(a, b), max(a, b))] += 1
            eface[(min(a, b), max(a, b))] = i
    # open borders (separate cloth/armour shells): a border vertex may slide only along its border, a border quadric
    # (plane through the edge, perpendicular to its face) keeps the outline; corners / non-manifold stay locked
    locked = np.zeros(npos, bool)
    bdeg = np.zeros(npos, np.int64)
    border = set()
    for (a, b), c in ecount.items():
        if c == 1:
            border.add((a, b))
            bdeg[a] += 1
            bdeg[b] += 1
            nb = np.cross(PP[b] - PP[a], unit[eface[(a, b)]])
            ln = np.linalg.norm(nb)
            if ln > 1e-9:
                nb /= ln
                pl = np.r_[nb, -float(nb @ PP[a])]
                Kb = np.outer(pl, pl) * float(np.sum((PP[b] - PP[a]) ** 2)) * border_weight
                Q[a] += Kb
                Q[b] += Kb
        elif c > 2:
            locked[a] = locked[b] = True
    locked |= (bdeg != 0) & ((bdeg != 2) | (not slide_borders))
    pgroup = np.asarray(group)[rep]
    nrm = normals[rep] / np.maximum(np.linalg.norm(normals[rep], axis=1, keepdims=True), 1e-12)
    alive = np.ones(npos, bool)
    version = np.zeros(npos, np.int64)
    hom = np.c_[PP, np.ones(npos)]

    def neighbours(u):
        s = set()
        for f in vf[u]:
            s.update(pid[faces[f]].tolist())
        s.discard(u)
        return s

    def best(u):
        if locked[u] or not alive[u] or not vf[u]:
            return None
        cand = None
        for v in neighbours(u):
            if (same_group and pgroup[v] != pgroup[u]) or float(nrm[u] @ nrm[v]) < normal_dot:
                continue
            if bdeg[u] and (min(u, v), max(u, v)) not in border:
                continue
            cost = float(hom[v] @ (Q[u] + Q[v]) @ hom[v])
            if pgroup[v] != pgroup[u]:
                cost = cost * 4 + 1e-3  # across a skin border only when nothing cheaper is left
            if cand is None or cost < cand[0]:
                cand = (cost, v)
        return cand

    heap = [(c[0], u, c[1], 0) for u in range(npos) for c in [best(u)] if c]
    heapq.heapify(heap)
    nfaces = m
    while heap and nfaces > target:
        cost, u, v, ver = heapq.heappop(heap)
        if not alive[u] or not alive[v] or ver != version[u]:
            continue
        shared = [f for f in vf[u] if v in pid[faces[f]]]
        if not shared:
            continue
        opposite = set()
        for f in shared:
            opposite.update(x for x in pid[faces[f]].tolist() if x not in (u, v))
        if neighbours(u) & neighbours(v) != opposite:
            version[u] += 1
            continue
        # wedge map u-wedge -> v-wedge through the removed faces
        wmap, bad = {}, False
        for f in shared:
            fu = [w for w in faces[f] if pid[w] == u][0]
            fv = [w for w in faces[f] if pid[w] == v][0]
            if wmap.setdefault(fu, fv) != fv:
                bad = True
        rest = [f for f in vf[u] if f not in shared]
        for f in rest:
            fu = [w for w in faces[f] if pid[w] == u][0]
            if fu not in wmap:
                bad = True
                break
        if not bad:
            for f in rest:
                tri = pid[faces[f]]
                old = np.cross(PP[tri[1]] - PP[tri[0]], PP[tri[2]] - PP[tri[0]])
                tri = np.where(tri == u, v, tri)
                new = np.cross(PP[tri[1]] - PP[tri[0]], PP[tri[2]] - PP[tri[0]])
                ln, lo = np.linalg.norm(new), np.linalg.norm(old)
                if ln < 1e-12 or float(old @ new) < flip_dot * ln * lo:
                    bad = True
                    break
        if bad:
            version[u] += 1
            continue
        for f in shared:
            alive_f[f] = False
            nfaces -= 1
            for w in faces[f]:
                vf[pid[w]].discard(f)
        for f in rest:
            for c in range(3):
                if pid[faces[f][c]] == u:
                    faces[f][c] = wmap[faces[f][c]]
            vf[v].add(f)
        vf[u] = set()
        alive[u] = False
        Q[v] += Q[u]
        for w in neighbours(v) | {v}:
            version[w] += 1
            c = best(w)
            if c:
                heapq.heappush(heap, (c[0], w, c[1], version[w]))
    return faces[alive_f]


def decimate_model(data, ratio, min_faces=60, skip=(), wedges=False):
    chunks = m.read_chunks(data)
    report = []
    for chunk in chunks:
        if chunk[0] != b'GEOS':
            continue
        out = bytearray()
        for gi, raw in enumerate(split_geosets(chunk[1])):
            g = parse_geoset(raw)
            if gi in skip or set(g[b'PTYP']) != {4} or len(g[b'PVTX']) % 3:
                out += raw
                continue
            F = g[b'PVTX'].reshape(-1, 3).astype(np.int64)
            kept = (decimate_wedges if wedges else decimate)(
                g[b'VRTX'].astype(float), F, g[b'GNDX'], g[b'NRMS'].astype(float), ratio, min_faces)
            used = np.unique(kept)
            remap = -np.ones(len(g[b'VRTX']), np.int64)
            remap[used] = np.arange(len(used))
            report.append((gi, len(g[b'VRTX']), len(used), len(F), len(kept)))
            g[b'VRTX'], g[b'NRMS'], g[b'GNDX'] = g[b'VRTX'][used], g[b'NRMS'][used], g[b'GNDX'][used]
            g['uvs'] = [uv[used] for uv in g['uvs']]
            g[b'PVTX'] = remap[kept].reshape(-1).astype(np.uint16)
            g[b'PTYP'], g[b'PCNT'] = (4,), (len(g[b'PVTX']),)
            out += pack_geoset(g)
        chunk[1] = out
    return m.write_chunks(chunks), report


if __name__ == '__main__':
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument('src')
    ap.add_argument('dst')
    ap.add_argument('ratio', type=float)
    ap.add_argument('--min-faces', type=int, default=60)
    ap.add_argument('--wedges', action='store_true', help='mesh split at every UV seam (see decimate_wedges)')
    args = ap.parse_args()
    new, rep = decimate_model(Path(args.src).read_bytes(), args.ratio, args.min_faces, wedges=args.wedges)
    Path(args.dst).write_bytes(new)
    for gi, v0, v1, f0, f1 in rep:
        print(f'geoset {gi}: verts {v0} -> {v1}, faces {f0} -> {f1}')
    print(f'total faces {sum(r[3] for r in rep)} -> {sum(r[4] for r in rep)}')

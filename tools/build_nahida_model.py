"""Nahida hero model: file00002163.mdx + the swing idle from caoshen.mdx (2026-11-17).

The two Biped skeletons differ (Bip001 vs Bip01, extra helpers), so the swing "Stand" of caoshen is
retargeted, not copied: world rotations of the mapped source bones are sampled every STEP ms and
converted into local rotations of the target hierarchy (a per-bone bind correction aligns limb
directions; twist bones follow their limb; hair/cloth follow their parent). The pelvis gets the source
pelvis position (scaled by the height ratio) so the body sits on the swing seat.
The swing geometry (caoshen geosets 6-7 on bone_new0) is appended with its own bone, material and
texture; a GEOA hides it outside the new sequence (keys at every sequence start/end).

    python tools/build_nahida_model.py --source <folder with file00002163.mdx, caoshen.mdx> --out <file.mdx>
"""
from pathlib import Path
import argparse
import re
import struct
import sys

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parent))
import mdx800 as m  # noqa: E402
import mdx800_anim as a  # noqa: E402

NEW_NAME = 'Stand 2'
NEW_START = 42000
STEP = 50
SWING_GEOSETS = (6, 7)
SWING_BONE = 'bone_new0'          # source root bone of the swing (object 51)
SWING_TEXTURE = 'war3mapImported\\wos_Nahida_swing.blp'

# target bone, source bone, target direction child, source direction child
MAP = [
    ('Bip001 Pelvis', 'Bip01 Pelvis', None, None),
    ('Bip001 Spine', 'Bip01 Spine', 'Bip001 Neck', 'Bip01 Neck'),
    ('Bip001 Spine1', 'Bip01 Spine1', 'Bip001 Neck', 'Bip01 Neck'),
    ('Bip001 Neck', 'Bip01 Neck', 'Bip001 Head', 'Bip01 Head'),
    ('Bip001 Head', 'Bip01 Head', None, None),
]
for side in 'LR':
    MAP += [
        (f'Bip001 {side} Clavicle', f'Bip01 {side} Clavicle', f'Bip001 {side} UpperArm', f'Bip01 {side} UpperArm'),
        (f'Bip001 {side} UpperArm', f'Bip01 {side} UpperArm', f'Bip001 {side} Forearm', f'Bip01 {side} Forearm'),
        (f'Bip001 {side} Forearm', f'Bip01 {side} Forearm', f'Bip001 {side} Hand', f'Bip01 {side} Hand'),
        (f'Bip001 {side} Hand', f'Bip01 {side} Hand', f'Bip001 {side} Finger2', f'Bip01 {side} Finger1'),
        (f'Bip001 {side} Thigh', f'Bip01 {side} Thigh', f'Bip001 {side} Calf', f'Bip01 {side} Calf'),
        (f'Bip001 {side} Calf', f'Bip01 {side} Calf', f'Bip001 {side} Foot', f'Bip01 {side} Foot'),
        (f'Bip001 {side} Foot', f'Bip01 {side} Foot', None, None),
    ]
TWIST = [(r'Bip001 (L|R) ?UpArmTwist', 'Bip001 {} UpperArm'), (r'Bip001 (L|R) ?ForeTwist', 'Bip001 {} Forearm'),
         (r'Bip001 (L|R) ?ThighTwist', 'Bip001 {} Thigh'), (r'Bip001 (L|R) ?CalfTwist', 'Bip001 {} Calf')]


def twist_target(name):
    for pattern, limb in TWIST:
        hit = re.match(pattern, name)
        if hit:
            return limb.format(hit.group(1))
    return None


def depth_order(nodes):
    def depth(oid):
        d, n = 0, nodes[oid]
        while n.parent >= 0 and n.parent in nodes:
            d, n = d + 1, nodes[n.parent]
        return d
    return sorted(nodes, key=depth)


DEFAULTS = {b'KGTR': (0.0, 0.0, 0.0), b'KGRT': (0.0, 0.0, 0.0, 1.0), b'KGSC': (1.0, 1.0, 1.0)}
SEQ_BOUNDS = []  # start/end of every original sequence (filled by build)


def set_keys(node, tag, interp_default, keys):
    """Add keys in [NEW_START, end] to a track. A new track also gets the default value at every original
    sequence start/end: Warcraft takes the nearest key of another sequence when a sequence has none
    (the pelvis had no tracks, so its swing keys moved the whole body in every animation)."""
    tr = node.track(tag)
    if tr is None:
        tr = m.Track(tag, interp_default, -1, [[t, DEFAULTS[tag], None, None] for t in SEQ_BOUNDS])
        node.tracks.append(tr)
        node.tracks.sort(key=lambda t: [b'KGTR', b'KGRT', b'KGSC', b'KATV'].index(t.tag))
    zero = tuple(0.0 for _ in keys[0][1])
    for t, v in keys:
        it = ot = None
        if tr.interp > 1:
            it = ot = v if tag == b'KGRT' or tr.interp == 3 else zero
        tr.keys.append([t, tuple(float(x) for x in v), it, ot])
    tr.keys.sort(key=lambda k: k[0])


def rebuild_geoset(raw, extents, vertex_scale=None, bone=None, material=None, n_seq=0):
    g = a.parse_geosets(raw)[0]
    out = bytearray(raw)
    if vertex_scale is not None:
        off = g[b'VRTX@'] + 8
        n = len(g[b'VRTX'])
        out[off:off+12*n] = (g[b'VRTX']*vertex_scale).astype('<f4').tobytes()
    if bone is not None:
        off = g['mats@'] + 8
        out[off:off+4*len(g['mats'])] = struct.pack('<%dI' % len(g['mats']), *([bone]*len(g['mats'])))
    if material is not None:
        struct.pack_into('<I', out, g['mat@'], material)
    e = g['ext@']
    ne = struct.unpack_from('<I', out, e+28)[0]
    tail = out[e+32+28*ne:]
    if vertex_scale is None:   # target geoset: keep its per-sequence extents, the new one = its Stand extent
        head = out[:e+28]
        n_ext = ne + 1
        stand = out[e+32:e+32+28] if ne else out[e:e+28]
        body = out[e+32:e+32+28*ne] + stand
    else:                      # imported geoset: scaled own extent, the same for every target sequence
        own = struct.pack('<7f', *[x*vertex_scale for x in struct.unpack_from('<7f', out, e)])
        head = out[:e] + own
        n_ext = n_seq
        body = own * n_seq
    new = head + struct.pack('<I', n_ext) + body + tail
    struct.pack_into('<I', new, 0, len(new))
    return bytes(new)


def build(src_dir, out_path, target_name='file00002163.mdx', source_name='caoshen.mdx'):
    tgt = a.Model((Path(src_dir)/target_name).read_bytes())
    src = a.Model((Path(src_dir)/source_name).read_bytes())
    s0, s1 = src.seq('Stand')
    length = s1 - s0
    SEQ_BOUNDS[:] = sorted({x for sq in tgt.seqs for x in (sq[1], sq[2])})
    new_end = NEW_START + length
    tn, sn = tgt.by_name, src.by_name
    t_piv, s_piv = tgt.pivots, src.pivots
    scale = t_piv[tn['Bip001 Pelvis']][2] / s_piv[sn['Bip01 Pelvis']][2]
    print('height scale %.3f (pelvis %.1f / %.1f)' % (scale, t_piv[tn['Bip001 Pelvis']][2], s_piv[sn['Bip01 Pelvis']][2]))

    corr, link = {}, {}
    for tname, sname, tchild, schild in MAP:
        c = np.array([0, 0, 0, 1.0])
        if tchild and schild:
            dt = t_piv[tn[tchild]] - t_piv[tn[tname]]
            ds = s_piv[sn[schild]] - s_piv[sn[sname]]
            c = a.q_between(dt, ds)
        corr[tn[tname]] = c
        link[tn[tname]] = sn[sname]
    follow = {}
    for oid, node in tgt.nodes.items():
        limb = twist_target(node.name)
        if limb:
            follow[oid] = tn[limb]

    order = depth_order(tgt.nodes)
    times = list(range(s0, s1, STEP)) + [s1]
    rot_keys = {oid: [] for oid in tgt.nodes}
    pelvis = tn['Bip001 Pelvis']
    pelvis_keys = []
    for t in times:
        sw = src.world(t, s0, s1)
        wq = {}
        for oid in order:
            node = tgt.nodes[oid]
            parent_q = wq.get(node.parent, np.array([0, 0, 0, 1.0]))
            if oid in link:
                q = a.q_mul(a.mat_q(sw[link[oid]][:3, :3]), corr[oid])
            elif oid in follow:
                q = None
            else:
                q = parent_q
            wq[oid] = q
        for oid in order:  # twist bones after their limbs are known
            if wq[oid] is None:
                wq[oid] = wq[follow[oid]]
        for oid in order:
            node = tgt.nodes[oid]
            parent_q = wq.get(node.parent, np.array([0, 0, 0, 1.0]))
            local = a.q_norm(a.q_mul(a.q_inv(parent_q), wq[oid]))
            if local[3] < 0:
                local = -local
            rot_keys[oid].append((NEW_START + t - s0, local))
        pos = sw[sn['Bip01 Pelvis']] @ np.r_[s_piv[sn['Bip01 Pelvis']], 1.0]
        pelvis_keys.append((NEW_START + t - s0, scale*pos[:3] - t_piv[pelvis]))

    interps = {}
    for oid, node in tgt.nodes.items():
        keys = rot_keys[oid]
        identity = all(abs(k[1][3]) > 0.99999 for k in keys)
        is_att = any(att[0] is node for att in tgt.atts)
        for tr in node.tracks:
            interps[(tr.tag, tr.interp)] = interps.get((tr.tag, tr.interp), 0) + 1
        if not is_att and not (identity and node.track(b'KGRT') is None):
            set_keys(node, b'KGRT', 1, keys)
        elif node.track(b'KGRT') is not None:
            set_keys(node, b'KGRT', 1, [(NEW_START, (0, 0, 0, 1)), (new_end, (0, 0, 0, 1))])
        if oid == pelvis:
            set_keys(node, b'KGTR', 1, pelvis_keys)
        elif node.track(b'KGTR') is not None:
            set_keys(node, b'KGTR', 1, [(NEW_START, (0, 0, 0)), (new_end, (0, 0, 0))])
        if node.track(b'KGSC') is not None:
            set_keys(node, b'KGSC', 1, [(NEW_START, (1, 1, 1)), (new_end, (1, 1, 1))])
    print('target track interpolation (tag, type): count', interps)

    # --- swing bone: copy source swing keys of Stand, scaled ---
    swing_src = src.nodes[[oid for oid, n in src.nodes.items() if n.name == SWING_BONE and n.parent < 0
                           and oid < len(src.bones)][0]]
    swing_tracks = []
    for tr in swing_src.tracks:
        keys = []
        for t, v, it, ot in tr.keys:
            if s0 <= t <= s1:
                f = scale if tr.tag == b'KGTR' else 1.0
                keys.append([NEW_START + t - s0, tuple(x*f for x in v),
                             it and tuple(x*f for x in it), ot and tuple(x*f for x in ot)])
        if keys:
            swing_tracks.append(m.Track(tr.tag, tr.interp, -1, keys))
    swing_oid = len(tgt.bones)
    # other sequences: rest pose keys too (the swing is hidden there by its GEOA)
    for tr in swing_tracks:
        tr.keys = sorted([[t, DEFAULTS[tr.tag], None, None] for t in SEQ_BOUNDS] + tr.keys, key=lambda k: k[0])
    swing = m.Node('Nahida_Swing', swing_oid, -1, swing_src.flags, swing_tracks)

    def shift(oid):
        return oid + 1 if oid >= swing_oid else oid
    for oid, node in list(tgt.nodes.items()):
        node.oid = shift(node.oid)
        if node.parent >= 0:
            node.parent = shift(node.parent)
    pivots = [tuple(p) for p in t_piv]
    pivots.insert(swing_oid, tuple(s_piv[swing_src.oid]*scale))

    chunks = tgt.chunks
    seqs = m.parse_seqs(m.chunk(chunks, b'SEQS')[1])
    stand_rest = struct.unpack('<fIfI7f', seqs[0][3])
    big = stand_rest[4:]
    seqs.append([NEW_NAME, NEW_START, new_end, struct.pack('<fIfI7f', 0.0, stand_rest[1], 0.0, 0, *big)])

    # textures / materials
    texs = m.chunk(chunks, b'TEXS')[1]
    tex_index = len(texs)//268
    entry = bytearray(268)
    entry[4:4+len(SWING_TEXTURE)] = SWING_TEXTURE.encode('ascii')
    texs += entry
    src_mtls = m.chunk(src.chunks, b'MTLS')[1]
    p, mats = 0, []
    while p < len(src_mtls):
        size = struct.unpack_from('<I', src_mtls, p)[0]
        mats.append(bytearray(src_mtls[p:p+size]))
        p += size
    swing_geo = a.parse_geosets(m.chunk(src.chunks, b'GEOS')[1])
    mat_src = swing_geo[SWING_GEOSETS[0]]['mat']
    assert all(swing_geo[g]['mat'] == mat_src for g in SWING_GEOSETS)
    mat = mats[mat_src]
    assert struct.unpack_from('<I', mat, 16)[0] == 1, 'one layer expected'
    struct.pack_into('<I', mat, 20+12, tex_index)
    mtls = m.chunk(chunks, b'MTLS')[1]
    t_mats = 0
    p = 0
    while p < len(mtls):
        p += struct.unpack_from('<I', mtls, p)[0]
        t_mats += 1
    mtls += mat

    # geosets: one more extent per geoset for the new sequence, then the swing geosets
    geos = a.parse_geosets(m.chunk(chunks, b'GEOS')[1])
    body = bytearray()
    for g in geos:
        body += rebuild_geoset(g['raw'], big)
    first_new = len(geos)
    for gi in SWING_GEOSETS:
        body += rebuild_geoset(swing_geo[gi]['raw'], big, vertex_scale=scale, bone=swing_oid, material=t_mats,
                               n_seq=len(seqs))
    m.chunk(chunks, b'GEOS')[1] = body

    # GEOA: swing visible only in the new sequence
    starts = sorted({x for s in seqs for x in (s[1], s[2])})
    geoa = bytearray()
    for gi in range(first_new, first_new + len(SWING_GEOSETS)):
        keys = [[0, (0.0,), None, None]] + [[x, (1.0 if NEW_START <= x <= new_end else 0.0,), None, None] for x in starts]
        tr = m.Track(b'KGAO', 0, -1, keys).pack()
        item = struct.pack('<fI3fI', 1.0, 0, 1.0, 1.0, 1.0, gi) + tr
        geoa += struct.pack('<I', len(item)+4) + item

    bones = tgt.bones + [[swing, -1, -1]]
    out = []
    for tag, chunk_body in chunks:
        if tag == b'SEQS':
            chunk_body = m.pack_seqs(seqs)
        elif tag == b'BONE':
            chunk_body = m.pack_bones(bones)
        elif tag == b'HELP':
            chunk_body = m.pack_helpers(tgt.helpers)
        elif tag == b'ATCH':
            chunk_body = m.pack_attachments(tgt.atts)
        elif tag == b'PIVT':
            chunk_body = b''.join(struct.pack('<3f', *p) for p in pivots)
        elif tag == b'CLID':
            chunk_body = shift_collision(chunk_body, shift)
        elif tag == b'MODL':
            chunk_body = bytearray(chunk_body)
            pass  # model extent unchanged (17.11)
        out.append([tag, chunk_body])
        if tag == b'GEOS':
            out.append([b'GEOA', geoa])
    data = m.write_chunks(out)
    Path(out_path).parent.mkdir(parents=True, exist_ok=True)
    Path(out_path).write_bytes(data)
    print('wrote', out_path, len(data), 'bytes; sequence %s %d-%d, swing bone %d, geosets %d-%d' %
          (NEW_NAME, NEW_START, new_end, swing_oid, first_new, first_new + len(SWING_GEOSETS) - 1))


def shift_collision(body, shift):
    body = bytearray(body)
    p = 0
    while p < len(body):
        size = struct.unpack_from('<I', body, p)[0]
        oid, parent = struct.unpack_from('<Ii', body, p+84)
        struct.pack_into('<Ii', body, p+84, shift(oid), shift(parent) if parent >= 0 else parent)
        q = p + size
        kind = struct.unpack_from('<I', body, q)[0]
        q += 4 + 12*(1 if kind == 2 else 2)
        if kind in (2, 3):
            q += 4
        p = q
    return body


if __name__ == '__main__':
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument('--source', required=True)
    ap.add_argument('--out', required=True)
    args = ap.parse_args()
    build(args.source, args.out)

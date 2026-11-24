"""Evaluation helpers for MDX v800 node animation (world matrices at a time) and geoset parsing/skinning.

Approximation: Hermite/Bezier tracks are evaluated linearly (good enough for retargeting dense keys
and for preview renders). Rotations: quaternion (x, y, z, w), slerp.
"""
import struct
import numpy as np

import mdx800 as m


def q_norm(q):
    q = np.asarray(q, dtype=float)
    return q / np.linalg.norm(q)


def q_mul(a, b):
    ax, ay, az, aw = a
    bx, by, bz, bw = b
    return np.array([aw*bx + ax*bw + ay*bz - az*by,
                     aw*by - ax*bz + ay*bw + az*bx,
                     aw*bz + ax*by - ay*bx + az*bw,
                     aw*bw - ax*bx - ay*by - az*bz])


def q_inv(q):
    return np.array([-q[0], -q[1], -q[2], q[3]])


def q_rot(q, v):
    p = np.array([v[0], v[1], v[2], 0.0])
    return q_mul(q_mul(q, p), q_inv(q))[:3]


def q_mat(q):
    x, y, z, w = q_norm(q)
    return np.array([[1-2*(y*y+z*z), 2*(x*y-z*w), 2*(x*z+y*w)],
                     [2*(x*y+z*w), 1-2*(x*x+z*z), 2*(y*z-x*w)],
                     [2*(x*z-y*w), 2*(y*z+x*w), 1-2*(x*x+y*y)]])


def mat_q(r):
    u, _, vt = np.linalg.svd(r)
    r = u @ vt
    if np.linalg.det(r) < 0:
        u[:, -1] *= -1
        r = u @ vt
    t = np.trace(r)
    if t > 0:
        s = np.sqrt(t + 1.0) * 2
        q = [(r[2, 1]-r[1, 2])/s, (r[0, 2]-r[2, 0])/s, (r[1, 0]-r[0, 1])/s, 0.25*s]
    elif r[0, 0] > r[1, 1] and r[0, 0] > r[2, 2]:
        s = np.sqrt(1.0 + r[0, 0] - r[1, 1] - r[2, 2]) * 2
        q = [0.25*s, (r[0, 1]+r[1, 0])/s, (r[0, 2]+r[2, 0])/s, (r[2, 1]-r[1, 2])/s]
    elif r[1, 1] > r[2, 2]:
        s = np.sqrt(1.0 + r[1, 1] - r[0, 0] - r[2, 2]) * 2
        q = [(r[0, 1]+r[1, 0])/s, 0.25*s, (r[1, 2]+r[2, 1])/s, (r[0, 2]-r[2, 0])/s]
    else:
        s = np.sqrt(1.0 + r[2, 2] - r[0, 0] - r[1, 1]) * 2
        q = [(r[0, 2]+r[2, 0])/s, (r[1, 2]+r[2, 1])/s, 0.25*s, (r[1, 0]-r[0, 1])/s]
    return q_norm(q)


def slerp(a, b, t):
    a, b = q_norm(a), q_norm(b)
    d = float(np.dot(a, b))
    if d < 0:
        b, d = -b, -d
    if d > 0.9995:
        return q_norm(a + t*(b-a))
    th = np.arccos(d)
    return (np.sin((1-t)*th)*a + np.sin(t*th)*b) / np.sin(th)


def q_between(u, v):
    """Shortest-arc rotation taking direction u to direction v."""
    u = np.asarray(u, float) / np.linalg.norm(u)
    v = np.asarray(v, float) / np.linalg.norm(v)
    c = np.cross(u, v)
    d = float(np.dot(u, v))
    if d < -0.999999:
        axis = np.cross(u, [1, 0, 0])
        if np.linalg.norm(axis) < 1e-6:
            axis = np.cross(u, [0, 1, 0])
        axis /= np.linalg.norm(axis)
        return np.array([axis[0], axis[1], axis[2], 0.0])
    return q_norm([c[0], c[1], c[2], 1.0 + d])


def eval_track(tr, t, start, end, default):
    if tr is None:
        return np.array(default, float)
    keys = [k for k in tr.keys if start <= k[0] <= end]
    if not keys:
        # Warcraft: a sequence without keys takes the nearest key of the track (not the default value).
        if not tr.keys:
            return np.array(default, float)
        before = [k for k in tr.keys if k[0] < start]
        return np.array((before[-1] if before else tr.keys[0])[1], float)
    if t <= keys[0][0]:
        return np.array(keys[0][1], float)
    if t >= keys[-1][0]:
        return np.array(keys[-1][1], float)
    for a, b in zip(keys, keys[1:]):
        if a[0] <= t <= b[0]:
            if tr.interp == 0 or b[0] == a[0]:
                return np.array(a[1], float)
            f = (t - a[0]) / (b[0] - a[0])
            if tr.tag == b'KGRT':
                return slerp(a[1], b[1], f)
            return np.array(a[1], float)*(1-f) + np.array(b[1], float)*f
    return np.array(keys[-1][1], float)


class Model:
    def __init__(self, data):
        self.chunks = m.read_chunks(data)
        c = self.chunks
        self.bones = m.parse_bones(m.chunk(c, b'BONE')[1])
        self.helpers = m.parse_helpers(m.chunk(c, b'HELP')[1]) if m.chunk(c, b'HELP') else []
        self.atts = m.parse_attachments(m.chunk(c, b'ATCH')[1]) if m.chunk(c, b'ATCH') else []
        self.pivots = [np.array(p) for p in m.parse_pivots(m.chunk(c, b'PIVT')[1])]
        self.seqs = m.parse_seqs(m.chunk(c, b'SEQS')[1])
        self.nodes = {}
        for b in self.bones:
            self.nodes[b[0].oid] = b[0]
        for h in self.helpers:
            self.nodes[h.oid] = h
        for a in self.atts:
            self.nodes[a[0].oid] = a[0]
        self.by_name = {}
        for oid, n in sorted(self.nodes.items()):
            self.by_name.setdefault(n.name, oid)

    def seq(self, name):
        for s in self.seqs:
            if s[0].strip() == name:
                return s[1], s[2]
        raise KeyError(name)

    def local(self, oid, t, start, end):
        n = self.nodes[oid]
        tr = eval_track(n.track(b'KGTR'), t, start, end, (0, 0, 0))
        rq = q_norm(eval_track(n.track(b'KGRT'), t, start, end, (0, 0, 0, 1)))
        sc = eval_track(n.track(b'KGSC'), t, start, end, (1, 1, 1))
        p = self.pivots[oid]
        mtx = np.eye(4)
        mtx[:3, :3] = q_mat(rq) @ np.diag(sc)
        mtx[:3, 3] = p + tr - mtx[:3, :3] @ p
        return mtx

    def world(self, t, start, end):
        out = {}

        def get(oid):
            if oid in out:
                return out[oid]
            n = self.nodes[oid]
            loc = self.local(oid, t, start, end)
            w = loc if n.parent < 0 or n.parent not in self.nodes else get(n.parent) @ loc
            out[oid] = w
            return w
        for oid in self.nodes:
            get(oid)
        return out


def parse_geosets(body):
    out, p = [], 0
    while p < len(body):
        size = struct.unpack_from('<I', body, p)[0]
        end = p + size
        q = p + 4
        g = {'raw': bytes(body[p:end])}
        while q < end:
            tag = bytes(body[q:q+4])
            n = struct.unpack_from('<I', body, q+4)[0]
            if tag in (b'VRTX', b'NRMS'):
                g[tag] = np.frombuffer(bytes(body[q+8:q+8+12*n]), '<f4').reshape(-1, 3).astype(float)
                g[tag+b'@'] = q - p
                q += 8 + 12*n
            elif tag in (b'PTYP', b'PCNT'):
                q += 8 + 4*n
            elif tag == b'PVTX':
                g['tri'] = np.frombuffer(bytes(body[q+8:q+8+2*n]), '<u2').reshape(-1, 3)
                q += 8 + 2*n
            elif tag == b'GNDX':
                g['gndx'] = np.frombuffer(bytes(body[q+8:q+8+n]), 'u1')
                q += 8 + n
            elif tag == b'MTGC':
                g['mtgc'] = struct.unpack_from('<%dI' % n, body, q+8)
                q += 8 + 4*n
            elif tag == b'MATS':
                g['mats@'] = q - p
                g['mats'] = struct.unpack_from('<%dI' % n, body, q+8)
                q += 8 + 4*n
                g['mat@'] = q - p
                g['mat'] = struct.unpack_from('<I', body, q)[0]
                q += 12
                g['ext@'] = q - p
                q += 28
                ne = struct.unpack_from('<I', body, q)[0]
                q += 4 + 28*ne
            elif tag == b'UVAS':
                q += 8
            elif tag == b'UVBS':
                g['uv'] = np.frombuffer(bytes(body[q+8:q+8+8*n]), '<f4').reshape(-1, 2)
                q += 8 + 8*n
            else:
                raise ValueError(tag)
        groups, k = [], 0
        for c in g['mtgc']:
            groups.append(g['mats'][k:k+c])
            k += c
        g['groups'] = groups
        out.append(g)
        p = end
    return out


def skin(g, world):
    v = g[b'VRTX']
    out = np.zeros_like(v)
    hom = np.c_[v, np.ones(len(v))]
    for gi, bones in enumerate(g['groups']):
        idx = np.where(g['gndx'] == gi)[0]
        if not len(idx):
            continue
        mtx = sum(world[b] for b in bones) / len(bones)
        out[idx] = (hom[idx] @ mtx.T)[:, :3]
    return out

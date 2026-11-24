"""Minimal lossless MDX v800 reader/writer for node (bone/helper/attachment) animation work.

Chunks are kept as raw bytes except SEQS, BONE, HELP, ATCH, PIVT, GEOS (parsed lazily where needed).
Used by tools/build_nahida_model.py (transplanting a sequence between similar skeletons).
"""
import struct

TRACK_SIZES = {b'KGTR': 3, b'KGSC': 3, b'KGRT': 4, b'KATV': 1, b'KGAO': 1, b'KGAC': 3}


def read_chunks(data):
    assert data[:4] == b'MDLX'
    p, out = 4, []
    while p < len(data):
        tag = data[p:p+4]
        size = struct.unpack_from('<I', data, p+4)[0]
        out.append([tag, bytearray(data[p+8:p+8+size])])
        p += 8 + size
    return out


def write_chunks(chunks):
    out = bytearray(b'MDLX')
    for tag, body in chunks:
        out += tag + struct.pack('<I', len(body)) + body
    return bytes(out)


class Track:
    def __init__(self, tag, interp, gseq, keys):
        self.tag, self.interp, self.gseq, self.keys = tag, interp, gseq, keys  # keys: [time, value, intan, outtan]

    @staticmethod
    def parse(d, p):
        tag = bytes(d[p:p+4])
        n, interp, gseq = struct.unpack_from('<IIi', d, p+4)
        p += 16
        k = TRACK_SIZES[tag]
        fmt = '<%df' % k
        keys = []
        for _ in range(n):
            t = struct.unpack_from('<I', d, p)[0]; p += 4
            v = struct.unpack_from(fmt, d, p); p += 4*k
            it = ot = None
            if interp > 1:
                it = struct.unpack_from(fmt, d, p); p += 4*k
                ot = struct.unpack_from(fmt, d, p); p += 4*k
            keys.append([t, v, it, ot])
        return Track(tag, interp, gseq, keys), p

    def pack(self):
        k = TRACK_SIZES[self.tag]
        fmt = '<%df' % k
        out = bytearray(self.tag + struct.pack('<IIi', len(self.keys), self.interp, self.gseq))
        for t, v, it, ot in self.keys:
            out += struct.pack('<I', t) + struct.pack(fmt, *v)
            if self.interp > 1:
                out += struct.pack(fmt, *(it or v)) + struct.pack(fmt, *(ot or v))
        return out


class Node:
    def __init__(self, name, oid, parent, flags, tracks):
        self.name, self.oid, self.parent, self.flags, self.tracks = name, oid, parent, flags, tracks

    @staticmethod
    def parse(d, p):
        size = struct.unpack_from('<I', d, p)[0]
        end = p + size
        name = bytes(d[p+4:p+84]).split(b'\0')[0].decode('latin1')
        oid, parent, flags = struct.unpack_from('<IiI', d, p+84)
        q = p + 96
        tracks = []
        while q < end:
            tr, q = Track.parse(d, q)
            tracks.append(tr)
        return Node(name, oid, parent, flags, tracks), end

    def pack(self):
        body = bytearray(self.name.encode('latin1')[:79].ljust(80, b'\0'))
        body += struct.pack('<IiI', self.oid, self.parent, self.flags)
        for tr in self.tracks:
            body += tr.pack()
        return struct.pack('<I', len(body)+4) + body

    def track(self, tag):
        return next((t for t in self.tracks if t.tag == tag), None)


def parse_bones(body):
    out, p = [], 0
    while p < len(body):
        n, p = Node.parse(body, p)
        gid, gaid = struct.unpack_from('<ii', body, p); p += 8
        out.append([n, gid, gaid])
    return out


def pack_bones(bones):
    out = bytearray()
    for n, gid, gaid in bones:
        out += n.pack() + struct.pack('<ii', gid, gaid)
    return out


def parse_helpers(body):
    out, p = [], 0
    while p < len(body):
        n, p = Node.parse(body, p)
        out.append(n)
    return out


def pack_helpers(helpers):
    return b''.join(n.pack() for n in helpers)


def parse_attachments(body):
    out, p = [], 0
    while p < len(body):
        size = struct.unpack_from('<I', body, p)[0]
        end = p + size
        n, q = Node.parse(body, p+4)
        path = bytes(body[q:q+256])
        aid = struct.unpack_from('<I', body, q+256)[0]
        rest = bytes(body[q+260:end])
        out.append([n, path, aid, rest])
        p = end
    return out


def pack_attachments(atts):
    out = bytearray()
    for n, path, aid, rest in atts:
        inner = n.pack() + path + struct.pack('<I', aid) + rest
        out += struct.pack('<I', len(inner)+4) + inner
    return out


SEQ_SIZE = 132


def parse_seqs(body):
    out = []
    for i in range(len(body)//SEQ_SIZE):
        b = body[i*SEQ_SIZE:(i+1)*SEQ_SIZE]
        name = bytes(b[:80]).split(b'\0')[0].decode('latin1')
        start, end = struct.unpack_from('<II', b, 80)
        out.append([name, start, end, bytes(b[88:])])
    return out


def pack_seqs(seqs):
    out = bytearray()
    for name, start, end, rest in seqs:
        out += name.encode('latin1').ljust(80, b'\0') + struct.pack('<II', start, end) + rest
    return out


def parse_pivots(body):
    return [struct.unpack_from('<3f', body, i*12) for i in range(len(body)//12)]


def chunk(chunks, tag):
    return next((c for c in chunks if c[0] == tag), None)

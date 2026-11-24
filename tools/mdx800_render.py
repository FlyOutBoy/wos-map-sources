"""Quick orthographic preview of an MDX v800 model at given sequence times (flat shading, painter's sort).

    python tools/mdx800_render.py model.mdx out.png "Stand" [frames]
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

sys.path.insert(0, str(Path(__file__).resolve().parent))
import mdx800 as m  # noqa: E402
import mdx800_anim as a  # noqa: E402

PALETTE = [(220, 200, 180), (120, 170, 110), (230, 230, 240), (90, 140, 200), (200, 120, 160), (240, 200, 90)]


def view(points, mode):
    if mode == 'side':      # look along -Y: x right, z up
        return points[:, 0], points[:, 2], points[:, 1]
    if mode == 'front':     # look along -X (model faces +X): y right, z up
        return -points[:, 1], points[:, 2], -points[:, 0]
    return points[:, 0], points[:, 1], points[:, 2]  # top


def render(model, geos, t, start, end, mode, size=360, scale=1.0, hidden=()):
    world = model.world(t, start, end)
    img = Image.new('RGB', (size, size), (35, 35, 40))
    dr = ImageDraw.Draw(img)
    tris = []
    light = np.array([0.4, -0.6, 0.7])
    light /= np.linalg.norm(light)
    for gi, g in enumerate(geos):
        if gi in hidden:
            continue
        v = a.skin(g, world)
        x, y, d = view(v, mode)
        for tri in g['tri']:
            p0, p1, p2 = v[tri[0]], v[tri[1]], v[tri[2]]
            nrm = np.cross(p1-p0, p2-p0)
            ln = np.linalg.norm(nrm)
            shade = 0.35 + 0.65*abs(float(np.dot(nrm/ln, light))) if ln > 1e-9 else 0.5
            col = tuple(int(c*shade) for c in PALETTE[gi % len(PALETTE)])
            pts = [(size/2 + x[i]*scale, size - 20 - y[i]*scale) for i in tri]
            tris.append((d[tri].mean(), pts, col))
    tris.sort(key=lambda r: r[0])
    for _, pts, col in tris:
        dr.polygon(pts, fill=col)
    dr.text((4, 4), '%s t=%d' % (mode, t), fill=(255, 255, 255))
    return img


def sheet(path, out, seq, frames=4, modes=('side', 'front'), size=320, scale=0.8, hidden=()):
    model = a.Model(Path(path).read_bytes())
    geos = a.parse_geosets(m.chunk(model.chunks, b'GEOS')[1])
    start, end = model.seq(seq)
    times = [int(start + (end-start)*i/max(1, frames-1)) for i in range(frames)]
    canvas = Image.new('RGB', (size*frames, size*len(modes)))
    for r, mode in enumerate(modes):
        for c, t in enumerate(times):
            canvas.paste(render(model, geos, t, start, end, mode, size, scale, hidden), (c*size, r*size))
    canvas.save(out)


if __name__ == '__main__':
    sheet(sys.argv[1], sys.argv[2], sys.argv[3], int(sys.argv[4]) if len(sys.argv) > 4 else 4)

"""Author original Ricardo combat VFX as animated MDX v800 meshes.

The supplied GIFs guide direction, timing and silhouette. Geometry and RGBA
textures are generated here, independently of the imported effect library.
Run with --install to update RicardoTest, or --preview for an MDX mesh preview.
"""
from io import BytesIO
from pathlib import Path
import argparse
import hashlib
import json
import math
import random
import struct

import numpy as np
from PIL import Image, ImageDraw

import mdx800
import mdx800_anim
from build_dendro_assets import extent, geoset, track
from build_nahida_g_roots_burst import header, material
from build_nahida_attack import pre2

ROOT = Path(__file__).resolve().parents[1]
PACKET = ROOT / 'assets/RicardoTest'
PREVIEW = ROOT / '_build/ricardo-vfx'
PREFIX = 'war3mapImported\\wos_RicardoVFX_'
TEXTURES = ['Violet', 'Gold', 'Stone', 'Smoke', 'Fracture', 'Glow']
MARK_TEXTURE = 'VendettaMark'  # index 6, only in the VendettaMark model (other models keep 6 textures)
MARK_SOURCE = Path(r'C:\Users\Gear\Desktop\RIcardo\wiki_img\The_Middle_s_Vendetta_Mark.png')
GOLD_TEXTURE = 'GoldGlow'  # index 6, only in the GoldImpact model (2026-12-02, yellow R impact from RicardoR.gif)
SEQUENCES = [('Birth', (0, 900), 1), ('Stand', (1000, 2400), 0), ('Death', (3000, 3300), 1)]
# 2026-12-02: one-shot bursts carry a single 'Death' sequence (0..900): DestroyEffect(AddSpecialEffect(...)) plays
# Death at once, so the whole burst shows. Looping models (HairCharge, VendettaMark) keep Birth/Stand/Death.
DEATH_ONLY = [('Death', (0, 900), 1)]


def texture_tga(image):
    """Lossless 128px RLE TGA, including all eight bits of alpha."""
    buffer = BytesIO()
    image.save(buffer, format='TGA', compression='tga_rle')
    result = buffer.getvalue()
    decoded = Image.open(BytesIO(result)).convert('RGBA')
    assert decoded.tobytes() == image.tobytes()
    return result


def texture(name):
    y, x = np.mgrid[0:128, 0:128] / 127.
    if name in ('Violet', 'Gold'):
        edge = np.maximum(0., 1. - abs(y*2-1))
        core = edge**5
        colour = (147, 20, 255) if name == 'Violet' else (255, 160, 31)
        rgb = np.stack([c + (255-c)*core for c in colour], axis=-1)
        alpha = (edge**.55)*255
    elif name == 'Stone':
        noise = np.random.default_rng(28).random(x.shape)
        facet = .6 + .18*np.floor(x*5)/5 + .18*y + noise*.1
        rgb = np.stack([facet*c for c in (62, 40, 74)], axis=-1)
        alpha = np.full(x.shape, 255.)
    elif name == GOLD_TEXTURE:
        # White-hot core -> yellow -> orange rim, ragged edge like the R.gif flash.
        radius = np.sqrt((x*2-1)**2 + (y*2-1)**2)
        angle = np.arctan2(y*2-1, x*2-1)
        radius = radius*(1 + .12*np.sin(angle*7) + .07*np.cos(angle*13))
        intensity = np.clip(1-radius, 0, 1)
        rgb = np.stack((255*np.ones(x.shape), 150+105*intensity**.8, 30+225*intensity**2.2), axis=-1)
        alpha = np.clip(intensity*1.6, 0, 1)**1.2*255
    elif name == 'Glow':
        radius = np.sqrt((x*2-1)**2 + (y*2-1)**2)
        intensity = np.clip(1-radius, 0, 1)
        rgb = np.stack((170+85*intensity**3, 25+210*intensity**5, 255*np.ones(x.shape)), axis=-1)
        alpha = intensity**1.5*255
    elif name == 'Fracture':
        image = Image.new('RGBA', (128, 128))
        draw = ImageDraw.Draw(image)
        rng = random.Random(63)
        for branch in range(12):
            angle = math.tau*branch/12
            points = [(64, 64)]
            for step in range(1, 5):
                direction = angle+rng.uniform(-.2, .2)
                points.append((64+step*14*math.cos(direction), 64+step*14*math.sin(direction)))
            draw.line(points, fill=(79, 6, 145, 110), width=5)
            draw.line(points, fill=(207, 49, 255, 230), width=1)
        return image
    else:
        radius = np.sqrt((x*2-1)**2 + (y*2-1)**2)
        cloud = np.maximum(0., 1-radius)**.7
        cloud *= .65 + .18*np.sin(x*27+y*13) + .12*np.cos(y*33-x*9)
        rgb = np.stack([np.full(x.shape, c) for c in (115, 92, 65)], axis=-1)
        alpha = np.clip(cloud, 0, 1)*190
    return Image.fromarray(np.uint8(np.clip(np.dstack((rgb, alpha)), 0, 255)))


def ribbon(points, widths, plane='XY'):
    """A tapered, triangulated curved strip with width across the second axis."""
    vertices, uvs, faces = [], [], []
    for i, (point, width) in enumerate(zip(points, widths)):
        before, after = points[max(0, i-1)], points[min(len(points)-1, i+1)]
        tangent = np.subtract(after, before)
        normal = np.array((-tangent[1], tangent[0], 0.)) if plane == 'XY' else np.array((-tangent[2], 0., tangent[0]))
        normal /= max(np.linalg.norm(normal), 1e-6)
        for side in (-1, 1):
            vertices.append(tuple(np.array(point) + normal*width*.5*side))
            uvs.append((i/(len(points)-1), (side+1)/2))
        if i:
            k = i*2
            faces.extend(((k-2, k-1, k), (k-1, k+1, k)))
    return vertices, uvs, faces


def arc(radius, start, end, width, z=0., center=(0., 0.), plane='XY', segments=30):
    points, widths = [], []
    for i in range(segments+1):
        t = i/segments
        angle = math.radians(start+(end-start)*t)
        a, b = center[0]+radius*math.cos(angle), center[1]+radius*math.sin(angle)
        points.append((a, b, z) if plane == 'XY' else (a, z, b))
        widths.append(max(.2, width*math.sin(math.pi*t)**.65))
    return ribbon(points, widths, plane)


def shard(center, radius, height, lean=(0., 0.), sides=4):
    # Closed, irregular blocks with a broad broken cap.
    vertices = []
    for ring, (z, r) in enumerate(((0., radius), (height, radius*.82))):
        for i in range(sides):
            angle = i*math.tau/sides + math.pi/4
            cap = z*(.85+.05*(i%3)) if ring else z
            vertices.append((center[0]+r*math.cos(angle)+lean[0]*ring,
                             center[1]+r*math.sin(angle)+lean[1]*ring, center[2]+cap))
    uvs = [(i%sides/sides, 1. if i<sides else .1) for i in range(sides*2)]
    faces = []
    for i in range(sides):
        j = (i+1)%sides
        faces.extend(((i, j, i+sides), (j, j+sides, i+sides)))
    faces.extend(((sides, sides+1, sides+2), (sides, sides+2, sides+3)))
    return vertices, uvs, faces


def puff(center, radius):
    vertices, uvs, faces = [], [], []
    for ring in range(7):
        latitude = math.pi*ring/6
        for i in range(13):
            a = math.tau*i/12
            vertices.append((center[0]+radius*math.sin(latitude)*math.cos(a),
                             center[1]+radius*math.sin(latitude)*math.sin(a),
                             center[2]+radius*.65*math.cos(latitude)))
            uvs.append((i/12, ring/6))
            if ring and i:
                k = ring*13+i
                faces.extend(((k-14, k-13, k-1), (k-13, k, k-1)))
    return vertices, uvs, faces


def mark_texture():
    """2026-11-29: Vendetta mark icon (limbuscompany.wiki.gg File:The_Middle's_Vendetta_Mark.png, 128x128 RGBA)."""
    image = Image.open(MARK_SOURCE).convert('RGBA')
    return image.resize((128, 128), Image.LANCZOS) if image.size != (128, 128) else image


class Effect:
    def __init__(self, name, looping=False, mark=False, gold=False):
        self.name, self.looping, self.mark, self.gold = name, looping, mark, gold
        self.parts = []
        self.dust_radius = 0.

    def textures(self):
        return TEXTURES + ([MARK_TEXTURE] if self.mark else []) + ([GOLD_TEXTURE] if self.gold else [])

    def sequences(self):
        return SEQUENCES if self.looping or self.mark else DEATH_ONLY

    def add(self, mesh, tex=0, delay=0, duration=650, turn=0., move=(0., 0., 0.), grow=(.35, 1., 1.15)):
        self.parts.append(dict(mesh=mesh, tex=tex, delay=delay, duration=duration, turn=turn, move=move, grow=grow))

    def encode(self):
        all_points = [point for part in self.parts for point in part['mesh'][0]]
        bound = max(math.sqrt(sum(c*c for c in p)) for p in all_points)*2.5+250
        bounds = extent([(-bound, -bound, -bound), (bound, bound, bound)])
        paths = [PREFIX+n+'.tga' for n in self.textures()]
        chunks = header(self.name, bounds, self.sequences(), paths)
        geos, mats, bones, geoa = [], [], [], bytearray()
        for i, part in enumerate(self.parts):
            tex = part['tex']
            additive = tex in (0, 1, 4, 5) or (tex == 6 and self.gold)
            mats.append(material(3 if additive else 2, 0x01|0x10|0x80, tex))
            geos.append(geoset(*part['mesh'], i, bounds, len(self.sequences())))
            start, stop = part['delay'], min(899, part['delay']+part['duration'])
            peak = start+min(100, (stop-start)//3)
            if self.mark:
                # Billboarded sign over the head: pops in (Birth), breathes (Stand), swells and fades (Death).
                glow = tex == 5
                alpha = [(0, (0.,)), (180, (1.,)), (900, (1.,)), (1000, (.75 if glow else 1.,)),
                         (1700, (1. if glow else .85,)), (2400, (.75 if glow else 1.,)), (3000, (1.,)), (3300, (0.,))]
                scales = [(0, (.2,)*3), (150, (1.3,)*3), (300, (1.,)*3), (900, (1.,)*3), (1000, (1.,)*3),
                          (1700, ((1.15 if glow else 1.06),)*3), (2400, (1.,)*3), (3000, (1.,)*3), (3300, (1.5,)*3)]
                rotates = [(0, (0., 0., 0., 1.)), (3300, (0., 0., 0., 1.))]
            elif self.looping:
                alpha = [(0, (0.,)), (300, (.9,)), (900, (.9,)), (1000, (.9,)), (1700, (.65,)), (2400, (.9,)), (3000, (.9,)), (3300, (0.,))]
                scales = [(0, (.1,)*3), (350, (1.,)*3), (900, (1.,)*3), (1000, (1.,)*3), (1700, (1.08,)*3), (2400, (1.,)*3), (3000, (1.,)*3), (3300, (1.3,)*3)]
                rotates = [(0, (0., 0., 0., 1.)), (900, (0., 0., 0., 1.))]
                for t, degrees in ((1000, 0), (1350, 90), (1700, 180), (2050, 270), (2400, 360)):
                    half = math.radians(degrees)/2
                    rotates.append((t, (0., 0., math.sin(half), math.cos(half))))
            else:
                alpha = [(0, (0.,)), (start+1, (0.,)), (peak, (1.,)), (stop, (0.,)), (900, (0.,)), (1000, (0.,)), (2400, (0.,)), (3000, (0.,)), (3300, (0.,))]
                scales = [(0, (part['grow'][0],)*3), (peak, (part['grow'][1],)*3), (stop, (part['grow'][2],)*3)]
                rotates = []
                for t, degrees in ((0, -part['turn']*.5), (stop, part['turn']*.5)):
                    half = math.radians(degrees)/2
                    rotates.append((t, (0., 0., math.sin(half), math.cos(half))))
            translations = [(0, (0., 0., 0.)), (stop, part['move'])]
            nodes = [track(b'KGSC', scales), track(b'KGRT', rotates), track(b'KGTR', translations)]
            flags = 0x100 | (0x8 if self.mark else 0)  # 0x8 = billboarded (faces the camera)
            bones.append([mdx800.Node(f'{self.name}_{i}', i, -1, flags, nodes), -1, -1])
            body = struct.pack('<fI3fI', 1., 0, 1., 1., 1., i)+track(b'KGAO', alpha).pack()
            geoa.extend(struct.pack('<I', len(body)+4)+body)
        chunks.extend([[b'MTLS', bytearray(b''.join(mats))], [b'GEOS', bytearray(b''.join(geos))],
                       [b'GEOA', geoa], [b'BONE', mdx800.pack_bones(bones)],
                       [b'PIVT', bytearray(struct.pack('<3f', 0., 0., 0.)*len(bones))]])
        emitters, pivots = [], []
        # Billboarded particle layers supply volume from Warcraft's game camera.
        if self.dust_radius:
            radius = self.dust_radius
            for label, tex, rate, area, life, speed, sizes, colours, alphas in (
                ('Dust', 3, 500., radius*.85, .9, 90., (65., 95., 125.),
                 [(.22, .32, .46), (.27, .38, .52), (.3, .4, .5)], (200, 145, 0)),
                ('Embers', 1, 650., radius*.45, .55, 330., (8., 5., 1.),
                 [(.12, .65, 1.), (.08, .3, 1.), (.02, .1, .7)], (255, 210, 0))):
                emitter_id = len(bones)+len(emitters)
                rate_track = track(b'KP2E', [(0, (rate,)), (100, (0.,)), (900, (0.,)),
                                           (1000, (0.,)), (2400, (0.,)), (3000, (0.,)), (3300, (0.,))], interp=0)
                blob = bytearray(pre2(label, emitter_id, tex, speed=speed, variation=.6, latitude=85.,
                                      gravity=100., life=life, rate=0., area=area, colours=colours,
                                      alphas=alphas, sizes=sizes, tracks=[rate_track]))
                if label == 'Dust':
                    _, node_end = mdx800.Node.parse(blob, 4)
                    struct.pack_into('<I', blob, node_end+32, 0)  # particle Blend
                emitters.append(bytes(blob))
                pivots.append((0., 0., 15.))
        if self.looping and not self.mark:
            emitter_id = len(bones)+len(emitters)
            rate_track = track(b'KP2E', [(0, (35.,)), (900, (35.,)), (1000, (35.,)),
                                       (2400, (35.,)), (3000, (0.,)), (3300, (0.,))], interp=0)
            emitters.append(pre2('ChargeGlow', emitter_id, 5, speed=8., variation=.3, latitude=180.,
                                 gravity=0., life=.3, rate=35., area=20.,
                                 colours=[(1., .8, 1.)]*3, alphas=(180, 125, 0), sizes=(125., 140., 160.),
                                 tracks=[rate_track]))
            pivots.append((0., 0., 105.))
        if emitters:
            chunks.append([b'PRE2', bytearray(b''.join(emitters))])
            mdx800.chunk(chunks, b'PIVT')[1].extend(b''.join(struct.pack('<3f', *p) for p in pivots))
        return mdx800.write_chunks(chunks)


def sparks(effect, count, radius, height, seed=17, tex=1):
    rng = random.Random(seed)
    for _ in range(count):
        angle = rng.uniform(0, math.tau)
        r = rng.uniform(radius*.25, radius)
        x, y, z = r*math.cos(angle), r*math.sin(angle), rng.uniform(15, height)
        mesh = ribbon([(x, y, z), (x+25*math.cos(angle), y+25*math.sin(angle), z+30)], [6., .2], 'XZ')
        effect.add(mesh, tex, delay=rng.randrange(0, 140), duration=rng.randrange(250, 650),
                   move=(x*.4, y*.4, 45.), grow=(.3, 1., .25))


def smoke(effect, radius, count=7):
    effect.dust_radius = radius


def effects():
    result = []
    punch = Effect('PunchSweep')
    for r, width, z in ((120, 44, 12), (144, 16, 28), (104, 11, 22)):
        punch.add(arc(r, -110, 125, width, z, (-70, 0)), turn=-100, duration=430)
    punch.add(arc(115, -135, 70, 24, 18, (-65, 0)), 1, delay=25, duration=380, turn=-80)
    punch.add(arc(43, 0, 360, 16, 0, (0, 0), 'XZ'), 1, duration=300, move=(35, 0, 0))
    sparks(punch, 9, 105, 45)
    result.append(punch)
    kick = Effect('KickThrust')
    for phase in range(4):
        points = [(t*230-130, 24*math.sin(t*math.tau+phase), 15+24*math.cos(t*math.tau+phase)) for t in np.linspace(0, 1, 25)]
        kick.add(ribbon(points, [max(.2, 25*math.sin(math.pi*t)) for t in np.linspace(0, 1, 25)], 'XZ'), 1,
                 duration=480, move=(90, 0, 0), grow=(.25, 1., 1.15))
    kick.add(arc(140, -125, 90, 42, 3, (-65, 0)), turn=-60, duration=500)
    kick.add(arc(58, 0, 360, 12, 0, (80, 0), 'XZ'), 1, duration=420, move=(65, 0, 0))
    for y, z, width in ((0, 18, 42), (-10, 30, 24), (14, 3, 22)):
        kick.add(ribbon([(-150, y, z), (-60, y, z+8), (130, y, z)], [.2, width, .2], 'XZ'),
                 1, duration=440, move=(75, 0, 0), grow=(.45, 1., 1.1))
    sparks(kick, 12, 125, 60)
    result.append(kick)
    dash = Effect('BackDash')
    for i in range(9):
        y, z = (i-4)*11, 8+(i%3)*24
        points = [(-240, y, z), (-130, y*.7, z+8), (35, y*.15, z)]
        dash.add(ribbon(points, [.2, 12 if i%2 else 5, .2], 'XZ'), i%2, duration=400,
                 move=(90, 0, 0), grow=(.7, 1., 1.3))
    result.append(dash)
    slam = Effect('GroundSlam')
    slam.add(ribbon([(-80, 0, 220), (-20, 0, 100), (30, 0, 3)], [8, 52, 22], 'XZ'), 1, duration=480, grow=(.7, 1., .7))
    slam.add(ribbon([(-110, 3, 240), (-38, 3, 95), (10, 3, 5)], [4, 65, 15], 'XZ'), 0, delay=25, duration=500)
    slam.add(arc(95, 0, 360, 14, 5), 1, delay=50, duration=600, grow=(.1, .75, 1.6))
    sparks(slam, 16, 150, 110)
    smoke(slam, 160)
    result.append(slam)
    charge = Effect('HairCharge', looping=True)
    for phase in (0, math.pi):
        points = [(55*math.cos(t*math.tau+phase), 55*math.sin(t*math.tau+phase), t*150+15) for t in np.linspace(0, 1, 40)]
        charge.add(ribbon(points, [12.]*40))
    charge.add(arc(70, -160, 160, 20, 20), 0)
    charge.add(arc(55, 10, 290, 10, 115), 1)
    result.append(charge)
    throw = Effect('ThrowArc')
    throw.add(arc(150, -100, 90, 22, 0., (-70, 90), 'XZ'), turn=15, duration=580)
    throw.add(arc(130, -105, 75, 9, 0., (-70, 90), 'XZ'), 1, delay=25, duration=500)
    sparks(throw, 12, 130, 180)
    result.append(throw)
    for name, tall in (('HairQuake', False), ('FinalFissure', True)):
        effect = Effect(name)
        rng = random.Random(52 if tall else 34)
        for i in range(10):
            a = i*math.tau/10
            r = rng.uniform(70, 175) if not tall else rng.uniform(15, 100)
            x, y = r*math.cos(a), r*math.sin(a)
            height = rng.uniform(75, 165) if not tall else rng.uniform(220, 390)
            lean = (math.cos(a)*55, math.sin(a)*55) if not tall else (-height*.45, 0.)
            if not tall:
                effect.add(shard((x, y, -12), rng.uniform(38, 62), height, lean), 2, delay=30+i*9,
                           duration=760, grow=(.02, 1., 1.03), move=(0., 0., -15.))
            effect.add(ribbon([(x, y, 0), (x+lean[0]*.5, y+lean[1]*.5, height*.6),
                               (x+lean[0], y+lean[1], height)], [.2, 10 if not tall else 30, .2], 'XZ'),
                       0, delay=15+i*12, duration=620, grow=(.08, 1., 1.2))
            points = [(15*math.cos(a), 15*math.sin(a), 3.), (x*.6+8, y*.6-8, 3.), (x*1.5, y*1.5, 3.)]
            effect.add(ribbon(points, [3., 8., .2]), 0, delay=10, duration=760, grow=(.2, 1., 1.4))
        effect.add(arc(180, 0, 360, 10, 4), 0, duration=700, grow=(.1, .7, 1.5))
        flat = ([(-245., -245., 2.), (245., -245., 2.), (245., 245., 2.), (-245., 245., 2.)],
                [(0., 1.), (1., 1.), (1., 0.), (0., 0.)], [(0, 1, 2), (0, 2, 3)])
        effect.add(flat, 4, delay=20, duration=820, grow=(.15, .8, 1.1))
        smoke(effect, 210, 9)
        sparks(effect, 22, 230, 170)
        result.append(effect)
    # 2026-11-28: W third kick (forward burst along +X, spawned with the kick facing).
    finisher = Effect('KickFinisher')
    finisher.add(quad(150, 'YZ', 20), 5, duration=260, grow=(.2, 1.3, 1.6))  # flash on the kick point
    for i in range(14):
        a = math.radians(-60+i*120/13)
        length = 260 if i % 2 else 190
        z = 45+35*math.sin(i*1.7)
        points = [(20, 0, z), (length*.55*math.cos(a), length*.55*math.sin(a), z+12), (length*math.cos(a), length*math.sin(a), z)]
        finisher.add(ribbon(points, [.2, 36 if i % 2 else 20, .2]), i % 2, delay=i % 3*15, duration=380,
                     move=(110*math.cos(a), 110*math.sin(a), 0.), grow=(.2, 1., 1.25))
    for delay, x, radius, width, tex in ((0, 30, 60, 26, 1), (50, 75, 85, 16, 0), (100, 120, 105, 10, 0)):
        finisher.add(ring_yz(radius, width, 60, x), tex, delay=delay, duration=400,
                     move=(70, 0, 0), grow=(.2, 1.1, 1.5))
    sparks(finisher, 18, 170, 120, seed=91)
    smoke(finisher, 140)
    result.append(finisher)
    # 2026-11-28: E ground flash under the final strike.
    flash = Effect('GroundFlash')
    flash.add(quad(170, 'XY', 3), 5, duration=320, grow=(.15, 1.4, 1.9))
    flash.add(quad(120, 'XY', 4), 5, delay=40, duration=420, grow=(.3, 1.2, 1.5))
    flash.add(quad(230, 'XY', 2), 4, delay=20, duration=760, grow=(.2, .9, 1.15))
    for delay, radius, width in ((0, 80, 30), (70, 120, 18), (150, 150, 10)):
        flash.add(arc(radius, 0, 360, width, 5), 0 if delay else 1, delay=delay, duration=520, grow=(.15, 1.1, 1.9))
    rng = random.Random(77)
    for i in range(12):
        a = i*math.tau/12+rng.uniform(-.15, .15)
        r = rng.uniform(170, 250)
        points = [(20*math.cos(a), 20*math.sin(a), 4.), (r*.55*math.cos(a), r*.55*math.sin(a), 4.), (r*math.cos(a), r*math.sin(a), 4.)]
        flash.add(ribbon(points, [6., 16., .2]), i % 2, delay=10, duration=480, grow=(.2, 1., 1.25))
        h = rng.uniform(120, 210)
        flash.add(ribbon([(r*.3*math.cos(a), r*.3*math.sin(a), 0), (r*.4*math.cos(a), r*.4*math.sin(a), h*.6),
                          (r*.45*math.cos(a), r*.45*math.sin(a), h)], [.2, 14, .2], 'XZ'),
                  1 if i % 3 else 0, delay=30+i*6, duration=380, grow=(.1, 1., 1.2))
    sparks(flash, 20, 200, 160, seed=58)
    smoke(flash, 190)
    result.append(flash)
    # 2026-11-29: Vendetta mark over an enemy's head (attached to "overhead", scaled by stacks in Ricardo.j).
    # Billboarded YZ quads, centred 45 above the attachment: violet glow behind, the wiki icon in front.
    mark = Effect('VendettaMark', looping=True, mark=True)
    mark.add(quad(46, 'YZ', -2.), 5, duration=899)
    mark.add(quad(34, 'YZ', 0.), 6, duration=899)
    result.append(mark)
    result.append(gold_impact())
    result.extend((crystal_burst(), lightning_radial(), sky_bolt(), dive_pillars()))
    return result


def bolt(start, end, rng, segments=9, jitter=.18, width=14., plane='XZ'):
    """Jagged lightning strip from start to end (zig-zag across the bolt, tapering at both ends)."""
    start, end = np.array(start, float), np.array(end, float)
    length = np.linalg.norm(end-start)
    side = np.array((0., 1., 0.)) if plane == 'XY' else np.array((1., 0., 0.))
    if abs(np.dot(side, (end-start)/max(length, 1e-6))) > .9:
        side = np.array((0., 0., 1.))
    points, widths = [], []
    for i in range(segments+1):
        t = i/segments
        offset = 0. if i in (0, segments) else rng.uniform(-jitter, jitter)*length
        points.append(tuple(start+(end-start)*t+side*offset))
        widths.append(max(.2, width*(1-abs(t*2-1)**2.5)))
    return ribbon(points, widths, plane)


def crossed(effect, mesh, *args, **kwargs):
    """The same upright strip twice, 90 degrees apart, so the camera never sees it edge-on."""
    effect.add(mesh, *args, **kwargs)
    effect.add(rot_z(mesh, 90), *args, **kwargs)


def crystal_burst():
    """2026-12-02: T / T2 ground punch (RicardoT1.gif #64-72, RicardoT2-2.gif #100): big violet crystals erupt
    radially around the fist, glowing edges, fracture under them, magenta debris. Radius ~300 at scale 1."""
    fx = Effect('CrystalBurst')
    rng = random.Random(1203)
    fx.add(quad(150, 'XY', 3), 5, duration=300, grow=(.2, 1.4, 1.9))
    fx.add(quad(320, 'XY', 2), 4, delay=20, duration=820, grow=(.25, .9, 1.05))
    for i in range(16):
        a = i*math.tau/16+rng.uniform(-.12, .12)
        r = rng.uniform(90, 300) if i % 2 else rng.uniform(60, 170)
        x, y = r*math.cos(a), r*math.sin(a)
        height = rng.uniform(150, 290) if i % 2 else rng.uniform(110, 200)
        lean = (math.cos(a)*height*.42, math.sin(a)*height*.42)
        delay = 20+int(r*.45)
        fx.add(shard((x, y, -20), rng.uniform(34, 58), height, lean, sides=rng.choice((4, 5))), 2,
               delay=delay, duration=760, grow=(.02, 1., .95), move=(0., 0., -40.))
        glow = ribbon([(x, y, 0), (x+lean[0]*.5, y+lean[1]*.5, height*.55), (x+lean[0], y+lean[1], height*.95)],
                      [44., 30., .2], 'XZ')
        crossed(fx, rot_z(glow, 0), 0, delay=delay, duration=620, grow=(.05, 1., .9))
        points = [(20*math.cos(a), 20*math.sin(a), 3.), (r*.55*math.cos(a)+9, r*.55*math.sin(a)-9, 3.), (r*1.2*math.cos(a), r*1.2*math.sin(a), 3.)]
        fx.add(ribbon(points, [4., 12., .2]), 0, delay=5, duration=700, grow=(.2, 1., 1.3))
    for delay, radius, width in ((0, 90, 34), (60, 170, 20), (130, 250, 12)):
        fx.add(arc(radius, 0, 360, width, 6), 0, delay=delay, duration=560, grow=(.15, 1.1, 1.6))
    sparks(fx, 26, 300, 260, seed=64, tex=0)
    smoke(fx, 240)
    return fx


def lightning_radial():
    """2026-12-02: the white flash with pink lightning radiating from the punch (RicardoT1.gif #56)
    and the electric debris of the T2 slam (RicardoT2-2.gif #105-130). Radius ~340 at scale 1."""
    fx = Effect('LightningRadial')
    rng = random.Random(56)
    for deg, half in ((0, 130), (90, 130), (45, 100), (135, 100)):
        fx.add(rot_z(quad(half, 'YZ', 0.), deg), 5, duration=240, grow=(.3, 1.3, 1.6))
    fx.add(quad(200, 'XY', 4), 5, duration=360, grow=(.2, 1.2, 1.7))
    for i in range(12):
        a = i*math.tau/12+rng.uniform(-.2, .2)
        r = rng.uniform(220, 340)
        mesh = bolt((25*math.cos(a), 25*math.sin(a), 6.), (r*math.cos(a), r*math.sin(a), 6.), rng, 10, .1, 18., 'XY')
        fx.add(mesh, 0, delay=rng.randrange(0, 60), duration=rng.randrange(260, 420), grow=(.6, 1., 1.05))
        fx.add(mesh, 5, delay=rng.randrange(0, 60), duration=200, grow=(.6, 1., 1.))
    for i in range(7):
        a = rng.uniform(0, math.tau)
        r, h = rng.uniform(80, 220), rng.uniform(180, 340)
        mesh = bolt((0., 0., 30.), (r*math.cos(a), r*math.sin(a), h), rng, 8, .14, 16.)
        crossed(fx, mesh, 0, delay=rng.randrange(20, 160), duration=rng.randrange(160, 300), grow=(.9, 1., 1.))
    sparks(fx, 22, 300, 220, seed=57, tex=0)
    return fx


def sky_bolt():
    """2026-12-02: T2 lightning from the sky onto the landing mark (RicardoT2-2.gif, lightning from above). 900 high."""
    fx = Effect('SkyBolt')
    rng = random.Random(4)
    main = bolt((0., 0., 900.), (0., 0., 0.), rng, 16, .07, 60.)
    crossed(fx, main, 0, duration=300, grow=(1., 1., 1.))
    crossed(fx, bolt((0., 0., 900.), (0., 0., 0.), rng, 16, .05, 26.), 5, duration=220, grow=(1., 1., 1.))
    for _ in range(3):
        z = rng.uniform(250, 650)
        a = rng.uniform(0, math.tau)
        crossed(fx, bolt((0., 0., z), (130*math.cos(a), 130*math.sin(a), z-rng.uniform(120, 220)), rng, 6, .15, 12.),
                0, delay=rng.randrange(20, 90), duration=180, grow=(1., 1., 1.))
    fx.add(quad(110, 'XY', 4), 5, duration=320, grow=(.3, 1.2, 1.6))
    fx.add(arc(70, 0, 360, 18, 5), 0, delay=20, duration=380, grow=(.2, 1., 1.7))
    sparks(fx, 10, 110, 90, seed=5, tex=0)
    return fx


def dive_pillars():
    """2026-12-02: T2 meteor dive (RicardoT2-2.gif #85-95): slanted magenta pillars slam in along +X
    (tops behind and high, -X), around and beside the target, white core, ground flash."""
    fx = Effect('DivePillars')
    rng = random.Random(85)
    for i, (y, length, width) in enumerate(((0, 620, 90), (-110, 520, 52), (120, 540, 58), (-200, 420, 36),
                                            (210, 440, 40), (-50, 480, 30), (60, 500, 30))):
        x0 = rng.uniform(-40, 40)
        top = (x0-length*.6, y*1.15, length*.8)
        pillar = ribbon([top, ((top[0]+x0)*.5, y*1.05, top[2]*.5), (x0, y, 2.)], [width*.25, width, width*.7], 'XZ')
        delay = i*18
        fx.add(pillar, 0, delay=delay, duration=380, grow=(.85, 1., .9), move=(30., 0., -30.))
        flat = ribbon([top, ((top[0]+x0)*.5, y*1.05, top[2]*.5), (x0, y, 2.)], [width*.25, width, width*.7], 'XY')
        fx.add(flat, 0, delay=delay, duration=380, grow=(.85, 1., .9), move=(30., 0., -30.))  # seen from any yaw
        core = ribbon([top, ((top[0]+x0)*.5, y*1.05, top[2]*.5), (x0, y, 2.)], [width*.08, width*.35, width*.25], 'XZ')
        fx.add(core, 5, delay=delay+10, duration=300, grow=(.85, 1., .9))
        fx.add(arc(width*.9, 0, 360, width*.3, 4, (x0, y)), 0, delay=delay+90, duration=420, grow=(.2, 1., 1.6))
    fx.add(quad(260, 'XY', 3), 5, delay=90, duration=380, grow=(.2, 1.2, 1.6))
    fx.add(quad(300, 'XY', 2), 4, delay=100, duration=760, grow=(.3, .9, 1.05))
    sparks(fx, 20, 260, 200, seed=86, tex=0)
    smoke(fx, 220)
    return fx


def rot_z(mesh, degrees):
    a = math.radians(degrees)
    c, s = math.cos(a), math.sin(a)
    vertices, uvs, faces = mesh
    return [(x*c-y*s, x*s+y*c, z) for x, y, z in vertices], uvs, faces


def gold_impact():
    """2026-12-02: yellow R impact from RicardoR.gif — white-gold burst, slanted light pillar along the dive
    (top behind, -X), golden ground flash and orange-yellow spark streaks flying up. Spawned with the R facing."""
    gold = Effect('GoldImpact', gold=True)
    # Burst: crossed upright glow cards (camera sees at least one face-on) + ground glow.
    for deg, half, delay in ((0, 120, 0), (90, 120, 0), (45, 95, 20), (135, 95, 20)):
        gold.add(rot_z(quad(half, 'YZ', 0.), deg), 6, delay=delay, duration=330, grow=(.25, 1.15, 1.4))
    gold.add(quad(190, 'XY', 4), 6, duration=420, grow=(.2, 1.1, 1.6))
    gold.add(quad(140, 'XY', 6), 5, delay=30, duration=520, grow=(.3, 1., 1.4))
    # Slanted pillar of light along the dive: two crossed strips, white core over the gold edge.
    for deg in (0, 90):
        gold.add(rot_z(ribbon([(-95, 0, 300), (-40, 0, 150), (10, 0, 2)], [16, 62, 40], 'XZ'), deg),
                 1, duration=470, grow=(.6, 1., .85))
        gold.add(rot_z(ribbon([(-90, 0, 290), (-38, 0, 145), (8, 0, 4)], [6, 26, 16], 'XZ'), deg),
                 6, delay=15, duration=400, grow=(.6, 1., .8))
    # Golden shock rings on the ground.
    for delay, radius, width in ((0, 70, 26), (60, 115, 16), (130, 160, 9)):
        gold.add(arc(radius, 0, 360, width, 5), 1, delay=delay, duration=480, grow=(.15, 1.1, 1.8))
    # Long thin streaks (the orange-yellow lines of the GIF), fly up and outward.
    rng = random.Random(1202)
    for i in range(26):
        a = rng.uniform(0, math.tau)
        r = rng.uniform(30, 230)
        x, y, z = r*math.cos(a), r*math.sin(a), rng.uniform(20, 240)
        length = rng.uniform(70, 150)
        lean = rng.uniform(-.35, .35)*length
        gold.add(ribbon([(x, y, z), (x+lean*.5, y, z+length*.5), (x+lean, y, z+length)], [.2, rng.uniform(4, 8), .2], 'XZ'),
                 1, delay=rng.randrange(0, 160), duration=rng.randrange(300, 620),
                 move=(x*.35+lean, y*.35, rng.uniform(90, 200)), grow=(.4, 1., .7))
    return gold


def quad(half, plane='XY', offset=0.):
    """Flat square for a Glow/Fracture texture; XY = on the ground, YZ = facing +X."""
    corners = [(-half, -half), (half, -half), (half, half), (-half, half)]
    if plane == 'XY':
        vertices = [(a, b, offset) for a, b in corners]
    else:
        vertices = [(offset, a, b+half*.6) for a, b in corners]
    return vertices, [(0., 1.), (1., 1.), (1., 0.), (0., 0.)], [(0, 1, 2), (0, 2, 3)]


def ring_yz(radius, width, z, x, segments=30):
    """A shockwave ring standing across the kick direction (+X)."""
    points = [(x, radius*math.cos(math.tau*i/segments), z+radius*math.sin(math.tau*i/segments)) for i in range(segments+1)]
    vertices, uvs, faces = [], [], []
    for i, point in enumerate(points):
        direction = np.array((0., point[1], point[2]-z))
        direction /= max(np.linalg.norm(direction), 1e-6)
        for side in (-1, 1):
            vertices.append(tuple(np.array(point)+direction*width*.5*side))
            uvs.append((i/segments, (side+1)/2))
        if i:
            k = i*2
            faces.extend(((k-2, k-1, k), (k-1, k+1, k)))
    return vertices, uvs, faces


def files():
    result = {PREFIX+name+'.tga': texture_tga(texture(name)) for name in TEXTURES}
    result[PREFIX+MARK_TEXTURE+'.tga'] = texture_tga(mark_texture())
    result[PREFIX+GOLD_TEXTURE+'.tga'] = texture_tga(texture(GOLD_TEXTURE))
    result.update({PREFIX+effect.name+'.mdx': effect.encode() for effect in effects()})
    return result


def install(payloads):
    for name, data in payloads.items():
        path = PACKET/name.replace('\\', '/')
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_bytes(data)
    imports = []
    for path in sorted(PACKET.rglob('*')):
        if path.is_file() and path.name != 'manifest.json':
            data = path.read_bytes()
            imports.append(dict(path=str(path.relative_to(PACKET)).replace('/', '\\'), bytes=len(data), sha256=hashlib.sha256(data).hexdigest()))
    (PACKET/'manifest.json').write_text(json.dumps({'imports': imports}, indent=1), encoding='utf8')


def preview_frame(data, textures, time, size=320):
    """Rasterize actual MDX animated triangles, UVs, alpha and additive layers."""
    model = mdx800_anim.Model(data)
    chunks = dict(model.chunks)
    geos = mdx800_anim.parse_geosets(chunks[b'GEOS'])
    world = model.world(time, 0, 900)
    alphas = []
    p = 0
    while p < len(chunks[b'GEOA']):
        length = struct.unpack_from('<I', chunks[b'GEOA'], p)[0]
        tr, _ = mdx800.Track.parse(chunks[b'GEOA'], p+28)
        alphas.append(mdx800_anim.eval_track(tr, time, 0, 900, (1.,))[0])
        p += length
    head = data[:100]
    bound = 520. if b'SkyBolt' in head or b'DivePillars' in head else 380. if b'Crystal' in head or b'Lightning' in head \
        else 345. if b'HairQuake' in head or b'FinalFissure' in head else 255.
    scale = size/(bound*2)
    canvas = np.full((size, size, 3), (22., 21., 28.))
    tris = []
    for i, g in enumerate(geos):
        v = mdx800_anim.skin(g, world)
        projected = np.column_stack((size*.5+(v[:, 0]-.5*v[:, 1])*scale,
                                     size*.74-(v[:, 2]+.28*v[:, 1])*scale))
        tex = textures[i]
        for face in g['tri']:
            tris.append((v[face, 1].mean(), projected[face], g['uv'][face], tex, alphas[i]))
    for _, points, uv, (image, additive), opacity in sorted(tris, key=lambda r:r[0], reverse=True):
        if opacity < .005:
            continue
        lo = np.maximum(0, np.floor(points.min(axis=0)).astype(int))
        hi = np.minimum(size-1, np.ceil(points.max(axis=0)).astype(int))
        if np.any(lo>hi):
            continue
        a, b, c = points
        den = (b[1]-c[1])*(a[0]-c[0])+(c[0]-b[0])*(a[1]-c[1])
        if abs(den)<1e-6:
            continue
        yy, xx = np.mgrid[lo[1]:hi[1]+1, lo[0]:hi[0]+1]
        wa = ((b[1]-c[1])*(xx-c[0])+(c[0]-b[0])*(yy-c[1]))/den
        wb = ((c[1]-a[1])*(xx-c[0])+(a[0]-c[0])*(yy-c[1]))/den
        wc = 1-wa-wb
        mask = (wa>=0)&(wb>=0)&(wc>=0)
        texuv = wa[..., None]*uv[0]+wb[..., None]*uv[1]+wc[..., None]*uv[2]
        tx = np.clip((texuv[..., 0]*127).astype(int), 0, 127)
        ty = np.clip((texuv[..., 1]*127).astype(int), 0, 127)
        rgba = image[ty, tx].astype(float)
        alpha = rgba[..., 3:4]/255*opacity*mask[..., None]
        target = canvas[lo[1]:hi[1]+1, lo[0]:hi[0]+1]
        target[:] = np.minimum(255, target+rgba[..., :3]*alpha) if additive else target*(1-alpha)+rgba[..., :3]*alpha
    return Image.fromarray(np.uint8(canvas))


def preview(payloads):
    models = [(name, data) for name, data in payloads.items() if name.endswith('.mdx')]
    frames = []
    rows = (len(models)+3)//4
    for time in (40, 110, 220, 380, 580, 800):
        sheet = Image.new('RGB', (320*4, 350*rows+20), '#16151c')
        draw = ImageDraw.Draw(sheet)
        for i, (name, data) in enumerate(models):
            chunks = dict(mdx800.read_chunks(data))
            tex = []
            p = 0
            while p < len(chunks[b'MTLS']):
                size = struct.unpack_from('<I', chunks[b'MTLS'], p)[0]
                mode = struct.unpack_from('<I', chunks[b'MTLS'], p+24)[0]
                tid = struct.unpack_from('<I', chunks[b'MTLS'], p+32)[0]
                names = TEXTURES+([GOLD_TEXTURE] if b'GoldImpact' in data[:200] else [MARK_TEXTURE])
                image = np.array(Image.open(BytesIO(payloads[PREFIX+names[tid]+'.tga'])).convert('RGBA'))
                tex.append((image, mode==3))
                p += size
            im = preview_frame(data, tex, time)
            x, y = i%4*320, i//4*350
            sheet.paste(im, (x, y+25))
            draw.text((x+10, y+8), name.split('_')[-1][:-4], fill='white')
        draw.text((8, 350*rows+4), f'MDX geometry preview, {time} ms; Warcraft lighting and particles may differ', fill='white')
        frames.append(sheet)
    frames[2].save(PREVIEW/'models.png')
    frames[0].save(PREVIEW/'models.gif', save_all=True, append_images=frames[1:], duration=[70, 110, 160, 200, 220, 100], loop=0)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--install', action='store_true')
    parser.add_argument('--preview', action='store_true')
    args = parser.parse_args()
    payloads = files()
    PREVIEW.mkdir(parents=True, exist_ok=True)
    for name, data in payloads.items():
        (PREVIEW/name.rsplit('\\', 1)[-1]).write_bytes(data)
    if args.install:
        install(payloads)
    if args.preview:
        preview(payloads)
    print(f'Ricardo VFX: {len(effects())} original animated models, 6 RGBA textures, {sum(map(len, payloads.values())):,} bytes')


if __name__ == '__main__':
    main()

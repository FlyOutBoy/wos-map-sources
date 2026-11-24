"""Build the Nahida TEST W reticle, target mark and intertwined lightning texture."""

import argparse
import math
from pathlib import Path
import re
import struct

from PIL import Image, ImageDraw, ImageFilter

from build_dendro_assets import extent, geoset, track
from build_kusanagi_effects import blp_encode
import mdx800


ROOT = Path(__file__).resolve().parents[1]
CAST = 'wos_NahidaW_Cast'
TARGET = 'wos_NahidaW_Target'
LINE = 'wos_NahidaW_Line'
LINE_TEXTURE = 'NahidaWLine.blp'
LINE_LENGTH = 1200.0
LINE_HALF_WIDTH = 425.0
LINE_END_HALF_WIDTH = 375.0
CAST_TEXTURES = ('NahidaWFrame.blp', 'NahidaWCastClover.blp')
TARGET_TEXTURES = ('NahidaWInner.blp', 'NahidaWOuter.blp', 'NahidaWHalo.blp')
LINK_TEXTURE = 'wos_NahidaW_Link'
LIGHTNING_DATA = r'Splats\LightningData.slk'
BIRTH_END = 600
STAND = (1000, 2000)
DEATH = (3000, 3300)
CANVAS = 512
CENTER = CANVAS // 2


def petal_points(size):
    """Trace the tip and shoulders of one petal, then repeat it at right angles."""
    curves = (
        ((0.215, -0.215), (0.46, -0.55), (0.27, -0.79), (0.0, -1.0)),
        ((0.0, -1.0), (-0.27, -0.79), (-0.46, -0.55), (-0.215, -0.215)),
    )
    petal = []
    for curve in curves:
        for i in range(24):
            t = i / 24
            s = 1 - t
            petal.append(tuple(s**3*a + 3*s*s*t*b + 3*s*t*t*c + t**3*d
                               for a, b, c, d in zip(*curve)))
    points = []
    for _ in range(4):
        points.extend((CENTER + size*x, CENTER + size*y) for x, y in petal)
        petal = [(y, -x) for x, y in petal]
    return points


def mask():
    return Image.new('L', (CANVAS, CANVAS))


def tint(alpha, colour):
    image = Image.new('RGBA', alpha.size, (*colour, 0))
    image.putalpha(alpha)
    return image


def luminous(alpha, colour, blur, glow_colour=(100, 238, 27)):
    glow = alpha.filter(ImageFilter.GaussianBlur(blur)).point(lambda value: value * 0.85)
    image = tint(glow, glow_colour)
    image.alpha_composite(tint(alpha, colour))
    return image


def flower_textures():
    outline = mask()
    points = petal_points(176)
    draw = ImageDraw.Draw(outline)
    draw.line([*points, points[0]], fill=200, width=8, joint='curve')
    for dx, dy in ((1, 1), (1, -1), (-1, 1), (-1, -1)):
        x, y = CENTER + dx*145, CENTER + dy*145
        draw.polygon([(x - dx*15, y - dy*15), (x - dx*8, y + dy*11),
                      (x + dx*19, y + dy*19), (x + dx*11, y - dy*8)], fill=181)
        draw.line([(x - dx*10, y - dy*10), (x + dx*13, y + dy*13)], fill=235, width=2)
    outer = luminous(outline, (121, 255, 74), 9, (44, 235, 28))

    shape = mask()
    ImageDraw.Draw(shape).polygon(points, fill=58)
    inner = tint(shape, (74, 211, 42))
    centre = mask()
    points = petal_points(74)
    ImageDraw.Draw(centre).polygon(points, fill=98)
    inner.alpha_composite(tint(centre, (132, 255, 55)))
    veins = mask()
    draw = ImageDraw.Draw(veins)
    draw.line([(CENTER, CENTER - 65), (CENTER, CENTER + 65)], fill=100, width=2)
    draw.line([(CENTER - 65, CENTER), (CENTER + 65, CENTER)], fill=100, width=2)
    draw.line([*points, points[0]], fill=158, width=4, joint='curve')
    inner.alpha_composite(tint(veins.filter(ImageFilter.GaussianBlur(1)), (178, 255, 106)))
    return inner, outer


def cast_clover():
    alpha = mask()
    draw = ImageDraw.Draw(alpha)
    points = petal_points(65)
    draw.polygon(points, fill=52)
    draw.line([*points, points[0]], fill=222, width=5, joint='curve')
    dot(draw, CENTER, CENTER, 4, 245)
    return luminous(alpha, (218, 255, 141), 7)


def dot(draw, x, y, radius, alpha):
    draw.ellipse((x - radius, y - radius, x + radius, y + radius), fill=alpha)


def frame_texture():
    alpha = mask()
    draw = ImageDraw.Draw(alpha)
    edge = 186
    corners = ((-edge, -edge), (edge, -edge), (edge, edge), (-edge, edge))
    draw.line([(CENTER + x, CENTER + y) for x, y in (*corners, corners[0])], fill=72, width=3)
    star = ((0, -23), (5, -6), (23, 0), (5, 6), (0, 23), (-5, 6), (-23, 0), (-5, -6))
    for x, y in corners:
        dx, dy = math.copysign(1, x), math.copysign(1, y)
        sx, sy = CENTER + x, CENTER + y
        draw.line([(sx - 56*dx, sy), (sx, sy), (sx, sy - 56*dy)], fill=210, width=6)
        draw.polygon([(sx + px, sy + py) for px, py in star], fill=255)
        for gap, radius, opacity in ((77, 5, 209), (96, 3, 158)):
            dot(draw, sx - gap*dx, sy, radius, opacity)
            dot(draw, sx, sy - gap*dy, radius, opacity)
    return luminous(alpha, (208, 255, 145), 9, (94, 243, 43))


def halo_texture():
    alpha = mask()
    draw = ImageDraw.Draw(alpha)
    for radius, count, width, opacity in ((188, 72, 2.4, 175), (206, 72, 2.7, 215)):
        for i in range(count):
            angle = math.tau * (i + (0.5 if radius == 206 else 0)) / count
            dot(draw, CENTER + radius*math.cos(angle), CENTER + radius*math.sin(angle), width, opacity)
    return luminous(alpha, (200, 255, 134), 8)


def link_texture():
    width, height = 1024, 256
    texture = Image.new('RGBA', (width, height))
    for direction, colour in ((1, (225, 255, 186)), (-1, (184, 239, 166))):
        alpha = Image.new('L', (width, height))
        points = [(x, height/2 + direction*53*math.sin(math.tau*x/width))
                  for x in range(-8, width + 8)]
        ImageDraw.Draw(alpha).line(points, fill=216, width=8)
        texture.alpha_composite(luminous(alpha, colour, 10))
    return texture.resize((256, 64), Image.Resampling.LANCZOS)


def add_lightning_row(data):
    """Append a TEST-only SLK definition while preserving the existing rows and encoding."""
    if b'K"NHW1"' in data:
        return data
    bounds = re.search(rb'(?m)^B;Y(\d+);X14;D0 0 \d+ 13(?=\r?$)', data)
    end = re.search(rb'(?m)^E(?:\r?\n)?\Z', data)
    if not bounds or not end:
        raise ValueError('Unexpected TEST LightningData.slk layout')
    row = int(bounds[1]) + 1
    eol = b'\r\n' if b'\r\n' in data else b'\n'
    values = ('"NHW1"', '"Nahida W"', '"war3mapImported"', f'"{LINK_TEXTURE}"',
              '64', '34', '255', '255', '255', '255', '0', '0.75', '2', '0')
    cells = [f'C;Y{row};X1;K{values[0]}']
    cells.extend(f'C;X{column};K{value}' for column, value in enumerate(values[1:], 2))
    return (data[:bounds.start()] + f'B;Y{row};X14;D0 0 {row-1} 13'.encode()
            + data[bounds.end():end.start()] + eol.join(cell.encode() for cell in cells)
            + eol + data[end.start():])


def material(index, filter_mode):
    # Unshaded, two-sided, unfogged, with depth testing and no depth writes.
    shading = 0x01 | 0x10 | 0x20 | 0x80
    layer = struct.pack('<IIIIiIf', 28, filter_mode, shading, index, -1, 0, 1.0)
    body = struct.pack('<iI', index, 0) + b'LAYS' + struct.pack('<I', 1) + layer
    return struct.pack('<I', len(body) + 4) + body


def model(source, name, textures, layers, width_factor=0.0):
    source_chunks = mdx800.read_chunks(source)
    version = mdx800.chunk(source_chunks, b'VERS')[1]
    if version != struct.pack('<I', 800):
        raise ValueError('NahidaW requires the MDX v800 Dendro sign')
    # Use the source sign's quad width to retain its scale in Warcraft units.
    source_geometry = mdx800.chunk(source_chunks, b'GEOS')[1]
    count, = struct.unpack_from('<I', source_geometry, 8)
    points = list(struct.iter_unpack('<3f', source_geometry[12:12 + 12*count]))
    half = (max(x for x, _, _ in points) - min(x for x, _, _ in points))*width_factor
    root_flags = 0
    pivot = (0.0, 0.0, 0.0)
    if name == LINE:
        # Author in YZ for the -90° pitch supplied by EffectSpawn3.
        vertices = [(8, LINE_HALF_WIDTH, 0), (8, -LINE_HALF_WIDTH, 0),
                    (8, -LINE_HALF_WIDTH, -LINE_LENGTH), (8, LINE_HALF_WIDTH, -LINE_LENGTH)]
        uvs = [(0, 0), (0, 1), (1, 1), (1, 0)]
        ext = extent(vertices)
    elif name == CAST:
        # Pitch -90° stands the XY frame upright; lift it to clear the ground
        # when the largest rank scales the frame.
        lift = 66.0
        pivot = (lift, 0.0, 0.0)
        vertices = [(lift-half, half, 0), (lift-half, -half, 0),
                    (lift+half, -half, 0), (lift+half, half, 0)]
        uvs = [(0, 1), (1, 1), (1, 0), (0, 0)]
        ext = extent(vertices)
    else:
        # The enemy mark stays upright and billboards about Z.
        vertices = [(0, half, -half), (0, -half, -half), (0, -half, half), (0, half, half)]
        uvs = [(0, 1), (1, 1), (1, 0), (0, 0)]
        bound = half * 1.5
        ext = extent([(-bound, -bound, -bound), (bound, bound, bound)])
        root_flags = 0x40
    faces = [(0, 1, 2), (0, 2, 3)]
    sequences = [('Birth', (0, BIRTH_END), 1), ('Stand', STAND, 0), ('Death', DEATH, 1)]
    seqs = [name.encode().ljust(80, b'\0') + struct.pack('<IIfIfI', start, end, 0, nonloop, 0, 0) + ext
            for name, (start, end), nonloop in sequences]
    texs = [struct.pack('<I', 0) + ('war3mapImported\\' + name).encode().ljust(260, b'\0') + struct.pack('<I', 0)
            for name in textures]
    source_header = mdx800.chunk(source_chunks, b'MODL')[1]
    header = name.encode().ljust(80, b'\0') + source_header[80:340] + ext + struct.pack('<I', 0)

    geos, geoa, bones = [], [], []
    modes = []
    parent = -1 if name == CAST else len(layers)
    for index, (layer, mode) in enumerate(layers):
        modes.append(material(index, mode))
        halo = layer == 'Halo'
        geos.append(geoset(vertices, uvs, faces, index, ext, len(sequences)))
        if layer == 'Line':
            scale = [(0, 1.0), (BIRTH_END, 1.0)]
            alpha = [(0, 1), (BIRTH_END, 1)]
        elif halo:
            scale = [(0, 0.36), (160, 0.61), (380, 0.92), (BIRTH_END, 1.17)]
            alpha = [(0, 0), (90, 0.85), (280, 0.71), (BIRTH_END, 0)]
        else:
            scale = [(0, 0.23), (180, 0.58), (400, 0.89), (BIRTH_END, 1.0)]
            alpha = [(0, 0), (150, 0.85), (BIRTH_END, 1)]
        alpha += [(time, 0 if halo else 1) for time in (*STAND, DEATH[0])]
        alpha.append((DEATH[1], 0))
        visibility = track(b'KGAO', [(time, (value,)) for time, value in alpha]).pack()
        body = struct.pack('<fI3fI', 1.0, 0, 1.0, 1.0, 1.0, index) + visibility
        geoa.append(struct.pack('<I', len(body) + 4) + body)
        scale += [(time, 1.0) for time in (*STAND, *DEATH)]
        scale_keys = [(time, (value,)*3) for time, value in scale]
        if layer == 'Line':
            scale_keys[0] = (0, (1.0, 1.0, 0.001))
        tracks = [track(b'KGSC', scale_keys)]
        if layer in ('InnerPetals', 'OuterPetals'):
            rotations = []
            for i in range(5):
                half_angle = math.pi*i/4
                rotation = (math.sin(half_angle), 0, 0, math.cos(half_angle))
                rotations.append((BIRTH_END*i//4, rotation))
            rotations += [(time, (0, 0, 0, -1)) for time in (*STAND, *DEATH)]
            tracks.append(track(b'KGRT', rotations))
        bones.append((mdx800.Node(layer, index, parent, 0x100, tracks), index, index))

    chunks = [
        (b'VERS', version), (b'MODL', header), (b'SEQS', b''.join(seqs)),
        (b'MTLS', b''.join(modes)),
        (b'TEXS', b''.join(texs)), (b'GEOS', b''.join(geos)), (b'GEOA', b''.join(geoa)),
        (b'BONE', mdx800.pack_bones(bones)),
    ]
    pivots = struct.pack('<3f', *pivot)*len(layers)
    if parent >= 0:
        chunks.append((b'HELP', mdx800.pack_helpers([mdx800.Node('Facing', parent, -1, root_flags, [])])))
        pivots += bytes(12)
    chunks.append((b'PIVT', pivots))
    return mdx800.write_chunks(chunks)


def line_texture():
    """Spread the tendrils laterally while keeping the strokes thin in world units."""
    width, height = 1024, 1024
    middle = height // 2
    rail = Image.new('L', (width, height))
    detail = Image.new('L', (width, height))
    wash = Image.new('L', (width, height))
    draw = ImageDraw.Draw(rail)
    veins = ImageDraw.Draw(detail)
    pixels_per_unit = middle/LINE_HALF_WIDTH
    start = 11*pixels_per_unit
    end = LINE_END_HALF_WIDTH*pixels_per_unit
    ImageDraw.Draw(wash).polygon([(0, middle-start), (width-1, middle-end),
                                  (width-1, middle+end), (0, middle+start)], fill=25)
    for side in (-1, 1):
        points = [(x, middle + side*(start + (end-start)*x/(width-1))) for x in range(width)]
        draw.line(points, fill=147, width=6)
        veins.line(points, fill=205, width=2)
        for x, size in ((221, 12), (420, 15), (629, 18), (808, 15)):
            _, y = points[x]
            tip = (x+size*1.9, y-side*size*0.85)
            draw.polygon([(x-size, y), (x+4, y-side*size*0.78), tip,
                          (x+size*0.8, y+side*3)], fill=195)
            veins.line([(x-size, y), tip], fill=229, width=3)
        end_x, end_y = points[-1]
        draw.polygon([(980, points[980][1]-3), (1005, end_y-side*14), (end_x, end_y),
                      (1000, end_y+side*3), (980, points[980][1]+3)], fill=190)
        veins.line([points[980], (end_x, end_y)], fill=226, width=2)
    image = tint(wash.filter(ImageFilter.GaussianBlur(7)), (49, 174, 33))
    image.alpha_composite(luminous(rail, (86, 227, 61), 6, (44, 199, 33)))
    image.alpha_composite(tint(detail, (175, 255, 104)))
    return image


def files(source, pointer):
    inner, outer = flower_textures()
    images = (frame_texture(), cast_clover(), inner, outer, halo_texture())
    output = {
        f'{CAST}.mdx': model(source, CAST, CAST_TEXTURES, (('Frame', 4), ('Clover', 4)), 1.0),
        f'{TARGET}.mdx': model(source, TARGET, TARGET_TEXTURES,
                               (('InnerPetals', 2), ('OuterPetals', 4), ('Halo', 4)), 0.56),
        f'{LINE}.mdx': model(pointer, LINE, (LINE_TEXTURE,), (('Line', 2),)),
        LINE_TEXTURE: blp_encode(line_texture(), alpha_bits=8, quality=96),
        f'{LINK_TEXTURE}.blp': blp_encode(link_texture(), alpha_bits=8, quality=96),
    }
    for name, image in zip(CAST_TEXTURES + TARGET_TEXTURES, images):
        texture = image.resize((256, 256), Image.Resampling.LANCZOS)
        output[name] = blp_encode(texture, alpha_bits=8, quality=96)
    return {'war3mapImported\\' + name: data for name, data in output.items()}


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--sign', type=Path, default=ROOT/'assets/NahidaTest/war3mapImported/wos_Dendro_Sign.mdx')
    parser.add_argument('--pointer', type=Path, required=True,
                        help='The original wos_mr_war3_sxxq3.mdx extracted from the TEST archive')
    parser.add_argument('--lightning-data', type=Path, required=True)
    parser.add_argument('--output', type=Path, required=True)
    args = parser.parse_args()
    payload = files(args.sign.read_bytes(), args.pointer.read_bytes())
    payload[LIGHTNING_DATA] = add_lightning_row(args.lightning_data.read_bytes())
    for name, data in payload.items():
        path = args.output/name.replace('\\', '/')
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_bytes(data)
        print(path)

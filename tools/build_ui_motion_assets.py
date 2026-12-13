"""09.12 UI motion textures (gold = assets/UI/WOS, winter = ChristmasUI Theme copies).

Pure Python (no Pillow). 09.12b: BLP1 paletted (256 colours) + separate 8-bit alpha with a
full premultiplied mip chain, like the rest of the UI. The first version wrote 32-bit TGA
(top-left origin); after a minimise / restore the game showed a blue square instead of
the press halo, so the motion textures are BLP now (TGA only for UI/WOS/empty.tga).

press-halo-h / press-halo-v : soft thin strips for the press halo (WUI_FxPress);
                              bright core line in the middle, glow to both sides,
                              tapered ends so the four strips meet as soft corners.
vip-sheen                   : slanted light streak swept over the VIP cards.
vip-ribbon                  : "BEST VALUE" ribbon plate of the gold VIP card.

    python tools/build_ui_motion_assets.py
"""
from pathlib import Path
import math
import struct

ROOT = Path(__file__).resolve().parents[1]
STANDARD = ROOT / "assets/UI/WOS"
WINTER = ROOT / "assets/ChristmasUI/files/UI/WOS/Theme"
NAMES = ("press-halo-h", "press-halo-v", "vip-sheen", "vip-ribbon")
PALETTES = {
    "gold": {"core": (255, 236, 186), "glow": (226, 168, 78), "deep": (122, 72, 26),
             "ribbon_hi": (255, 226, 150), "ribbon_lo": (190, 126, 48)},
    "winter": {"core": (240, 252, 255), "glow": (140, 205, 240), "deep": (48, 96, 150),
               "ribbon_hi": (232, 248, 255), "ribbon_lo": (112, 176, 226)},
}


def clamp(value):
    return max(0, min(255, int(round(value))))


def mix(a, b, t):
    return tuple(x + (y - x) * t for x, y in zip(a, b))


def tga(width, height, pixels):
    """pixels: rows top-down of (r, g, b, a)."""
    header = struct.pack("<BBBHHBHHHHBB", 0, 0, 2, 0, 0, 0, 0, 0, width, height, 32, 0x28)
    body = bytearray()
    for row in pixels:
        for r, g, b, a in row:
            body += bytes((clamp(b), clamp(g), clamp(r), clamp(a)))
    return header + bytes(body)


def _resize(width, height, rows, new_w, new_h):
    """Bilinear resample of straight-alpha rows (premultiplied while filtering)."""
    if (new_w, new_h) == (width, height):
        return rows
    out = []
    for y in range(new_h):
        fy = (y + 0.5) * height / new_h - 0.5
        y0 = max(0, min(height - 1, int(math.floor(fy))))
        y1 = min(height - 1, y0 + 1)
        ty = max(0.0, min(1.0, fy - y0))
        row = []
        for x in range(new_w):
            fx = (x + 0.5) * width / new_w - 0.5
            x0 = max(0, min(width - 1, int(math.floor(fx))))
            x1 = min(width - 1, x0 + 1)
            tx = max(0.0, min(1.0, fx - x0))
            acc = [0.0, 0.0, 0.0, 0.0]
            for px, py, k in ((x0, y0, (1 - tx) * (1 - ty)), (x1, y0, tx * (1 - ty)),
                              (x0, y1, (1 - tx) * ty), (x1, y1, tx * ty)):
                r, g, b, a = rows[py][px]
                acc[0] += r * a * k
                acc[1] += g * a * k
                acc[2] += b * a * k
                acc[3] += a * k
            a = acc[3]
            if a > 0.0001:
                row.append((acc[0] / a, acc[1] / a, acc[2] / a, a))
            else:
                r, g, b, _ = rows[int(round(fy)) if 0 <= round(fy) < height else y0][x0]
                row.append((r, g, b, 0.0))
        out.append(row)
    return out


def _pot(value):
    size = 1
    while size < value:
        size *= 2
    return size


def _median_cut(colors, limit=256):
    """colors: {(r, g, b): weight} -> list of up to `limit` palette colours."""
    boxes = [list(colors.items())]
    while len(boxes) < limit:
        best, best_range, axis = -1, -1, 0
        for i, box in enumerate(boxes):
            if len(box) < 2:
                continue
            for c in range(3):
                values = [item[0][c] for item in box]
                spread = max(values) - min(values)
                if spread > best_range:
                    best, best_range, axis = i, spread, c
        if best < 0 or best_range <= 0:
            break
        box = sorted(boxes.pop(best), key=lambda item: item[0][axis])
        total = sum(w for _, w in box)
        run, cut = 0.0, 1
        for j, (_, w) in enumerate(box):
            run += w
            if run >= total / 2:
                cut = max(1, min(len(box) - 1, j + 1))
                break
        boxes += [box[:cut], box[cut:]]
    palette = []
    for box in boxes:
        total = sum(w for _, w in box) or 1.0
        palette.append(tuple(clamp(sum(col[c] * w for col, w in box) / total) for c in range(3)))
    return palette


def blp1(width, height, pixels):
    """pixels: rows top-down of (r, g, b, a) -> BLP1 paletted + 8-bit alpha, full mips."""
    w, h = _pot(width), _pot(height)
    rows = _resize(width, height, pixels, w, h)
    levels = [(w, h, rows)]
    while (w, h) != (1, 1) and len(levels) < 16:
        nw, nh = max(1, w // 2), max(1, h // 2)
        rows = _resize(w, h, rows, nw, nh)
        w, h = nw, nh
        levels.append((w, h, rows))
    weights = {}
    for _, _, level in levels:
        for row in level:
            for r, g, b, a in row:
                key = (clamp(r), clamp(g), clamp(b))
                weights[key] = weights.get(key, 0.0) + 1.0 + a / 255.0
    if len(weights) <= 256:
        palette = list(weights)
    else:
        palette = _median_cut(weights)
    palette += [(0, 0, 0)] * (256 - len(palette))
    cache = {}

    def index(key):
        if key not in cache:
            cache[key] = min(range(256), key=lambda i: sum((key[c] - palette[i][c]) ** 2 for c in range(3)))
        return cache[key]

    blobs = []
    for _, _, level in levels:
        idx = bytearray()
        alpha = bytearray()
        for row in level:
            for r, g, b, a in row:
                idx.append(index((clamp(r), clamp(g), clamp(b))))
                alpha.append(clamp(a))
        blobs.append(bytes(idx) + bytes(alpha))
    offsets, at = [], 156 + 1024
    for blob in blobs:
        offsets.append(at)
        at += len(blob)
    header = struct.pack("<4s6I", b"BLP1", 1, 8, levels[0][0], levels[0][1], 4, 1)
    header += struct.pack("<16I", *(offsets + [0] * (16 - len(offsets))))
    header += struct.pack("<16I", *([len(b) for b in blobs] + [0] * (16 - len(blobs))))
    pal = b"".join(bytes((b, g, r, 0)) for r, g, b in palette)
    return header + pal + b"".join(blobs)


def halo_strip(palette, horizontal):
    length, thick = 128, 16
    rows = []
    for y in range(thick):
        d = abs(y - (thick - 1) / 2) / ((thick - 1) / 2)  # 0 core .. 1 edge
        core = math.exp(-(d / 0.16) ** 2)
        glow = math.exp(-(d / 0.52) ** 2)
        rgb = mix(palette["glow"], palette["core"], min(1.0, core * 1.2))
        row = []
        for x in range(length):
            u = x / (length - 1)
            taper = min(1.0, u / 0.12, (1.0 - u) / 0.12)
            taper = taper * taper * (3 - 2 * taper)
            row.append((*rgb, 255 * min(1.0, 0.95 * core + 0.55 * glow) * taper))
        rows.append(row)
    if horizontal:
        return length, thick, rows
    return thick, length, [[rows[y][x] for y in range(thick)] for x in range(length)]


def sheen(palette):
    w, h = 64, 128
    rows = []
    for y in range(h):
        v = y / (h - 1)
        fade = min(1.0, v / 0.12, (1.0 - v) / 0.12)
        cx = (w - 1) / 2 + (0.5 - v) * w * 0.50  # leans to the right going up
        row = []
        for x in range(w):
            d = abs(x - cx) / (w / 2)
            core = math.exp(-(d / 0.12) ** 2)
            glow = math.exp(-(d / 0.45) ** 2)
            rgb = mix(palette["glow"], palette["core"], min(1.0, core * 1.3))
            row.append((*rgb, 255 * min(1.0, 0.85 * core + 0.35 * glow) * fade))
        rows.append(row)
    return w, h, rows


def ribbon(palette):
    w, h = 256, 40
    top, bottom, notch, rim = 3.0, h - 3.0, 12.0, 2.2
    mid, half = h / 2, (bottom - top) / 2
    samples = 4

    def inside(px, py, shrink):
        if py < top + shrink or py > bottom - shrink:
            return False
        cut = notch * (1.0 - abs(py - mid) / half)
        return px >= cut + shrink * 1.4 and px <= w - cut - shrink * 1.4

    rows = []
    for y in range(h):
        row = []
        for x in range(w):
            outer = inner = 0
            for sy in range(samples):
                for sx in range(samples):
                    px = x + (sx + 0.5) / samples
                    py = y + (sy + 0.5) / samples
                    outer += inside(px, py, 0.0)
                    inner += inside(px, py, rim)
            outer /= samples * samples
            inner /= samples * samples
            t = max(0.0, min(1.0, (y - top) / (bottom - top)))
            shine = math.exp(-((t - 0.30) / 0.24) ** 2)
            face = mix(palette["ribbon_lo"], palette["ribbon_hi"], 0.30 + 0.70 * shine)
            rgb = mix(palette["deep"], face, inner / outer if outer > 0 else 0.0)
            row.append((*rgb, 255 * outer))
        rows.append(row)
    return w, h, rows


PAINTERS = {
    "press-halo-h": lambda p: halo_strip(p, True),
    "press-halo-v": lambda p: halo_strip(p, False),
    "vip-sheen": sheen,
    "vip-ribbon": ribbon,
}


def main():
    for style, palette in PALETTES.items():
        for name in NAMES:
            width, height, rows = PAINTERS[name](palette)
            path = STANDARD / f"{name}.blp" if style == "gold" else WINTER / f"ui_wos_{name}.blp"
            path.write_bytes(blp1(width, height, rows))
            # The superseded TGA must go: the installer takes one file per name.
            old = path.with_suffix(".tga")
            if old.exists():
                old.unlink()
            print(path.relative_to(ROOT).as_posix(), width, height)


if __name__ == "__main__":
    main()

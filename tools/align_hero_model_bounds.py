"""Copy Frostnova's selection sphere and its XY bounds into MAIN hero models."""

import argparse
from pathlib import Path
import struct

from mdx800 import Node, SEQ_SIZE, chunk, read_chunks, write_chunks


ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "assets/optimized/war3mapImported"
HEIGHTS = {"Crocodile": None, "Nahida": 350.0}


def read_sphere(body, start):
    node, offset = Node.parse(body, start)
    if len(body) - offset < 20 or struct.unpack_from("<I", body, offset)[0] != 2:
        raise ValueError("Expected an MDX selection sphere")
    return node, struct.unpack_from("<4f", body, offset + 4), offset + 20


def align(data, sphere, health_bar_height):
    chunks = read_chunks(data)
    if chunk(chunks, b"VERS")[1] != struct.pack("<I", 800):
        raise ValueError("Only classic MDX v800 is supported")
    pivots = chunk(chunks, b"PIVT")[1]
    collision = chunk(chunks, b"CLID")
    if collision is None:
        collision = [b"CLID", bytearray()]
        chunks.append(collision)
    node_ids = []
    offset = 0
    while offset < len(collision[1]):
        node, _, offset = read_sphere(collision[1], offset)
        node_ids.append(node.oid)
    first_id = len(pivots) // 12 - len(node_ids)
    if node_ids != list(range(first_id, first_id + len(node_ids))):
        raise ValueError("Previous collision spheres must own the trailing pivot slots")
    del pivots[first_id * 12:]
    pivots.extend(struct.pack("<3f", 0.0, 0.0, 0.0))
    collision[1] = Node("Selection Sphere", first_id, -1, 0x2000, []).pack()
    collision[1] += struct.pack("<I4f", 2, *sphere)

    x, y, _, radius = sphere
    sequences = chunk(chunks, b"SEQS")[1]
    if len(sequences) % SEQ_SIZE:
        raise ValueError("Invalid MDX sequence table")
    for offset in range(104, len(sequences), SEQ_SIZE):
        struct.pack_into("<2f", sequences, offset + 4, x - radius, y - radius)
        struct.pack_into("<2f", sequences, offset + 16, x + radius, y + radius)
        if health_bar_height is not None:
            struct.pack_into("<f", sequences, offset + 24, health_bar_height)
    if health_bar_height is not None:
        struct.pack_into("<f", chunk(chunks, b"MODL")[1], 364, health_bar_height)
    return write_chunks(chunks)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--map", required=True, type=Path)
    args = parser.parse_args()
    imported = args.map / "war3mapImported"
    frostnova = read_chunks((imported / "wos_Frostnova.mdx").read_bytes())
    body = chunk(frostnova, b"CLID")[1]
    _, sphere, end = read_sphere(body, 0)
    if end != len(body):
        raise ValueError("Expected one Frostnova sphere")
    for hero, height in HEIGHTS.items():
        name = f"wos_{hero}.mdx"
        data = align((imported / name).read_bytes(), sphere, height)
        (OUT / name).write_bytes(data)
        print(f"{name}: sphere {sphere}, health bar height {height}")
    

if __name__ == "__main__":
    main()

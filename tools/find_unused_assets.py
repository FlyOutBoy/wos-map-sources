"""Audit unused MAIN models/textures, without writing to the map.

Map import indexes enumerate assets but do not establish use. Gameplay source,
all object and skin files, WTS, UI, LightningData, installer assets and explicit
references between models form the dependency graph. Stock override paths and
runtime name families are retained. Audio is scanned for references via the
map's sound definitions and scripts and is outside the removal scope.
"""

import argparse
from collections import defaultdict, deque
import json
from pathlib import Path
import re
import struct

from install_project_assets import collect as installed_assets


ROOT = Path(__file__).resolve().parents[1]
MODEL_SUFFIXES = {".mdx", ".mdl"}
TEXTURE_SUFFIXES = {".blp", ".tga", ".dds", ".png", ".jpg", ".jpeg"}
ASSET_SUFFIXES = MODEL_SUFFIXES | TEXTURE_SUFFIXES
TEXT_SUFFIXES = {".j", ".vj", ".json", ".txt", ".slk", ".fdf", ".toc", ".wts", ".ini"}
PROTECTED_TOP = {
    "replaceabletextures", "terrainart", "splats", "ui", "textures", "units",
    "abilities", "buildings", "doodads", "environment", "objects", "sound",
    "sharedmodels", "fonts", "_locales",
}
PATH_RE = re.compile(
    rb'[\x80-\xffA-Za-z0-9_\\/ .()\-\[\]#&+!~%@]{2,259}\.'
    rb'(?:mdx|mdl|blp|tga|dds|png|jpeg|jpg)(?![A-Za-z0-9])', re.I,
)
SLK_VALUE_RE = re.compile(rb'K"([^"\r\n]{2,259})"')
DYNAMIC_PREFIX_RE = re.compile(rb'"([^"\r\n]*[/\\][^"\r\n]+)"\s*\+')


def norm(path):
    while "\\\\" in path:
        path = path.replace("\\\\", "\\")
    return path.replace("/", "\\").strip().casefold()


def as_text(value):
    return value.decode("utf-8", errors="surrogateescape")


def stem(path):
    return Path(norm(path).rsplit("\\", 1)[-1]).stem


def companion_stem(model):
    name = stem(model)
    return re.sub(r"_(?:portrait\d*|port|sd|hd)$", "", name)


def content_refs(data, slk=False):
    refs = {stem(as_text(m[0])) for m in PATH_RE.finditer(data)}
    if slk:
        refs.update(stem(as_text(m[1])) for m in SLK_VALUE_RE.finditer(data))
    return refs


def texture_fields(data):
    """MDLX TEXS uses 268-byte entries, including the 260-byte path."""
    if not data.startswith(b"MDLX"):
        return
    cursor = 4
    while cursor + 8 <= len(data):
        tag, size = struct.unpack_from("<4sI", data, cursor)
        start = cursor + 8
        cursor = start + size
        if cursor > len(data):
            raise ValueError("Model has a truncated chunk")
        if tag == b"TEXS":
            if size % 268:
                raise ValueError("Model TEXS has an unknown record size")
            for pos in range(start, cursor, 268):
                texture = data[pos + 4:pos + 264].split(b"\0", 1)[0]
                if texture:
                    yield stem(as_text(texture))


def main_map():
    config = json.loads((ROOT / ".vscode/wos-build.json").read_text(encoding="utf-8-sig"))
    return Path(config["mainMap"])


def is_protected(relative):
    top = relative.split("\\", 1)[0]
    return top in PROTECTED_TOP or ("\\" not in relative and relative.startswith("war3map"))


def collect(map_dir):
    paths = [p for p in map_dir.rglob("*") if p.is_file()]
    assets = {norm(str(p.relative_to(map_dir))): p for p in paths if p.suffix.lower() in ASSET_SUFFIXES}
    by_stem = defaultdict(set)
    for relative in assets:
        by_stem[stem(relative)].add(relative)
    project = [*(ROOT / "triggers").rglob("*.j"), *(ROOT / "map_source").glob("*.vj"),
               *(ROOT / "object-data").glob("*.json")]
    project.extend(p for p in (ROOT / "assets").rglob("*") if p.suffix.lower() in {".fdf", ".toc", ".slk", ".json"})
    roots = [p for p in paths if p.suffix.lower() in TEXT_SUFFIXES or
             (p.parent == map_dir and p.name.startswith("war3map") and
              p.suffix.lower() not in ASSET_SUFFIXES | {".imp"})]
    root_refs, prefixes, raw_roots = set(), set(), []
    for p in (*project, *roots):
        data = p.read_bytes()
        raw_roots.append(as_text(data).casefold())
        root_refs.update(content_refs(data, p.suffix.lower() == ".slk"))
        if p.suffix.lower() in {".j", ".vj"}:
            for match in DYNAMIC_PREFIX_RE.finditer(data):
                prefix = stem(as_text(match[1]))
                if len(prefix) >= 4 and prefix not in {"wos_", "btnitem_", "btnhero_"}:
                    prefixes.add(prefix)
    code = "\n".join(raw_roots)

    dependencies = {}
    for name, path in assets.items():
        if path.suffix.lower() in MODEL_SUFFIXES:
            data = path.read_bytes()
            refs = content_refs(data)
            try:
                refs.update(texture_fields(data))
            except ValueError as exc:
                # A broken or unknown binary cannot support a safe cleanup.
                raise ValueError(f"{path}: {exc}") from exc
            dependencies[name] = refs

    installed = {norm(relative) for _, relative in installed_assets()}
    referenced = set()
    for name in assets:
        key = stem(name)
        portrait = name in dependencies and key.endswith(("_port", "_portrait"))
        disabled_icon = key.removeprefix("dis") if key.startswith("disbtn") else key
        if (is_protected(name) or name in installed or portrait or key in root_refs
                or key in code or disabled_icon in code or any(key.startswith(p) for p in prefixes)):
            referenced.add(name)
    queue = deque(referenced)
    while queue:
        relative = queue.popleft()
        key = stem(relative)
        deps = set(dependencies.get(relative, ()))
        if relative in dependencies:
            base = companion_stem(relative)
            deps.update((base, base + "_portrait", base + "_port", base + "_sd", base + "_hd"))
        for related in deps:
            for dependency in by_stem.get(related, ()):
                if dependency not in referenced:
                    referenced.add(dependency)
                    queue.append(dependency)
    return assets, referenced


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--map", type=Path, default=None)
    parser.add_argument("--out", type=Path, default=ROOT / "_build/unused-assets-report.txt")
    parser.add_argument("--manifest", type=Path, help="Write full paths and sizes for reviewed cleanup")
    args = parser.parse_args()
    map_dir = (args.map or main_map()).resolve()
    assets, referenced = collect(map_dir)
    unused = [{"path": p.relative_to(map_dir).as_posix(), "size": p.stat().st_size}
              for name, p in sorted(assets.items()) if name not in referenced]
    args.out.parent.mkdir(parents=True, exist_ok=True)
    total = sum(row["size"] for row in unused)
    lines = [f"# {len(unused)} unreferenced of {len(assets)} models/textures ({total / 1048576:.1f} MiB).",
             "# Review before deleting. Dynamic imports and protected overrides remain in the map."]
    lines.extend(f'{row["size"]:>10}  {row["path"]}' for row in unused)
    args.out.write_text("\n".join(lines) + "\n", encoding="utf-8")
    if args.manifest:
        args.manifest.write_text(json.dumps(unused, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print(lines[0])


if __name__ == "__main__":
    main()

"""Stage two Bleach zanpakuto items that boost Dendro reactions (01.12), like Tobiume / Suzumebachi.

Haineko      - Burning (Dendro + Fire) of the owner deals more damage.
Senbonzakura - the owner's hits on Quicken (Catalyze) targets get a bigger amplification.
Template: Suzumebachi I072 (rde1, +15 allstats A00M, +350 hp A16E, 6000 gold).
"""

import json
from pathlib import Path
import re

from integrate_crocodile_main_objects import allocate, clone_object, set_field
import war3_object_data as raw
import war3_object_workspace as objects


ROOT = Path(__file__).resolve().parents[1]
IDS = ROOT / "object-data/items-dendro-reaction-ids.json"
ICON = r"ReplaceableTextures\CommandButtons\BTNItem_{}.blp"
TEMPLATE = "I072"
ITEMS = {
    "Haineko": (
        "Haineko", 6000, "A00M,A16E",
        "+15 allstats\n+350 hp\nPassive: Your Burning (Dendro + Fire) deals 200% more damage.",
    ),
    "Senbonzakura": (
        "Senbonzakura", 6000, "A00M,A16E",
        "+15 allstats\n+350 hp\nPassive: Your hits on enemies under Quicken (Dendro + Lightning) are amplified by 30% instead of 10%.",
    ),
}


def stage():
    editable, raw_dir = ROOT / "object-data", ROOT / ".object-data-raw"
    documents, _ = objects.prepare_documents(editable, raw_dir)
    indexed = {doc["source_file"]: doc for doc in documents}
    used = {objects.object_id(obj) for doc in documents for key in ("original_objects", "custom_objects")
            for obj in doc[key]}
    for folder in ("triggers", "test_map"):
        for path in (ROOT / folder).rglob("*"):
            if path.is_file() and path.suffix in {".j", ".json"}:
                used.update(re.findall(r"""['"]([AI][A-Z\d]{3})['"]""", path.read_text(encoding="utf-8-sig", errors="replace")))
    for path in editable.glob("*-ids.json"):
        used.update(v for v in json.loads(path.read_text(encoding="utf-8-sig")).values() if isinstance(v, str))
    ids = json.loads(IDS.read_text(encoding="utf-8-sig")) if IDS.exists() else {}
    used.update(ids.values())
    config = json.loads((ROOT / ".vscode/wos-build.json").read_text(encoding="utf-8-sig"))
    strings = raw.parse_wts(Path(config["mainMap"]) / "war3map.wts")

    def ensure(label, template, extension):
        if label not in ids:
            ids[label] = allocate(template[0], used)
        item_id = ids[label]
        pair = []
        for stem in ("war3map", "war3mapSkin"):
            doc = indexed[stem + extension]
            by_id = {objects.object_id(obj): obj for obj in doc["custom_objects"]}
            if item_id not in by_id:
                by_id[item_id] = clone_object(by_id[template], item_id, {}, strings)
                doc["custom_objects"].append(by_id[item_id])
            pair.append(by_id[item_id])
        return pair

    for label, (title, cost, abilities, tooltip) in ITEMS.items():
        base, skin = ensure(label, TEMPLATE, ".w3t")
        for field, value, kind in (("iabi", abilities, "string"), ("igol", cost, "int"),
                                   ("icid", label and ids[label], "string")):
            set_field(base, field, value, kind, leveled=False)
        for field, value in (("unam", title), ("utip", title), ("utub", tooltip),
                             ("ides", tooltip), ("iico", ICON.format(label))):
            set_field(skin, field, value, leveled=False)

    for name in ("war3map.w3t", "war3mapSkin.w3t"):
        raw.encode_object_file(indexed[name], name)
        raw.dump_json(raw_dir / raw.OUTPUT_NAMES[name], indexed[name])
    views = objects.views_from_raw(documents, ROOT / "libs/common.j")
    view, metadata = views["items"]
    name = objects.CATEGORY_FILES["items"]
    raw.dump_json(editable / name, view)
    raw.dump_json(raw_dir / "workspace-meta" / name, metadata)
    raw.dump_json(IDS, ids)
    print(json.dumps(ids, indent=2))


if __name__ == "__main__":
    stage()

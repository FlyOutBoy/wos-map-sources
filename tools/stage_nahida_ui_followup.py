"""Stage Nahida's range and native passive cooldown in MAIN object data."""

from copy import deepcopy
from pathlib import Path
import re

from integrate_crocodile_main_objects import set_field
import war3_object_data as raw
import war3_object_workspace as objects


ROOT = Path(__file__).resolve().parents[1]


def stage():
    editable, raw_dir = ROOT / "object-data", ROOT / ".object-data-raw"
    documents, _ = objects.prepare_documents(editable, raw_dir)
    for doc in documents:
        name = doc["source_file"]
        if name not in {"war3map.w3a", "war3mapSkin.w3a"}:
            continue
        by_id = {objects.object_id(obj): obj for obj in doc["custom_objects"]}
        passive = by_id["A18H"]
        passive["old_id"] = deepcopy(by_id["A0EF"]["old_id"])
        if name == "war3map.w3a":
            for ability_id, ranges in (
                ("A18C", range(1100, 1501, 100)),
                ("A18E", [1600] * 5),
                ("A18F", [1600] * 5),
            ):
                for rank, reach in enumerate(ranges, 1):
                    set_field(by_id[ability_id], "aran", float(reach), "unreal", rank)
            # Keep the Exhume Corpses period positive even with zero corpses.
            for field, value, kind, pointer in (
                ("exh1", 0, "int", 1), ("adur", 1.0, "unreal", 0),
                ("ahdu", 0.0, "unreal", 0), ("amcs", 0, "int", 0),
                ("acdn", 1.0, "unreal", 0),
            ):
                set_field(passive, field, value, kind, 1, pointer)
        else:
            set_field(passive, "abpx", 1, "int")
            for field in ("acat", "acap", "aeat", "atat", "ata0", "asat", "aaea", "alig", "aefs", "aefl", "auu1"):
                set_field(passive, field, "", level=1 if field == "auu1" else 0)
            for code, key in (("A18H", "F"), ("A18I", "G")):
                for mod in by_id[code]["modifications"]:
                    if mod["field"]["text"] in {"atp1", "aret"}:
                        title = mod["data"]["value"]
                        mod["data"]["value"] = re.sub(r" \(" + key + r"\)", "", title)
        raw.encode_object_file(doc, name)
        raw.dump_json(raw_dir / raw.OUTPUT_NAMES[name], doc)
    view, metadata = objects.views_from_raw(documents, ROOT / "libs/common.j")["abilities"]
    raw.dump_json(editable / "abilities.json", view)
    raw.dump_json(raw_dir / "workspace-meta/abilities.json", metadata)


if __name__ == "__main__":
    stage()

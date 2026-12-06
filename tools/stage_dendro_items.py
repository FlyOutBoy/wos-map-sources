"""Stage Nahida-themed shop items and two Evolved upgrades through the MAIN object codec."""

import json
from pathlib import Path
import re

from integrate_crocodile_main_objects import allocate, clone_object, set_field
import war3_object_data as raw
import war3_object_workspace as objects


ROOT = Path(__file__).resolve().parents[1]
IDS = ROOT / "object-data/items-dendro-ids.json"
ICON = r"ReplaceableTextures\CommandButtons\BTNItem_{}.blp"
EXCLUSIVE = "\n|cffff0000Only one elemental trigger item can be equipped.|r"
ITEMS = {
    "ThousandFloatingDreams": (
        "A Thousand Floating Dreams", 5000, "A00M,A16E",
        "+15 allstats\n+350 hp\nPassive: A hit of 200 or more damage to an enemy applies Dendro and deals 2x main stat magic damage.\nCooldown: 7 sec." + EXCLUSIVE,
    ),
    "ThousandFloatingDreamsEvolved": (
        "A Thousand Floating Dreams Evolved", 10000, "A00W,A16F",
        "+19 allstats\n+450 hp\nPassive: Every hit of 200 or more damage to an enemy applies Dendro. Such a hit also deals 2x main stat magic damage.\nBonus damage cooldown: 7 sec." + EXCLUSIVE,
    ),
    "DeepwoodMemories": (
        "Deepwood Memories", 5000, "A00M",
        "+15 allstats\nPassive: Your Dendro reduces the target's magic resistance by up to 15 percentage points, to a minimum of 0%, and cuts HP and mana restoration and regeneration by 45% for up to 5 sec.",
    ),
    "FlowerOfParadiseLost": (
        "Flower of Paradise Lost", 7500, "{FlowerStats}",
        "+20 allstats\nPassive: Your Dendro reduces the target's magic resistance by up to 15 percentage points, to a minimum of 0%, and cuts HP and mana restoration and regeneration by 45% for up to 5 sec.\nPassive: Your elemental reactions deal 1x main stat bonus magic damage. Bloom adds that damage to the Dendro Core.\nCooldown: 1 sec.",
    ),
    "DreamsOfWisdom": (
        "Dreams of Wisdom", 5000, "{WisdomCooldown},A071,A00X",
        "+15 int\n+10 allstats\n+3 mp regen\nPassive: Applying an element or triggering a reaction grants you and your nearest allied hero a stack of 4% overall resistance for 5 sec. Stacks up to 5 times and refreshes on each application.\nYour reactions also restore 3% max MP to both heroes, once every 3 sec.",
    ),
    "IrminsulBranch": (
        "Irminsul Branch", 5000, "A071,A00X",
        "+15 int\n+10 allstats\nPassive: Your elements mark an enemy for 6 sec. A different element consumes the mark for magic damage over 2 sec based on your main stat (1.5x from you, 3x from an ally).\nCooldown: 5 sec per enemy.",
    ),
    "AkashaTerminal": (
        "Akasha Terminal", 5000, "A00M,{TerminalMana}",
        "+15 allstats\n+300 mp\nPassive: Your elemental reactions restore HP and mana equal to your main stat. Allied reactions within 1200 range restore that amount to both heroes.\nCooldown: 3 sec.",
    ),
    "SeedOfSkandha": (
        "Seed of Skandha", 5000, "A00M",
        "+15 allstats\nPassive: Dealing more than 200 damage to an enemy marks them for 6 sec. Allied damage above 100 consumes the mark and deals 2.5x your main stat as magic damage.\nCooldown: 5 sec per enemy after the mark is consumed.",
    ),
    "IrminsulMemory": (
        "Irminsul Memory", 7500, "{MemoryCooldown},{MemoryInt},A01Y,A0G8",
        "+20 int\n+500 hp\n+500 mp\nPassive: Taking damage that would bring you below 20% HP opens a 3 sec window. The first lethal hit is prevented, including the triggering hit, and restores 15% max HP and MP.\nCooldown: 60 sec.",
    ),
    "SogyoNoKotowariEvolved": (
        "Sogyo no Kotowari Evolved", 10000, "A00W,A16F",
        "+19 allstats\n+450 hp\nPassive: Applying Water triggers Electrized with no per-target cooldown. Your Electrized deals 0.2x main stat bonus damage per tick. The proc grants +20 allstats for 10 sec without stacking or refreshing.",
    ),
}

# The temporary Sogyo bonus uses its own spell handle and its base version's effect.
ABILITIES = {
    "FlowerStats": ("A00W", "Flower of Paradise Lost +20 allstats", {"Iagi": 20, "Iint": 20, "Istr": 20}),
    "TerminalMana": ("A0CQ", "Akasha Terminal +300 mana", {"Iman": 300}),
    "MemoryInt": ("A071", "Irminsul Memory +20 intelligence", {"Iint": 20}),
    "SogyoEvolvedBuff": ("A07Z", "Sogyo no Kotowari Evolved +20 allstats", {"Iagi": 20, "Iint": 20, "Istr": 20}),
}


COOLDOWNS = {
    "WisdomCooldown": ("A197", "Item CD Dreams of Wisdom", 3.0),
    "MemoryCooldown": ("A198", "Item CD Irminsul Memory", 60.0),
}
ITEM_COOLDOWN = {"DreamsOfWisdom": "WisdomCooldown", "IrminsulMemory": "MemoryCooldown"}


def stage_wisdom_buff(ensure):
    ability, skin = ensure("WisdomBuffSpell", "A191", ".w3a")
    set_field(ability, "abuf", "B087", level=1)
    for field in ("adur", "ahdu"):
        set_field(ability, field, 5.0, "unreal", 1)
    set_field(skin, "anam", "Dreams of Wisdom Buff")
    for field in ("acat", "atat", "aeat", "asat", "aaea"):
        set_field(skin, field, "")

    _, skin = ensure("WisdomBuff", "B085", ".w3h")
    for field, value in (
        ("fnam", "Dreams of Wisdom"),
        ("ftip", "Dreams of Wisdom"),
        ("fube", "Receives 4% less damage per stack, up to 5 stacks. Lasts 5 sec and refreshes when a stack is granted."),
        ("fart", ICON.format("DreamsOfWisdom")),
        ("ftat", ""),
    ):
        set_field(skin, field, value, leveled=False)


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

    for label, (template, title, fields) in ABILITIES.items():
        base, skin = ensure(label, template, ".w3a")
        for field, value in fields.items():
            set_field(base, field, value, "int", 1)
        set_field(skin, "anam", title)
        set_field(skin, "ansf", "")

    for label, (code, title, seconds) in COOLDOWNS.items():
        ids.setdefault(label, code)
        base, skin = ensure(label, "A07N", ".w3a")
        set_field(base, "acdn", seconds, "unreal", 1)
        set_field(skin, "anam", title)

    ids.setdefault("WisdomBuffSpell", "A19A")
    ids.setdefault("WisdomBuff", "B087")
    stage_wisdom_buff(ensure)

    for label, (title, cost, abilities, tooltip) in ITEMS.items():
        base, skin = ensure(label, "I01Q", ".w3t")
        item_class = "Campaign" if label in {"DreamsOfWisdom", "IrminsulBranch", "IrminsulMemory"} else "Permanent"
        cooldown = ids[ITEM_COOLDOWN[label]] if label in ITEM_COOLDOWN else ""
        for field, value, kind in (
            ("iabi", abilities.format(**ids), "string"), ("igol", cost, "int"),
            ("icid", cooldown, "string"), ("icla", item_class, "string"),
        ):
            set_field(base, field, value, kind, leveled=False)
        set_field(skin, "icla", item_class, leveled=False)
        for field, value in (("unam", title), ("utip", title), ("utub", tooltip),
                             ("ides", tooltip), ("iico", ICON.format(label))):
            set_field(skin, field, value, leveled=False)

    modified = {"war3map.w3a", "war3mapSkin.w3a", "war3map.w3t", "war3mapSkin.w3t", "war3map.w3h", "war3mapSkin.w3h"}
    for name in modified:
        raw.encode_object_file(indexed[name], name)
        raw.dump_json(raw_dir / raw.OUTPUT_NAMES[name], indexed[name])
    views = objects.views_from_raw(documents, ROOT / "libs/common.j")
    for kind in ("abilities", "items", "buffs"):
        view, metadata = views[kind]
        name = objects.CATEGORY_FILES[kind]
        raw.dump_json(editable / name, view)
        raw.dump_json(raw_dir / "workspace-meta" / name, metadata)
    raw.dump_json(IDS, ids)
    print(json.dumps(ids, indent=2))


if __name__ == "__main__":
    stage()

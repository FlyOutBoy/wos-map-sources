"""Check Dendro item prices, recipes, art, and production proc gates."""

from collections import defaultdict
import json
import re
import unittest
from types import SimpleNamespace

from PIL import Image

from stage_dendro_items import ITEMS, ROOT
from test_item_shop_followup import function, numeric, rawcode, source
from test_crocodile import JassState


class DendroShopItems(unittest.TestCase):
    def test_native_costs_recipe_values_and_art(self):
        ids = json.loads((ROOT / "object-data/items-dendro-ids.json").read_text(encoding="utf-8-sig"))
        objects = json.loads((ROOT / "object-data/items.json").read_text(encoding="utf-8-sig"))
        shop = source("WOS_Start/WoS_Shop_Init.j")
        for label, (title, gold, abilities, _) in ITEMS.items():
            item_id = ids[label]
            item = objects[item_id]
            self.assertEqual((title, gold, abilities.format(**ids)),
                             (item["name"], item["gold_cost"], item["abilities"]))
            self.assertFalse(item.get("actively_used", False), item_id)
            if label in {"DreamsOfWisdom", "IrminsulMemory"}:
                self.assertEqual(item["abilities"].split(",")[0], item["cooldown_group"])
            category = re.search(r"call ShopCat\(SHOP_TAB_(\w+),\s*" + label + r"_ID\)", shop)[1]
            self.assertEqual("Campaign" if category == "INTELLIGENCE" else "Permanent",
                             item.get("classification", "Permanent"))
            recipe = re.search(r'call RegisterCraft\(' + label + r'_ID, "([^"]+)"\)', shop)[1].split()
            self.assertLessEqual(sum(objects[part]["gold_cost"] for part in recipe), gold, item_id)
            icon = ROOT / "assets" / item["icon"].replace("\\", "/")
            disabled = icon.parent.with_name("CommandButtonsDisabled") / ("DIS" + icon.name)
            for path in (icon, disabled):
                with Image.open(path) as art:
                    self.assertEqual((64, 64), art.size, item_id)
                    art.load()

    def test_base_and_evolved_lamp_hit_threshold_and_separate_cooldown(self):
        decor = source("Systems/DecorDestroy_and_Erza_Debuff.j")
        vm = JassState(numeric("\n".join(function(decor, name) for name in
            ("DendroItems_ActiveHero", "DendroItems_OnDamage"))))
        owner, target = vm.unit(owner=0), vm.unit(owner=5)
        inventory = {rawcode("I07D")}
        ready = [True]
        damage, elements = [], []
        vm.g.update(Hero=defaultdict(lambda: None, {0: owner}),
                    GetPlayerId=lambda player: player,
                    ThousandFloatingDreams_ID=rawcode("I07D"), ThousandFloatingDreamsEvolved_ID=rawcode("I07E"),
                    SH_FLOATING_DREAMS_CD=1, DamageSourceBase=lambda value: value,
                    ItemDamageCanProc=lambda _: True, IsUnitEnemy=lambda unit, player: unit.owner != player,
                    HasCachedItem=lambda _, item: int(item in inventory),
                    IntegerCdKey=lambda *_: ready[0],
                    DamageSource=lambda *_: None, GetMainStatValue=lambda *_: 120,
                    AddSpecialEffectTarget=lambda *_: None, MyRemoveEff=lambda *_: None,
                    NextDmg=lambda c, u, amount, kind, delay: damage.append((amount, kind)),
                    ErzaPassive=lambda c, u, element: elements.append(element))
        for amount in (199, 200):
            vm.run("DendroItems_OnDamage", (owner, target, amount, 0, False))
        self.assertEqual([(240, 1)], damage)
        self.assertEqual([12], elements)
        ready[0] = False
        vm.run("DendroItems_OnDamage", (owner, target, 500, 0, False))
        self.assertEqual([12], elements)
        inventory.clear()
        inventory.add(rawcode("I07E"))
        vm.run("DendroItems_OnDamage", (owner, target, 500, 0, False))
        vm.run("DendroItems_OnDamage", (owner, target, 500, rawcode("I07E"), False))
        self.assertEqual([12, 12], elements)
        # 26.11: a used item (Phoenix Seal) counts; passive item procs do not.
        vm.run("DendroItems_OnDamage", (owner, target, 500, rawcode("I069"), False))
        self.assertEqual([12, 12], elements)
        vm.run("DendroItems_OnDamage", (owner, target, 500, rawcode("I069"), True))
        self.assertEqual([12, 12, 12], elements)
        self.assertEqual([(240, 1)], damage)

    def test_seed_uses_final_damage_strict_thresholds_and_cooldown_on_consumption(self):
        decor = source("Systems/DecorDestroy_and_Erza_Debuff.j")
        vm = JassState("\n".join(function(decor, name) for name in
            ("DendroItems_ActiveHero", "DendroItems_SkandhaDamage")))
        holder, allied_summon, enemy = (vm.unit(owner=pid) for pid in (0, 1, 5))
        seed = rawcode("I084")
        now = [10.0]
        marks, hits, visuals = {}, [], []
        vm.g.update(Hero=defaultdict(lambda: None, {0: holder}), GetPlayerId=int, Player=int,
                    SeedOfSkandha_ID=seed, SKANDHA_END=30, SKANDHA_READY=40, SKANDHA_SCAN_UNTIL=53,
                    DendroItemMarks=marks, HealRegenClock="clock", TimerGetElapsed=lambda _: now[0],
                    HasCachedItem=lambda u, item: int(u == holder and item == seed),
                    DamageSourceBase=lambda value: value, IsUnitAlly=lambda u, pid: pid in (0, 1),
                    LoadReal=lambda table, a, b: table.get((a, b), 0),
                    SaveReal=lambda table, a, b, value: table.update({(a, b): value}),
                    RemoveSavedReal=lambda table, a, b: table.pop((a, b), None),
                    DamageSource=lambda *_: None, GetMainStatValue=lambda *_: 120,
                    NextDmg=lambda c, u, amount, kind, delay: hits.append((c, u, amount, kind)),
                    DendroItemVisual=SimpleNamespace(Show=lambda *args: visuals.append(args),
                                                     Clear=lambda *args: visuals.append(args)))

        def hit(source, damage, source_id=0):
            vm.run("DendroItems_SkandhaDamage", (source, enemy, damage, source_id))

        hit(holder, 200)
        self.assertFalse(visuals)
        hit(holder, 201, rawcode("I07E"))
        self.assertEqual(1, len(visuals))
        hit(holder, 150)
        hit(allied_summon, 100)
        hit(allied_summon, 101, seed)
        self.assertFalse(hits)
        hit(allied_summon, 101)
        self.assertEqual([(holder, enemy, 300, 1)], hits)
        now[0] = 14.99
        hit(holder, 250)
        self.assertEqual(2, len(visuals))
        now[0] = 15.00
        hit(holder, 250)
        self.assertEqual(3, len(visuals))

    def test_raiden_w_variants_apply_lightning_from_level_35(self):
        damage = source("Systems/DmgSys.j")
        start = damage.index("    // The base proc, TW and both TTW")
        end = damage.index("    static if LIBRARY_NahidaSpells then", start)
        vm = JassState(
            "function Hit takes unit c, unit td, integer sourceId, integer damageSourceId, real dmg, boolean isEnemy returns nothing\n"
            + damage[start:end] + "endfunction"
        )
        raiden, enemy = vm.unit(), vm.unit(owner=5)
        tags, procs = [], []
        w = rawcode("A001")
        vm.g.update(Raiden_ID=1, Raiden_Morph_ID=2, RaidenW_ID=w,
                    DamageSourceBase=lambda raw: w if raw in (w, 2100000001, 2100000002) else raw,
                    DamageSource=tags.append, ErzaPassive=lambda c, u, kind: procs.append(kind))
        for level in (34, 35):
            raiden.hero_level = level
            for hero_type, ability in ((1, w), (1, 2100000001), (2, 2100000002)):
                vm.run("Hit", (raiden, enemy, hero_type, ability, 350., True))
        vm.run("Hit", (raiden, enemy, 1, w, 0., True))
        vm.run("Hit", (raiden, enemy, 1, w, 350., False))
        self.assertEqual([w, 2100000001, 2100000002], tags)
        self.assertEqual([3, 3, 3], procs)

    def test_akasha_terminal_restores_once_for_the_holders_own_reaction(self):
        decor = source("Systems/DecorDestroy_and_Erza_Debuff.j")
        vm = JassState(function(decor, "DendroItems_OnReaction"))
        holder, other = vm.unit(owner=0), vm.unit(owner=1)
        hp, mana = [], []
        vm.g.update(Hero=defaultdict(lambda: None, {0: holder, 1: other}),
                    DendroItems_ActiveHero=lambda unit: unit is not None,
                    AkashaTerminal_ID=3, FlowerOfParadiseLost_ID=4, SH_TERMINAL_CD=1, SR2=lambda *_: 100.,
                    IsUnitAlly=lambda *_: True, IntegerCdKey=lambda *_: True,
                    HasCachedItem=lambda u, i: int(u is holder and i == 3), GetMainStatValue=lambda *_: 100.,
                    SetHpCurrent2Quiet=lambda caster, target, amt: hp.append((target, amt)),
                    SetMpCurrentQuiet=lambda *args: mana.append(args), DreamsOfWisdom_Proc=lambda *_: None,
                    MyRemoveEff=lambda *_: None, AddSpecialEffectTarget=lambda *_: None)
        vm.run("DendroItems_OnReaction", (holder, None, False))
        self.assertEqual([(holder, 100.)], hp)
        self.assertEqual(hp, mana)
        hp.clear()
        mana.clear()
        vm.run("DendroItems_OnReaction", (other, None, False))
        self.assertEqual([(other, 100.), (holder, 100.)], hp)
        self.assertEqual(hp, mana)

    def test_irminsul_branch_uses_owner_stats_for_self_and_allied_elements(self):
        decor = source("Systems/DecorDestroy_and_Erza_Debuff.j")
        vm = JassState(function(decor, "DendroItems_OnElement"))
        owner, ally, enemy = (vm.unit(owner=pid) for pid in (0, 1, 5))
        hits = []
        vm.g.update(Hero=defaultdict(lambda: None, {0: owner, 1: ally}),
                    DendroItems_ActiveHero=lambda u: u is not None,
                    HasCachedItem=lambda u, item: int(u is owner and item == 3),
                    IsUnitAlly=lambda unit, player: player < 5,
                    IsUnitEnemy=lambda unit, player: unit is enemy,
                    IrminsulBranch_ID=3, DendroItemMarks={}, HealRegenClock="clock",
                    IRMINSUL_BRANCH_END=10, IRMINSUL_BRANCH_ELEMENT=20, IRMINSUL_BRANCH_READY=30,
                    DendroItemVisual=SimpleNamespace(Clear=lambda *_: None, Show=lambda *_: None),
                    DamageSource=lambda *_: None, GetMainStatValue=lambda unit, _: 100. if unit is owner else 999.,
                    # 02.12: the total goes out over 2 sec in 8 magic ticks.
                    DmgPTime=lambda c, u, amount, duration, period, kind: hits.append((c, u, amount, duration, period, kind)))
        for time, applier in ((1., owner), (7., ally)):
            vm.elapsed = time
            vm.run("DendroItems_OnElement", (owner, enemy, 1, 1))
            vm.run("DendroItems_OnElement", (applier, enemy, 1, 1))
            vm.run("DendroItems_OnElement", (applier, enemy, 2, 2))
        self.assertEqual([(owner, enemy, 150., 2., .25, 1), (owner, enemy, 300., 2., .25, 1)], hits)

    def test_quicken_boosts_every_physical_or_magic_hit_without_a_budget(self):
        source_text = source("Systems/Systems1.j")
        start = source_text.index("    // Catalyze amplifies")
        end = source_text.index("    // Neuvillette F", start)
        # 05.12: damage bonuses add up into amp (percent) and apply once.
        vm = JassState("function Catalyze takes unit c, unit td, real dmg returns real\n    local real amp = 0.0\n" +
                       source_text[start:end] + "    return dmg * (1.0 + amp / 100.0)\nendfunction")
        c, u = vm.unit(owner=0), vm.unit(owner=5)
        owned = set()
        vm.g.update(ErzaQuicken_ID=1, ErzaQuicken_DamageAmp=10., GetUnitAbilityLevel=lambda *_: 1,
                    IsUnitType=lambda *_: True, DAMAGE_TYPE_UNIVERSAL="universal",
                    Senbonzakura_ID=-30, Senbonzakura_AmpMult=3.,
                    HasCachedItem=lambda unit, item: 1 if (id(unit), item) in owned else 0)
        for damage_type in ("normal", "fire", "universal"):
            vm.g["BlzGetEventDamageType"] = lambda: damage_type
            for _ in range(10):
                expected = 1800. if damage_type == "universal" else 1980.
                self.assertAlmostEqual(expected, vm.run("Catalyze", (c, u, 1800.)))
        # 01.12 Senbonzakura: the owner's hits are amplified by 30% instead of 10%.
        owned.add((id(c), -30))
        vm.g["BlzGetEventDamageType"] = lambda: "normal"
        self.assertAlmostEqual(2340., vm.run("Catalyze", (c, u, 1800.)))

    def test_nahida_passive_and_native_ranges(self):
        abilities = json.loads((ROOT / "object-data/abilities.json").read_text(encoding="utf-8-sig"))
        for code, expected in (("A18C", list(range(950, 1351, 100))),
                               ("A18D", list(range(1350, 1951, 150))),
                               ("A18E", [1800] * 5), ("A18F", [1800] * 5)):
            self.assertEqual(expected, [abilities[code][f"cast_range level {rank}"] for rank in range(1, 6)])
        self.assertEqual("Aexh", abilities["A18H"]["base_id"])
        self.assertEqual(1.0, abilities["A18H"]["cooldown level 1"])
        native = json.loads((ROOT / ".object-data-raw/abilities.json").read_bytes())
        passive = next(obj for obj in native["custom_objects"] if obj["new_id"]["text"] == "A18H")
        fields = {field["field"]["text"]: field["data"]["value"] for field in passive["modifications"]}
        self.assertEqual((1.0, 0), (fields["adur"], fields["exh1"]))
        self.assertIn("call BlzStartUnitAbilityCooldown(h.c, NahidaF_ID, NahidaF_Cd)", source("Heroes/Nahida.j"))

    def test_nahida_q_only_applies_dendro_and_root_to_survivors(self):
        nahida = source("Heroes/Nahida.j")
        loop = re.search(r"static method NahidaQ_Loop takes .*?endmethod", nahida, re.S)[0]
        vm = JassState(loop + "\n" + function(source("Systems/DecorDestroy_and_Erza_Debuff.j"), "NahidaAlive"))
        caster, killed, survivor = [vm.unit(x, 0, pid) for x, pid in ((0, 0), (50, 5), (90, 5))]
        cast = SimpleNamespace(c=caster, x=50., y=0., r=.24, lvl=5, dmg=200.,
                               e=vm.effect("q"), destroy=lambda: None)
        hits, dendro, roots = [], [], []

        def damage(caster, target, amount):
            hits.append(target)
            if target is killed:
                target.life = 0.

        vm.g.update(
            MUI_NahidaQ=0, m_NahidaQ=[cast], NahidaQ_DamageAt=.27,
            NahidaQ_Aoe=500., NahidaQ_Decor=20., Nahida_VisionExtra=400.,
            NahidaQ_ID=rawcode("A18C"), NahidaQ_RootLevel=5, NahidaQ_RootTime=1.5,
            IsUnitType=lambda u, kind: kind == "UNIT_TYPE_DEAD" and u.life <= .405,
            dmgmag=damage, ErzaPassive=lambda c, target, level: dendro.append((target, level)),
            RootUnit=lambda c, target, duration: roots.append((target, duration)),
            NahidaTick_Off=lambda *_: None, StopSpellUnit2=lambda *_: None,
            BlzSetSpecialEffectTimeScale=lambda *_: None,
        )
        vm.run("NahidaQ_Loop")
        self.assertEqual([killed, survivor], hits)
        self.assertEqual([(survivor, 12)], dendro)
        self.assertEqual([(survivor, 1.5)], roots)

    def test_nahida_f_obeys_sukuna_buff_and_script_deadline_without_crediting_heal(self):
        shared = source("Systems/Systems2.j")
        vm = JassState("\n".join((
            function(source("Heroes/Nahida.j"), "NahidaF_Restore"),
            function(source("Systems/Systems1.j"), "SetHpCurrent"),
            function(shared, "SukunaFinger_Active"),
            function(shared, "SukunaFinger_HealDamage"),
        )))
        nahida, ally, curse_owner = [vm.unit(x, 0, pid) for x, pid in ((0, 0), (50, 0), (90, 5))]
        ally.max_life = 1000.
        ally.life = 500.
        credits, damage = [], []
        curse = "finger"
        records = {(id(ally), "activator"): curse_owner}
        vm.g.update(
            hs=records, SukunaFinger_Buff_ID=curse, SukunaFinger_HealToDamage=40.,
            SukunaHealDamageBusy=False, SH_SUKUNA_END="deadline", SH_SUKUNA_SOURCE="activator",
            HealRegenClock="regen", TimerGetElapsed=lambda _: 10.,
            NahidaF_HpPct=2., NahidaF_ManaPct=3., HEAL_SOURCE_NAHIDA_F=3,
            ATTACK_TYPE_NORMAL="normal", DAMAGE_TYPE_UNIVERSAL="universal",
            UNIT_STATE_LIFE="life", UNIT_STATE_MAX_LIFE="max_life",
            GearPrisonBlocksHealing=lambda u: getattr(u, "prison", False),
            DendroRestorationFactor=lambda _: 1.0,
            GetHealCut=lambda _: 0., CreditHealSource=lambda *a: credits.append(a),
            LoadUnitHandle=lambda table, a, b: table.get((a, b)),
            UnitDamageTarget=lambda c, u, amount, *_: damage.append((c, u, amount)),
            SetUnitState=lambda u, field, value: setattr(u, field, min(u.max_life, value)),
        )
        vm.add_ability(ally, curse)
        vm.run("NahidaF_Restore", (nahida, ally, 1.))
        self.assertEqual(500., ally.life)
        self.assertEqual([(curse_owner, ally, 8.)], damage)
        self.assertFalse(credits)

        # The curse remains active across a native buff dispel.
        vm.remove_ability(ally, curse)
        records[id(ally), "deadline"] = 11.
        ally.life = 990.
        vm.run("NahidaF_Restore", (nahida, ally, 1.75))
        self.assertEqual(990., ally.life)
        self.assertEqual((curse_owner, ally, 4.), damage[-1])
        ally.life = 1000.
        vm.run("NahidaF_Restore", (nahida, ally, 1.))
        ally.life = 500.
        ally.prison = True
        vm.run("NahidaF_Restore", (nahida, ally, 1.))
        self.assertEqual(2, len(damage))
        self.assertFalse(credits)

        ally.prison = False
        records[id(ally), "deadline"] = 10.
        vm.run("NahidaF_Restore", (nahida, ally, 1.))
        self.assertEqual(520., ally.life)
        self.assertEqual([(nahida, 20., 3)], credits)
        self.assertAlmostEqual(117.25, ally.mana)

    def test_deepwood_cuts_direct_hp_and_mana_and_both_regens(self):
        gear = source("Systems/Systems2.j")
        hp = source("Systems/Systems1.j")
        parts = [function(gear, name) for name in (
            "DendroRestorationFactor", "GetManaAmp", "GetHealMultiplierNoBlock", "SetHpCurrent2WithSource",
        )] + [function(hp, "SetHpCurrent")]
        vm = JassState(numeric("\n".join(parts).replace("static if LIBRARY_FrostnovaSpells", "if LIBRARY_FrostnovaSpells")))
        unit = vm.unit()
        unit.max_life = 1000.
        vm.g.update(
            DendroItems_DeepwoodActive=lambda _: True, ErzaDendro_ID=7, ErzaDendro_RegenCut=15.,
            LIBRARY_FrostnovaSpells=False, FrozenHeart_Buff_ID=1, FairyTailEvolved_ID=2,
            Samehada_Debuff_ID=3, SukunaFinger_Buff_ID=4, CinderFang_IsActive=lambda _: False,
            GetHealAmp=lambda _: 0., GetHellBlazeCut=lambda _: 0., HasCachedItem=lambda *_: 0,
            GearPrisonBlocksHealing=lambda _: False, SukunaFinger_Active=lambda _: False,
            GetPlayerId=lambda p: p, PlayerHeal=defaultdict(int), PlayerHealAll=defaultdict(int),
            HealTextQuiet=True, HealRegenTrack=False, R2I=int,
            UNIT_STATE_LIFE="life", UNIT_STATE_MAX_LIFE="max_life",
            SetUnitState=lambda u, field, value: setattr(u, field, value),
        )
        self.assertAlmostEqual(.55, 1. + vm.run("GetManaAmp", (unit,)))
        self.assertAlmostEqual(.55, vm.run("GetHealMultiplierNoBlock", (unit,)))
        for method in ("SetHpCurrent", "SetHpCurrent2WithSource"):
            unit.life = 500.
            args = (unit, 100.) if method == "SetHpCurrent" else (unit, unit, 100., 0, 1.)
            vm.run(method, args)
            self.assertAlmostEqual(555., unit.life)

    def test_preserved_consciousness_regenerates_below_15_without_final_heal(self):
        hero = source("Heroes/Nahida.j")
        method = re.search(r"method UpdatePreservedConsciousness takes .*?endmethod", hero, re.S)[0]
        vm = JassState(method + "\n" + function(hero, "NahidaG_End"))
        caster, ally = vm.unit(), vm.unit(owner=1)
        ally.max_life, ally.life = 1000., 160.
        owner = SimpleNamespace(c=caster, gAlly=ally)
        records = {(id(ally), 33): owner, (id(ally), 30): 13.0}
        ended = []
        vm.g.update(
            NahidaTable=records, KEY_G_OWNER=33, KEY_G_END=30,
            NahidaG_RegenThreshold=15., NahidaG_RegenPerSecond=2.5,
            UNIT_STATE_MAX_LIFE="max_life", NahidaAlive=lambda u: u.life > .405,
            SetHpCurrent2Quiet=lambda c, u, amount: setattr(u, "life", u.life + amount),
            NahidaG_FxOff=ended.append,
        )
        vm.run("UpdatePreservedConsciousness", (10.09, .09), obj=owner)
        self.assertEqual(160., ally.life)
        ally.life = 100.
        vm.run("UpdatePreservedConsciousness", (10.18, .09), obj=owner)
        self.assertAlmostEqual(102.25, ally.life)
        ally.life = 149.0
        vm.run("UpdatePreservedConsciousness", (10.27, .09), obj=owner)
        self.assertEqual(150., ally.life)
        vm.run("UpdatePreservedConsciousness", (13., .09), obj=owner)
        self.assertEqual(150., ally.life)
        self.assertEqual([id(ally)], ended)
        self.assertNotIn((id(ally), 30), records)
        self.assertIsNone(owner.gAlly)

    def test_altair_erasure_keeps_stripping_at_35_after_marker_is_removed(self):
        altair = source("Heroes/Altair.j")
        struct = re.search(r"    private struct AltairWAura\b.*?    endstruct", altair, re.S)[0]
        strip = function(source("Systems/Systems1.j"), "GearStripPositiveBuffs")
        vm = JassState(struct + "\n" + strip)
        state = vm.structs["AltairWAura"]
        state.statics.update(MUI_AltairWAura=-1, m_AltairWAura={})
        caster, target = vm.unit(owner=0), vm.unit(owner=5)
        removed, off = [], []
        vm.g.update(
            AltairTable={}, hs={}, SH_NAOFUMI_SHIELD=1, AltairW_ErasePeriod=.1,
            AltairW_DebuffSpell_ID=168, TurboNekoEvolved_Buff_ID=170, AltairAlive=lambda u: u.life > .405,
            BuffUnit01=lambda c, u, *_: self.assertIs(c, u),
            AltairTick_On=lambda _: None, AltairTick_Off=off.append,
            UnitRemoveBuffs=lambda u, positive, negative: removed.append((u, positive, negative)),
            BuffClear=lambda u: vm.remove_ability(u, 5),
            RemoveSavedInteger=lambda table, h, key: table.pop((h, key), None),
        )
        vm.run("AltairWAura_Erase", (caster, target, 1, 3.0))
        for _ in range(2):
            vm.add_ability(target, 5)
            vm.add_ability(target, 170)
            vm.g["hs"][(id(target), 1)] = 1
            for _ in range(4):
                vm.run("AltairWAura_Loop")
            self.assertNotIn(5, target.abilities)
            self.assertNotIn(170, target.abilities)
            self.assertEqual(0, vm.g["hs"][(id(target), 1)])
        self.assertEqual([(target, True, False)] * 2, removed)
        for _ in range(92):
            vm.run("AltairWAura_Loop")
        self.assertEqual([19], off)

    def test_akasha_applies_dendro_above_100_and_defers_spell_lifesteal(self):
        nahida_code = source("Heroes/Nahida.j")
        parts = [function(nahida_code, name) for name in (
            "NahidaE_QueueHeal", "NahidaE_Flush", "NahidaG_PreventLethal", "NahidaE_OnDamage",
        )]
        dmg_sys = source("Systems/DmgSys.j")
        hook = re.search(r"        if isEnemy then\n            call NahidaE_OnDamage.*?        endif", dmg_sys, re.S)[0]
        parts.append("function QueueAppliedHit takes unit c, unit td, real dmg, integer damageSourceId, "
                     "integer typedmg, boolean eventIsAttack, boolean isEnemy returns nothing\n"
                     + hook + "\nendfunction")
        vm = JassState(numeric("\n".join(parts)))
        enemy, nahida, ally = vm.unit(owner=5), vm.unit(owner=0), vm.unit(owner=1)
        enemy.life = 120.
        link = SimpleNamespace(c=nahida, eAlly=ally, eLifesteal=.05)
        active = [link]
        dendro, heals = [], []

        def heal(source, target, amount):
            heals.append((source, target, amount))
            # Blocked healing can itself deal damage. It must not recurse.
            vm.run("NahidaE_OnDamage", (ally, enemy, 120., True))

        vm.g.update(
            NahidaE_Resolving=False, NAHIDA_E_QUEUE_MAX=3,
            NahidaE_QCount=0, NahidaE_QSrc={}, NahidaE_QDst={}, NahidaE_QHealPartner={}, NahidaE_QAmt={},
            NahidaE_DendroThreshold=100., NahidaE_ID=rawcode("A18E"),
            NahidaDendro=lambda *args: dendro.append(args),
            NahidaActiveAkasha=lambda u: active[0] if u in (nahida, ally) else 0,
            NahidaAlive=lambda u: u is not None and u.life > .405,
            NahidaTable={}, KEY_G_END=30, HaveSavedReal=lambda *_: False,
            DAMAGE_TYPE_UNIVERSAL="universal", BlzGetEventDamageType=lambda: "normal",
            SetHpCurrent2Quiet=heal,
        )
        vm.run("QueueAppliedHit", (ally, enemy, 100., 123, 0, True, True))
        vm.run("QueueAppliedHit", (ally, enemy, 101., 123, 0, True, False))
        vm.run("QueueAppliedHit", (ally, enemy, 101., 123, 0, True, True))
        self.assertEqual([(nahida, enemy, rawcode("A18E"))], dendro)
        self.assertEqual(0, vm.g["NahidaE_QCount"])
        vm.run("QueueAppliedHit", (ally, enemy, 150., 123, 1, False, True))
        vm.run("QueueAppliedHit", (nahida, enemy, 80., 123, 1, False, True))
        self.assertEqual(2, len(dendro))
        self.assertEqual([], heals)
        vm.run("NahidaE_Flush")
        vm.run("NahidaE_Flush")
        self.assertEqual([(ally, nahida, 6.), (ally, ally, 6.),
                          (nahida, nahida, 4.), (nahida, ally, 4.)], heals)
        self.assertEqual(2, len(dendro))
        active[0] = 0
        vm.run("QueueAppliedHit", (ally, enemy, 150., 123, 2, False, True))
        self.assertEqual(0, vm.g["NahidaE_QCount"])
        self.assertEqual(2, len(dendro))
        self.assertNotIn("NahidaE_SplitDamage", dmg_sys)

    def test_samsara_ends_when_dispelled_at_any_level_and_expires_on_time(self):
        nahida = source("Heroes/Nahida.j")
        methods = [re.search(r"method " + name + r" takes .*?endmethod", nahida, re.S)[0]
                   for name in ("ClearSamsaraUnit", "ClearSamsara", "UpdateSamsara")]
        parts = [function(nahida, name) for name in ("NahidaR_Apply", "NahidaR_Start", "Nahida_DamageHook")]
        vm = JassState(numeric("\n".join(parts + methods)))
        caster, target, victim = vm.unit(owner=0), vm.unit(owner=5), vm.unit(owner=0)
        near, far = vm.unit(x=300, owner=5), vm.unit(x=600, owner=5)
        spells = SimpleNamespace(rTargets=[])
        spells.ClearSamsara = lambda: vm.run("ClearSamsara", obj=spells)
        spells.ClearSamsaraUnit = lambda u: vm.run("ClearSamsaraUnit", (u,), obj=spells)
        in_shrine = [False]
        time = [20.]
        curse, debuff = 190, 84

        def cast_curse(source, unit, ability, order, rank):
            self.assertIs(caster, source)
            self.assertEqual((curse, "curse", 1), (ability, order, rank))
            unit.abilities[debuff] = {"level": 1}
            return 8.

        vm.g.update(
            NahidaNow=lambda: time[0], NahidaAlive=lambda u: u.life > .405,
            Nahida_Register=lambda *_: None, NahidaHeroOf=lambda u: spells if u is caster else 0,
            NahidaDendro=lambda *_: None, NahidaTable={},
            KEY_SAMSARA_END=20, KEY_SAMSARA_CUT=21, KEY_SAMSARA_OWNER=22, KEY_SAMSARA_FX=23,
            NahidaR_Scan=[], NahidaR_ShrineLevel=35, NahidaR_ShrineAoe=450.,
            NahidaInShrine=lambda h, u: in_shrine[0], AddSpecialEffect=vm.effect,
            GroupAddGroup=lambda src, dst: dst.extend(u for u in src if not any(m is u for m in dst)),
            SaveEffectHandle=lambda t, h, k, v: t.update({(h, k): v}),
            LoadEffectHandle=lambda t, h, k: t.get((h, k)),
            RemoveSavedHandle=lambda t, h, k: t.pop((h, k), None),
            NahidaR_Debuff_ID=debuff, NAHIDA_R_DEBUFF_SPELL=curse, NahidaR_ID=18,
            NahidaR_CutBase=40., NahidaR_CutStep=5., NahidaR_DurationBase=4.,
            NahidaR_DurationStep=1., NahidaLevel=lambda *_: 1,
            BuffUnit01=cast_curse, SetAnimIndex=lambda *_: None, SetUnitAnimationByIndex=lambda *_: None,
            MakeSound=lambda *_: None, DamageSourceBase=lambda v: v,
            NahidaE_Resolving=False, NahidaActiveAkasha=lambda _: 0,
            RemoveSavedReal=lambda table, h, key: table.pop((h, key), None),
            RemoveSavedInteger=lambda table, h, key: table.pop((h, key), None),
            UnitRemoveAbility=lambda unit, ability: unit.abilities.pop(ability, None),
        )

        def outgoing():
            return vm.run("Nahida_DamageHook", (target, victim, 100., 0))

        for level in (34, 35):
            with self.subTest(hero_level=level):
                caster.hero_level = level
                self.assertTrue(vm.run("NahidaR_Start", (caster, target)))
                self.assertAlmostEqual(60., outgoing())
                target.abilities.pop(debuff)
                self.assertEqual(100., outgoing())
                vm.run("UpdateSamsara", (time[0],), obj=spells)
                self.assertNotIn(debuff, target.abilities)
                self.assertEqual([], spells.rTargets)
                # Outside her Shrine (or below Lv. 35) R stays single-target.
                self.assertNotIn(debuff, near.abilities)

        # 01.12: Lv. 35 inside her Shrine — every enemy within 450 of the target sleeps too.
        caster.hero_level = 35
        in_shrine[0] = True
        self.assertTrue(vm.run("NahidaR_Start", (caster, target)))
        self.assertIn(debuff, near.abilities)
        self.assertNotIn(debuff, far.abilities)
        self.assertEqual(2, len(spells.rTargets))
        spells.ClearSamsara()
        self.assertEqual([], spells.rTargets)
        self.assertNotIn(debuff, near.abilities)
        in_shrine[0] = False

        for rank, expected in enumerate((60., 55., 50., 45., 40.), 1):
            vm.g["NahidaLevel"] = lambda *_: rank
            self.assertTrue(vm.run("NahidaR_Start", (caster, target)))
            self.assertAlmostEqual(expected, outgoing())
        vm.g["NahidaLevel"] = lambda *_: 1
        self.assertTrue(vm.run("NahidaR_Start", (caster, target)))
        time[0] = 23.95
        self.assertAlmostEqual(60., outgoing())
        time[0] = 24.
        self.assertEqual(100., outgoing())
        vm.run("UpdateSamsara", (24.,), obj=spells)
        self.assertNotIn(debuff, target.abilities)
        self.assertEqual([], spells.rTargets)

    def test_akasha_ends_on_both_units_when_either_buff_is_dispelled(self):
        nahida = source("Heroes/Nahida.j")
        decor = source("Systems/DecorDestroy_and_Erza_Debuff.j")
        methods = [re.search(r"method " + name + r" takes .*?endmethod", nahida, re.S)[0]
                   for name in ("UpdateAkasha", "EndAkasha")]
        vm = JassState("\n".join(methods + [function(decor, name) for name in
                       ("NahidaActiveAkasha", "NahidaAkashaHasPartners")]))
        caster, ally = vm.unit(owner=0), vm.unit(owner=1)
        buff = 1
        vm.g.update(
            NahidaAlive=lambda u: u is not None and u.life > .405,
            IsUnitAlly=lambda *_: True, NahidaNow=lambda: 5.,
            NAHIDA_KEY_AKASHA_END=11, NAHIDA_KEY_AKASHA_HERO=10, NahidaE_Buff_ID=buff,
            RemoveSavedReal=lambda table, h, key: table.pop((h, key), None),
            RemoveSavedInteger=lambda table, h, key: table.pop((h, key), None),
            UnitRemoveAbility=lambda u, ability: u.abilities.pop(ability, None),
        )
        for dispelled in (caster, ally):
            with self.subTest(dispelled=dispelled.owner):
                link = SimpleNamespace(c=caster, eAlly=ally, eBuffGraceUntil=5.12,
                                       eCasterAura=None, eAllyAura=None, eCasterOverhead=None, eAllyOverhead=None)
                # The VM substitutes the structure handle when loading the ally's link.
                vm.g.update(NahidaTable={(id(ally), 10): link, (id(ally), 11): 10.},
                            NahidaHeroOf=lambda u: link if u is caster else 0,
                            LoadInteger=lambda table, h, key: table.get((h, key), 0),
                            EndAkasha=lambda: vm.run("EndAkasha", obj=link))
                for u in (caster, ally):
                    vm.add_ability(u, buff)
                vm.run("UpdateAkasha", (5.,), obj=link)
                self.assertIs(link, vm.run("NahidaActiveAkasha", (caster,)))
                vm.remove_ability(dispelled, buff)
                self.assertEqual(0, vm.run("NahidaActiveAkasha", (caster,)))
                self.assertEqual(0, vm.run("NahidaActiveAkasha", (ally,)))
                vm.run("UpdateAkasha", (5.03,), obj=link)
                self.assertNotIn(buff, caster.abilities)
                self.assertNotIn(buff, ally.abilities)
                self.assertIsNone(link.eAlly)

    def test_turbo_neko_ends_after_marker_loss_or_kairoseki(self):
        items = source("Items/Items.j")
        method = re.search(r"method BuffAllowsLift takes .*?endmethod", items, re.S)[0]
        vm = JassState(method)
        unit = vm.unit()
        cyclone, cuffs = 78, 92
        vm.g.update(TurboNekoEvolved_Buff_ID=cyclone, Kairoseki_Buff_ID=cuffs)
        effect = SimpleNamespace(td=unit, evolved=True, interrupted=False, buffSeen=False, r=0.03)
        self.assertTrue(vm.run("BuffAllowsLift", obj=effect))
        vm.add_ability(unit, cyclone)
        self.assertTrue(vm.run("BuffAllowsLift", obj=effect))
        vm.remove_ability(unit, cyclone)
        self.assertFalse(vm.run("BuffAllowsLift", obj=effect))
        vm.add_ability(unit, cyclone)
        vm.add_ability(unit, cuffs)
        self.assertFalse(vm.run("BuffAllowsLift", obj=effect))

    def test_kairoseki_blocks_both_cyclones_even_before_the_buff_arrives(self):
        items = source("Items/Items.j")
        method = re.search(r"method BuffAllowsLift takes .*?endmethod", items, re.S)[0]
        vm = JassState(method)
        unit = vm.unit()
        vm.g.update(TurboNekoEvolved_Buff_ID=78, Kairoseki_Buff_ID=92)
        for evolved in (False, True):
            effect = SimpleNamespace(td=unit, evolved=evolved, interrupted=True, buffSeen=False, r=0.03)
            self.assertFalse(vm.run("BuffAllowsLift", obj=effect))
            effect.interrupted = False
            self.assertTrue(vm.run("BuffAllowsLift", obj=effect))
            vm.add_ability(unit, 92)
            self.assertFalse(vm.run("BuffAllowsLift", obj=effect))
            vm.remove_ability(unit, 92)

    def test_hero_editor_categories_and_updated_native_item_data(self):
        abilities = json.loads((ROOT / "object-data/abilities.json").read_text(encoding="utf-8-sig"))
        items = json.loads((ROOT / "object-data/items.json").read_text(encoding="utf-8-sig"))
        buffs = json.loads((ROOT / "object-data/buffs.json").read_text(encoding="utf-8-sig"))
        records = json.loads((ROOT / ".object-data-raw/abilities.json").read_text(encoding="utf-8-sig"))
        native = {record["new_id"]["text"]: record for record in records["custom_objects"]}
        for code, key in zip("A18C A18D A18E A18F A18G A18H A18I".split(), "QWERTFG"):
            ability = abilities[code]
            self.assertEqual(f"Gacha - Nahida - {key}", ability["name"])
            self.assertEqual((key, "orc"), (ability["hotkey"], ability["race"]))
            fields = {m["field"]["text"]: m["data"]["value"] for m in native[code]["modifications"]}
            self.assertEqual(1, fields["aher"])
            self.assertEqual(0, fields.get("aite", 0))
        for code in ("B084", "B085", "B086"):
            self.assertEqual("orc", buffs[code]["race"])
            self.assertTrue(buffs[code]["name"].startswith("Gacha - Nahida - "))
        self.assertEqual("nightelf", buffs["B080"]["race"])
        for code in ("A13A", "A17D"):
            self.assertIn("invulnerable", abilities[code]["allowed_targets level 1"].split(","))
        self.assertEqual(0.0, abilities["A19D"]["cast_range level 1"])
        self.assertEqual(1125.0, abilities["A06S"]["cast_range level 1"])
        self.assertEqual(6000, items["I03V"]["gold_cost"])
        for code in ("I08A", "I08B"):
            self.assertIn("8 (56", items[code]["extended_tooltip"])
        for code in ("I071", "I072"):
            self.assertIn("200% more damage", items[code]["extended_tooltip"])

    def test_evolved_set_damage_type_threshold_and_cooldown(self):
        vm = JassState(function(source("Items/Items.j"), "ItemsEvolved_SetsOnDamage"))
        source_unit, target = vm.unit(), vm.unit(owner=5)
        target.max_life = 4000.
        ready = {1: 0., 2: 0.}
        damage = []
        vm.g.update(SetEvolved_Threshold=200., SetEvolved_Cooldown=5., SetEvolved_MaxHpDamage=.03,
                    ItachiSetEvolved_ID=11, RaikageHatEvolved_ID=12, SamehadaEvolved_ID=13,
                    ItachiSetEvolved_CD_ID=1, RaikageHatEvolved_CD_ID=2, UNIT_STATE_MAX_LIFE="max_life",
                    HasCachedItem=lambda *_: 1, BlzGetUnitAbilityCooldownRemaining=lambda c, a: ready[a],
                    BlzStartUnitAbilityCooldown=lambda c, a, seconds: ready.update({a: seconds}),
                    DamageSource=lambda *_: None,
                    NextDmg=lambda c, u, amount, kind, delay: damage.append((amount, kind)))
        for hit,kind,source_id in ((199.,1,0),(250.,0,0),(200.,1,0),(300.,1,0),(200.,2,11),(200.,2,0)):
            vm.run("ItemsEvolved_SetsOnDamage", (source_unit, target, hit, kind, source_id))
        self.assertEqual([(120., 0), (120., 1)], damage)
        self.assertEqual({1: 5., 2: 5.}, ready)

    def test_compassion_queues_one_restore_after_element_resolution(self):
        nahida = source("Heroes/Nahida.j")
        decor = source("Systems/DecorDestroy_and_Erza_Debuff.j")
        vm = JassState(function(nahida, "NahidaF_Flush") + "\n" +
                       "\n".join(function(decor, name) for name in
                                 ("ErzaNahida_AfterElement", "NahidaF_Queue")))
        caster, ally, enemy = vm.unit(owner=0), vm.unit(owner=1), vm.unit(owner=2)
        hero = SimpleNamespace(c=caster, compassionSource=None)
        restores, cooldowns = [], []

        def restore(h, source):
            restores.append(source)
            self.assertIs(hero.compassionSource, ally)
            vm.run("ErzaNahida_AfterElement", (caster, enemy, 13, False, True))

        vm.g.update(
            NahidaHero=SimpleNamespace(m_NahidaHero=[hero], MUI_NahidaHero=0),
            NahidaAlive=lambda u: u.life > .405, NahidaIsLinked=lambda *_: False,
            IsUnitType=lambda *_: True, IsUnitAlly=lambda *_: True, SR2=lambda *_: 120.,
            NahidaF_ID=rawcode("A18H"), NahidaF_Cd=1., NahidaF_Range=1500.,
            NahidaF_NativeCooldown=True,
            GetUnitAbilityLevel=lambda *_: 1, BlzGetUnitAbilityCooldownRemaining=lambda *_: 0.,
            BlzStartUnitAbilityCooldown=lambda *args: cooldowns.append(args),
            NahidaF_Proc=restore,
        )
        for unit in (ally, caster):
            vm.run("ErzaNahida_AfterElement", (unit, enemy, 13, False, True))
        self.assertEqual(([], []), (cooldowns, restores))
        vm.run("NahidaF_Flush")
        vm.run("NahidaF_Flush")
        self.assertEqual([(caster, rawcode("A18H"), 1.)], cooldowns)
        self.assertEqual([ally], restores)
        self.assertIsNone(hero.compassionSource)

    def test_tri_karma_reserves_one_pulse_and_blocks_requeue_during_damage(self):
        nahida = source("Heroes/Nahida.j")
        decor = source("Systems/DecorDestroy_and_Erza_Debuff.j")
        vm = JassState(function(decor, "NahidaTriKarma_Queue") + "\n" +
                       function(nahida, "NahidaTriKarma_Flush"))
        hero = SimpleNamespace(c=vm.unit(), triKarmaPending=False)
        pulses = []
        reserves = []

        def fire(instance):
            pulses.append(instance)
            vm.run("NahidaTriKarma_Queue", (instance,))

        vm.g.update(
            NahidaHero=SimpleNamespace(m_NahidaHero=[hero], MUI_NahidaHero=0),
            NahidaAlive=lambda u: u.life > 0,
            SH_NAHIDA_TRIKARMA=1, NahidaW_TriggerCd=1.0,
            IntegerCdKey=lambda *args: reserves.append(args) or True,
            NahidaTriKarma_Fire=fire,
        )
        vm.run("NahidaTriKarma_Queue", (hero,))
        vm.run("NahidaTriKarma_Queue", (hero,))
        self.assertEqual([], pulses)
        self.assertEqual(1, len(reserves))

        vm.run("NahidaTriKarma_Flush")
        vm.run("NahidaTriKarma_Flush")
        self.assertEqual([hero], pulses)
        self.assertEqual(1, len(reserves))
        self.assertFalse(hero.triKarmaPending)
        self.assertIn("call NahidaTriKarma_Queue(", function(nahida, "Nahida_DamageHook"))
        self.assertIn("call NahidaTriKarma_Queue(", function(decor, "ErzaNahida_AfterElement"))
        self.assertEqual(1, nahida.count("call NahidaTriKarma_Fire("))

    def test_linked_element_copies_are_deferred_and_cannot_enqueue_copies(self):
        decor = source("Systems/DecorDestroy_and_Erza_Debuff.j")
        vm = JassState("\n".join(function(decor, name) for name in
                       ("ErzaNahida_QueueCopies", "ErzaNahida_AfterElement", "ErzaNahida_FlushCopies")))
        caster, ally, target, other, last = (vm.unit(x=i) for i in range(5))
        hero = SimpleNamespace(c=caster)
        copies = []

        def apply(source, target, level, can_copy):
            copies.append((source, target, level, can_copy))
            vm.run("ErzaNahida_AfterElement", (source, target, level, can_copy))

        vm.g.update(
            NahidaHero=SimpleNamespace(m_NahidaHero=[hero], MUI_NahidaHero=0),
            NahidaAlive=lambda _: True, NahidaIsLinked=lambda *_: True,
            NahidaW_ReplicateLevel=35, IsUnitType=lambda *_: False,
            NahidaTriKarma_Queue=lambda _: None,
            NahidaCollectLinked=lambda h, out: out.extend((target, other, last)),
            ERZA_COPY_CAPACITY=2, ErzaCopyCount=0,
            ErzaCopySource={}, ErzaCopyTarget={}, ErzaCopyLevel={},
            NahidaW_ID=rawcode("A18D"), ErzaApplyElement=apply,
        )
        caster.hero_level = 34
        vm.run("ErzaNahida_AfterElement", (ally, target, 12, True))
        self.assertEqual(0, vm.g["ErzaCopyCount"])
        caster.hero_level = 35
        for _ in range(2):
            vm.run("ErzaNahida_AfterElement", (ally, target, 12, True))
        self.assertEqual(2, vm.g["ErzaCopyCount"])
        self.assertEqual([], copies)
        vm.run("ErzaNahida_FlushCopies")
        vm.run("ErzaNahida_FlushCopies")
        self.assertEqual([(ally, other, 12, False), (ally, last, 12, False)], copies)
        self.assertEqual(0, vm.g["ErzaCopyCount"])
        self.assertTrue(all(target is None for target in vm.g["ErzaCopyTarget"].values()))

    def test_bloom_cap_defers_eviction_and_ignores_cores_created_during_the_tick(self):
        decor = source("Systems/DecorDestroy_and_Erza_Debuff.j")
        core = decor.split("    struct ErzaCore\n", 1)[1].split("    endstruct", 1)[0]
        vm = JassState("    private struct ErzaCore\n" + core + "    endstruct")
        state = vm.structs["ErzaCore"]
        state.statics.update(list={}, count=0, serial=0, clock="bloom")
        creator = vm.unit(owner=0)
        targets = [vm.unit(owner=5) for _ in range(8)]
        pops = []
        now = [20.]
        vm.g.update(
            hs={}, GetPlayerId=int, HealRegenClock="regen", TimerGetElapsed=lambda _: now[0],
            SH_BLOOM_READY=4, ERZA_CORE_SPAWN_INTERVAL=0.1, ErzaCore_Max=3,
            ErzaCore_OffsetMin=100.0, ErzaCore_OffsetMax=185.0, ErzaCore_Damage=1.0,
            ErzaCore_UnitID=1, ErzaCore_Life=3.0, ErzaReactionMult=lambda *_: 1.0,
            GetMainStatValue=lambda *_: 100, QueueUnitAnimation=lambda *_: None,
            CreateUnit=lambda pid, _, x, y, facing: vm.unit(x=x, y=y, owner=pid),
            TimerStart=lambda *_: None,
        )

        def spawn(index):
            vm.run("ErzaCore_Spawn", (creator, targets[index], 0.0))
            instance = state.list[index]

            def pop(*_):
                instance.dying = 0.45
                pops.append(index)
                if index == 0:
                    for fresh in range(4, 8):
                        spawn(fresh)

            instance.Explode = pop

        for index in range(4):
            spawn(index)
        self.assertEqual([], pops)
        self.assertTrue(state.list[0].evicted)

        vm.run("ErzaCore_Loop")
        self.assertEqual([0, 1, 2, 3], pops)
        self.assertEqual(23.0, state.list[4].expires)
        vm.run("ErzaCore_Loop")
        self.assertEqual([0, 1, 2, 3, 4], pops)
        now[0] = 22.95
        vm.run("ErzaCore_Loop")
        self.assertEqual([0, 1, 2, 3, 4], pops)
        now[0] = 23.0
        vm.run("ErzaCore_Loop")
        self.assertEqual(list(range(8)), pops)

    def test_flower_bloom_increases_the_core_without_a_second_hit(self):
        decor = source("Systems/DecorDestroy_and_Erza_Debuff.j")
        vm = JassState("\n".join(function(decor, name) for name in
            ("DendroItems_ActiveHero", "DendroItems_OnReaction")))
        owner, target = vm.unit(owner=0), vm.unit(owner=5)
        hits = []
        vm.g.update(Hero=defaultdict(lambda: None, {0: owner}), GetPlayerId=int,
                    FlowerOfParadiseLost_ID=1, SH_FLOWER_CD=3, AkashaTerminal_ID=2,
                    IsUnitAlly=lambda *_: True, SR2=lambda *_: 0.0,
                    DreamsOfWisdom_Proc=lambda *_: None,
                    HealRegenClock="clock", TimerGetElapsed=lambda _: 10.0,
                    HasCachedItem=lambda _, item: int(item == 1),
                    IsUnitEnemy=lambda unit, player: unit.owner != player,
                    IntegerCdKey=lambda *_: True, GetMainStatValue=lambda *_: 100,
                    DamageSource=lambda *_: None, NextDmg=lambda *a: hits.append(a))
        self.assertEqual(100, vm.run("DendroItems_OnReaction", (owner, target, True)))
        self.assertFalse(hits)
        self.assertEqual(0, vm.run("DendroItems_OnReaction", (owner, target, False)))
        self.assertEqual((100, 1), hits[0][2:4])

    def test_wisdom_element_and_reaction_stack_without_waiting_for_mana_cooldown(self):
        decor = source("Systems/DecorDestroy_and_Erza_Debuff.j")
        systems = source("Systems/Systems1.j")
        dispatch = re.search(
            r"if cancel == 0 and \(\(level >= 1 and level <= 6\).*?\n            endif",
            function(decor, "ErzaApplyElement"), re.S,
        )[0]
        vm = JassState(numeric("\n".join([
            function(decor, "DendroItems_ActiveHero"), function(decor, "DreamsOfWisdom_Grant"),
            function(decor, "DreamsOfWisdom_Proc"), function(decor, "DendroItems_OnReaction"),
            function(systems, "DreamsOfWisdom_Stacks"), function(systems, "DendroItems_ResistanceFactor"),
            "function Apply takes unit c, unit u, integer appliedElement, integer level, integer cancel returns nothing\n"
            "local real reactionBonus = 0.00\n" + dispatch + "\nendfunction",
        ])))
        holder, near, far, enemy = (vm.unit(owner=pid) for pid in (0, 1, 2, 5))
        now, mana_ready = [10.0], [0.0]
        charges, buffs, mana, cooldown, visuals = {}, [], [], [], []
        records = {}
        ids = json.loads((ROOT / "object-data/items-dendro-ids.json").read_text(encoding="utf-8-sig"))

        def spend(_, key, seconds):
            if now[0] < mana_ready[0]:
                return False
            mana_ready[0] = now[0] + seconds
            return True

        vm.g.update(
            Hero=defaultdict(lambda: None, {0: holder, 1: near, 2: far, 5: enemy}),
            GetPlayerId=int, IsUnitAlly=lambda unit, _: unit.owner < 5, IsUnitEnemy=lambda unit, _: unit == enemy,
            SR2=lambda unit, _: unit.owner * 100.0, GetUnitState=lambda *_: 1000,
            HealRegenClock="clock", TimerGetElapsed=lambda _: now[0],
            DreamsOfWisdom_ID=1, FlowerOfParadiseLost_ID=2, AkashaTerminal_ID=3,
            DreamsOfWisdom_CD_ID=rawcode(ids["WisdomCooldown"]), WISDOM_BUFF_SPELL=rawcode(ids["WisdomBuffSpell"]),
            WISDOM_MAX_STACKS=5, WISDOM_DURATION=5.0, WISDOM_MANA_CD=3.0, WISDOM_VISUAL=51,
            SH_DREAMS_STACKS=1, SH_DREAMS_END=2, SH_WISDOM_CD=3, hs=records, UNIT_STATE_MAX_MANA="maxMana",
            HasCachedItem=lambda unit, iid: int(unit == holder and iid == 1), IntegerCdKey=spend,
            DendroItems_OnElement=lambda *_: None,
            LoadInteger=lambda table, a, b: table.get((a, b), 0),
            LoadReal=lambda table, a, b: table.get((a, b), 0.0),
            SaveReal=lambda table, a, b, value: table.update({(a, b): value}),
            SaveInteger=lambda table, a, b, value: table.update({(a, b): value}), IMinBJ=min, I2R=float,
            DreamsOfWisdom_UpdateCharges=lambda unit, stack: charges.update({unit.owner: stack}),
            BuffUnit01=lambda *args: buffs.append(args),
            SetMpCurrent=lambda *args: mana.append(args),
            BlzStartUnitAbilityCooldown=lambda *args: cooldown.append(args),
            DendroItemVisual=SimpleNamespace(Show=lambda *args: visuals.append(args)),
        )
        vm.run("Apply", (holder, enemy, 1, 1, 1))
        self.assertFalse(charges)
        for level in (1, 2, 3, 12):
            vm.run("Apply", (holder, enemy, level, level, 0))
        self.assertEqual({0: 4, 1: 4}, charges)
        self.assertFalse(mana)
        self.assertEqual(2, len(buffs))

        now[0] = 11.0
        vm.run("Apply", (holder, enemy, 2, 14, 0))
        self.assertEqual({0: 5, 1: 5}, charges)
        self.assertEqual([(holder, 30.0), (near, 30.0)], mana)
        self.assertEqual(1, len(cooldown))
        now[0] = 12.0
        vm.run("DendroItems_OnReaction", (holder, enemy, False))
        self.assertEqual(2, len(mana))
        self.assertAlmostEqual(0.8, vm.run("DendroItems_ResistanceFactor", (near,)))
        self.assertTrue(all(visual[2] == "" for visual in visuals))
        now[0] = 16.99
        self.assertEqual(5, vm.run("DreamsOfWisdom_Stacks", (holder,)))
        now[0] = 17.0
        self.assertEqual(0, vm.run("DreamsOfWisdom_Stacks", (holder,)))

    def test_irminsul_memory_saves_a_lethal_crossing_and_spends_each_window_once(self):
        decor = source("Systems/DecorDestroy_and_Erza_Debuff.j")
        vm = JassState("\n".join(function(decor, name) for name in
            ("DendroItems_ActiveHero", "DendroItems_PreventLethal")))
        owner, attacker = vm.unit(owner=0), vm.unit(owner=5)
        owner.life, owner.mana = 250, 100
        state = {"life": 1000, "maxMana": 1000, "mana": 100}
        records = {}
        clock, ready = [15.0], [True]
        native_cooldowns = []

        def start_cooldown(*_):
            return ready.pop() if ready else False

        vm.g.update(Hero=defaultdict(lambda: None, {0: owner}), GetPlayerId=int,
                    IrminsulMemory_ID=1, IrminsulMemory_CD_ID=rawcode("A198"),
                    BlzStartUnitAbilityCooldown=lambda *args: native_cooldowns.append(args),
                    SH_MEMORY_END=2, SH_MEMORY_CD=3, hs=records,
                    HealRegenClock="clock", TimerGetElapsed=lambda _: clock[0],
                    HasCachedItem=lambda u, item: int(u == owner and item == 1),
                    SinPiercesSurvival=lambda _: False, GetUnitState=lambda _, field: state[field],
                    UNIT_STATE_MAX_LIFE="life", UNIT_STATE_MAX_MANA="maxMana", UNIT_STATE_MANA="mana",
                    LoadReal=lambda table, a, b: table.get((a, b), 0),
                    SaveReal=lambda table, a, b, value: table.update({(a, b): value}),
                    RemoveSavedReal=lambda table, a, b: table.pop((a, b), None),
                    SetWidgetLife=lambda hero, hp: setattr(hero, "life", hp),
                    SetUnitState=lambda _, field, value: state.update({field: value}),
                    IntegerCdKey=start_cooldown, MEMORY_VISUAL=52,
                    AddSpecialEffectTarget=lambda *_: None, MyRemoveEff=lambda *_: None,
                    GearManaScriptChange=lambda *_: None,
                    DendroItemVisual=SimpleNamespace(Show=lambda *_: None, Clear=lambda *_: None))
        self.assertEqual(0, vm.run("DendroItems_PreventLethal", (attacker, owner, 300)))
        self.assertEqual((400, 250), (owner.life, state["mana"]))
        self.assertEqual([(owner, rawcode("A198"), 60.0)], native_cooldowns)
        self.assertEqual(450, vm.run("DendroItems_PreventLethal", (attacker, owner, 450)))

        clock[0] += 60
        ready.append(True)
        owner.life, state["mana"] = 250, 100
        self.assertEqual(100, vm.run("DendroItems_PreventLethal", (attacker, owner, 100)))
        owner.life -= 100
        self.assertEqual(0, vm.run("DendroItems_PreventLethal", (attacker, owner, 300)))
        self.assertEqual((300, 250), (owner.life, state["mana"]))
        self.assertEqual(350, vm.run("DendroItems_PreventLethal", (attacker, owner, 350)))

        clock[0] += 60
        ready.append(True)
        owner.life = 250
        self.assertEqual(100, vm.run("DendroItems_PreventLethal", (attacker, owner, 100)))
        owner.life -= 100
        clock[0] += 3.01
        self.assertEqual(300, vm.run("DendroItems_PreventLethal", (attacker, owner, 300)))

    def test_reaction_sign_stays_visible_and_takes_priority_over_single_elements(self):
        decor = source("Systems/DecorDestroy_and_Erza_Debuff.j")
        vm = JassState("\n".join(function(decor, name) for name in
            ("ErzaElementSignIsReaction", "ErzaElementSign")))
        target = vm.unit(owner=5)
        clock, records, signs = [10.0], {}, []
        vm.g.update(hs=records, HealRegenClock="clock", TimerGetElapsed=lambda _: clock[0],
                    SH_ELEMENT_SIGN=1, SH_ELEMENT_SIGN_END=2, ELEMENT_SIGN_VISUAL=54,
                    LoadInteger=lambda table, a, b: table.get((a, b), 0),
                    LoadReal=lambda table, a, b: table.get((a, b), 0),
                    SaveInteger=lambda table, a, b, value: table.update({(a, b): value}),
                    SaveReal=lambda table, a, b, value: table.update({(a, b): value}),
                    DendroItemVisual=SimpleNamespace(Show=lambda *args: signs.append(args)))
        vm.run("ErzaElementSign", (target, 1))
        self.assertAlmostEqual(10.5, signs[-1][3])
        vm.run("ErzaElementSign", (target, 4))
        self.assertTrue(signs[-1][2].endswith("wos_Steam_Sign.mdx"))
        self.assertAlmostEqual(11.4, signs[-1][3])
        clock[0] = 11.0
        vm.run("ErzaElementSign", (target, 2))
        vm.run("ErzaElementSign", (target, 4))
        self.assertEqual(2, len(signs))
        clock[0] = 11.41
        vm.run("ErzaElementSign", (target, 2))
        self.assertTrue(signs[-1][2].endswith("wos_Element_Water_Sign.mdx"))

        for level, label in ((5, "Overload"), (6, "Electrized"), (7, "Electrized"),
                             (8, "Electrized"), (13, "Burning"), (14, "Bloom"), (15, "Quicken")):
            clock[0] += 2.0
            vm.run("ErzaElementSign", (target, level))
            self.assertTrue(signs[-1][2].endswith(f"wos_{label}_Sign.mdx"))
            self.assertAlmostEqual(clock[0] + 1.4, signs[-1][3])
        self.assertEqual({54}, {sign[1] for sign in signs})

    def test_map_displays_saved_fg_per_player_and_retains_legacy_defaults(self):
        ui = source("WOS_Start/WOSUI.j")
        vm = JassState("\n".join(function(ui, name) for name in
            ("WUI_ValidNativeKeyLabel", "WUI_ApplySavedNativeFG", "WUI_SlotShownKey", "WUI_SlotDefaultKey")))
        vm.g.update(WUI_SlotKeyLabel=lambda *_: "", WUI_NativeFGKey=defaultdict(lambda: None),
                    StringCase=lambda label, uppercase: label.upper(), StringLength=len,
                    SubString=lambda label, start, end: label[start:end])
        vm.run("WUI_ApplySavedNativeFG", (1, "Ctrl+Num1", "F8"))
        self.assertEqual(("Ctrl+Num1", "F8"), tuple(vm.run("WUI_SlotShownKey", (1, i)) for i in (5, 6)))
        self.assertEqual(("F", "G"), tuple(vm.run("WUI_SlotShownKey", (0, i)) for i in (5, 6)))
        vm.run("WUI_ApplySavedNativeFG", (1, "X|A,0", "F5"))
        self.assertEqual("F8", vm.run("WUI_SlotShownKey", (1, 6)))

    def test_app_settings_carrier_supplies_fg_in_the_same_packet_as_camera_and_shop(self):
        save = source("WOS_Start/SaveLoad.j")
        vm = JassState("\n".join(function(save, name) for name in
            ("SaveSystem_ReadSettingsPayload", "SaveSystem_LoadSettings")))
        app_payload = "WOS2S1|C,6000|U,20|F,3|G,D,F|"
        tooltips = {"AIcy": "stock", 1: "original"}
        preloads = []
        packets = []

        def preload(path):
            preloads.append(path)
            self.assertEqual("~wos~", tooltips["AIcy"])
            tooltips["AIcy"] = app_payload

        vm.g.update(GetLocalPlayer=lambda: 0, GetPlayerId=lambda p: p,
                    GetExpiredTimer=lambda: None, ss_SettingsLoadTimer=None,
                    IsGamePlayerSlot=lambda _: True,
                    SaveSystem_SettingsFilePath=lambda _: "settings.txt",
                    SaveSystem_ChunkRead=lambda _: "", SAVE_ABILITY=1,
                    ss_SettingsReadReady=False, ss_SettingsLastPacket="",
                    SAVE_SETTINGS_FORMAT="WOS2S1|", SAVE_SETTINGS_SYNC="WOS2SET",
                    SAVE_CHUNK_FREE="~wos~", StringLength=len,
                    SubString=lambda s, a, b: s[a:b],
                    BlzGetAbilityTooltip=lambda raw, _: tooltips[raw],
                    BlzSetAbilityTooltip=lambda raw, text, _: tooltips.update({raw: text}),
                    Preloader=preload, BlzSendSyncData=lambda *args: packets.append(args))
        vm.run("SaveSystem_LoadSettings")
        self.assertEqual([("WOS2SET", "C,6000|U,20|F,3|G,D,F|")], packets)
        self.assertEqual(["settings.txt"], preloads)
        self.assertEqual({"AIcy": "stock", 1: "original"}, tooltips)

        vm.g["SaveSystem_ChunkRead"] = lambda _: "WOS2S1|C,3800|F,0|"
        vm.run("SaveSystem_LoadSettings")
        self.assertEqual(("WOS2SET", "C,3800|F,0|"), packets[-1])
        self.assertEqual(["settings.txt"], preloads)


if __name__ == "__main__":
    unittest.main()

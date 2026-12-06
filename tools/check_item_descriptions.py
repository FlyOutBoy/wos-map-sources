"""Audit item text against merged native objects and reviewed MAIN script contracts.

Only description/extended_tooltip may be changed by --fix. Native raw metadata and
gameplay sources are read-only. This is source parity, not a Warcraft engine test.
"""
from pathlib import Path
from collections import defaultdict
import argparse
import copy
import json
import re

import war3_object_workspace as workspace
from balance_active_items import ELEMENT_ITEMS

ROOT = Path(__file__).resolve().parents[1]
SOURCE_PATHS = ('Items/Items.j', 'Items/ItemsAnime.j', 'Items/ItemsElements.j', 'Systems/ItemEnter.j', 'Systems/Systems1.j',
                'Systems/Systems2.j', 'Systems/DmgSys.j', 'Systems/CastAItems.j',
                'Systems/CastCheck.j', 'Systems/DecorDestroy_and_Erza_Debuff.j',
                'WOS_Start/Starts.j', 'WOS_Start/WoS_Shop_Init.j')
# The only inherited (not explicitly overridden) stat among the item's stat
# abilities: Warcraft's Item Mana Bonus (200), used by Fairy Tail Emblem/A0D2.
NATIVE_STAT_DEFAULTS = {'AI2m': {'Iman': 200}}
# Item resistances are straight percentages (GetItemPhysResPoints / item magic pool, 22.11).
PERCENT_STATS = ('physical and magic damage reduction', 'attack speed', 'physical resistance', 'magic resistance')


def clean(text):
    return re.sub(r'/\*.*?\*/|//[^\n]*', '', text, flags=re.S)


def number(value):
    return f'{float(value):.6g}'


class Audit:
    def __init__(self):
        self.items = json.loads((ROOT/'object-data/items.json').read_text(encoding='utf-8-sig'))
        self.sources = {name: clean((ROOT/'triggers'/name).read_text(encoding='utf-8-sig'))
                        for name in SOURCE_PATHS}
        self.values, self.ids = {}, {}
        for source in self.sources.values():
            self.values.update({name: float(value) for name, value in re.findall(
                r'^\s*(?:private )?(?:constant )?(?:integer|real) (\w+)\s*=\s*(-?\d+(?:\.\d+)?)\b', source, re.M)})
            self.ids.update(re.findall(r'\binteger (\w+)\s*=\s*\x27(.{4})\x27', source))
        documents, _ = workspace.prepare_documents(ROOT/'object-data', ROOT/'.object-data-raw')
        self.abilities = defaultdict(dict)
        self.base_ids = {}
        for document in documents:
            if document['kind'] == 'abilities':
                for obj in document['custom_objects']:
                    self.base_ids[workspace.object_id(obj)] = obj['old_id']['text']
                    self.abilities[workspace.object_id(obj)].update({
                        (m['field']['text'], m.get('level', 0)): workspace.value_for_user(m)
                        for m in obj['modifications']})
        self.extra = defaultdict(lambda: defaultdict(float))
        entry = self.sources['Systems/ItemEnter.j']
        for identity, block in re.findall(r'if\s+id\s*==\s*(\x27.{4}\x27|\w+)\s+then\s*(.*?)endif', entry, re.S):
            identity = identity[1:-1] if identity.startswith("'") else self.ids.get(identity)
            if identity not in self.items:
                continue
            for stat, expression in re.findall(r'call Add(Hp|Mp)Regen\(c,\s*([\w.]+),\s*true\)', block):
                self.extra[identity][stat.lower()+' regen'] += self.value(expression)
            for levels in re.findall(r"call AddSpellLevel\(c,\s*'A01C',\s*(\d+),\s*true\)", block):
                self.extra[identity]['ms'] += self.native('A01C', 'Imvb', int(levels)+1)
        self.bodies = self.reviewed_bodies()

    def value(self, expression):
        return self.values[expression] if expression in self.values else float(expression)

    def v(self, expression):
        return number(self.value(expression))

    def native(self, ability, field, level=1):
        return self.abilities[ability][field, level]

    def n(self, ability, field, level=1):
        return number(self.native(ability, field, level))

    def stats(self, identity):
        totals = defaultdict(float)
        fields = dict(Istr='str', Iagi='agi', Iint='int', Ilif='hp', Iman='mp', Iatt='atk', Idef='physical resistance')
        for ability in self.items[identity].get('abilities', '').split(','):
            for field, stat in fields.items():
                inherited = NATIVE_STAT_DEFAULTS.get(self.base_ids.get(ability), {}).get(field, 0)
                totals[stat] += self.abilities[ability].get((field, 1), inherited)
            if self.base_ids.get(ability) == 'AIsx':
                totals['attack speed'] += round(self.abilities[ability].get(('Isx1', 1), 0.15) * 100, 2)
        totals.update(self.extra[identity])
        for id_ in ('I00K', 'I00L', 'I020'):
            if identity == id_:
                block = self.sources['Systems/Systems1.j'].split("if HasCachedItem(td, '"+id_+"') > 0 then", 1)[1]
                totals['magic resistance'] = self.value(re.search(r'itemMagRes = itemMagRes \+ ([\w.]+)', block)[1])
        if identity == 'I013':
            totals['physical and magic damage reduction'] = self.value('BlackClover_BaseResist')
        # Preserve the established header's allstats/individual-stat presentation.
        common = min(totals['str'], totals['agi'], totals['int']) if re.search(
            r'^\+[\d.]+ allstats$', self.items[identity]['extended_tooltip'], re.M) else 0
        totals['allstats'] = common
        for stat in ('str', 'agi', 'int'):
            totals[stat] -= common
        return totals

    def header(self, identity, original):
        totals = self.stats(identity)
        aliases = {'phys resistance': 'physical resistance', 'armor': 'physical resistance',
                   'mag resistance': 'magic resistance'}
        old = [line for line in original.splitlines() if line.startswith('+')]
        lines, used = [], set()
        for line in old:
            match = re.fullmatch(r'\+([\d.]+)(%?) ([\w ]+)', line)
            if not match:
                raise ValueError(f'{identity}: unrecognized stat line: {line}')
            stat = aliases.get(match[3], match[3])
            if stat in used:
                raise ValueError(f'{identity}: duplicate stat line: {stat}')
            used.add(stat)
            value = totals.get(stat, 0)
            if value:
                percent = '%' if stat in PERCENT_STATS else ''
                lines.append('+'+number(value)+percent+' '+stat)
        for stat, value in totals.items():
            if value and stat not in used:
                percent = '%' if stat in PERCENT_STATS else ''
                lines.append('+'+number(value)+percent+' '+stat)
        return lines

    def reviewed_bodies(self):
        v, n = self.v, self.n
        chogurt = lambda evolved: (
            f"Active: Creates a field within {v('Chogurt_Aoe')} range that restores "
            f"{v('Chogurt_MpRestoreStatic')} + {v('Chogurt_MpRestore')}% of max MP per second to allies"
            + (" (as HP instead when their mana is full)" if evolved else "")
            + f", grants +{n('A0G2', 'Inf2', 2 if evolved else 1)}% physical resistance and "
            + v('ChogurtEvolved_DmgReduct' if evolved else 'Chogurt_DmgReduct')
            + "% magic damage reduction, grants 20% movement speed and removes the Slow debuff.\n"
            + f"Field duration: {v('Chogurt_Duration')} sec.\n"
            + f"Physical resistance/protection buff: {n('A0G2','ahdu',2 if evolved else 1)} sec; movement buff: {n('A00D','ahdu',5)} sec.\n"
            + f"Cooldown: {n('A06R','acdn')} sec.")
        bodies = {
            'I00W': f"Passive: Dealing {v('Kurikara_MinDmg')} or more magic damage sets the enemy on fire, dealing {v('Kurikara_MaxManaDmg')}% of your max mana as magic damage every second. New hits refresh the burn without stacking it.\nDuration: {v('Kurikara_Duration')} sec.",
            'I00B': f"Passive: Reduces incoming physical damage by {v('Oken_PhysReduce')}% and grants +{v('Oken_MagRes')}% magic resistance. Each hit also restores HP equal to {v('Oken_HealPercent')}% of the incoming damage over 5 sec.",
            'I011': f"Passive |cffff0000(Intelligence heroes only)|r: Reduces ability cooldowns by {v('OkarunEggReduceCD')}% after use.",
            'I012': f"Passive: Casting an ability with a cooldown of at least 3 sec while at 95% mana or less restores {v('FairyTailEmblem_ManaRestoreStatic')} + {v('FairyTailEmblem_ManaRestorePercent')}% of max MP and {v('FairyTailEmblem_HpRestoreStatic')} HP.\nCooldown: {v('FairyTailEmblem_CD')} sec.",
            'I05A': f"Passive: +{v('FairyTailEvolved_ManaAmp')}% mana regeneration and mana restoration.\nCasting an ability with a cooldown of at least 3 sec while at 95% mana or less restores {v('FairyTailEmblem_ManaRestoreStatic')} + {v('FairyTailEmblem_ManaRestorePercent')}% of max MP and {v('FairyTailEmblem_HpRestoreStatic')} + {v('FairyTailEvolved_HpRestorePercent')}% of max HP.\nFairy Tail heroes (Natsu, Erza, Laxus): +{v('FairyTailEvolved_HeroHealAmp')}% HP restoration.\nCooldown: {v('FairyTailEmblem_CD')} sec.",
            'I013': f"Passive: Every {v('BlackClover_StackDamage')} magic or physical ability damage taken grants a stack. Each stack reduces physical and magic damage taken by {v('BlackClover_StackReduce')}%.\nMax stacks: {v('BlackClover_MaxStacks')}.\nDuration: {n('A07D','ahdu')} sec.",
            'I017': chogurt(False), 'I03U': chogurt(True),
            'I019': f"Passive: Dealing at least {v('Earth_Power_MinDmg')} physical damage summons an earth hand that strikes after a short delay, dealing {v('Earth_Power_DamageBase')}x main stat physical damage.\nCooldown: {v('Earth_Power_CD')} sec per target.",
            'I01K': f"Passive: Each decoration you destroy restores {v('FrozenHeart_hp')} HP and {v('FrozenHeart_mp')} MP. After {v('FrozenHeart_stack')} uses, restoration goes on cooldown. Does not stack with Hungry Sin.\nEnemies within {n('A07M','aare')} range are slowed by 25%. Your ability casts deal 50 damage to decorations within 650 range.\nAura: You and allies within {n('A10F','aare')} range receive {v('FrozenHeart_ManaAmp')}% more mana regeneration and mana restoration, and slows on them are {v('FrozenHeart_SlowResist')}% weaker (45% becomes 30%; a 15% slow is ignored). Slow duration is unchanged. Slow auras are not weakened.\nCooldown: {v('FrozenHeart_cd')} sec.",
            'I01L': f"Passive: Your attacks and magic ability damage apply a debuff that lowers the target's magic resistance by {v('TrueZangetsu_Decrease')}%.\nDuration: {n('A07L','ahdu')} sec.",
            'I04E': f"Passive: Physical and magic damage from abilities, items and periodic effects grants a stack of that damage type. Attacks and clones do not grant stacks.\nEach stack: +{v('CoreDrill_BonusPerStack')}% damage of its type; up to {v('CoreDrill_MaxStacks')} stacks.\nDuration: {v('CoreDrill_Duration')} sec, refreshed by further hits of that type.",
            'I01M': f"Passive: Your attacks and physical ability damage apply a debuff that lowers the target's physical resistance by {v('Nichirin_Decrease')}%.\nDuration: {n('A01H','ahdu',2)} sec.",
            'I01P': f"Passive: Applying Water also applies Lightning and, if the stat bonus is not already active, grants +15 allstats for 10 sec. The bonus does not stack or refresh while active.\nCooldown: {v('SogyoNoKotowari_CD')} sec per target.",
            'I021': f"Aura: Allies within {n('A09X','aare')} range gain {number(self.native('A09X', 'Uau1') * 100)}% movement speed. During combat, affected allied heroes restore {v('HolyGrail_HpRegen')} HP and {v('HolyGrail_MpRegen')} MP per second.",
            'I02B': f"Aura: Allies within {n('A0CY','aare')} range gain {number(self.native('A0CY', 'Uau1') * 100)}% movement speed. During combat, affected allied heroes restore {v('DarkHolyGrail_HpRegen')} HP and {v('DarkHolyGrail_MpRegen')} MP per second. Enemies in the same area receive {v('DarkHolyGrail_HpRegenReduce')}% less active healing.",
            'I02N': f"Passive: Accumulates damage taken while ready. After accumulating {v('SusanooShield_TresholdDamage')} damage, spends {v('SusanooShield_Manacost')} MP to grant a full damage shield for {n('A0F6','ahdu')} sec. If mana is insufficient, keeps the accumulated amount until a later hit can trigger it.\nCooldown: {v('SusanooShield_CD')} sec.",
            'I02O': f"Passive: During combat, restores {v('ElixirOfLife_HpRegen')} HP per second while ready. Taking damage interrupts this restoration for {v('ElixirOfLife_CD')} sec.",
            'I041': f"Passive: Dealing at least {v('DemonDwellerSword_MinDmg')} physical or magic damage grants +{v('DemonDwellerSword_Bonus')}% damage of the opposite type.\nDuration: {n('A0HX','ahdu')} sec.\nCooldown: {v('DemonDwellerSword_CD')} sec.",
            'I042': f"Active: Throws a knife dealing {v('ShikiKnifeEvolved_DmgAgi')}x ({v('ShikiKnifeEvolved_DmgBase')} + {v('ShikiKnifeEvolved_DmgAgi')}x Agility) attack damage on hit; it can also trigger the passive when ready.\nPassive: Dealing physical damage to an enemy within {v('ShikiKnifeEvolved_RangeCheck')} range deals an additional {v('ShikiKnifeEvolved_DmgBase')} + {v('ShikiKnifeEvolved_DmgAgi')}x Agility physical damage.\nCooldown: Active {n('A0HY','acdn')} sec, Passive {v('ShikiKnifeEvolved_CD')} sec.",
            'I068': f"Active: Fires a lightning needle: {v('VoltThread_Damage')}x Agility magic damage and Lightning. For 3 sec, other enemies within {v('VoltThread_LineRadius')} of the thread between you and the target take {v('VoltThread_LineDamage')}x Agility magic damage every second. Your attacks on the target add Static Needle charges (once per 0.4 sec); at 3 charges it takes {v('VoltThread_Bonus')}x Agility magic damage and a 20% slow for 1 sec.\nCooldown: 20 sec.",
            'I06C': f"Active: Fires a lightning projectile in a straight line up to {v('ConstellationCoil_Range')} range. Each enemy within {v('ConstellationCoil_Width')} of its path is hit once for {v('ConstellationCoil_Damage')}x Intelligence magic damage, receives Lightning and a {v('ConstellationCoil_Slow')}% slow for {v('ConstellationCoil_SlowDuration')} sec.\nCooldown: 20 sec.",
            'I04D': f"Consumed on purchase: permanently grants +2 Strength, +2 Agility and +2 Intelligence.\nDoes not take an inventory slot.\nAvailable from round {v('ScrollOfMastery_Round')}.",
        }

        bodies.update({
            'I060': f"Active: {v('Emberbreaker_Impact')}x STR physical damage, Fire and a {v('Emberbreaker_Knock')}-unit push. Burns for {v('Emberbreaker_Burn')}x STR magic damage over 4 sec.\nFor 3 sec, the target's first hit on you deals {v('Emberbreaker_Retaliate')}x STR magic damage back. Both marks can be dispelled.\nCooldown: {n('A145','acdn')} sec.",
            'I061': f"Active: {v('LeviathanGrasp_Impact')}x STR physical damage and Water. Pulls the target {v('LeviathanGrasp_Pull')} units towards you over 0.5 sec, then deals {v('LeviathanGrasp_Squeeze')}x STR physical damage.\nHeals you for {v('LeviathanGrasp_Heal')}% of damage dealt, with no cap.\nCooldown: {n('A146','acdn')} sec.",
            'I06E': f"Passive: Your Fire burns for 6 sec at 70 damage per second. Re-applying it adds +{v('ZankaNoTachi_Stack')} per second (up to {v('ZankaNoTachi_MaxDamage')}) and restarts the 6 sec.",
            'I070': f"Passive: Your Lightning debuff also deals {v('KokoGonryo_Damage')}x main stat magic damage every second while it lasts. Can trigger Tachikaze.",
            'I071': f"Passive: Your Overload (Fire + Lightning) deals {number((self.value('Tobiume_DamageMult')-1)*100)}% more damage and stuns {v('Tobiume_Stun')} sec longer.",
            'I072': f"Passive: Your Electrized (Water + Lightning) deals {number((self.value('Suzumebachi_DamageMult')-1)*100)}% more damage every second.",
            'I059': f"Active: Remembers your position. After {v('ReturnByDeath_Delay')} sec, returns you there while preserving your current order, only if its dispellable buff remains. Removing the buff cancels the return.\nCooldown: {n('A13E','acdn')} sec.",
            'I062': f"Active: 3 impacts, one every 0.6 sec, each deal 2.25x STR physical damage within {v('LeviathanAnchor_Aoe')} range and apply Water. Impact centres: cast point, 80 units behind, 80 ahead. Between impacts, pulls enemies {v('LeviathanAnchor_PullSpeed')} units/sec; slows by 40%. Each enemy is disarmed for 2 sec on its first impact.\nCooldown: {n('A147','acdn')} sec.",
            'I063': f"Active: 3 strikes over 0.7 sec deal {v('ThunderVerdict_Damage')}x STR magic damage and Lightning.\nMoving {v('ThunderVerdict_Leash')} units from the first strike within 3 sec deals {v('ThunderVerdict_Bonus')}x STR magic damage and slows by 25% for 1 sec. Dispellable mark.\nCooldown: {n('A148','acdn')} sec.",
            'I064': f"Active: 4 pulses over 1.4 sec deal {v('ThunderBastion_Damage')}x STR magic damage in {v('ThunderBastion_Aoe')} range and apply Lightning.\nEach hero hit grants 1 counter for 5 sec (max 3). Incoming hits trigger {v('ThunderBastion_Counter')}x STR magic damage and a 20% slow for 1 sec; once per 0.8 sec. Counters can be dispelled.\nCooldown: {n('A149','acdn')} sec.",
            'I065': f"Active: {v('CinderFang_Impact')}x AGI physical damage and Fire, then up to 3 ricochets for {v('CinderFang_Ricochet')}x AGI each.\nTargets cannot restore HP or MP for 3.5 sec. Your next attack or ability hit adds {v('CinderFang_Bonus')}x AGI physical damage. Dispellable mark.\nCooldown: {n('A14A','acdn')} sec.",
            'I066': f"Active: 3 fire shuriken fly {v('AshenCrossfire_Range')} units and return. Each enemy takes {v('AshenCrossfire_Damage')}x AGI physical damage and Fire on the way out, then {v('AshenCrossfire_Return')}x AGI on return. Each enemy can be hit once in each direction.\nCooldown: {n('A14B','acdn')} sec.",
            'I067': f"Active: A growing wave (350-525 radius) deals {v('MirrorTide_Damage')}x AGI physical damage, applies Water and pushes enemies {v('MirrorTide_Push')} units.\nFor 4 sec, any damage hit above 100 on a marked target fires a {v('MirrorTide_Reflect')}x AGI physical ricochet at a random nearby enemy within 800 range; once per 0.1 sec, max 4. Clones are valid targets. Dispellable mark.\nCooldown: {n('A14C','acdn')} sec.",
            'I068': f"Active: {v('VoltThread_Damage')}x AGI magic damage and Lightning. Links you to the target for {v('VoltThread_Duration')} sec.\nEvery second: {v('VoltThread_TargetDamage')}x AGI to the target; {v('VoltThread_LineDamage')}x AGI to other enemies within {v('VoltThread_LineRadius')} of the thread. Your third attack adds {v('VoltThread_Bonus')}x AGI and a 20% slow for 1 sec. Dispel the mark to break the thread.\nCooldown: {n('A14D','acdn')} sec.",
            'I069': f"Active: After 0.3 sec, {v('PhoenixSeal_Impact')}x INT magic damage and Fire; burns for {v('PhoenixSeal_Burn')}x INT over 3 sec.\nCasting a hero ability within 3 sec triggers {v('PhoenixSeal_Bonus')}x INT magic damage. Both marks can be dispelled.\nCooldown: {n('A14E','acdn')} sec.",
            'I06A': f"Active: After {v('CrimsonScripture_Prepare')} sec, a rune erupts in {v('CrimsonScripture_Aoe')} range for {v('CrimsonScripture_Damage')}x INT magic damage and Fire. The ground deals {v('CrimsonScripture_Ground')}x INT over 1.2 sec in 6 pulses.\nCooldown: {n('A14F','acdn')} sec.",
            'I06B': f"Active: {v('SirenTear_Damage')}x INT magic damage and Water. Drains {v('SirenTear_IntCap')}x INT mana over 2 sec, limited by remaining mana. Restores {v('SirenTear_Return')}% of the mana actually drained. Dispellable mark.\nCooldown: {n('A150','acdn')} sec.",
            'I06C': f"Active: A projectile flies {v('ConstellationCoil_Range')} units. Each enemy within {v('ConstellationCoil_Width')} of its path takes {v('ConstellationCoil_Damage')}x INT magic damage once, receives Lightning, is dragged along and slowed by {v('ConstellationCoil_Slow')}% for {v('ConstellationCoil_SlowDuration')} sec. After the first hit, flies another 0.3 sec (up to max range), then spins for 2 sec: 1x INT magic damage every 0.5 sec and Lightning in an expanding 250-625 radius.\nCooldown: {n('A151','acdn')} sec.",
        })
        return bodies

    def expected(self, identity):
        original = self.items[identity]['extended_tooltip']
        old_lines = original.splitlines()
        body = '\n'.join(line for line in old_lines if not line.startswith('+'))
        body = self.bodies.get(identity, body)
        if identity == 'I013':
            body += ''.join('\n' + line for line in old_lines if line.startswith('|cffff8c00Defensive set:'))
        if identity == 'I00E':
            body = re.sub(r'Duration: [\d.]+ sec', f"Duration: {self.n('A00D','ahdu',5)} sec", body)
        if identity == 'I00U':
            body = re.sub(r'burns [\d.]+ mana', f"burns {self.v('HokageHat_Manaburn')} mana", body)
        if identity in ('I02H', 'I05E'):
            note = 'Does not reflect damage to an attacker protected by an active Naofumi Shield. Reflected damage cannot trigger offensive item effects.'
            if note not in body:
                body += '\n' + note
        if identity in ('I00Z', 'I051'):
            body = re.sub(r'Cooldown: [\d.]+ sec', f"Cooldown: {self.n('A02T','acdn')} sec", body)
        if identity == 'I01Q':
            body = re.sub(r'Cooldown: [\d.]+ sec', f"Cooldown: {self.v('RyijinJakka_CD')} sec", body)
        if identity == 'I00X':
            body = body.replace('Taking more than 200 physical damage', 'Taking at least 200 physical damage')
        if identity == 'I00M':
            body = body.replace('above 500', 'of at least 500')
        if identity == 'I043':
            body = re.sub(r'(?<!at or )above the threshold', 'at or above the threshold', body)
        if identity == 'I02C':
            body = body.replace('slows the first target', 'slows each target')
            body = re.sub(r'bounces up to [\d.]+ times',
                          "bounces once per " + self.v('TsuchikageHatEvolve_AttackPerBounce') + " ATK (rounded down, counted on cast)", body)
        if identity in ('I040', 'I05F') and 'Healing from creeps is reduced by 50%.' not in body:
            body += '\nHealing from creeps is reduced by 50%.'
        if identity == 'I023' and 'Includes elemental debuff damage.' not in body:
            body += ' Includes elemental debuff damage.'
        if identity in ('I047', 'I048', 'I049'):
            body = re.sub(r'Cooldown: [\d.]+ sec', 'Cooldown: ' + self.v('KusanagiGrade_Cooldown') + ' sec', body)
        if identity == 'I06F':
            total = number(self.values['ErzaWape_IncreaseDmg'] + self.values['KyokaSuigetsu_SteamBonus'])
            body = re.sub(r'Steam: \+[\d.]+% physical damage from you(?: in total \([\d.]+% normally\))?\.',
                          'Steam: +' + total + '% physical damage from you in total (' + self.v('ErzaWape_IncreaseDmg') + '% normally).', body)
        if identity == 'I070' and 'Can trigger Tachikaze.' not in body:
            body += ' Can trigger Tachikaze.'
        if identity in ('I046', 'I047', 'I048', 'I049'):
            body = re.sub(r'Cast range: [\d.]+', 'Cast range: ' + self.n('A102', 'aran'), body)
        if identity == 'I01N':
            body = re.sub(r'\(range: [\d.]+\)', '(range: ' + self.n('A076', 'aran') + ')', body)
        if identity == 'I065':
            body = body.replace('Throws a burning blade:', 'Launches a phoenix projectile:')
        if identity == 'I069':
            body = body.replace('a homing phoenix:', 'a homing fire projectile:')
        if identity == 'I054':
            body = body.replace('blocks all damage from basic attacks', 'blocks basic attack damage and all on-hit effects')
        if identity == 'I055' and 'Does not work with or against clones.' not in body:
            body += ' Does not work with or against clones. Starrk: triggers on the attack that fires Cero, not on Cero hits.'
        if identity == 'I03X':
            body = body.replace('Attacks repeat after 0.5 sec, dealing the same attack damage.',
                                'Attacks trigger an additional hit after 0.5 sec, dealing 1x ATK as attack damage.')
        for pattern, expression in self.numeric_rules().get(identity, []):
            match = re.search(pattern, body, re.I)
            if not match:
                raise ValueError(f'{identity}: reviewed numeric claim missing: {pattern}')
            body = body[:match.start('n')]+self.v(expression)+body[match.end('n'):]
        # Shared elemental rules live in Game Info, never in every item tooltip.
        body = '\n'.join(line for line in body.splitlines() if not line.startswith((
            'Item damage can refresh a debuff once before it expires;',
            'Elemental debuff and poison damage cannot trigger offensive item effects.')))
        if identity == 'I067':
            body = body.replace('water mirror (450 range)', f"water mirror ({self.v('MirrorTide_Aoe')} range)")
        body = '\n'.join(line for line in body.splitlines() if not line.startswith('Shared CD:'))
        if identity in ELEMENT_ITEMS:
            body += '\nShared CD: ' + ELEMENT_ITEMS[identity] + ' items. Only one active per element.'
        return '\n'.join(self.header(identity, original)+([body] if body else []))

    def numeric_rules(self):
        # Each regex selects one player-visible number and reads its authority
        # from the current production globals, not from a second balance table.
        q = r'(?P<n>\d+(?:\.\d+)?)'
        rules = {}
        def add(ids, pattern, variable):
            for identity in ids.split():
                rules.setdefault(identity, []).append((pattern.replace('#', q), variable))
        add('I051', r'Blocks # damage', 'NaofumiShieldEvolved_Block')
        add('I055', r'restores #% of your', 'Samehada_ManaRestore')
        add('I055', r'drains #% of the target', 'Samehada_ManaDrain')
        add('I062', r'deals #x Strength physical', 'LeviathanAnchor_Damage')
        add('I066', r'deal #x Agility physical', 'AshenCrossfire_Damage')
        add('I066', r'way back #x Agility', 'AshenCrossfire_Return')
        add('I06B', r'orb: #x Intelligence', 'SirenTear_Damage')
        add('I06B', r'up to #x Intelligence', 'SirenTear_IntCap')
        add('I06B', r'or #% of the target', 'SirenTear_MaxMpCap')
        add('I060', r'deals #x Strength physical', 'Emberbreaker_Impact')
        add('I060', r'for #x Strength over', 'Emberbreaker_Burn')
        add('I060', r'takes #x Strength magic damage back', 'Emberbreaker_Retaliate')
        add('I061', r': #x Strength physical', 'LeviathanGrasp_Impact')
        add('I061', r'squeezes it for #x Strength', 'LeviathanGrasp_Squeeze')
        add('I063', r'sec, #x Strength magic', 'ThunderVerdict_Damage')
        add('I063', r'takes #x Strength magic', 'ThunderVerdict_Bonus')
        add('I064', r'pulses, #x Strength magic', 'ThunderBastion_Damage')
        add('I064', r'taking #x Strength magic', 'ThunderBastion_Counter')
        add('I065', r'projectile: #x Agility physical', 'CinderFang_Impact')
        add('I065', r'deals #x Agility bonus', 'CinderFang_Bonus')
        add('I067', r'take #x Agility physical', 'MirrorTide_Damage')
        add('I067', r'reflects #x Agility physical', 'MirrorTide_Reflect')
        add('I069', r'for #x Intelligence over', 'PhoenixSeal_Burn')
        add('I069', r'explodes for #x Intelligence', 'PhoenixSeal_Bonus')
        add('I06A', r'take #x Intelligence more', 'CrimsonScripture_Burning')
        add('I00G', r'dealing # \+', 'FunnyBarrel_Damage')
        add('I00G', r'\+ #x main stat magic damage', 'FunnyBarrel_DamageStat')
        add('I00G', r'for # damage per second', 'ErzaFire_DamageBase')
        add('I00J', r'Ignores #% of', 'KanshoandBakuya_Decrease')
        add('I00R', r'Ignores #% of', 'KazekageHat_Decrease')
        add('I00E', r'forward # range', 'Incursio_Range')
        add('I00O', r'up to # range', 'UraharaSet_Range')
        add('I00P I02C', r'deal(?:s|ing) # \+', 'TsuchikageHat_DamageBase')
        add('I00P I02C', r'\+ #x ATK', 'TsuchikageHat_Damage')
        add('I00Q', r'restores # HP', 'HungrySin_hp')
        add('I00Q', r'HP and # MP', 'HungrySin_mp')
        add('I00Q', r'After # uses', 'HungrySin_stack')
        add('I00Q', r'Cooldown: # sec', 'HungrySin_cd')
        add('I00S', r'deals # magic', 'FunnyPresent_Damage')
        add('I00T', r'by #%', 'RaikageHat_Bonus')
        add('I01B', r'by #%', 'ItachiSet_Bonus')
        add('I00U', r'for # sec', 'HokageHat_RootTime')
        add('I00W', r'Dealing # or more', 'Kurikara_MinDmg')
        add('I00W', r'dealing #% of', 'Kurikara_MaxManaDmg')
        add('I00Y', r'Heals #% of', 'AngelBlessing_Heal')
        add('I00Z', r'Duration: # sec', 'NaofumiShield_Duration')
        add('I014', r'deals # damage per tick', 'RockleeWeights_DMG')
        add('I015', r'dealing #x Agility', 'Raijin_Wrath_Damage')
        add('I016', r'dealing #x Agility', 'Shark_Trail_DamageBase')
        add('I01N', r'Deals # \+', 'Hiraishin_DamageBase')
        add('I01N', r'\+ #x main stat', 'Hiraishin_Damage')
        add('I01O I01W', r'hit of # or more', 'LustSin_MinDmg')
        add('I01O I01W', r'Cooldown: # sec', 'LustSin_CD')
        add('I01Q', r'Dealing # or more', 'RyijinJakka_MinDmg')
        add('I01Q', r'dealing #x main stat', 'RyijinJakka_DamageBase')
        add('I01S', r'deals #x Intelligence', 'RedCup_Damage')
        add('I01U', r'dealing #x Intelligence', 'RedFlower_DamageBase')
        add('I01V', r'deals # \+', 'TuskBarrel_Damage')
        add('I01V', r'\+ #x main stat', 'TuskBarrel_DamageStat')
        add('I01X', r'Dealing # or more', 'Nejibana_MinDmg')
        add('I01X', r'dealing #x main stat', 'Nejibana_DamageBase')
        add('I01X', r'Cooldown: # sec', 'Nejibana_CD')
        add('I01Y', r'Dealing # or more', 'Gonryomaru_MinDmg')
        add('I01Y', r'dealing #x main stat', 'Gonryomaru_DamageBase')
        add('I01Y', r'Cooldown: # sec', 'Gonryomaru_CD')
        add('I023', r'increased by #\.', 'QuincyCross_DamageBase')
        add('I024 I025', r'by #%', 'PrisonRealmReduceCD')
        add('I024 I025', r'Cooldown: # sec', 'PrisonRealmCD')
        add('I02A', r'Duration: # sec', 'TurboNeko_Time')
        add('I02C', r'\+ #x main stat', 'TsuchikageHatEvolve_DamageBaseMain')
        add('I02C', r'by #%, then', 'TsuchikageHatEvolve_Slow')
        add('I02C', r'once per # ATK', 'TsuchikageHatEvolve_AttackPerBounce')
        add('I02C', r'deals #% less', 'TsuchikageHatEvolve_DamageReducePerBounce')
        add('I02C', r'Slow duration: # sec', 'TsuchikageHatEvolve_SlowTime')
        add('I02F', r'regeneration by #%', 'HellBlaze_HealCutPerStack')
        add('I02F', r'loses #% of', 'HellBlaze_ManaBurnPercent')
        add('I02G', r'Deals # \+', 'MeraMera_Damage')
        add('I02G', r'\+ #% of', 'MeraMera_MaxHpDamage')
        add('I02G', r'up to #\)', 'MeraMera_MaxDamage')
        add('I02G', r'within # range', 'MeraMera_Aoe')
        add('I02H', r'Reflects #%', 'YataMirror_ReversedDmg')
        add('I02H', r'within # range', 'YataMirror_Range')
        add('I02J', r'Taking # or more', 'GutsArmor_DmgTreshold')
        add('I02J', r'additional #x Strength', 'GutsArmor_DamageBase')
        add('I02J', r'Cooldown: # sec', 'GutsArmor_CD')
        add('I02K', r'Restores # HP', 'Avalon_HpRestore')
        add('I02L', r'dealing #x Strength', 'Rhitta_Damage')
        add('I02L', r'for # sec', 'Rhitta_StrDuration')
        add('I02M', r'by # sec', 'SacredGearBooster_ItemCDReduce')
        add('I02M', r'\+\s*#x main stat', 'SacredGearBooster_Damage')
        add('I02M', r'Cooldown: # sec', 'SacredGearBooster_CD')
        add('I02P', r'within # range', 'ShikiKnife_RangeCheck')
        add('I02P', r'additional # \+', 'ShikiKnife_DmgBase')
        add('I02P', r'\+ #x Agility', 'ShikiKnife_DmgAgi')
        add('I02P', r'Cooldown: # sec', 'ShikiKnife_CD')
        add('I02S', r'deals #x main stat', 'Tachikaze_DamageBase')
        add('I02S', r'Cooldown: # sec', 'Tachikaze_CD')
        add('I03V', r'within # range', 'HokageHatEvolved_AoE')
        add('I03V', r'for # sec', 'HokageHatEvolved_RootTime')
        add('I03V', r'burns # mana', 'HokageHatEvolved_Manaburn')
        add('I03V', r'Duration: # sec', 'HokageHatEvolved_Time')
        add('I03W', r'Every # sec', 'SakuraSesshou_Interval')
        add('I03W', r'within # \(', 'SakuraSesshou_Aoe')
        add('I03W', r'dealing #x main stat', 'SakuraSesshou_Damage')
        add('I03W', r'Duration: # sec', 'SakuraSesshou_Duration')
        add('I03W', r'Cooldown: # sec', str(self.native('A0HE', 'acdn')))
        add('I03Y', r'bleed for # sec', 'Murasame_Duration')
        add('I03Y', r'dealing #x ATK', 'Murasame_AttackDamage')
        add('I043', r'Cooldown: # sec', 'CupOfTeaEvolved_CD')
        add('I044', r'deal # or more', 'DeathNote_MinDmg')
        add('I044', r'additional #%', 'DeathNote_Damage')
        add('I044', r'after # sec', 'DeathNote_Time')
        add('I044', r'Cooldown: # sec', 'DeathNote_CD')
        add('I045', r'Restores # HP', 'AvalonEvolved_HpRestore')
        add('I046 I047 I048 I049', r'within # range', 'Kusanagi_Aoe')
        add('I046', r'deals #x ATK', 'Kusanagi_AtkMult')
        add('I047 I048 I049', r'deals #x ATK', 'KusanagiGrade_AtkMult')
        add('I04A', r'within # range', 'HashiramaCells_AllyAoe')
        add('I04A', r'equal to #% of', 'HashiramaCells_AllyHeal')
        add('I04A', r'Sacrifices #%', 'HashiramaCells_HpCost')
        add('I04A', r'for # sec', 'HashiramaCells_Duration')
        add('I04B', r'receive #% more', 'ShunShunRikka_HealAmp')
        add('I04B', r'last # sec shorter', 'ShunShunRikka_StunReduce')
        add('I04C', r'Dealing # or more', 'AshisogiJizo_MinDmg')
        add('I04C', r'dealing #x Agility', 'AshisogiJizo_DamageAgi')
        add('I04C', r'for # sec', 'AshisogiJizo_Duration')
        for iid in ('I060 I061 I062 I063 I064 I065 I066 I067 I068 I069 I06A I06B I06C').split():
            rules.pop(iid, None)
        return rules

    def changes(self):
        changes = []
        for identity, obj in self.items.items():
            expected = self.expected(identity)
            for field in ('description', 'extended_tooltip'):
                if obj.get(field) != expected:
                    changes.append(dict(id=identity, name=obj['name'], field=field,
                                        before=obj.get(field), after=expected))
        return changes


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--fix', action='store_true')
    parser.add_argument('--report', type=Path, default=ROOT/'_build/item-descriptions-audit.json')
    args = parser.parse_args()
    audit = Audit()
    changes = audit.changes()
    args.report.parent.mkdir(parents=True, exist_ok=True)
    args.report.write_text(json.dumps(dict(items_checked=len(audit.items), changes=changes),
                                     ensure_ascii=False, indent=2), encoding='utf-8')
    if args.fix and changes:
        path = ROOT/'object-data/items.json'
        data = path.read_bytes()
        text = data.decode('utf-8-sig')
        expected = copy.deepcopy(audit.items)
        for change in changes:
            identity, field = change['id'], change['field']
            old = json.dumps(change['before'], ensure_ascii=False)
            new = json.dumps(change['after'], ensure_ascii=False)
            start = text.index('  "'+identity+'": {')
            end = text.find('\n  },', start)
            if end < 0:
                end = len(text)
            block = text[start:end]
            needle = '"'+field+'": '+old
            if block.count(needle) != 1:
                raise ValueError(f'{identity}/{field}: ambiguous source field')
            text = text[:start]+block.replace(needle, '"'+field+'": '+new, 1)+text[end:]
            expected[identity][field] = change['after']
        assert json.loads(text) == expected, 'Non-description fields would change'
        backup = ROOT/'_build/item-descriptions-before.json'
        if not backup.exists():
            backup.write_bytes(data)
        path.write_bytes((b'\xef\xbb\xbf' if data.startswith(b'\xef\xbb\xbf') else b'')+text.encode('utf-8'))
    identities = list(dict.fromkeys(c['id'] for c in changes))
    print(f'{len(audit.items)} items checked; {len(identities)} items / {len(changes)} text fields '+('updated' if args.fix else 'differ'))
    for identity in identities:
        print(identity, audit.items[identity]['name'])
    return 0 if args.fix or not changes else 1


if __name__ == '__main__':
    raise SystemExit(main())

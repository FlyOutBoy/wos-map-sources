War of Souls 2 — v0.37d

# Global Changes

## Target-Chasing Dashes
* All target-chasing dashes now travel up to approximately 2750 range (previously 4000–19000 in some cases), but always at least the starting distance +1200, allowing heroes to catch fleeing or blinking targets.
* During the dash, heroes receive the Charge buff: damage resistance against each hit increases by up to 30 percentage points, capped at 50%. Existing resistance above 50% is not reduced (10% → 40%, 30% → 50%, 60% remains 60%).
* Missing a dash refunds 60% of its cooldown and 100% of its mana cost.
* Toji Q / Q2 no longer teleport onto the target when the chase runs out.
* Natsu FT and Tomioka T charges have their own, longer limit: a target running at full speed escapes beyond ~3500 range (previously ~5500); the charge lasts 3.78 / 4.8 sec instead of 6.
* Every chase ability now has a Charge line in its tooltip.

Affected abilities: Akainu Q, Altair W, Artoria Alter W/E, Asta W2/R, Bazz-B R, Shadow Nanaya E, Erza (all armor dashes), Frieren, Harribel W, Inori W, Kenjaku W, Laxus W/F, Mahoraga Q/W2/G, Natsu W/FR/FT, Okarun W/E, Raiden Q, Rimuru Q2, Starrk W, Takeshi R/W2/GF/T, Tomioka Q/T, Toji Q/Q2, Tsuna R, Ricardo Q/E.

## Damage Reduction
* Damage reductions from abilities and buffs now stack additively instead of multiplicatively, capped at 80%.
* Example: Brandish 30% + Rimuru W3 50% = 80% (previously 65%).
* Every resistance now counts as points in one sum per damage type (physical / magic): base armor / INT resistance, items, buffs and forms. Nothing multiplies the result on top any more, and the 80% cap applies to the whole sum.
* Effects moved into this sum: Takeshi Cambio, Oken (physical), Black Clover, Mahoraga T, Erza G2, Inori aura, Frostnova E, Alucard T / T2, Dendro item marks. Example: Takeshi Cambio 29% + 10 = 39% (previously ×0.85 → 39.7%).

## All Heroes
* Every hero's E ability deals +100 flat damage, distributed across ticks or hits for multi-hit abilities.
* Crocodile E: +75 flat damage per cast instead (3 charges).

## Melee Heroes (Non-Tanks)
* +4 armor, +150 base HP, +25 movement speed.
* Affected: Natsu, Giyu Tomioka, Artoria Alter (both forms), Erza (all armors), Kyoraku, Okarun, Tsuna, Takeshi, Shadow Nanaya, Harribel, Kirito, Milim.

## Ranged Heroes
* Attack ranges above 550 are reduced to 550.
* Frostnova (700), Nahida (700), Inori (600), Alucard (625), Ainz (625/725), Frieren (700/725).
* Their longest ability ranges are reduced by approximately 12%.

# Heroes

## Erza
New Passive — Requip Frenzy (unlocked at Lv. 12, shown in the F tooltip)
Every ability cast inside an armor grants a stack, excluding entering an armor and the F exit. The next ability must be cast within 6 sec or all stacks reset (the timer waits while Erza is paused by her own spell). The stack counter is displayed on the buff icon.
* Every unlocked milestone restores 1.25% max HP once per chain.
* Lv. 12 — 6 stacks: +7.5% movement speed and +5% mana regeneration while the chain lasts.
* Lv. 25 — 8 stacks: movement speed bonus increases to +10%.
* Lv. 35 — 10 stacks: each armor ability reduces the remaining cooldowns of the other abilities of the same armor by 1 sec. In Nakagami / Fairy armor it restores 1% max HP instead.
* Elemental Absorption buff duration: 15 → 25 sec.

## Altair
* T: Enemies are always pulled, regardless of silence or slow. Pull strength increases from 167 to 467 per second over 1 sec. Pull radius stays 525.
* T: Walking out is only possible immediately; afterward, a dash or blink is required. Invulnerable heroes are not pulled.
* T: Silence removed. 40% slow duration: 1 → 2 sec, renewed upon expiration.
* T: Enter radius 250 → 275. Allies no longer get the portal buff (they enter without it).
* E (Lv. 35): Used near the end of the rails, E calls one train from the nearest spawn point to the other end of the track ("Train coming").
* F: Cooldown at Lv. 35: 25 → 20 sec.
* Sword toggle (SF): incoming damage −20%, plus −2% for each active SE stack (up to −32%).
* W: Follows the new chase rules.

## Raiden
* Gains 50% damage resistance while transforming into T/T2.
* Q (Normal Form): Follows the new chase rules, granting Charge resistance during the dash.

## Artoria Alter
* F: 60% of the mana burned is stored as bonus damage for the next T. Stored damage is displayed on the T button and resets every round.
* W combo cooldown: 15 → 11 sec.

## Shadow Nanaya
* R: The same total damage is distributed across 7 rapid hits over 0.42 sec instead of one hit. The passive mark is applied once per cast.
* E: Wind-up before the dash 0.21 → 0.27 sec.
* T: Wind-up before the knife flies 0.21 → 0.30 sec.
* G: Hit lands later, 0.27 → 0.48 sec; animation slowed accordingly.

## Inori
* R: Healing per second:
   * Old: (0.6 + 0.1/lvl) × INT + 4/8/12/16/20.
   * New: (0.8 + 0.1/lvl) × INT + 10/15/20/25/30.
* R cast range: 2000–2800 → 1750–2450.
* T2: Exit button locked until the final 5 sec.
* Q: 1400 (+125/lvl) → 1225 (+110/lvl).
* EQ crystal: 1550 → 1450 (cast range 1750 → 1550); TQ: 1700 → 1500; R2: 2000 → 1750.
* EQ: The target is pushed no further than 50/57.5/65/72.5/80% of the EQ range from the launch point (previously up to ~95% at max level).
* EQ: Cooldown 16/14.5/13/11.5/10 → 20/18/16/14/12 sec. Mana cost 90–130 → 110–150.
* TQ cooldown 10 → 11 sec. TW cooldown 10 → 12 sec.
* Offensive W (EW): Wind-up 0.42 → 0.57 sec, new wind-up and dash animations.
* Spell lifesteal now works only with her own abilities (items and procs no longer heal her).
* Q/TQ/TW/TR/T2 cast ranges reduced by ~12%.

## Nahida
* E: Every second of the link grants the ally a charge lasting 1 sec (6/7/8/9/10 charges per link). Its next hit consumes the charge and applies Dendro (previously any hit dealing over 100 damage).
* T: Dendro pulse interval: 1 → 2 sec. The first pulse occurs after Nahida finishes casting. The shrine no longer applies elements from her items.
* Cast ranges: W 1350–1950 → 1200–1725; E/R 1800 → 1575; G 1500 → 1325.

## Okarun
* R: Added a 0.6 sec wind-up with air gathering around Okarun, followed by a much faster dash (5000 per sec). Catches the first enemy within 300 range of the dash.
* R: Okarun is invulnerable during the wind-up and the combo, but can be hit during the dash itself.

## Mahoraga
* Q2: Unlocks at Q ability level 5 instead of hero level 5.
* W2: After the W2 knock-up, E3 is always available — no Adaptation stacks needed, and its cooldown is reset.
* Cooldowns: Q2 15 → 11 sec, W2 20 → 9 sec.

## Toji
* Q3: Delay before impact: 0.60 → 0.81 sec. Animation slowed accordingly.
* E: Recharge time: 20 → 22 sec per charge.

## Takeshi
* W: Range now scales with ability level: 1800–2100 instead of a fixed 1800. The final 30% of the flight is 30% slower.
* G (Cambio): +10 percentage points of physical and magic resistance (previously 15% less damage multiplied on top).
* G (Cambio): Fixed the dark cooldown overlay getting stuck when the transferred cooldown was 0 or negative. Both style variants now receive the transferred cooldown.
* Fixed GF (Attacco di Squalo) and GG (Rain Vongola Flame) hotkeys being swapped — GF is on F, GG is on G.

## Tomioka
* T: The water dragon now appears 120 range in front of Giyu instead of flying in from 425 behind him, and forms denser.
* T: Chase time 6 → 4.8 sec (see Target-Chasing Dashes).
* E: Cooldown 18 → 20 sec.

## Natsu
* FT: Chase time 6 → 3.78 sec (see Target-Chasing Dashes).

## Starrk
* Passive stacks are now granted only by Starrk's own abilities (Snowball and other items with cooldowns no longer count).
* Removed zero-duration mini-stuns from TQ, R, ER (Lv. 35) and wolves (T). They dealt no stun but still triggered debuff immunity and Witch Sin.

## Kirito
* T: Cast range 650 → 900.
* E: Duration +1 sec per level (5/6/7/8/9 sec).

## Ricardo
* W: The target is no longer paused. Applies a 0.3 sec stun on contact and a 0.4 sec stun with each kick.
* E: The first pass follows the target's current position. If the target moves more than 400 range away, Ricardo blinks next to it before the throw. Cast range: 350 → 500.
* R: The target stays stunned until R ends, then for the usual stun duration after it.
* T: Mana cost 250 → 200 (TT 200).
* T2: Main target damage: 12× → 11× STR. Dive whistle now plays before the dive.
* F: One Vendetta mark per 1000 damage taken by Ricardo and nearby allies (previously 500). Marks for killing an ally: once per 40 sec (previously 20).
* Rage: HP regeneration +40 → +20, all stats +20 → +10.
* Cooldowns: Q / W at levels 2–5: 19/18/17/16 → 19.5/19/18.5/18 sec. G at levels 2/3: 16 → 17.5, 12 → 15 sec.
* Stat growth: STR 2.4 → 2.2; AGI 1.5 → 1.6; INT 1.2 → 1.3.

## Asta
* Q: Range 1400 (+125/lvl) → 1225 (+110/lvl).
* Q2: Range 1350 (+120/lvl) → 1225 (+110/lvl) — now the same as Q.
* Q/Q2 cast ranges adjusted accordingly.
* Q2 / W2 cooldown: 15 → 11 sec.
* W: Flat damage 200 → 175.
* E: Flat damage 75 → 100.
* F: Allies lose mana only within 600 range of Asta and at most 15% of their max mana per cast (enemies: whole area, no cap).

## Ainz
* T-R maximum range: 1900 → 1675.
* R: 1200–1560 → 1050–1375.
* TQ: 1450 → 1275; G: 1500 → 1325.
* F: The chant progress bar now shows a notch for every layer.

## Alucard
* E: 1600 (+100/lvl) → 1400 (+88/lvl).
* RQ: 1600 → 1400; T2: 1800 → 1575.
* Cromwell cast ranges: 1700/1875 → 1500/1650.
* Q: Base range unchanged, but now gains +10 range per hero level (the cast range on the button follows).

## Frieren
* Q: 1200 (+100/lvl) → 1050 (+88/lvl).
* W2: 1600 → 1400; T2: 2200 → 1925.
* T2 travel distance: 1800 → 1575.
* Q/TQ/TW/TF cast ranges adjusted accordingly.
* TQ cooldown: 25 → 11 sec.

## Frostnova
* Q: 1625 → 1425; W: 1600 → 1400.

## Rimuru
* 3G: The random element can now also be Dendro (Fire / Water / Lightning / Dendro, equal chance).
* G cooldown: 30 → 15 sec.

## Laxus
* W2 cooldown: 20 → 15 sec.

## Milim
* W2 cooldown: 20 → 15 sec.

# Item Changes

## Area of Effect (+150)
* Red Cup: 400 → 550.
* Raijin's Wrath: 450 → 600.
* Rhitta: 600 → 750.
* Leviathan's Anchor: 500 → 650.
* Thunder Bastion: 475 → 625.
* Ashen Crossfire: 200 → 350.
* Mirror Tide: 600 → 750 (wave: 350 → 500).
* Crimson Scripture: 450 → 600.
* Constellation Coil: 450 → 600.
* Effects of these items are scaled to the new areas.

## Cooldown Adjustments
25 → 20 sec: Red Cup, Red Flower, Shark Trail, Rhitta, Emberbreaker, Thunder Bastion, Mirror Tide, Siren's Tear.
* Ashen Crossfire: 25 → 16 sec.
* Volt Thread: 25 → 17 sec.
* Leviathan's Grasp: 20 → 15 sec.
* Phoenix Seal: 21 → 20 sec.
* Armament Haki: 15 → 13 sec.
* Armament Haki Evolved: 15 → 14 sec.
* Sukuna's Finger: 35 → 40 sec.
* Irminsul Memory: 60 → 50 sec.
* Itachi Set / Raikage Hat Evolved: Passive cooldown 5 → 6 sec.

## Active Effects
* Red Flower: Purges all positive buffs. Deals an additional 1× INT damage if the target had any positive buffs.
* Shark Trail: +10% damage per enemy passed along the way. The hit now applies your attack on-hit effects.
* Raijin's Wrath: Reveals the affected area for 10 sec and applies a 50% slow for 1 sec.
* Hiraishin: Enemy jump cooldown 7.5 → 9 sec. Jumping to an ally restores mana to that ally equal to Hiraishin's mana cost instead of restoring 200 mana to both heroes. Range: 1350 → 1275 (Evolved too).
* Urahara Set Evolved: Blink range 1350 → 1250.
* Emberbreaker: Push distance 200 → 600. Retaliation mark duration 3 → 7 sec.
* Leviathan's Grasp: Maximum pull distance 450 → 800. Healing 60% → 100% of damage dealt.
* Thunder Bastion: Counter buff duration 5 → 20 sec.
* Cinder Fang: Regeneration block 3.5 → 6 sec. Bonus window 3.5 → 8.5 sec.
* Mirror Tide: Mark duration 4 → 5 sec. Every second, a ricochet flies toward a random ally of the marked target, dealing 0.9× AGI damage and applying a 0.4 sec stun.
* Phoenix Seal: Casting an ability while marked now additionally silences the target for 2 sec.
* Constellation Coil: Projectile speed +40%, slow 35% → 45%, spiral and pull +35%, increased final pulse area.
* Funny Barrel: Damage scaling 2× → 1.5× main stat.
* Blood Pact Ring: HP cost 400 → 250. Mana restoration remains 400.
* Blood Pact Ring Evolved: While active, abilities consume 50% less mana.

## Passive Effects
* Ranged heroes now receive 50% of item on-hit effects instead of 75%. Affected: Lostvayne, Dark Repulser, Murasame, now also Samehada (mana restoration, drain and suppression) and Samehada Evolved (max HP damage).
* Samehada: Attack damage +50 → +65. Mana restoration and drain 9% → 8% of max mana.
* Samehada Evolved: Attack damage +65 → +90. Mana drain 10% → 9%.
* Envy Sin: Active shield penetration 40% → 60%.
* Philosopher's Stone: Lifesteal 18% → 20%. Evolved active grants an additional 20%.
* Core Drill: Bonus per stack 4.25% → 4.75%.
* Rhitta: STR stack duration 15 → 20 sec.
* Armament Haki: Buff now always lasts exactly 4 sec. Pauses no longer extend its duration.
* Sukuna's Finger: Healing converted into damage 40% → 50%.
* Ice Coffin: Duration 2 → 2.75 sec.
* Turbo Neko Evolved: Ally steering duration 3 → 2.5 sec.

# Dendro System

## Dendro Cores
* Lifetime: 3 → 1.75 sec.
* Cores slow enemies within 425 range by 15%.
* Burgeon and Hyperbloom damage: 1.25× → 2× core damage.
* Hitting a core always triggers its reaction, even if it expires immediately afterward.

## Items
* Deepwood Memories: Magic resistance reduction 15% → 10%. Restoration penalty 45% → 40%.
* Flower of Paradise Lost: Magic resistance reduction remains 15%. Restoration penalty 45% → 40%. Reaction bonus damage 0.75× → 1× main stat. Reaction cooldown 1 → 2 sec.
* Irminsul Branch: Ally scaling 3× → 2.5×. Self scaling 1.5× → 1×.
* Irminsul Memory: HP and mana restoration 15% → 22%. Cooldown resets now affect this item.

# Achievements & Cosmetics

## Achievements — New Career Tab
* Added a new ACHIEVEMENTS tab to the Career window, featuring progress bars and unlockable rewards.

Snowball Sniper
* Hit other players' heroes (enemies or allies) with snowballs 50 times.
* Reward: New Year Hat.

Winter Veteran
* Track your progress toward unlocking UI 2 Winter.

Achievement System
* Completing an achievement announces it in global chat to all players.
* The player also receives a short achievement banner at the top of the screen.
* Achievement progress is saved locally in the same file as the UI profile and is bound to the player's nickname.

## Styles — Effects & Attachments
* VIP effects are no longer switched using the arrow keys. All cosmetic effects are now managed through Career → STYLES.
* The STYLES page supports scrolling with the mouse wheel or dragging the scrollbar on the right.

Effects
* All former VIP effects are displayed as individual preview cards: Auras, Flame Aura, Sharingans, Electro Seal and Umbrellas.
* Click a card to equip the effect. Click it again to unequip it.
* Locked cards display a tooltip explaining their unlock requirements, such as the required VIP level or achievement.

Attachments
* Added the New Year Hat, unlocked by completing the Snowball Sniper achievement.
* The hat is attached to the hero's head and can be worn together with any cosmetic effect. It follows the hero after a swap or re-pick.

# Interface Improvements

## Window Animations
* Added fade and slide animations when opening and closing windows: Shop, Settings, Scoreboard, Career, Music, Damage Statistics, Help and Votes.
* Settings now slide in from the right.
* Voting windows drop down from the top.
* The Shop drops down from the top of the screen, the Scoreboard (F2) slides in from the left, Career rises from below.
* All UI animations are on by default and optimised for FPS; type -anim to turn them off (or back on).
* Only one top window is open at a time: opening Send Gold closes Vote kick / FF and vice versa.

## Shop
* Shop catalogue pages slide when switching between them.
* Clicked shop buttons now glow.
* Redesigned VIP page: tiers that build on each other, a light sheen sweeps the cards, the gold card has a "BEST VALUE" ribbon.

## Train Warning
* Added a new animated train spawn indicator below the Train Kills counter.
* The warning appears 10 seconds before the train spawns.
* A small train moves along a track toward the start marker, turning red during the final 3 seconds.
* The indicator is hidden when Hide UI is enabled.

## Other Interface Changes
* Gold Transfer resets the selected recipient when closed.
* Added minimap icons for Inori T2 and Natsu/Raiden alternate forms.
* Fixed the visibility of the Hide UI button.
* Moved the WOS App link field to the left side of the top bar.
* Game Info: CHAT COMMANDS is now the first page (-ff and -stopmusic moved there); pages turn with a wipe animation.
* The mouse cursor no longer jumps after clicking a UI button.
* Item and ability tooltips are wider and placed lower, so long texts stay on screen.
* Erza's Requip Frenzy stack number is shown on the buff icon.

# Lobby & Draft Changes

## Voting and Picking
* Game Mode Vote: 20 → 35 sec.
* Ban Phase: 20 → 25 sec.
* Player Pick: 10 → 15 sec per pick.

## Hero Protection
* Ricardo can now be banned again.
* Only C130, Zesu and Soul can protect Ricardo.
* Only one hero can be protected at a time.
* The protected hero can be changed once every 7 sec.

# Bug Fixes

## Hero Swapping
* Fixed an issue where hidden ability variants could appear on the new owner's ability bar after swapping heroes.
* Affected abilities included Ricardo T2, Mahoraga Q2 and other hidden ability variants.

## Other
* Takeshi: GF / GG hotkeys were swapped; Cambio cooldown overlay could get stuck.
* Starrk: zero-duration stuns no longer trigger debuff immunity or Witch Sin.

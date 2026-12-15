# Extracted Warcraft III trigger sources

Sources are byte-for-byte copies of WCT payloads with only the binary null terminator removed.
Trigger names, category membership, and order come from WTG.
Machine-readable metadata is in `trigger-manifest.json`; the resolved vJASS graph is in `dependency-manifest.json`.
Regenerate with `python tools/extract_war3_triggers.py` from the project root.

| Order | Category | Trigger | Source | Libraries/scopes | Dependencies |
| ---: | --- | --- | --- | --- | --- |
| 000 | Map Header | Map Header | [Map_Header.j](Map_Header.j) | EnvironmentRoundRules | — |
| 001 | WOS Start | Loan | [WOS_Start/Loan.j](WOS_Start/Loan.j) | GoldLoanSystem | — |
| 002 | WOS Start | Loan Copy | [WOS_Start/Loan_Copy.j](WOS_Start/Loan_Copy.j) | GoldLoanSystem | — |
| 003 | WOS Start | ShowTextCD | [WOS_Start/ShowTextCD.j](WOS_Start/ShowTextCD.j) | AllyCooldownChatPing | GearSystems, AllyHeroAbilityUI |
| 004 | WOS Start | ShowCD | [WOS_Start/ShowCD.j](WOS_Start/ShowCD.j) | AllyHeroAbilityUI | GearSystems, WOSUI, TasAbilityChargeBox, AbilityRangePreview, TooltipBuilder |
| 005 | WOS Start | TooltipBuilder | [WOS_Start/TooltipBuilder.j](WOS_Start/TooltipBuilder.j) | TooltipBuilder | — |
| 006 | WOS Start | UniversalTooltips | [WOS_Start/UniversalTooltips.j](WOS_Start/UniversalTooltips.j) | AAUniversalTooltips | GearSystems, TooltipBuilder, WOSUI |
| 007 | WOS Start | UI CAREER | [WOS_Start/UI_CAREER.j](WOS_Start/UI_CAREER.j) | WosCareerStats | AAINIT, heroicon, WOSUI, GearSystems |
| 008 | WOS Start | DefaultArmorChangeStable Copy | [WOS_Start/DefaultArmorChangeStable_Copy.j](WOS_Start/DefaultArmorChangeStable_Copy.j) | HeroUnitPanelStats | WOSPickBans, heroicon, WOSUI, TasAbilityChargeBox, EmojiStandalone |
| 009 | WOS Start | Save2 | [WOS_Start/Save2.j](WOS_Start/Save2.j) | WOS2BotCodec | — |
| 010 | WOS Start | SaveLoad | [WOS_Start/SaveLoad.j](WOS_Start/SaveLoad.j) | AAINIT | WOS2BotCodec, WOSUI, LocalMp3Player, MultiSelectUI |
| 011 | WOS Start | MusicPlayer | [WOS_Start/MusicPlayer.j](WOS_Start/MusicPlayer.j) | LocalMp3Player | WOSUI |
| 012 | WOS Start | Scoreboard | [WOS_Start/Scoreboard.j](WOS_Start/Scoreboard.j) | WosScoreboard | heroicon, WOSUI, WOSTeamMembership |
| 013 | WOS Start | ChatCommand | [WOS_Start/ChatCommand.j](WOS_Start/ChatCommand.j) | CustomImageChat | GearSystems, WOSUI |
| 014 | WOS Start | EMOTES | [WOS_Start/EMOTES.j](WOS_Start/EMOTES.j) | EmojiStandalone | GearSystems, WOSUI, CustomImageChat |
| 015 | WOS Start | Player Pick Mode | [WOS_Start/Player_Pick_Mode.j](WOS_Start/Player_Pick_Mode.j) | WOSTeamMembership | — |
| 016 | WOS Start | Captain Draft | [WOS_Start/Captain_Draft.j](WOS_Start/Captain_Draft.j) | — | — |
| 017 | WOS Start | WoS Shop Init | [WOS_Start/WoS_Shop_Init.j](WOS_Start/WoS_Shop_Init.j) | — | — |
| 018 | WOS Start | WoS Pick Init | [WOS_Start/WoS_Pick_Init.j](WOS_Start/WoS_Pick_Init.j) | WOSPickBans | GearSystems, WOSUI |
| 019 | WOS Start | Starts | [WOS_Start/Starts.j](WOS_Start/Starts.j) | — | — |
| 020 | WOS Start | INITSS | [WOS_Start/INITSS.j](WOS_Start/INITSS.j) | — | — |
| 021 | WOS Start | BuildsForChars | [WOS_Start/BuildsForChars.j](WOS_Start/BuildsForChars.j) | — | — |
| 022 | WOS Start | TestUnit | [WOS_Start/TestUnit.j](WOS_Start/TestUnit.j) | — | — |
| 023 | WOS Start | WoS Hero Icons Init | [WOS_Start/WoS_Hero_Icons_Init.j](WOS_Start/WoS_Hero_Icons_Init.j) | heroicon | LocalMp3Player, AAINIT, GearSystems, WOSUI, optional AllyHeroAbilityUI |
| 024 | WOS Start | Leave | [WOS_Start/Leave.j](WOS_Start/Leave.j) | WOSPlayerLeave | AAINIT, heroicon, GearSystems |
| 025 | WOS Start | TeamMapPings | [WOS_Start/TeamMapPings.j](WOS_Start/TeamMapPings.j) | TeamMapPings | GearSystems, WOSUI |
| 026 | WOS Start | WOSUI | [WOS_Start/WOSUI.j](WOS_Start/WOSUI.j) | WOSUI | EnvironmentRoundRules |
| 027 | WOS Start | ArenaMinimap | [WOS_Start/ArenaMinimap.j](WOS_Start/ArenaMinimap.j) | ArenaMinimap | WOSUI |
| 028 | WOS Start | AbilityRangePreview | [WOS_Start/AbilityRangePreview.j](WOS_Start/AbilityRangePreview.j) | AbilityRangePreview | AAUniversalTooltips, WOSUI, ItemsSpells |
| 029 | WOS Start | MatchVotes | [WOS_Start/MatchVotes.j](WOS_Start/MatchVotes.j) | WOSMatchVotes | heroicon, AAINIT, WOSUI, WOSPlayerLeave, WOSTeamMembership |
| 030 | WOS Start | DamageStats | [WOS_Start/DamageStats.j](WOS_Start/DamageStats.j) | DamageStats | WOSUI, GearSystems, heroicon |
| 031 | WOS Start | GoldTransfer | [WOS_Start/GoldTransfer.j](WOS_Start/GoldTransfer.j) | WOSGoldTransfer | heroicon, AAINIT, WOSUI, WOSPlayerLeave, WOSTeamMembership |
| 032 | WOS Start | KillFeed | [WOS_Start/KillFeed.j](WOS_Start/KillFeed.j) | WOSKillFeed | GearSystems, WOSUI |
| 033 | WOS Start | MultiSelectUI | [WOS_Start/MultiSelectUI.j](WOS_Start/MultiSelectUI.j) | MultiSelectUI | WOSUI |
| 034 | WOS Start | SettingsMenuUI | [WOS_Start/SettingsMenuUI.j](WOS_Start/SettingsMenuUI.j) | WOSSettingsMenu | WOSUI, AAINIT, heroicon, HeroUnitPanelStats, MultiSelectUI |
| 035 | WOS Start | TrainWarning | [WOS_Start/TrainWarning.j](WOS_Start/TrainWarning.j) | WosTrainWarning | WOSUI |
| 036 | WOS Start | RoundLog | [WOS_Start/RoundLog.j](WOS_Start/RoundLog.j) | RoundLog | WOS2BotCodec, AAINIT, GearSystems, WOSTeamMembership, optional DamageStats |
| 037 | Round End | RoundEnd | [Round_End/RoundEnd.j](Round_End/RoundEnd.j) | RoundSpells | GearSystems, EnvironmentRoundRules, AAADest, optional DamageStats |
| 038 | Systems | CastAItems | [Systems/CastAItems.j](Systems/CastAItems.j) | — | — |
| 039 | Systems | TasBox | [Systems/TasBox.j](Systems/TasBox.j) | TasAbilityChargeBox | WOSUI, optional FrameLoader |
| 040 | Systems | CastCheck | [Systems/CastCheck.j](Systems/CastCheck.j) | — | — |
| 041 | Systems | CastingCheck | [Systems/CastingCheck.j](Systems/CastingCheck.j) | — | — |
| 042 | Systems | ClickEvent | [Systems/ClickEvent.j](Systems/ClickEvent.j) | — | — |
| 043 | Systems | DecorDestroy and Erza Debuff | [Systems/DecorDestroy_and_Erza_Debuff.j](Systems/DecorDestroy_and_Erza_Debuff.j) | AAADest | GearSystems, EnvironmentRoundRules |
| 044 | Systems | Systems1 | [Systems/Systems1.j](Systems/Systems1.j) | GearSystems | GearSystems2, DebuffBars |
| 045 | Systems | Systems2 | [Systems/Systems2.j](Systems/Systems2.j) | GearSystems2 | TasAbilityChargeBox, WOSUI |
| 046 | Systems | DmgSys | [Systems/DmgSys.j](Systems/DmgSys.j) | — | — |
| 047 | Systems | AtkCancel | [Systems/AtkCancel.j](Systems/AtkCancel.j) | — | — |
| 048 | Systems | MouseMove | [Systems/MouseMove.j](Systems/MouseMove.j) | — | — |
| 049 | Systems | Death | [Systems/Death.j](Systems/Death.j) | — | — |
| 050 | Systems | silence | [Systems/silence.j](Systems/silence.j) | — | — |
| 051 | Systems | LvlUpCheck | [Systems/LvlUpCheck.j](Systems/LvlUpCheck.j) | — | — |
| 052 | Systems | LvlSelf | [Systems/LvlSelf.j](Systems/LvlSelf.j) | — | — |
| 053 | Systems | MagRes | [Systems/MagRes.j](Systems/MagRes.j) | — | — |
| 054 | Systems | PhysRes | [Systems/PhysRes.j](Systems/PhysRes.j) | — | — |
| 055 | Systems | slow | [Systems/slow.j](Systems/slow.j) | — | — |
| 056 | Systems | NeviSound | [Systems/NeviSound.j](Systems/NeviSound.j) | — | — |
| 057 | Systems | Evol1 | [Systems/Evol1.j](Systems/Evol1.j) | — | — |
| 058 | Systems | Evol2 | [Systems/Evol2.j](Systems/Evol2.j) | — | — |
| 059 | Systems | sukuna spawn | [Systems/sukuna_spawn.j](Systems/sukuna_spawn.j) | — | — |
| 060 | Systems | ESC | [Systems/ESC.j](Systems/ESC.j) | — | — |
| 061 | Systems | Killme | [Systems/Killme.j](Systems/Killme.j) | KillmeProgress | GearSystems, WOSUI |
| 062 | Systems | AnimCheck | [Systems/AnimCheck.j](Systems/AnimCheck.j) | — | — |
| 063 | Systems | hpset | [Systems/hpset.j](Systems/hpset.j) | — | — |
| 064 | Systems | mpset | [Systems/mpset.j](Systems/mpset.j) | — | — |
| 065 | Systems | ArrowLeft | [Systems/ArrowLeft.j](Systems/ArrowLeft.j) | — | — |
| 066 | Systems | ArrowUp | [Systems/ArrowUp.j](Systems/ArrowUp.j) | — | — |
| 067 | Systems | ArrowDown | [Systems/ArrowDown.j](Systems/ArrowDown.j) | — | — |
| 068 | Systems | ArrowRight | [Systems/ArrowRight.j](Systems/ArrowRight.j) | — | — |
| 069 | Systems | ButtonPressed | [Systems/ButtonPressed.j](Systems/ButtonPressed.j) | — | — |
| 070 | Systems | ButtonPressed ESC | [Systems/ButtonPressed_ESC.j](Systems/ButtonPressed_ESC.j) | — | — |
| 071 | Systems | ButtonUnPressed_ESC | [Systems/ButtonUnPressed_ESC.j](Systems/ButtonUnPressed_ESC.j) | — | — |
| 072 | Systems | EnterBase | [Systems/EnterBase.j](Systems/EnterBase.j) | — | — |
| 073 | Systems | EnterRegion | [Systems/EnterRegion.j](Systems/EnterRegion.j) | — | — |
| 074 | Systems | LeavesBase | [Systems/LeavesBase.j](Systems/LeavesBase.j) | — | — |
| 075 | Systems | LeavesRegion | [Systems/LeavesRegion.j](Systems/LeavesRegion.j) | — | — |
| 076 | Systems | ItemCupOfTea | [Systems/ItemCupOfTea.j](Systems/ItemCupOfTea.j) | — | — |
| 077 | Systems | ItemEnter | [Systems/ItemEnter.j](Systems/ItemEnter.j) | — | — |
| 078 | Systems | ItemLeave | [Systems/ItemLeave.j](Systems/ItemLeave.j) | — | — |
| 079 | Systems | DebuffBars | [Systems/DebuffBars.j](Systems/DebuffBars.j) | DebuffBars | — |
| 080 | Items | Items | [Items/Items.j](Items/Items.j) | ItemsSpells | GearSystems |
| 081 | Items | ItemsAnime | [Items/ItemsAnime.j](Items/ItemsAnime.j) | — | — |
| 082 | Items | ItemsElements | [Items/ItemsElements.j](Items/ItemsElements.j) | — | — |
| 083 | Items | SnowballItem | [Items/SnowballItem.j](Items/SnowballItem.j) | SnowballItem | GearSystems, GearSystems2, FrostnovaSpells, ItemsSpells, optional WosCareerStats |
| 084 | Heroes | Toji | [Heroes/Toji.j](Heroes/Toji.j) | TojiSpells | GearSystems |
| 085 | Heroes | Raiden | [Heroes/Raiden.j](Heroes/Raiden.j) | RaidenSpells | GearSystems |
| 086 | Heroes | Frieren | [Heroes/Frieren.j](Heroes/Frieren.j) | FrierenSpells | GearSystems |
| 087 | Heroes | Ainz | [Heroes/Ainz.j](Heroes/Ainz.j) | AinzSpells | GearSystems |
| 088 | Heroes | Laxus | [Heroes/Laxus.j](Heroes/Laxus.j) | LaxusSpells | GearSystems, NatsuSpells |
| 089 | Heroes | Brandish | [Heroes/Brandish.j](Heroes/Brandish.j) | BrandishSpells | GearSystems |
| 090 | Heroes | Patriot | [Heroes/Patriot.j](Heroes/Patriot.j) | PatriotSpells | GearSystems, optional WOSKillFeed |
| 091 | Heroes | Asta | [Heroes/Asta.j](Heroes/Asta.j) | AstaSpells | GearSystems |
| 092 | Heroes | Gojo | [Heroes/Gojo.j](Heroes/Gojo.j) | GojoSpells | GearSystems |
| 093 | Heroes | Bambietta | [Heroes/Bambietta.j](Heroes/Bambietta.j) | BambiettaSpells | GearSystems |
| 094 | Heroes | Kirito | [Heroes/Kirito.j](Heroes/Kirito.j) | KiritoSpells | GearSystems |
| 095 | Heroes | Alucard | [Heroes/Alucard.j](Heroes/Alucard.j) | AlucardSpells | GearSystems |
| 096 | Heroes | Starrk | [Heroes/Starrk.j](Heroes/Starrk.j) | StarrkSpells | GearSystems |
| 097 | Heroes | Takeshi | [Heroes/Takeshi.j](Heroes/Takeshi.j) | TakeshiSpells | GearSystems |
| 098 | Heroes | Barragan | [Heroes/Barragan.j](Heroes/Barragan.j) | BarraganSpells | GearSystems |
| 099 | Heroes | Mahoraga | [Heroes/Mahoraga.j](Heroes/Mahoraga.j) | MahoragaSpells | GearSystems |
| 100 | Heroes | Harribel | [Heroes/Harribel.j](Heroes/Harribel.j) | HarribelSpells | GearSystems |
| 101 | Heroes | Tsuna | [Heroes/Tsuna.j](Heroes/Tsuna.j) | TsunaSpells | GearSystems |
| 102 | Heroes | Rimuru | [Heroes/Rimuru.j](Heroes/Rimuru.j) | RimuruSpells | GearSystems |
| 103 | Heroes | DarkShiki | [Heroes/DarkShiki.j](Heroes/DarkShiki.j) | DarkShikiSpells | GearSystems |
| 104 | Heroes | BazzB | [Heroes/BazzB.j](Heroes/BazzB.j) | BazzBSpells | GearSystems |
| 105 | Heroes | Neuvillette | [Heroes/Neuvillette.j](Heroes/Neuvillette.j) | NeuvilletteSpells | GearSystems |
| 106 | Heroes | Okarun | [Heroes/Okarun.j](Heroes/Okarun.j) | OkarunSpells | GearSystems |
| 107 | Heroes | Akainu | [Heroes/Akainu.j](Heroes/Akainu.j) | AkainuSpells | GearSystems |
| 108 | Heroes | Inori | [Heroes/Inori.j](Heroes/Inori.j) | InoriSpells | GearSystems |
| 109 | Heroes | Kenjaku | [Heroes/Kenjaku.j](Heroes/Kenjaku.j) | KenjakuSpells | GearSystems |
| 110 | Heroes | AlterSaber | [Heroes/AlterSaber.j](Heroes/AlterSaber.j) | AlterSaberSpells | GearSystems, TasAbilityChargeBox |
| 111 | Heroes | Natsu | [Heroes/Natsu.j](Heroes/Natsu.j) | NatsuSpells | GearSystems |
| 112 | Heroes | Kyoraku | [Heroes/Kyoraku.j](Heroes/Kyoraku.j) | KyorakuSpells | GearSystems |
| 113 | Heroes | Tomioka | [Heroes/Tomioka.j](Heroes/Tomioka.j) | TomiokaSpells | GearSystems |
| 114 | Erza | ErzaQ | [Heroes/Erza/ErzaQ.j](Heroes/Erza/ErzaQ.j) | ErzaQSpells | GearSystems, ErzaTSpells |
| 115 | Erza | ErzaW | [Heroes/Erza/ErzaW.j](Heroes/Erza/ErzaW.j) | ErzaWSpells | GearSystems, ErzaTSpells |
| 116 | Erza | ErzaE | [Heroes/Erza/ErzaE.j](Heroes/Erza/ErzaE.j) | ErzaESpells | GearSystems, ErzaTSpells |
| 117 | Erza | ErzaR | [Heroes/Erza/ErzaR.j](Heroes/Erza/ErzaR.j) | ErzaRSpells | GearSystems |
| 118 | Erza | ErzaT | [Heroes/Erza/ErzaT.j](Heroes/Erza/ErzaT.j) | ErzaTSpells | GearSystems |
| 119 | Erza | ErzaG2 Nakagami | [Heroes/Erza/ErzaG2_Nakagami.j](Heroes/Erza/ErzaG2_Nakagami.j) | ErzaG1Spells | GearSystems |
| 120 | Erza | ErzaG2 Fairy | [Heroes/Erza/ErzaG2_Fairy.j](Heroes/Erza/ErzaG2_Fairy.j) | ErzaG2Spells | GearSystems |
| 121 | Erza | ErzaBase | [Heroes/Erza/ErzaBase.j](Heroes/Erza/ErzaBase.j) | ErzaBase | GearSystems, ErzaQSpells |
| 122 | Heroes | Milim | [Heroes/Milim.j](Heroes/Milim.j) | MilimSpells | GearSystems, WOSUI |
| 123 | Heroes | Crocodile | [Heroes/Crocodile.j](Heroes/Crocodile.j) | CrocodileSpells | GearSystems, GearSystems2, AAADest, TasAbilityChargeBox |
| 124 | Heroes | Frostnova | [Heroes/Frostnova.j](Heroes/Frostnova.j) | FrostnovaSpells | GearSystems, AAADest |
| 125 | Heroes | Altair | [Heroes/Altair.j](Heroes/Altair.j) | AltairSpells | GearSystems, AAADest |
| 126 | Heroes | Nahida | [Heroes/Nahida.j](Heroes/Nahida.j) | NahidaSpells | GearSystems, AAADest |
| 127 | Heroes | Ricardo | [Heroes/Ricardo.j](Heroes/Ricardo.j) | RicardoSpells | GearSystems, AAADest |
| 128 | Heroes | Chen | [Heroes/Chen.j](Heroes/Chen.j) | ChenSpells | GearSystems, AAADest |

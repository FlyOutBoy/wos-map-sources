# Production UI frame inventory

Generated from active source in triggers/. Commented prototypes are excluded.
FRAME roots can migrate to WOSUI; SIMPLEFRAME roots retain a native simple parent.

## triggers/Heroes/Inori.j

17 creation/TOC sites.

| Line | Function | Creation |
|---|---|---|
| 2695 | InoriG_Start | `set inori_frame_pas1[k2] = WUI_Window("WOSInoriWeapons", main_frame, 0, 0)` |
| 2702 | InoriG_Start | `set inori_frame_pas2[k2] = BlzCreateFrameByType("BACKDROP", "Port", inori_frame_pas1[k2], "", 0)` |
| 2706 | InoriG_Start | `set inori_frame_pas3[k2] = BlzCreateFrameByType("BACKDROP", "Port", inori_frame_pas1[k2], "", 0)` |
| 2712 | InoriG_Start | `set inori_frame_pas4[k2] = BlzCreateFrameByType("BACKDROP", "SS", inori_frame_pas1[k2], "", 0)` |
| 2716 | InoriG_Start | `set inori_frame_pas5[k2] = BlzCreateFrameByType("BUTTON", "MyIconButton", inori_frame_pas1[k2], "ScoreScreenTabButtonTemplate", 0)` |
| 2721 | InoriG_Start | `set inori_frame_pas6[k2] = BlzCreateFrameByType("BACKDROP", "SS", inori_frame_pas1[k2], "", 0)` |
| 2725 | InoriG_Start | `set inori_frame_pas7[k2] = BlzCreateFrameByType("BUTTON", "MyIconButton", inori_frame_pas1[k2], "ScoreScreenTabButtonTemplate", 0)` |
| 2728 | InoriG_Start | `set inori_frame_pas8[k2] = BlzCreateFrameByType("SPRITE", "justAName", inori_frame_pas1[k2], "WarCraftIIILogo", 0)` |
| 2736 | InoriG_Start | `set inori_frame_pas9[k2] = BlzCreateFrameByType("BACKDROP", "SS", inori_frame_pas1[k2], "", 0)` |
| 2740 | InoriG_Start | `set inori_frame_pas10[k2] = BlzCreateFrameByType("BUTTON", "MyIconButton", inori_frame_pas1[k2], "ScoreScreenTabButtonTemplate", 0)` |
| 2745 | InoriG_Start | `set inori_frame_pas11[k2] = BlzCreateFrameByType("BACKDROP", "SS", inori_frame_pas1[k2], "", 0)` |
| 2749 | InoriG_Start | `set inori_frame_pas12[k2] = BlzCreateFrameByType("BUTTON", "MyIconButton", inori_frame_pas1[k2], "ScoreScreenTabButtonTemplate", 0)` |
| 2754 | InoriG_Start | `set inori_frame_pas13[k2] = BlzCreateFrameByType("TEXT", "WOSInoriWeaponText", inori_frame_pas1[k2], "", 0)` |
| 2761 | InoriG_Start | `set inori_frame_pas14[k2] = BlzCreateFrameByType("TEXT", "WOSInoriWeaponText", inori_frame_pas1[k2], "", 1)` |
| 2783 | InoriG_Start | `set inori_frame_pas8[k2] = BlzCreateFrameByType("BACKDROP", "WOSInoriCloseGlyph", inori_frame_pas11[k2], "", 0)` |
| 2791 | InoriG_Start | `set inori_frame_pas8[k2] = BlzCreateFrameByType("BACKDROP", "WOSInoriZoom", inori_frame_pas1[k2], "", 0)` |
| 2798 | InoriG_Start | `set inori_frame_pas8[k2] = BlzCreateFrameByType("BACKDROP", "WOSInoriZoom", inori_frame_pas1[k2], "", 1)` |

## triggers/Heroes/Kenjaku.j

4 creation/TOC sites.

| Line | Function | Creation |
|---|---|---|
| 1180 | KenjakuR_Start | `set frame0_pas1[k2] = BlzCreateFrameByType("SIMPLEFRAME", "2Face", WUI_GetSimpleRoot(), "", 0)` |
| 1186 | KenjakuR_Start | `set frame0_pas2[k2] = BlzCreateFrameByType("SIMPLESTATUSBAR", "2FaceBackGround", frame0_pas1[k2], "", 0)` |
| 1187 | KenjakuR_Start | `set frame0_pas3[k2] = BlzCreateFrameByType("SIMPLESTATUSBAR", "2FaceForeGround", frame0_pas2[k2], "", 0)` |
| 1193 | KenjakuR_Start | `call WUI_SimpleBorder(frame0_pas1[k2])` |

## triggers/Heroes/Kyoraku.j

6 creation/TOC sites.

| Line | Function | Creation |
|---|---|---|
| 1839 | Loop_KyorakuT | `set frame_KyorBankai12[k2] = WUI_Window("WOSKyorakuHelp", main_frame, 0, 0)` |
| 1849 | Loop_KyorakuT | `set frame_KyorBankai7[k2] = BlzCreateFrameByType("TEXT", "WOSKyorakuHelpText", frame_KyorBankai12[k2], "", 0)` |
| 1858 | Loop_KyorakuT | `set frame_KyorBankai8[k2] = BlzCreateFrameByType("BUTTON", "MyIconButton", main_frame, "ScoreScreenTabButtonTemplate", 0)` |
| 1861 | Loop_KyorakuT | `set frame_KyorBankai9[k2] = BlzCreateFrameByType("BUTTON", "MyIconButton", main_frame, "ScoreScreenTabButtonTemplate", 0)` |
| 1865 | Loop_KyorakuT | `set frame_KyorBankai10[k2] = BlzCreateFrameByType("BACKDROP", "MyIconButtonIcon", frame_KyorBankai8[k2], "", 0)` |
| 1869 | Loop_KyorakuT | `set frame_KyorBankai11[k2] = BlzCreateFrameByType("BACKDROP", "MyIconButtonIcon", frame_KyorBankai9[k2], "", 0)` |

## triggers/Items/Items.j

3 creation/TOC sites.

| Line | Function | Creation |
|---|---|---|
| 5095 | CoffinFrames | `set ItemsAnime_CoffinChange[slot] = BlzCreateFrameByType("BUTTON", "WOSCoffinChange", WUI_GetRoot(), "", slot)` |
| 5098 | CoffinFrames | `set back = BlzCreateFrameByType("BACKDROP", "WOSCoffinChangeBack", ItemsAnime_CoffinChange[slot], "", slot)` |
| 5103 | CoffinFrames | `set text = BlzCreateFrameByType("TEXT", "WOSCoffinChangeText", ItemsAnime_CoffinChange[slot], "", slot)` |

## triggers/Systems/DecorDestroy_and_Erza_Debuff.j

10 creation/TOC sites.

| Line | Function | Creation |
|---|---|---|
| 1234 | ErzaBar_Start | `set frame2_pas1[k2] = WUI_Window("WOSErzaOrigin", main_frame, 0, 0)` |
| 1241 | ErzaBar_Start | `set frame2_pas2[k2] = BlzCreateFrameByType("BACKDROP", "WOSOriginBack", frame2_pas1[k2], "", 0)` |
| 1247 | ErzaBar_Start | `set frame2_pas3[k2] = BlzCreateFrameByType("STATUSBAR", "", frame2_pas1[k2], "", 0)` |
| 1249 | ErzaBar_Start | `set frame2_red[k2] = BlzCreateFrameByType("BACKDROP", "WOSOriginPhys", frame2_pas1[k2], "", 0)` |
| 1254 | ErzaBar_Start | `set frame2_blue[k2] = BlzCreateFrameByType("BACKDROP", "WOSOriginMag", frame2_pas1[k2], "", 0)` |
| 1259 | ErzaBar_Start | `set frame2_pas4[k2] = BlzCreateFrameByType("BACKDROP", "SS", frame2_pas1[k2], "", 0)` |
| 1264 | ErzaBar_Start | `set frame2_pas5[k2] = BlzCreateFrameByType("BACKDROP", "SS", frame2_pas1[k2], "", 0)` |
| 1269 | ErzaBar_Start | `set frame2_pas6[k2] = BlzCreateFrameByType("TEXT", "MyPlayerName", frame2_pas1[k2], "", 0)` |
| 1276 | ErzaBar_Start | `set frame2_pas7[k2] = BlzCreateFrameByType("TEXT", "MyPlayerName", frame2_pas1[k2], "", 0)` |
| 1286 | ErzaBar_Start | `set frame2_pas8[k2] = BlzCreateFrameByType("SPRITE", "justAName", frame2_pas1[k2], "WarCraftIIILogo", 0)` |

## triggers/Systems/Killme.j

3 creation/TOC sites.

| Line | Function | Creation |
|---|---|---|
| 215 | KM_CreateBar | `set KM_Panel = BlzCreateFrameByType("BACKDROP", "WOSKillmeProgress", WUI_GetRoot(), "", 0)` |
| 220 | KM_CreateBar | `set KM_Fill = BlzCreateFrameByType("BACKDROP", "WOSKillmeFill", KM_Panel, "", 0)` |
| 225 | KM_CreateBar | `set KM_Text = BlzCreateFrameByType("TEXT", "WOSKillmeTime", KM_Panel, "", 0)` |

## triggers/Systems/Systems1.j

5 creation/TOC sites.

| Line | Function | Creation |
|---|---|---|
| 872 | WOS_MiniBuild | `set WOS_SukunaMiniZone = BlzCreateFrameByType("BACKDROP", "WOSMiniSukunaZone", WOS_MiniMap, "", 0)` |
| 877 | WOS_MiniBuild | `set WOS_SukunaMiniIcon = BlzCreateFrameByType("BACKDROP", "WOSMiniSukuna", WOS_MiniMap, "", 0)` |
| 911 | WOS_MiniBuild | `set WOS_MiniArrow[k] = BlzCreateFrameByType("BACKDROP", "WOSMiniHeroArrow", WOS_MiniMap, "", k)` |
| 917 | WOS_MiniBuild | `set WOS_MiniRingFrame[k] = BlzCreateFrameByType("BACKDROP", "WOSMiniHeroRing", WOS_MiniMap, "", k)` |
| 921 | WOS_MiniBuild | `set WOS_MiniFace[k] = BlzCreateFrameByType("BACKDROP", "WOSMiniHeroFace", WOS_MiniRingFrame[k], "", k)` |

## triggers/Systems/Systems2.j

2 creation/TOC sites.

| Line | Function | Creation |
|---|---|---|
| 831 | CreateAllyCDFrame_Slot | `set FrameCD_Icon[ctx] = BlzCreateFrameByType("SIMPLEFRAME", "AllyIcon", origin, "2Face", 0)` |
| 837 | CreateAllyCDFrame_Slot | `set FrameCD_Cooldown[ctx] = BlzCreateFrameByType("SIMPLEFRAME", "AllyCD", origin, "2Cooldown", 0)` |

## triggers/Systems/TasBox.j

3 creation/TOC sites.

| Line | Function | Creation |
|---|---|---|
| 48 | CreatePortraitLabel | `local framehandle box = WUI_Panel("TasPortraitChargeBox", portrait, BOX_SIZE, BOX_SIZE)` |
| 49 | CreatePortraitLabel | `local framehandle text = BlzCreateFrameByType("TEXT", "TasPortraitChargeText", box, "", 0)` |
| 50 | CreatePortraitLabel | `local framehandle edge = WUI_Border("TasPortraitChargeEdge", box)` |

## triggers/WOS_Start/Captain_Draft.j

13 creation/TOC sites.

| Line | Function | Creation |
|---|---|---|
| 244 | CaptainDraft_CreateVoteWindow | `set CaptainDraftVoteWindow = WUI_Window("WOSDraftVote", WUI_GetRoot(), 0, 9480)` |
| 248 | CaptainDraft_CreateVoteWindow | `set CaptainDraftVoteTitle = BlzCreateFrameByType("TEXT", "WOSDraftVoteTitle", CaptainDraftVoteWindow, "", 0)` |
| 260 | CaptainDraft_CreateVoteWindow | `set CaptainDraftVoteCounts = BlzCreateFrameByType("TEXT", "WOSDraftVoteCounts", CaptainDraftVoteWindow, "", 0)` |
| 717 | CaptainDraft_CreateUI | `set CaptainDraftStatus = BlzCreateFrameByType("TEXT", "CaptainDraftStatus", CaptainDraftPanel, "", 9501)` |
| 724 | CaptainDraft_CreateUI | `set CaptainDraftBanLabel = BlzCreateFrameByType("TEXT", "CaptainDraftBanLabel", CaptainDraftPanel, "", 9502)` |
| 732 | CaptainDraft_CreateUI | `set CaptainDraftBanButton[i] = BlzCreateFrameByType("BUTTON", "CaptainDraftBanButton", CaptainDraftPanel, "WOSIconButtonTemplate", 9510 + i)` |
| 736 | CaptainDraft_CreateUI | `set CaptainDraftBanIcon[i] = BlzCreateFrameByType("BACKDROP", "CaptainDraftBanIcon", CaptainDraftBanButton[i], "", 9520 + i)` |
| 739 | CaptainDraft_CreateUI | `set tooltip = WUI_Window("CaptainDraftBanTooltip", CaptainDraftPanel, 0, 9550 + i)` |
| 744 | CaptainDraft_CreateUI | `set tooltipText = BlzCreateFrameByType("TEXT", "CaptainDraftBanTooltipText", tooltip, "", 9560 + i)` |
| 753 | CaptainDraft_CreateUI | `set CaptainDraftBanHighlight[i] = BlzCreateFrameByType("SPRITE", "CaptainDraftBanHighlight", CaptainDraftPanel, "WarCraftIIILogo", 9570 + i)` |
| 767 | CaptainDraft_CreateUI | `set CaptainDraftClaimHover[i] = BlzCreateFrameByType("BACKDROP", "CaptainDraftClaimZoom", FRAME_MAIN, "", 9590 + i)` |
| 781 | CaptainDraft_CreateUI | `set CaptainDraftLogPlate = BlzCreateFrameByType("BACKDROP", "CaptainDraftLogPlate", FRAME_MAIN, "", 0)` |
| 787 | CaptainDraft_CreateUI | `set CaptainDraftLogText = BlzCreateFrameByType("TEXT", "CaptainDraftLogText", CaptainDraftLogPlate, "", 0)` |

## triggers/WOS_Start/ChatCommand.j

11 creation/TOC sites.

| Line | Function | Creation |
|---|---|---|
| 694 | CreateEmojiFeed | `set EmojiFeedName[i] = BlzCreateFrameByType("TEXT", "NativeEmojiFeedName", WUI_GetRoot(), "", 0)` |
| 701 | CreateEmojiFeed | `set EmojiFeedIcon[i] = BlzCreateFrameByType("BACKDROP", "NativeEmojiFeedIcon", WUI_GetRoot(), "", 0)` |
| 717 | CreateEmojiPalette | `set EmojiToggle = BlzCreateFrameByType("BUTTON", "NativeEmojiToggle", WUI_GetInfoRoot(), "", 0)` |
| 720 | CreateEmojiPalette | `set EmojiToggleIcon = BlzCreateFrameByType("BACKDROP", "NativeEmojiToggleIcon", EmojiToggle, "", 0)` |
| 726 | CreateEmojiPalette | `set EmojiMuteButton = BlzCreateFrameByType("BUTTON", "NativeEmojiMuteButton", WUI_GetInfoRoot(), "", 0)` |
| 728 | CreateEmojiPalette | `set EmojiMuteIcon = WUI_Panel("WOSChatMuteButtonBack", EmojiMuteButton, 0.023, 0.023)` |
| 732 | CreateEmojiPalette | `set EmojiMuteIcon = BlzCreateFrameByType("BACKDROP", "NativeEmojiMuteIcon", EmojiMuteButton, "", 0)` |
| 740 | CreateEmojiPalette | `set EmojiPanel = WUI_Window("WOSChatEmojiWindow", WUI_GetRoot(), 1, 0)` |
| 761 | CreateEmojiPalette | `set EmojiButton[i] = BlzCreateFrameByType("BUTTON", "NativeEmojiButton", WUI_GetRoot(), "WOSIconButtonTemplate", 0)` |
| 767 | CreateEmojiPalette | `set EmojiButtonIcon[i] = BlzCreateFrameByType("BACKDROP", "NativeEmojiButtonIcon", EmojiButton[i], "", 0)` |
| 785 | CreateEmojiPalette | `set EmojiPageText = BlzCreateFrameByType("TEXT", "WOSChatEmojiPage", WUI_GetRoot(), "", 0)` |

## triggers/WOS_Start/DamageStats.j

16 creation/TOC sites.

| Line | Function | Creation |
|---|---|---|
| 2097 | DS_Text | `local framehandle f = BlzCreateFrameByType("TEXT","DamageStatsText",parent,"",0)` |
| 2108 | DS_Edge | `local framehandle f = BlzCreateFrameByType("BACKDROP","DamageStatsOutline",parent,"",0)` |
| 2121 | DS_CreateGameTip | `local framehandle text = BlzCreateFrameByType("TEXT","DamageStatsGameTip",box,"",0)` |
| 2136 | DS_CreateSensor | `local framehandle f = BlzCreateFrameByType("FRAME","DamageStatsHoverSensor",owner,"",0)` |
| 2145 | DS_Background | `local framehandle fill = BlzCreateFrameByType("BACKDROP","DamageStatsBackground",parent,"",0)` |
| 2192 | DS_CreateRow | `set DS_Row[r] = BlzCreateFrameByType("BUTTON","DamageStatsRow",parent,"",r)` |
| 2206 | DS_CreateRow | `set DS_BarBack[r] = BlzCreateFrameByType("BACKDROP","DamageStatsBarBack",DS_Row[r],"",r)` |
| 2216 | DS_CreateRow | `set DS_Portrait[r] = BlzCreateFrameByType("BACKDROP","DamageStatsPortrait",DS_Row[r],"",r)` |
| 2230 | DS_CreateRow | `set DS_SourceRowIcon[r] = BlzCreateFrameByType("GLUEBUTTON","DamageStatsSourceRow",DS_Row[r],"",r)` |
| 2233 | DS_CreateRow | `set DS_SourceRowArt[r] = BlzCreateFrameByType("BACKDROP","DamageStatsSourceRowArt",DS_SourceRowIcon[r],"",r)` |
| 2243 | DS_CreateRow | `set DS_Icon[slot] = BlzCreateFrameByType("GLUEBUTTON","DamageStatsSourceCell",DS_Row[r],"",0)` |
| 2244 | DS_CreateRow | `set DS_Art[slot] = BlzCreateFrameByType("BACKDROP","DamageStatsSourceArt",DS_Icon[slot],"",0)` |
| 2247 | DS_CreateRow | `set DS_Number[slot] = BlzCreateFrameByType("TEXT","DamageStatsText",DS_Icon[slot],"",0)` |
| 2301 | DS_Build | `set DS_Small = BlzCreateFrameByType("FRAME","DamageStatsCompact",WUI_GetTopActionOwner(),"",0)` |
| 2320 | DS_Build | `set DS_Large = BlzCreateFrameByType("FRAME","DamageStatsDetails",WUI_GetTopActionOwner(),"",0)` |
| 2392 | DS_Build | `set DS_TooltipText = BlzCreateFrameByType("TEXT","DamageStatsSourceTooltip",DS_Tooltip,"",0)` |

## triggers/WOS_Start/DefaultArmorChangeStable_Copy.j

19 creation/TOC sites.

| Line | Function | Creation |
|---|---|---|
| 150 | UNITSTAT_CreateToolbar | `set UNITSTAT_Shop = BlzCreateFrameByType("BUTTON", "WOSShopToolbar", WUI_GetInfoRoot(), "", 0)` |
| 152 | UNITSTAT_CreateToolbar | `set icon = BlzCreateFrameByType("BACKDROP", "WOSShopToolbarIcon", UNITSTAT_Shop, "", 0)` |
| 162 | UNITSTAT_CreateToolbar | `set UNITSTAT_Emotes = BlzCreateFrameByType("BUTTON", "WOSEmotesToolbar", WUI_GetInfoRoot(), "", 0)` |
| 164 | UNITSTAT_CreateToolbar | `set icon = BlzCreateFrameByType("BACKDROP", "WOSEmotesToolbarIcon", UNITSTAT_Emotes, "", 0)` |
| 180 | UNITSTAT_Text | `local framehandle text = BlzCreateFrameByType("TEXT", name, parent, "", 0)` |
| 195 | UNITSTAT_WidgetCreate | `set UNITSTAT_Widget[index] = BlzCreateFrameByType("BUTTON", "WOSStatWidget", UNITSTAT_Root, "", index)` |
| 202 | UNITSTAT_WidgetCreate | `set icon = BlzCreateFrameByType("BACKDROP", "WOSStatIcon", UNITSTAT_Widget[index], "", index)` |
| 207 | UNITSTAT_WidgetCreate | `set UNITSTAT_Value[index] = BlzCreateFrameByType("TEXT", "WOSStatValue", UNITSTAT_Widget[index], "", index)` |
| 1098 | UNITSTAT_CreateUI | `set UNITSTAT_LevelBadge = BlzCreateFrameByType("BACKDROP", "WOSSelectedUnitLevelBadge", UNITSTAT_Root, "", 0)` |
| 1101 | UNITSTAT_CreateUI | `set UNITSTAT_Lock = BlzCreateFrameByType("BACKDROP", "WOSSelectedUnitLock", UNITSTAT_Widget[6], "", 0)` |
| 1110 | UNITSTAT_CreateUI | `set UNITSTAT_Level = BlzCreateFrameByType("TEXT", "WOSSelectedUnitLevel", UNITSTAT_LevelBadge, "", 0)` |
| 1150 | UNITSTAT_CreateUI | `set UNITSTAT_PrimaryMark[i] = BlzCreateFrameByType("BACKDROP", "WOSStatPrimaryMark", UNITSTAT_Widget[3 + i], "", i)` |
| 1164 | UNITSTAT_CreateUI | `set UNITSTAT_PortraitHit = BlzCreateFrameByType("BUTTON", "WOSPortraitHit", WUI_GetRoot(), "", 0)` |
| 1175 | UNITSTAT_CreateUI | `set UNITSTAT_PortraitTipText = BlzCreateFrameByType("TEXT", "WOSPortraitTipText", UNITSTAT_PortraitTip, "", 0)` |
| 1237 | UNITSTAT_CreateUI | `set back = BlzCreateFrameByType("BACKDROP", "WOSVitalsBack", UNITSTAT_Root, "", i)` |
| 1251 | UNITSTAT_CreateUI | `set UNITSTAT_Regen[i] = BlzCreateFrameByType("TEXT", "WOSVitalsRegen", UNITSTAT_Root, "", i)` |
| 1260 | UNITSTAT_CreateUI | `set UNITSTAT_Widget[7] = BlzCreateFrameByType("BUTTON", "WOSGoldHover", WUI_GetRoot(), "", 0)` |
| 1267 | UNITSTAT_CreateUI | `set back = BlzCreateFrameByType("BACKDROP", "WOSGoldIcon", UNITSTAT_Widget[7], "", 0)` |
| 1277 | UNITSTAT_CreateUI | `set UNITSTAT_Tooltip = WUI_Panel("WOSStatTooltip", WUI_GetRoot(), 0.225, 0.104)` |

## triggers/WOS_Start/EMOTES.j

8 creation/TOC sites.

| Line | Function | Creation |
|---|---|---|
| 620 | CreatePanel | `set EmojiPanel = BlzCreateFrameByType("BACKDROP", "WOSEmoteWheel", WUI_GetRoot(), "", 0)` |
| 630 | CreatePanel | `set EmojiCloseButton = BlzCreateFrameByType("BUTTON", "WosEmojiCloseButton", WUI_GetRoot(), "WOSIconButtonTemplate", 0)` |
| 636 | CreatePanel | `set EmojiCloseIcon = BlzCreateFrameByType("BACKDROP", "WosEmojiCloseIcon", EmojiCloseButton, "", 0)` |
| 642 | CreatePanel | `set EmojiCooldownText = BlzCreateFrameByType("TEXT", "WosEmojiCooldownText", WUI_GetRoot(), "", 0)` |
| 660 | CreatePanel | `set EmojiButton[i] = BlzCreateFrameByType("BUTTON", "WosEmojiButton", WUI_GetRoot(), "WOSIconButtonTemplate", 0)` |
| 667 | CreatePanel | `set EmojiButtonIcon[i] = BlzCreateFrameByType("BACKDROP", "WosEmojiButtonIcon", EmojiButton[i], "", 0)` |
| 677 | CreatePanel | `set EmojiHoverGlow = BlzCreateFrameByType("BACKDROP", "WosEmojiHoverGlow", WUI_GetRoot(), "", 0)` |
| 687 | CreatePanel | `set EmojiPageText = BlzCreateFrameByType("TEXT", "WosEmojiPageText", WUI_GetRoot(), "", 0)` |

## triggers/WOS_Start/GoldTransfer.j

15 creation/TOC sites.

| Line | Function | Creation |
|---|---|---|
| 478 | GT_Build | `set part = BlzCreateFrameByType("BACKDROP", "WOSGoldIcon", GT_Button, "", 0)` |
| 487 | GT_Build | `set GT_Panel = WUI_Window("WOSGoldSend", root, 0, 0)` |
| 494 | GT_Build | `set GT_Title = BlzCreateFrameByType("TEXT", "WOSGoldTitle", GT_Panel, "", 0)` |
| 502 | GT_Build | `set GT_Body = BlzCreateFrameByType("TEXT", "WOSGoldBody", GT_Panel, "", 0)` |
| 507 | GT_Build | `set GT_Empty = BlzCreateFrameByType("TEXT", "WOSGoldEmpty", GT_Panel, "", 0)` |
| 519 | GT_Build | `set GT_RowSel[i] = BlzCreateFrameByType("BACKDROP", "WOSGoldAllyPicked", GT_Row[i], "", 0)` |
| 524 | GT_Build | `set GT_RowIcon[i] = BlzCreateFrameByType("BACKDROP", "WOSGoldAllyIcon", GT_Row[i], "", 0)` |
| 527 | GT_Build | `set GT_RowText[i] = BlzCreateFrameByType("TEXT", "WOSGoldAllyName", GT_Row[i], "", 0)` |
| 532 | GT_Build | `set GT_RowMax[i] = BlzCreateFrameByType("TEXT", "WOSGoldAllyMax", GT_Row[i], "", 0)` |
| 554 | GT_Build | `set GT_EditHint = BlzCreateFrameByType("TEXT", "WOSGoldEditHint", GT_Panel, "", 0)` |
| 560 | GT_Build | `set GT_Info = BlzCreateFrameByType("TEXT", "WOSGoldInfo", GT_Panel, "", 0)` |
| 566 | GT_Build | `set GT_AmountText = BlzCreateFrameByType("TEXT", "WOSGoldAmount", GT_Panel, "", 0)` |
| 578 | GT_Build | `set GT_Send = BlzCreateFrameByType("BUTTON", "WOSGoldSendButton", GT_Panel, "", 0)` |
| 580 | GT_Build | `set GT_SendFill = BlzCreateFrameByType("BACKDROP", "WOSGoldSendFill", GT_Send, "", 0)` |
| 584 | GT_Build | `set GT_SendText = BlzCreateFrameByType("TEXT", "WOSGoldSendText", GT_Send, "", 0)` |

## triggers/WOS_Start/KillFeed.j

1 creation/TOC sites.

| Line | Function | Creation |
|---|---|---|
| 462 | KF_Backdrop | `local framehandle f = BlzCreateFrameByType("BACKDROP", name, WUI_GetRoot(), "", s)` |

## triggers/WOS_Start/MatchVotes.j

9 creation/TOC sites.

| Line | Function | Creation |
|---|---|---|
| 482 | MV_Build | `set MV_Glow[i] = BlzCreateFrameByType("SPRITE", "WOSVoteGlow", root, "WarCraftIIILogo", i)` |
| 490 | MV_Build | `set part = BlzCreateFrameByType("BACKDROP", "WOSVoteIcon", MV_Button[i], "", 0)` |
| 506 | MV_Build | `set MV_Panel = WUI_Window("WOSMatchVote", root, 0, 0)` |
| 509 | MV_Build | `set MV_Title = BlzCreateFrameByType("TEXT", "WOSVoteTitle", MV_Panel, "", 0)` |
| 512 | MV_Build | `set MV_Empty = BlzCreateFrameByType("TEXT", "WOSVoteEmpty", MV_Panel, "", 0)` |
| 517 | MV_Build | `set MV_Body = BlzCreateFrameByType("TEXT", "WOSVoteBody", MV_Panel, "", 0)` |
| 538 | MV_Build | `set MV_RowIcon[i] = BlzCreateFrameByType("BACKDROP", "WOSVotePlayerIcon", MV_Row[i], "", 0)` |
| 541 | MV_Build | `set MV_RowText[i] = BlzCreateFrameByType("TEXT", "WOSVotePlayerName", MV_Row[i], "", 0)` |
| 546 | MV_Build | `set MV_RowMark[i] = BlzCreateFrameByType("BACKDROP", "WOSVotePlayerChoice", MV_Row[i], "", 0)` |

## triggers/WOS_Start/MultiSelectUI.j

11 creation/TOC sites.

| Line | Function | Creation |
|---|---|---|
| 1062 | MSUI_Build | `set MSUI_Slot[i] = BlzCreateFrameByType("BUTTON", "WOSGroupSlot", root, "", i)` |
| 1064 | MSUI_Build | `set MSUI_Icon[i] = BlzCreateFrameByType("BACKDROP", "WOSGroupSlotIcon", MSUI_Slot[i], "", i)` |
| 1067 | MSUI_Build | `set MSUI_Edge[i] = BlzCreateFrameByType("BACKDROP", "WOSGroupSlotEdge", MSUI_Slot[i], "", i)` |
| 1072 | MSUI_Build | `set MSUI_Line[i * 4] = BlzCreateFrameByType("BACKDROP", "WOSGroupSlotFocusT", MSUI_Slot[i], "", i)` |
| 1075 | MSUI_Build | `set MSUI_Line[i * 4 + 1] = BlzCreateFrameByType("BACKDROP", "WOSGroupSlotFocusB", MSUI_Slot[i], "", i)` |
| 1078 | MSUI_Build | `set MSUI_Line[i * 4 + 2] = BlzCreateFrameByType("BACKDROP", "WOSGroupSlotFocusL", MSUI_Slot[i], "", i)` |
| 1081 | MSUI_Build | `set MSUI_Line[i * 4 + 3] = BlzCreateFrameByType("BACKDROP", "WOSGroupSlotFocusR", MSUI_Slot[i], "", i)` |
| 1092 | MSUI_Build | `set MSUI_HpBack[i] = BlzCreateFrameByType("BACKDROP", "WOSGroupSlotBars", root, "", i)` |
| 1096 | MSUI_Build | `set MSUI_Hp[i] = BlzCreateFrameByType("BACKDROP", "WOSGroupSlotHp", MSUI_HpBack[i], "", i)` |
| 1100 | MSUI_Build | `set MSUI_Mp[i] = BlzCreateFrameByType("BACKDROP", "WOSGroupSlotMp", MSUI_HpBack[i], "", i)` |
| 1111 | MSUI_Build | `set MSUI_More = BlzCreateFrameByType("TEXT", "WOSGroupMore", root, "", 0)` |

## triggers/WOS_Start/MusicPlayer.j

15 creation/TOC sites.

| Line | Function | Creation |
|---|---|---|
| 1283 | LMP_CreateIconButton | `local framehandle newFrame = BlzCreateFrameByType("BUTTON", "LMPIconButton", parent, "WOSIconButtonTemplate", context)` |
| 1293 | LMP_CreateIcon | `local framehandle icon = BlzCreateFrameByType("BACKDROP", "LMPIcon", iconParent, "", 0)` |
| 1306 | LMP_StyleControl | `local framehandle plate = BlzCreateFrameByType("BACKDROP", "LMPControlPlate", control, "", 0)` |
| 1324 | LMP_AttachNativeTooltip | `local framehandle tooltip = BlzCreateFrameByType("BACKDROP", "LMPNativeTooltip", lmpPanel, "", context)` |
| 1325 | LMP_AttachNativeTooltip | `local framehandle tooltipText = BlzCreateFrameByType("TEXT", "LMPNativeTooltipText", tooltip, "", context)` |
| 1423 | LMP_CreateFrames | `set lmpPanel = WUI_Window("WOSMusicWindow", consoleUI, 0, 0)` |
| 1436 | LMP_CreateFrames | `set title = BlzCreateFrameByType("TEXT", "LMPTitle", lmpPanel, "", 0)` |
| 1446 | LMP_CreateFrames | `set icon = BlzCreateFrameByType("BACKDROP", "LMPCloseGlyph", lmpCloseButton, "", 0)` |
| 1453 | LMP_CreateFrames | `set lmpNowPlaying = BlzCreateFrameByType("TEXT", "LMPNowPlaying", lmpPanel, "", 0)` |
| 1458 | LMP_CreateFrames | `set lmpEqualizer = BlzCreateFrameByType("TEXT", "LMPEqualizer", lmpPanel, "", 0)` |
| 1465 | LMP_CreateFrames | `set lmpTimeText = BlzCreateFrameByType("TEXT", "LMPTime", lmpPanel, "", 0)` |
| 1485 | LMP_CreateFrames | `set lmpSeekBlocker = BlzCreateFrameByType("BUTTON", "LMPProgressBlocker", gameUI, "", 600)` |
| 1499 | LMP_CreateFrames | `set lmpListBox = BlzCreateFrameByType("BACKDROP", "LMPListBox", lmpPanel, "", 0)` |
| 1521 | LMP_CreateFrames | `set lmpScroll = BlzCreateFrameByType("SLIDER", "LMPScroll", lmpPanel, "QuestMainListScrollBar", 0)` |
| 1570 | LMP_CreateFrames | `set lmpVolumeText = BlzCreateFrameByType("TEXT", "LMPVolumeText", lmpPanel, "", 0)` |

## triggers/WOS_Start/Player_Pick_Mode.j

43 creation/TOC sites.

| Line | Function | Creation |
|---|---|---|
| 594 | WOS_CaptainCrown | `local framehandle crown = BlzCreateFrameByType("BACKDROP", "WOSCaptainCrown", parent, "", 0)` |
| 677 | WOS_LayoutCaptainVote | `set part = BlzCreateFrameByType("TEXT", "WOSCaptainBanNote", Frame_Cap1_MAIN, "", 0)` |
| 779 | CreatePlayerPickUI | `set Frame_Cap2_3[i] = BlzCreateFrameByType("BUTTON", "rrr", Frame_Cap2_MAIN, "WOSIconButtonTemplate", 0)` |
| 783 | CreatePlayerPickUI | `set Frame_Cap2_4[i] = BlzCreateFrameByType("BACKDROP", "MyPickTeamButton", Frame_Cap2_3[i], "", 0)` |
| 790 | CreatePlayerPickUI | `set Frame_Cap2_9[i] = BlzCreateFrameByType("SPRITE", "justAName", Frame_Cap2_MAIN, "WarCraftIIILogo", 0)` |
| 805 | CreatePlayerPickUI | `set Frame_Cap2_5[i] = BlzCreateFrameByType("TEXT", "MyIconTextAbi", Frame_Cap2_3[i], "", 0)` |
| 834 | CreatePlayerPickUI | `set Frame_Cap2_3[11] = BlzCreateFrameByType("BUTTON", "rrr", Frame_Cap2_MAIN, "WOSIconButtonTemplate", 0)` |
| 839 | CreatePlayerPickUI | `set Frame_Cap2_4[11] = BlzCreateFrameByType("BACKDROP", "MyPickTeamButton", Frame_Cap2_3[11], "", 0)` |
| 849 | CreatePlayerPickUI | `set Frame_Cap2_9[11] = BlzCreateFrameByType("SPRITE", "justAName", Frame_Cap2_MAIN, "WarCraftIIILogo", 0)` |
| 856 | CreatePlayerPickUI | `set Frame_Cap2_7[11] = BlzCreateFrameByType("BACKDROP", "MyPickTeamButton", Frame_Cap2_3[11], "", 0)` |
| 862 | CreatePlayerPickUI | `set Frame_Cap2_10 = BlzCreateFrameByType("TEXT", "TextT", Frame_Cap2_MAIN, "", 0)` |
| 867 | CreatePlayerPickUI | `set Frame_Cap2_13 = BlzCreateFrameByType("TEXT", "TextT", Frame_Cap2_MAIN, "", 0)` |
| 873 | CreatePlayerPickUI | `set Frame_Cap2_3[12] = BlzCreateFrameByType("BUTTON", "rrr", Frame_Cap2_MAIN, "WOSIconButtonTemplate", 0)` |
| 878 | CreatePlayerPickUI | `set Frame_Cap2_4[12] = BlzCreateFrameByType("BACKDROP", "MyPickTeamButton", Frame_Cap2_3[12], "", 0)` |
| 888 | CreatePlayerPickUI | `set Frame_Cap2_9[12] = BlzCreateFrameByType("SPRITE", "justAName", Frame_Cap2_MAIN, "WarCraftIIILogo", 0)` |
| 895 | CreatePlayerPickUI | `set Frame_Cap2_7[12] = BlzCreateFrameByType("BACKDROP", "MyPickTeamButton", Frame_Cap2_3[12], "", 0)` |
| 900 | CreatePlayerPickUI | `set Frame_Cap2_11 = BlzCreateFrameByType("TEXT", "TextT", Frame_Cap2_MAIN, "", 0)` |
| 906 | CreatePlayerPickUI | `set Frame_Cap2_14 = BlzCreateFrameByType("TEXT", "TextT", Frame_Cap2_MAIN, "", 0)` |
| 934 | CreatePlayerPickUI | `set Frame_Cap2_6 = BlzCreateFrameByType("TEXT", "TextT", Frame_Cap2_MAIN, "", 0)` |
| 939 | CreatePlayerPickUI | `set Frame_Cap2_8 = BlzCreateFrameByType("TEXT", "TextT", Frame_Cap2_MAIN, "", 0)` |
| 952 | CreatePlayerPickUI | `set Frame_Cap2_3[i] = BlzCreateFrameByType("BUTTON", "rrr", Frame_Cap2_MAIN, "WOSIconButtonTemplate", 0)` |
| 958 | CreatePlayerPickUI | `set Frame_Cap2_4[i] = BlzCreateFrameByType("BACKDROP", "MyPickTeamButton", Frame_Cap2_3[i], "", 0)` |
| 964 | CreatePlayerPickUI | `set Frame_Cap2_9[i] = BlzCreateFrameByType("SPRITE", "justAName", Frame_Cap2_MAIN, "WarCraftIIILogo", 0)` |
| 978 | CreatePlayerPickUI | `set Frame_Cap2_5[i] = BlzCreateFrameByType("TEXT", "MyIconTextAbi", Frame_Cap2_3[i], "", 0)` |
| 1339 | CreateCaptainUI | `set Frame_Cap1_3[i] = BlzCreateFrameByType("BUTTON", "rrr", Frame_Cap1_MAIN, "WOSIconButtonTemplate", 0)` |
| 1343 | CreateCaptainUI | `set Frame_Cap1_4[i] = BlzCreateFrameByType("BACKDROP", "MyPickTeamButton", Frame_Cap1_3[i], "", 0)` |
| 1350 | CreateCaptainUI | `set Frame_Cap1_9[i] = BlzCreateFrameByType("SPRITE", "justAName", Frame_Cap1_MAIN, "WarCraftIIILogo", 0)` |
| 1357 | CreateCaptainUI | `set Frame_Cap1_7[i] = BlzCreateFrameByType("BACKDROP", "MyPickTeamButton", Frame_Cap1_3[i], "", 0)` |
| 1365 | CreateCaptainUI | `set Frame_Cap1_5[i] = BlzCreateFrameByType("TEXT", "MyIconTextAbi", Frame_Cap1_3[i], "", 0)` |
| 1392 | CreateCaptainUI | `set Frame_Cap1_3[11] = BlzCreateFrameByType("BUTTON", "rrr", Frame_Cap1_MAIN, "WOSIconButtonTemplate", 0)` |
| 1397 | CreateCaptainUI | `set Frame_Cap1_4[11] = BlzCreateFrameByType("BACKDROP", "MyPickTeamButton", Frame_Cap1_3[11], "", 0)` |
| 1403 | CreateCaptainUI | `set Frame_Cap1_9[11] = BlzCreateFrameByType("SPRITE", "justAName", Frame_Cap1_MAIN, "WarCraftIIILogo", 0)` |
| 1410 | CreateCaptainUI | `set Frame_Cap1_7[11] = BlzCreateFrameByType("BACKDROP", "MyPickTeamButton", Frame_Cap1_3[11], "", 0)` |
| 1416 | CreateCaptainUI | `set Frame_Cap1_10 = BlzCreateFrameByType("TEXT", "TextT", Frame_Cap1_MAIN, "", 0)` |
| 1421 | CreateCaptainUI | `set Frame_Cap1_13 = BlzCreateFrameByType("TEXT", "TextT", Frame_Cap1_MAIN, "", 0)` |
| 1427 | CreateCaptainUI | `set Frame_Cap1_3[12] = BlzCreateFrameByType("BUTTON", "rrr", Frame_Cap1_MAIN, "WOSIconButtonTemplate", 0)` |
| 1432 | CreateCaptainUI | `set Frame_Cap1_4[12] = BlzCreateFrameByType("BACKDROP", "MyPickTeamButton", Frame_Cap1_3[12], "", 0)` |
| 1438 | CreateCaptainUI | `set Frame_Cap1_9[12] = BlzCreateFrameByType("SPRITE", "justAName", Frame_Cap1_MAIN, "WarCraftIIILogo", 0)` |
| 1445 | CreateCaptainUI | `set Frame_Cap1_7[12] = BlzCreateFrameByType("BACKDROP", "MyPickTeamButton", Frame_Cap1_3[12], "", 0)` |
| 1450 | CreateCaptainUI | `set Frame_Cap1_11 = BlzCreateFrameByType("TEXT", "TextT", Frame_Cap1_MAIN, "", 0)` |
| 1456 | CreateCaptainUI | `set Frame_Cap1_14 = BlzCreateFrameByType("TEXT", "TextT", Frame_Cap1_MAIN, "", 0)` |
| 1462 | CreateCaptainUI | `set Frame_Cap1_6 = BlzCreateFrameByType("TEXT", "TextT", Frame_Cap1_MAIN, "", 0)` |
| 1467 | CreateCaptainUI | `set Frame_Cap1_8 = BlzCreateFrameByType("TEXT", "TextT", Frame_Cap1_MAIN, "", 0)` |

## triggers/WOS_Start/SaveLoad.j

8 creation/TOC sites.

| Line | Function | Creation |
|---|---|---|
| 3600 | SaveSystem_CreateHelp | `set ss_HelpPanel = WUI_Window("WOSNewPlayerHelp", WUI_GetRoot(), 0, 0)` |
| 3606 | SaveSystem_CreateHelp | `set text = BlzCreateFrameByType("TEXT", "WOSHelpTitle", ss_HelpPanel, "", 0)` |
| 3611 | SaveSystem_CreateHelp | `set arrow = WUI_Window("WOSHelpHotkeysCard", ss_HelpPanel, 0, 0)` |
| 3613 | SaveSystem_CreateHelp | `set text = BlzCreateFrameByType("TEXT", "WOSHelpHotkeysText", arrow, "", 0)` |
| 3618 | SaveSystem_CreateHelp | `set ss_HelpCountdown = BlzCreateFrameByType("TEXT", "WOSHelpCountdown", ss_HelpPanel, "", 0)` |
| 3630 | SaveSystem_CreateHelp | `set ss_HelpCard[pid] = WUI_Window("WOSHelpCallout", ss_HelpPanel, 0, 0)` |
| 3632 | SaveSystem_CreateHelp | `set text = BlzCreateFrameByType("TEXT", "WOSHelpCalloutText", ss_HelpCard[pid], "", 0)` |
| 3648 | SaveSystem_CreateHelp | `set ss_HelpArrow[pid] = BlzCreateFrameByType("BACKDROP", "WOSHelpArrow", ss_HelpPanel, "", 0)` |

## triggers/WOS_Start/Scoreboard.j

27 creation/TOC sites.

| Line | Function | Creation |
|---|---|---|
| 539 | WOS_STATS_CreateText | `local framehandle textFrame = BlzCreateFrameByType("TEXT", "WosStatsText", parent, "", context)` |
| 551 | WOS_STATS_CreateBackdrop | `local framehandle back = BlzCreateFrameByType("BACKDROP", "WosStatsBackdrop", parent, "", context)` |
| 561 | WOS_STATS_CreateHoverArea | `local framehandle hover = BlzCreateFrameByType("BUTTON", "WosStatsHoverArea", parent, "", context)` |
| 609 | WOS_STATS_CreateItemTooltip | `local framehandle tooltip = BlzCreateFrameByType("BACKDROP", "WosStatsItemTooltip", WOS_STATS_Main, "", 5000 + index)` |
| 610 | WOS_STATS_CreateItemTooltip | `local framehandle tooltipText = BlzCreateFrameByType("TEXT", "WosStatsItemTooltipText", tooltip, "", 5000 + index)` |
| 632 | WOS_STATS_CreateCombatTooltip | `local framehandle tooltip = BlzCreateFrameByType("BACKDROP", "WosStatsCombatTooltip", WOS_STATS_Main, "", 5200 + index)` |
| 633 | WOS_STATS_CreateCombatTooltip | `local framehandle tooltipText = BlzCreateFrameByType("TEXT", "WosStatsCombatTooltipText", tooltip, "", 5200 + index)` |
| 699 | WOS_STATS_CreateSimpleTooltip | `local framehandle tooltip = BlzCreateFrameByType("BACKDROP", "WosStatsSimpleTooltip", WOS_STATS_Main, "", context)` |
| 700 | WOS_STATS_CreateSimpleTooltip | `local framehandle tooltipText = BlzCreateFrameByType("TEXT", "WosStatsSimpleTooltipText", tooltip, "", context)` |
| 1831 | WOS_STATS_DataButton | `local framehandle control = BlzCreateFrameByType("BUTTON", "WosStatsDataButton", WOS_STATS_Main, "", context)` |
| 1836 | WOS_STATS_DataButton | `set part = BlzCreateFrameByType("BACKDROP", "WosStatsDataFill", control, "", context)` |
| 1840 | WOS_STATS_DataButton | `set part = BlzCreateFrameByType("BACKDROP", "WosStatsDataGlyph", control, "", context)` |
| 1930 | WOS_STATS_CreateRow | `set WOS_STATS_RowContent[row] = BlzCreateFrameByType("FRAME", "WosStatsRowContent", WOS_STATS_Inner, "", 650 + row)` |
| 1936 | WOS_STATS_CreateRow | `set WOS_STATS_HeroIcon[row] = BlzCreateFrameByType("BACKDROP", "WosStatsHeroIcon", WOS_STATS_RowContent[row], "", 700 + row)` |
| 1968 | WOS_STATS_CreateRow | `set WOS_STATS_ItemButton[itemIndex] = BlzCreateFrameByType("BUTTON", "WosStatsItemButton", WOS_STATS_RowContent[row], "WOSIconButtonTemplate", 1000 + itemIndex)` |
| 1974 | WOS_STATS_CreateRow | `set icon = BlzCreateFrameByType("BACKDROP", "WosStatsItemIcon", WOS_STATS_ItemButton[itemIndex], "", 1100 + itemIndex)` |
| 2002 | WOS_STATS_CreateShell | `set WOS_STATS_Anchor = BlzCreateFrameByType("FRAME", "WOSScoreboardAnchor", gameUI, "", 4699)` |
| 2006 | WOS_STATS_CreateShell | `set WOS_STATS_Main = BlzCreateFrameByType("FRAME", "WOSScoreboardWindow", gameUI, "", 4700)` |
| 2024 | WOS_STATS_CreateShell | `set WOS_STATS_Inner = BlzCreateFrameByType("FRAME", "WosStatsInner", WOS_STATS_Main, "", 4701)` |
| 2037 | WOS_STATS_CreateShell | `set WOS_STATS_CloseButton = BlzCreateFrameByType("BUTTON", "WosStatsCloseButton", WOS_STATS_Main, "", 4704)` |
| 2041 | WOS_STATS_CreateShell | `set WOS_STATS_CloseIcon = BlzCreateFrameByType("BACKDROP", "WosStatsCloseIcon", WOS_STATS_CloseButton, "", 4705)` |
| 2045 | WOS_STATS_CreateShell | `set chrome = BlzCreateFrameByType("BACKDROP", "WosStatsCloseFill", WOS_STATS_CloseButton, "", 0)` |
| 2055 | WOS_STATS_CreateShell | `set WOS_STATS_OpacityButton = BlzCreateFrameByType("BUTTON", "WosStatsOpacityButton", WOS_STATS_Main, "", 4710)` |
| 2059 | WOS_STATS_CreateShell | `set WOS_STATS_OpacityIcon = BlzCreateFrameByType("BACKDROP", "WosStatsOpacityIcon", WOS_STATS_OpacityButton, "", 4711)` |
| 2065 | WOS_STATS_CreateShell | `set WOS_STATS_ExpandButton = BlzCreateFrameByType("BUTTON", "WosStatsExpandButton", WOS_STATS_Main, "", 4712)` |
| 2069 | WOS_STATS_CreateShell | `set WOS_STATS_ExpandIcon = BlzCreateFrameByType("BACKDROP", "WosStatsExpandIcon", WOS_STATS_ExpandButton, "", 4713)` |
| 2073 | WOS_STATS_CreateShell | `set chrome = BlzCreateFrameByType("BACKDROP", "WosStatsExpandFill", WOS_STATS_ExpandButton, "", 0)` |

## triggers/WOS_Start/SettingsMenuUI.j

23 creation/TOC sites.

| Line | Function | Creation |
|---|---|---|
| 123 | WSM_Text | `local framehandle text = BlzCreateFrameByType("TEXT", name, parent, "", 0)` |
| 136 | WSM_Line | `local framehandle line = BlzCreateFrameByType("BACKDROP", name, WSM_Panel, "", 0)` |
| 160 | WSM_Tip | `local framehandle head = BlzCreateFrameByType("TEXT", "WOSSettingsTipTitle", box, "", 0)` |
| 161 | WSM_Tip | `local framehandle text = BlzCreateFrameByType("TEXT", "WOSSettingsTipText", box, "", 0)` |
| 544 | WSM_BuildRow | `set WSM_Row[i] = BlzCreateFrameByType("BUTTON", "WOSSettingsRow", WSM_Panel, "", i)` |
| 546 | WSM_BuildRow | `set WSM_RowBack[i] = BlzCreateFrameByType("BACKDROP", "WOSSettingsRowBack", WSM_Row[i], "", i)` |
| 551 | WSM_BuildRow | `set part = BlzCreateFrameByType("BACKDROP", "WOSSettingsRowLine", WSM_Row[i], "", i)` |
| 557 | WSM_BuildRow | `set WSM_RowIcon[i] = BlzCreateFrameByType("BACKDROP", "WOSSettingsRowIcon", WSM_Row[i], "", i)` |
| 562 | WSM_BuildRow | `set part = BlzCreateFrameByType("TEXT", "WOSSettingsRowName", WSM_Row[i], "", i)` |
| 569 | WSM_BuildRow | `set part = BlzCreateFrameByType("BACKDROP", "WOSSettingsRowCap", WSM_Row[i], "", i)` |
| 574 | WSM_BuildRow | `set WSM_RowKey[i] = BlzCreateFrameByType("TEXT", "WOSSettingsRowKey", part, "", i)` |
| 590 | WSM_BuildToggle | `set WSM_Toggle[i] = BlzCreateFrameByType("BUTTON", "WOSSettingsSwitch", WSM_Panel, "", i)` |
| 592 | WSM_BuildToggle | `set part = BlzCreateFrameByType("BACKDROP", "WOSSettingsSwitchBack", WSM_Toggle[i], "", i)` |
| 597 | WSM_BuildToggle | `set part = BlzCreateFrameByType("TEXT", "WOSSettingsSwitchText", WSM_Toggle[i], "", i)` |
| 604 | WSM_BuildToggle | `set WSM_TogglePill[i] = BlzCreateFrameByType("BACKDROP", "WOSSettingsSwitchPill", WSM_Toggle[i], "", i)` |
| 610 | WSM_BuildToggle | `set WSM_ToggleText[i] = BlzCreateFrameByType("TEXT", "WOSSettingsSwitchState", WSM_TogglePill[i], "", i)` |
| 646 | WSM_Build | `set WSM_Panel = BlzCreateFrameByType("BACKDROP", "WOSSettingsMenu", root, "", 0)` |
| 662 | WSM_Build | `set WSM_CloseButton = BlzCreateFrameByType("BUTTON", "WOSSettingsClose", WSM_Panel, "", 0)` |
| 664 | WSM_Build | `set text = BlzCreateFrameByType("BACKDROP", "WOSSettingsCloseFill", WSM_CloseButton, "", 0)` |
| 669 | WSM_Build | `set text = BlzCreateFrameByType("BACKDROP", "WOSSettingsCloseIcon", WSM_CloseButton, "", 0)` |
| 693 | WSM_Build | `set WSM_CamSlider = BlzCreateFrameByType("SLIDER", "WOSSettingsCamera", WSM_Panel, "EscMenuSliderTemplate", 0)` |
| 741 | WSM_Build | `set text = BlzCreateFrameByType("BACKDROP", "WOSSettingsStatus", WSM_Panel, "", 0)` |
| 747 | WSM_Build | `set WSM_StatusText = BlzCreateFrameByType("TEXT", "WOSSettingsStatusText", text, "", 0)` |

## triggers/WOS_Start/ShowCD.j

21 creation/TOC sites.

| Line | Function | Creation |
|---|---|---|
| 2476 | AHUI_CreateSlotFrames | `set AHUI_Root[index] = BlzCreateFrameByType("FRAME", "AHUIRoot", console, "WOSPassiveFrame", index)` |
| 2485 | AHUI_CreateSlotFrames | `set AHUI_Icon[index] = BlzCreateFrameByType("BACKDROP", "AHUIIcon", AHUI_Root[index], "", index)` |
| 2492 | AHUI_CreateSlotFrames | `set AHUI_CooldownFill[index] = BlzCreateFrameByType("BACKDROP", "AHUICooldownFill", AHUI_Root[index], "", index)` |
| 2500 | AHUI_CreateSlotFrames | `set AHUI_CooldownText[index] = BlzCreateFrameByType("TEXT", "AHUICooldownText", AHUI_Root[index], "", index)` |
| 2512 | AHUI_CreateSlotFrames | `set AHUI_PausedText[index] = BlzCreateFrameByType("BACKDROP", "AHUIPausedChains", AHUI_Root[index], "", index)` |
| 2521 | AHUI_CreateSlotFrames | `set AHUI_ToggleGlow[index] = BlzCreateFrameByType("SPRITE", "AHUIToggleGlow", AHUI_Root[index], "WarCraftIIILogo", index)` |
| 2531 | AHUI_CreateSlotFrames | `set AHUI_KeyBox[index] = BlzCreateFrameByType("BACKDROP", "AHUIKeyBox", AHUI_Root[index], "", index)` |
| 2539 | AHUI_CreateSlotFrames | `set AHUI_KeyText[index] = BlzCreateFrameByType("TEXT", "AHUIKeyText", AHUI_Root[index], "", index)` |
| 2556 | AHUI_CreateSlotFrames | `set AHUI_ManaBox[index] = BlzCreateFrameByType("BACKDROP", "AHUIManaBox", AHUI_Root[index], "", index)` |
| 2563 | AHUI_CreateSlotFrames | `set AHUI_ManaText[index] = BlzCreateFrameByType("TEXT", "AHUIManaText", AHUI_ManaBox[index], "", index)` |
| 2587 | AHUI_CreateTooltipFrames | `set AHUI_TooltipRoot[pid] = BlzCreateFrameByType("FRAME", "AHUITooltipRoot", AHUI_GameUI, "", pid)` |
| 2594 | AHUI_CreateTooltipFrames | `set AHUI_TooltipBackdrop[pid] = BlzCreateFrame("WOSNativeTooltipBackdrop", AHUI_TooltipRoot[pid], 0, pid)` |
| 2601 | AHUI_CreateTooltipFrames | `set AHUI_TooltipTitle[pid] = BlzCreateFrameByType("TEXT", "AHUITooltipTitle", AHUI_TooltipRoot[pid], "WOSNativeTooltipTitleTemplate", pid)` |
| 2610 | AHUI_CreateTooltipFrames | `set AHUI_TooltipManaIcon[pid] = BlzCreateFrameByType("BACKDROP", "AHUITooltipManaIcon", AHUI_TooltipRoot[pid], "", pid)` |
| 2619 | AHUI_CreateTooltipFrames | `set AHUI_TooltipManaText[pid] = BlzCreateFrameByType("TEXT", "AHUITooltipManaText", AHUI_TooltipRoot[pid], "WOSNativeTooltipTextTemplate", pid)` |
| 2628 | AHUI_CreateTooltipFrames | `set AHUI_TooltipSeparator[pid] = BlzCreateFrameByType("BACKDROP", "AHUITooltipSeparator", AHUI_TooltipRoot[pid], "", pid)` |
| 2637 | AHUI_CreateTooltipFrames | `set AHUI_TooltipText[pid] = BlzCreateFrameByType("TEXT", "AHUITooltipText", AHUI_TooltipRoot[pid], "WOSNativeTooltipTextTemplate", pid)` |
| 2666 | AHUI_CreateLearnFrames | `set AHUI_Pip[index] = BlzCreateFrameByType("BACKDROP", "AHUIPip", root, "", index)` |
| 2683 | AHUI_CreateLearnFrames | `set AHUI_LearnButton[slot] = BlzCreateFrameByType("BUTTON", "AHUILearn", root, "", slot)` |
| 2688 | AHUI_CreateLearnFrames | `set AHUI_LearnGlow[slot] = BlzCreateFrameByType("BACKDROP", "AHUILearnGlow", AHUI_LearnButton[slot], "", slot)` |
| 2696 | AHUI_CreateLearnFrames | `set AHUI_ReqText[slot] = BlzCreateFrameByType("TEXT", "AHUIReqText", root, "", slot)` |

## triggers/WOS_Start/Starts.j

4 creation/TOC sites.

| Line | Function | Creation |
|---|---|---|
| 427 | WOS_CreateModeSelector | `set panel = WUI_Window("WOSModePanel", WOS_ModeRoot, 1, 0)` |
| 430 | WOS_CreateModeSelector | `set title = BlzCreateFrameByType("TEXT", "WOSModeTitle", panel, "", 0)` |
| 436 | WOS_CreateModeSelector | `set title = BlzCreateFrameByType("TEXT", "WOSModeHint", panel, "", 0)` |
| 782 | InitTrig_ModeDialog | `set main_frame = BlzCreateFrameByType("BACKDROP", "SS", WUI_GetRoot(), "", 0)` |

## triggers/WOS_Start/TeamMapPings.j

14 creation/TOC sites.

| Line | Function | Creation |
|---|---|---|
| 651 | TMP_Preload | `set TMP_PreloadIcon[kind] = BlzCreateFrameByType("BACKDROP", "TeamPingPreload", WUI_GetRoot(), "", kind)` |
| 722 | TMP_StartUI | `set TMP_Panel = BlzCreateFrameByType("BACKDROP", "TeamPingPanel", ui, "", 0)` |
| 729 | TMP_StartUI | `set TMP_Status = BlzCreateFrameByType("TEXT", "TeamPingStatus", TMP_Panel, "", 0)` |
| 738 | TMP_StartUI | `set TMP_Art[kind] = BlzCreateFrameByType("BACKDROP", "TeamPingSectorArt", TMP_Panel, "", kind)` |
| 744 | TMP_StartUI | `set TMP_Button[kind] = BlzCreateFrameByType("BUTTON", "TeamPingOrder", TMP_Panel, "", kind)` |
| 751 | TMP_StartUI | `set TMP_Name[kind] = BlzCreateFrameByType("TEXT", "TeamPingLabel", TMP_Panel, "", kind)` |
| 765 | TMP_StartUI | `set TMP_Toggle = BlzCreateFrameByType("BUTTON", "TeamPingToggle", WUI_GetInfoRoot(), "", 0)` |
| 767 | TMP_StartUI | `set TMP_ToggleIcon = BlzCreateFrameByType("BACKDROP", "TeamPingToggleIcon", TMP_Toggle, "", 0)` |
| 772 | TMP_StartUI | `set TMP_ToggleText = BlzCreateFrameByType("TEXT", "TeamPingToggleText", TMP_Toggle, "", 0)` |
| 784 | TMP_StartUI | `set TMP_Hint = BlzCreateFrameByType("TEXT", "TeamPingHint", ui, "", 0)` |
| 798 | TMP_StartUI | `set TMP_MiniIcon[pid] = BlzCreateFrameByType("BACKDROP", "TeamPingMinimapIcon", TMP_Minimap, "", pid)` |
| 804 | TMP_StartUI | `set TMP_MiniNameRoot[pid] = BlzCreateFrameByType("FRAME", "TeamPingMinimapNameRoot", TMP_Minimap, "", pid)` |
| 807 | TMP_StartUI | `set TMP_MiniNameBack[pid] = BlzCreateFrameByType("BACKDROP", "TeamPingMinimapNameBack", TMP_MiniNameRoot[pid], "", pid)` |
| 812 | TMP_StartUI | `set TMP_MiniName[pid] = BlzCreateFrameByType("TEXT", "TeamPingMinimapName", TMP_MiniNameRoot[pid], "", pid)` |

## triggers/WOS_Start/TrainWarning.j

3 creation/TOC sites.

| Line | Function | Creation |
|---|---|---|
| 105 | WTW_Create | `set WTW_Box = BlzCreateFrameByType("FRAME", "WOSTrainWarn", WUI_GetRoot(), "", 0)` |
| 109 | WTW_Create | `set WTW_Track = BlzCreateFrameByType("BACKDROP", "WOSTrainWarnTrack", WTW_Box, "", 0)` |
| 113 | WTW_Create | `set WTW_Train = BlzCreateFrameByType("BACKDROP", "WOSTrainWarnTrain", WTW_Box, "", 0)` |

## triggers/WOS_Start/UI_CAREER.j

39 creation/TOC sites.

| Line | Function | Creation |
|---|---|---|
| 309 | WCS_CreateText | `local framehandle result = BlzCreateFrameByType("TEXT", "WcsText", parent, "", context)` |
| 322 | WCS_CreateBackdrop | `local framehandle result = BlzCreateFrameByType("BACKDROP", "WcsBackdrop", parent, "", context)` |
| 331 | WCS_CreateIconButton | `local framehandle result = BlzCreateFrameByType("BUTTON", "WcsIconButton", parent, "WOSIconButtonTemplate", context)` |
| 338 | WCS_CreateIcon | `local framehandle result = BlzCreateFrameByType("BACKDROP", "WcsIcon", buttonFrame, "", context)` |
| 497 | WCS_CreateTooltip | `local framehandle label = BlzCreateFrameByType("TEXT", "WcsTooltipText", tooltip, "", context)` |
| 1751 | WCS_CreateHomePage | `set WCS_RankFill = BlzCreateFrameByType("BACKDROP", "WcsRankFill", WCS_RankBack, "", 8383)` |
| 1764 | WCS_CreateHomePage | `set WCS_LevelFill = BlzCreateFrameByType("BACKDROP", "WcsLevelFill", WCS_LevelBack, "", 8388)` |
| 1774 | WCS_CreateHomePage | `set WCS_RankSensor = BlzCreateFrameByType("BUTTON", "WcsRankSensor", WCS_HomePage, "", 8384)` |
| 1788 | WCS_CreateHomePage | `set WCS_HomeHeroIconFrame = BlzCreateFrameByType("BACKDROP", "WcsHomeHeroIcon", WCS_HomePage, "", 8312)` |
| 1847 | WCS_CreateHeroesPage | `set WCS_HeroStatBack[slot] = BlzCreateFrameByType("BACKDROP", "WcsHeroStatBack", WCS_HeroButton[slot], "", 9500 + slot)` |
| 1853 | WCS_CreateHeroesPage | `set WCS_HeroStat[slot] = BlzCreateFrameByType("TEXT", "WcsHeroStat", WCS_HeroStatBack[slot], "", 9600 + slot)` |
| 1879 | WCS_CreateDetailPage | `set WCS_DetailHeroIcon = BlzCreateFrameByType("BACKDROP", "WcsDetailHeroIcon", WCS_DetailPage, "", 8710)` |
| 1968 | WCS_NoticeBadge | `local framehandle badge = BlzCreateFrameByType("BACKDROP", "WcsNotice", parent, "", context)` |
| 1985 | WCS_ScrollText | `local framehandle result = BlzCreateFrameByType("TEXT", "WcsText", parent, "", context)` |
| 2001 | WCS_StyleGroupNew | `local framehandle g = BlzCreateFrameByType("FRAME", "WcsStyleGroup", WCS_StylesPage, "", 9840 + WCS_StyleGroupCount)` |
| 2032 | WCS_CreateCosCard | `local framehandle b = BlzCreateFrameByType("BUTTON", "WcsCosButton", row, "WOSIconButtonTemplate", 9850 + index)` |
| 2037 | WCS_CreateCosCard | `set part = BlzCreateFrameByType("BACKDROP", "WcsCosBack", b, "", 9850 + index)` |
| 2041 | WCS_CreateCosCard | `set part = BlzCreateFrameByType("BACKDROP", "WcsCosPreview", b, "", 9850 + index)` |
| 2046 | WCS_CreateCosCard | `set WCS_CosLock[index] = BlzCreateFrameByType("BACKDROP", "WcsCosLock", b, "", 9850 + index)` |
| 2052 | WCS_CreateCosCard | `set WCS_CosMark[index] = BlzCreateFrameByType("BACKDROP", "WcsCosMark", b, "", 9850 + index)` |
| 2084 | WCS_CreateStylesPage | `set WCS_StyleWheel = BlzCreateFrameByType("BUTTON", "WcsStyleWheel", WCS_StylesPage, "", 9839)` |
| 2092 | WCS_CreateStylesPage | `set WCS_StyleScroll = BlzCreateFrameByType("FRAME", "WcsStyleScroll", WCS_StylesPage, "", 9838)` |
| 2151 | WCS_CreateStylesPage | `set WCS_StyleSlider = BlzCreateFrameByType("SLIDER", "WcsStyleSlider", WCS_StylesPage, "QuestMainListScrollBar", 9844)` |
| 2177 | WCS_CreateAchRow | `set WCS_AchFill[index] = BlzCreateFrameByType("BACKDROP", "WcsAchFill", WCS_AchPage, "", 9801 + index * 10)` |
| 2181 | WCS_CreateAchRow | `set part = BlzCreateFrameByType("FRAME", "WcsAchEdgeOwner", WCS_AchPage, "", 9802 + index * 10)` |
| 2205 | WCS_CreateAchievementsPage | `set WCS_AchPage = BlzCreateFrameByType("FRAME", "WcsAchPage", WCS_Main, "", 9799)` |
| 2222 | WCS_CreateToast | `set WCS_Toast = WUI_Panel("WcsAchToast", WUI_GetRoot(), 0.250, 0.048)` |
| 2227 | WCS_CreateToast | `set WCS_ToastIcon = BlzCreateFrameByType("BACKDROP", "WcsAchToastIcon", WCS_Toast, "", 0)` |
| 2231 | WCS_CreateToast | `set part = BlzCreateFrameByType("TEXT", "WcsAchToastHead", WCS_Toast, "", 0)` |
| 2238 | WCS_CreateToast | `set WCS_ToastTitle = BlzCreateFrameByType("TEXT", "WcsAchToastTitle", WCS_Toast, "", 0)` |
| 2244 | WCS_CreateToast | `set WCS_ToastReward = BlzCreateFrameByType("TEXT", "WcsAchToastReward", WCS_Toast, "", 0)` |
| 2263 | WCS_CreateUI | `set WCS_Anchor = BlzCreateFrameByType("FRAME", "WcsAnchor", gameUI, "", 8199)` |
| 2280 | WCS_CreateUI | `set WCS_Main = WUI_Window("WOSCareerWindow", gameUI, 0, 8210)` |
| 2295 | WCS_CreateUI | `set WCS_CloseButton = BlzCreateFrameByType("BUTTON", "WcsCloseButton", WCS_Main, "", 8212)` |
| 2299 | WCS_CreateUI | `set WCS_CloseIcon = BlzCreateFrameByType("BACKDROP", "WcsCloseGlyph", WCS_CloseButton, "", 8215)` |
| 2311 | WCS_CreateUI | `set WCS_HomePage = BlzCreateFrameByType("FRAME", "WcsHomePage", WCS_Main, "", 8230)` |
| 2312 | WCS_CreateUI | `set WCS_HeroesPage = BlzCreateFrameByType("FRAME", "WcsHeroesPage", WCS_Main, "", 8231)` |
| 2313 | WCS_CreateUI | `set WCS_DetailPage = BlzCreateFrameByType("FRAME", "WcsDetailPage", WCS_Main, "", 8232)` |
| 2314 | WCS_CreateUI | `set WCS_StylesPage = BlzCreateFrameByType("FRAME", "WcsStylesPage", WCS_Main, "", 9724)` |

## triggers/WOS_Start/WoS_Hero_Icons_Init.j

54 creation/TOC sites.

| Line | Function | Creation |
|---|---|---|
| 232 | UpdateStatusHeroSlotOptimized | `set StatusLeaveCover[i] = BlzCreateFrameByType("BACKDROP", "WOSStatusLeaveCover", FRAME_StatusHeroBack[i], "", i)` |
| 797 | WOS_SwapGhostPlate | `local framehandle plate = BlzCreateFrameByType("BUTTON", name, WUI_GetTopActionOwner(), "", 0)` |
| 802 | WOS_SwapGhostPlate | `set part = BlzCreateFrameByType("BACKDROP", name + "Fill", plate, "", 0)` |
| 806 | WOS_SwapGhostPlate | `set part = BlzCreateFrameByType("BACKDROP", name + "Glyph", plate, "", 0)` |
| 811 | WOS_SwapGhostPlate | `set part = WUI_Border(name + "Edge", plate)` |
| 830 | WOS_CreateSwapUI | `set WOS_SwapMenu = BlzCreateFrameByType("BACKDROP", "WOSSwapMenu", root, "", 0)` |
| 837 | WOS_CreateSwapUI | `set part = BlzCreateFrameByType("TEXT", "WOSSwapMenuTitle", WOS_SwapMenu, "", 0)` |
| 844 | WOS_CreateSwapUI | `set WOS_SwapMenuClose = BlzCreateFrameByType("BUTTON", "WOSSwapMenuClose", WOS_SwapMenu, "WOSIconButtonTemplate", 0)` |
| 847 | WOS_CreateSwapUI | `set part = BlzCreateFrameByType("BACKDROP", "WOSSwapMenuCloseGlyph", WOS_SwapMenuClose, "", 0)` |
| 852 | WOS_CreateSwapUI | `set WOS_SwapMenuEmpty = BlzCreateFrameByType("TEXT", "WOSSwapMenuEmpty", WOS_SwapMenu, "", 0)` |
| 864 | WOS_CreateSwapUI | `set WOS_SwapMenuIcon[row] = BlzCreateFrameByType("BACKDROP", "WOSSwapMenuIcon", WOS_SwapMenuRow[row], "", row)` |
| 868 | WOS_CreateSwapUI | `set WOS_SwapMenuName[row] = BlzCreateFrameByType("TEXT", "WOSSwapMenuName", WOS_SwapMenuRow[row], "", row)` |
| 883 | WOS_CreateSwapUI | `set WOS_SwapOffer = BlzCreateFrameByType("BACKDROP", "WOSSwapOffer", root, "", 0)` |
| 890 | WOS_CreateSwapUI | `set WOS_SwapOfferText = BlzCreateFrameByType("TEXT", "WOSSwapOfferText", WOS_SwapOffer, "", 0)` |
| 896 | WOS_CreateSwapUI | `set WOS_SwapOfferMine = BlzCreateFrameByType("BACKDROP", "WOSSwapOfferMine", WOS_SwapOffer, "", 0)` |
| 900 | WOS_CreateSwapUI | `set part = BlzCreateFrameByType("BACKDROP", "WOSSwapOfferArrow", WOS_SwapOffer, "", 0)` |
| 905 | WOS_CreateSwapUI | `set WOS_SwapOfferTheirs = BlzCreateFrameByType("BACKDROP", "WOSSwapOfferTheirs", WOS_SwapOffer, "", 0)` |
| 911 | WOS_CreateSwapUI | `set WOS_SwapOfferGlow = BlzCreateFrameByType("SPRITE", "WOSSwapOfferGlow", WOS_SwapOffer, "WarCraftIIILogo", 0)` |
| 917 | WOS_CreateSwapUI | `set WOS_SwapOfferShine = BlzCreateFrameByType("SPRITE", "WOSSwapOfferShine", WOS_SwapOffer, "WarCraftIIILogo", 1)` |
| 1263 | WOS_CreateRoundCounters | `set FRAME_RoundCount = BlzCreateFrameByType("TEXT", "MyPlayerName", FRAME_StatusHeroMain, "", 0)` |
| 1272 | WOS_CreateRoundCounters | `set FRAME_RoundTimer = BlzCreateFrameByType("TEXT", "MyPlayerName", StatusRoundClockBox, "", 0)` |
| 1283 | WOS_CreateRoundCounters | `set StatusGameTimeBox = WUI_Panel("WOSGameTimeBox", FRAME_StatusHeroMain, 0.070, 0.0135)` |
| 1287 | WOS_CreateRoundCounters | `set FRAME_GameTimer = BlzCreateFrameByType("TEXT", "MyPlayerName", FRAME_StatusHeroMain, "", 0)` |
| 1295 | WOS_CreateRoundCounters | `set StatusTeam1Box = WUI_Panel("WOSTeam1ScoreBox", FRAME_StatusHeroMain, 0.030, 0.030)` |
| 1298 | WOS_CreateRoundCounters | `set FRAME_Team1Rounds = BlzCreateFrameByType("TEXT", "MyPlayerScore1", FRAME_StatusHeroMain, "", 0)` |
| 1309 | WOS_CreateRoundCounters | `set StatusTeam2Box = WUI_Panel("WOSTeam2ScoreBox", FRAME_StatusHeroMain, 0.030, 0.030)` |
| 1312 | WOS_CreateRoundCounters | `set FRAME_Team2Rounds = BlzCreateFrameByType("TEXT", "MyPlayerScore2", FRAME_StatusHeroMain, "", 0)` |
| 1325 | WOS_CreateRoundCounters | `set border = BlzCreateFrameByType("TEXT", "WOSFirstToLabel", StatusRoundClockBox, "", 0)` |
| 1440 | WOS_CreateDiscordUI | `set FRAME_LINK2 = BlzCreateFrameByType("BUTTON", "WOSDiscordOpen", parent, "", 0)` |
| 1442 | WOS_CreateDiscordUI | `set icon = BlzCreateFrameByType("BACKDROP", "WOSDiscordOpenIcon", FRAME_LINK2, "", 0)` |
| 1446 | WOS_CreateDiscordUI | `set icon = BlzCreateFrameByType("BACKDROP", "WOSDiscordLogo", FRAME_LINK2, "", 0)` |
| 1453 | WOS_CreateDiscordUI | `set FRAME_LINK4 = BlzCreateFrameByType("BUTTON", "WOSDiscordClose", parent, "", 0)` |
| 1455 | WOS_CreateDiscordUI | `set icon = BlzCreateFrameByType("BACKDROP", "WOSDiscordCloseIcon", FRAME_LINK4, "", 0)` |
| 1476 | WOS_CreateDiscordUI | `set icon = BlzCreateFrameByType("BACKDROP", "WOSDiscordQR", popup, "", 0)` |
| 1544 | CreateStatusHeroUI | `set border = BlzCreateFrameByType("BACKDROP", "WOSTeamFill", FRAME_StatusHeroMain, "", 0)` |
| 1551 | CreateStatusHeroUI | `set StatusPortraitRoot = BlzCreateFrameByType("FRAME", "WOSHeroPortraits", FRAME_StatusHeroMain, "", 0)` |
| 1554 | CreateStatusHeroUI | `set FRAME_StatusHeroMain2 = BlzCreateFrameByType("FRAME", "WOSDamageSummary", WUI_GetRoot(), "", 0)` |
| 1556 | CreateStatusHeroUI | `set FRAME_StatusHeroMain3 = BlzCreateFrameByType("FRAME", "WOSTopOptions", WUI_GetRoot(), "", 0)` |
| 1574 | CreateStatusHeroUI | `set FRAME_StatusHeroMain4 = BlzCreateFrameByType("FRAME", "WOSCameraControls", WUI_GetMinimapRoot(), "", 0)` |
| 1586 | CreateStatusHeroUI | `set FRAME_CamSlider = BlzCreateFrameByType("SLIDER", "CamSlider", FRAME_StatusHeroMain4, "QuestMainListScrollBar", 0)` |
| 1599 | CreateStatusHeroUI | `set FRAME_CamSliderStringBack = BlzCreateFrameByType("BACKDROP", "MyStatusButtonIcon", FRAME_StatusHeroMain4, "", 0)` |
| 1616 | CreateStatusHeroUI | `set FRAME_StatusHero[i] = BlzCreateFrameByType("BUTTON", "MyStatusButton", StatusPortraitRoot, "", 0)` |
| 1617 | CreateStatusHeroUI | `set FRAME_StatusHeroBack[i] = BlzCreateFrameByType("BACKDROP", "MyStatusButtonIcon", FRAME_StatusHero[i], "", 0)` |
| 1633 | CreateStatusHeroUI | `set FRAME_StatusHeroBack2[i] = BlzCreateFrameByType("BACKDROP", "MyStatusButtonIcon", FRAME_StatusHero[i], "", 0)` |
| 1639 | CreateStatusHeroUI | `set FRAME_StatusHeroStringPlayerName[i] = BlzCreateFrameByType("TEXT", "MyPlayerName", FRAME_StatusHero[i], "", 0)` |
| 1645 | CreateStatusHeroUI | `set FRAME_StatusHeroTooltip[i] = WUI_Window("StatusHeroNameTooltip", StatusPortraitRoot, 0, 3000 + i)` |
| 1650 | CreateStatusHeroUI | `set FRAME_StatusHeroTooltipText[i] = BlzCreateFrameByType("TEXT", "StatusHeroNameTooltipText", FRAME_StatusHeroTooltip[i], "", 3100 + i)` |
| 1665 | CreateStatusHeroUI | `set FRAME_SwapSprite[i] = BlzCreateFrameByType("SPRITE", "justAName", FRAME_StatusHeroBack[i], "WarCraftIIILogo", 0)` |
| 1671 | CreateStatusHeroUI | `set FRAME_SwapSprite2[i] = BlzCreateFrameByType("SPRITE", "justAName", FRAME_StatusHeroBack[i], "WarCraftIIILogo", 0)` |
| 1686 | CreateStatusHeroUI | `set StatusTrainBox = WUI_Panel("WOSTrainKillsBox", FRAME_StatusHeroMain, 0.062, 0.0115)` |
| 1690 | CreateStatusHeroUI | `set FRAME_StatusHero[10] = BlzCreateFrameByType("BUTTON", "MyStatusButton", StatusTrainBox, "", 0)` |
| 1691 | CreateStatusHeroUI | `set FRAME_StatusHeroBack[10] = BlzCreateFrameByType("BACKDROP", "MyStatusButtonIcon", FRAME_StatusHero[10], "", 0)` |
| 1700 | CreateStatusHeroUI | `set FRAME_StatusHeroStringPlayerKill[10] = BlzCreateFrameByType("TEXT", "MyPlayerName", FRAME_StatusHero[10], "", 0)` |
| 1710 | CreateStatusHeroUI | `set FRAME_StatusHeroStringPlayerTakenDamageMag = BlzCreateFrameByType("TEXT", "MyPlayerName1", FRAME_StatusHeroMain2, "", 0)` |

## triggers/WOS_Start/WoS_Pick_Init.j

68 creation/TOC sites.

| Line | Function | Creation |
|---|---|---|
| 371 | WOS_CreatePickBans | `set WOS_PickBanPlate = BlzCreateFrameByType("BACKDROP", "WOSPickBanPlate", parent, "", 0)` |
| 376 | WOS_CreatePickBans | `set WOS_PickBanTitle = BlzCreateFrameByType("TEXT", "WOSPickBanTitle", WOS_PickBanPlate, "", 0)` |
| 385 | WOS_CreatePickBans | `set WOS_PickBanButton[i] = BlzCreateFrameByType("BUTTON", "WOSPickBanSlot", WOS_PickBanPlate, "", i)` |
| 388 | WOS_CreatePickBans | `set WOS_PickBanIcon[i] = BlzCreateFrameByType("BACKDROP", "WOSPickBanIcon", WOS_PickBanButton[i], "", i)` |
| 391 | WOS_CreatePickBans | `set WOS_PickBanSlash[i] = BlzCreateFrameByType("BACKDROP", "WOSPickBanSlash", WOS_PickBanButton[i], "", i)` |
| 398 | WOS_CreatePickBans | `set WOS_PickBanName[i] = BlzCreateFrameByType("TEXT", "WOSPickBanName", WOS_PickBanPlate, "", i)` |
| 402 | WOS_CreatePickBans | `set WOS_PickBanFx[i] = BlzCreateFrameByType("SPRITE", "WOSPickBanFx", WOS_PickBanPlate, "WarCraftIIILogo", i)` |
| 411 | WOS_CreatePickBans | `set tip = WUI_Panel("WOSPickBanTip", WOS_PickBanPlate, 0.110, 0.018)` |
| 415 | WOS_CreatePickBans | `set WOS_PickBanTipText[i] = BlzCreateFrameByType("TEXT", "WOSPickBanTipText", tip, "", i)` |
| 1147 | WOS_PickExtraCreate | `set FRAME_HeroRange = BlzCreateFrameByType("TEXT", "MyHeroStatButton", FRAME_MAIN3, "ScriptDialogButton", 0)` |
| 1149 | WOS_PickExtraCreate | `set FRAME_HeroMagRes = BlzCreateFrameByType("TEXT", "MyHeroStatButton", FRAME_MAIN3, "ScriptDialogButton", 0)` |
| 1154 | WOS_PickExtraCreate | `set WOS_PickCellIcon[i] = BlzCreateFrameByType("BACKDROP", "WOSPickCellIcon", FRAME_MAIN3, "", i)` |
| 1167 | WOS_PickExtraCreate | `set WOS_PickMainHit = BlzCreateFrameByType("BUTTON", "WOSPickMainStatHit", FRAME_HeroAttribute, "", 0)` |
| 1172 | WOS_PickExtraCreate | `set WOS_PickMainTipText = BlzCreateFrameByType("TEXT", "WOSPickMainStatTip", box, "", 0)` |
| 4341 | GuideCreateAbilityTooltip | `local framehandle tooltip = WUI_Window("AbilityNativeTooltip", FRAME_MAIN3, 0, 8000 + slot)` |
| 4342 | GuideCreateAbilityTooltip | `local framehandle tooltipText = BlzCreateFrameByType("TEXT", "AbilityNativeTooltipText", tooltip, "", 8100 + slot)` |
| 4383 | WOS_StylePickIconButton | `set part = BlzCreateFrameByType("BACKDROP", "WOSPickIconGlyph", control, "", 0)` |
| 4391 | WOS_StylePickIconButton | `set part = BlzCreateFrameByType("TEXT", "WOSPickIconCaption", control, "", 0)` |
| 4450 | WOS_LayoutHeroPick | `set part = WUI_Panel("WOSPickStatCard", FRAME_MAIN3, 0.222, 0.054)` |
| 4463 | WOS_LayoutHeroPick | `set WOS_PickStatIcon[i] = BlzCreateFrameByType("BACKDROP", "WOSPickStatIcon", FRAME_MAIN3, "", i)` |
| 4465 | WOS_LayoutHeroPick | `set WOS_PickPrimaryMark[i] = BlzCreateFrameByType("BACKDROP", "WOSPickPrimaryMark", FRAME_MAIN3, "", i)` |
| 4494 | WOS_LayoutHeroPick | `set FRAME_PlayerPickDifficultPlate = BlzCreateFrameByType("BACKDROP", "WOSPickDifficultyPlate", FRAME_MAIN3, "", 0)` |
| 4495 | WOS_LayoutHeroPick | `set FRAME_PlayerPickAnimePlate = BlzCreateFrameByType("BACKDROP", "WOSPickAnimePlate", FRAME_MAIN3, "", 0)` |
| 4501 | WOS_LayoutHeroPick | `set FRAME_PlayerPickAnimeText = BlzCreateFrameByType("TEXT", "WOSPickAnimeText", FRAME_PlayerPickAnimePlate, "", 0)` |
| 4524 | WOS_LayoutHeroPick | `set WOS_PickTimerPlate = BlzCreateFrameByType("BACKDROP", "WOSPickTimerPlate", FRAME_MAIN, "", 0)` |
| 4691 | WOS_CreatePriorityUi | `set WOS_ProtectGlow[i] = BlzCreateFrameByType("SPRITE", "WOSProtectGlow", FRAME_MAIN2, "WarCraftIIILogo", i)` |
| 4699 | WOS_CreatePriorityUi | `set WOS_PriorityMark[i] = BlzCreateFrameByType("BACKDROP", "WOSPriorityMark", FRAME_ICON[i], "", i)` |
| 4709 | WOS_CreatePriorityUi | `set WOS_ProtectButton = BlzCreateFrameByType("BUTTON", "MyIconButton", FRAME_MAIN3, "WOSIconButtonTemplate", 0)` |
| 4710 | WOS_CreatePriorityUi | `set WOS_ProtectButtonIcon = BlzCreateFrameByType("BACKDROP", "MyIconButtonIcon", WOS_ProtectButton, "", 0)` |
| 4720 | WOS_CreatePriorityUi | `set WOS_PrioChoiceButton = BlzCreateFrameByType("BUTTON", "MyIconButton", FRAME_MAIN3, "WOSIconButtonTemplate", 0)` |
| 4721 | WOS_CreatePriorityUi | `set WOS_PrioChoiceIcon = BlzCreateFrameByType("BACKDROP", "MyIconButtonIcon", WOS_PrioChoiceButton, "", 0)` |
| 4731 | WOS_CreatePriorityUi | `set WOS_PriorityBadge = BlzCreateFrameByType("BACKDROP", "WOSPriorityBadge", FRAME_MAIN3, "", 0)` |
| 4737 | WOS_CreatePriorityUi | `set WOS_PriorityBadgeText = BlzCreateFrameByType("TEXT", "WOSPriorityBadgeText", FRAME_MAIN3, "", 0)` |
| 4749 | WOS_CreateBanLockNotice | `set FRAME_BanLockNotice = BlzCreateFrameByType("TEXT", "WOSBanLockNotice", WUI_GetRoot(), "", 0)` |
| 4787 | WOS_CreatePickShell | `set FRAME_PlayerPickDifficultText = BlzCreateFrameByType("TEXT", "MyHeroNameButton", FRAME_MAIN3, "ScriptDialogButton", 0)` |
| 4795 | WOS_CreatePickShell | `set FRAME_HeroModel = BlzCreateFrameByType("BACKDROP", "Port", FRAME_MAIN3, "", 0)` |
| 4802 | WOS_CreatePickShell | `set border = WUI_Window("WOSPickPortraitSurface", FRAME_MAIN3, 1, 0)` |
| 4805 | WOS_CreatePickShell | `set FRAME_HeroAttribute = BlzCreateFrameByType("BACKDROP", "attribute", FRAME_MAIN3, "", 0)` |
| 4811 | WOS_CreatePickShell | `set FRAME_HeroAttackType = BlzCreateFrameByType("BACKDROP", "atk", FRAME_MAIN3, "", 0)` |
| 4817 | WOS_CreatePickShell | `set FRAME_HeroStr = BlzCreateFrameByType("TEXT", "MyHeroStatButton", FRAME_MAIN3, "ScriptDialogButton", 0)` |
| 4823 | WOS_CreatePickShell | `set FRAME_HeroAgi = BlzCreateFrameByType("TEXT", "MyHeroStatButton", FRAME_MAIN3, "ScriptDialogButton", 0)` |
| 4828 | WOS_CreatePickShell | `set FRAME_HeroInt = BlzCreateFrameByType("TEXT", "MyHeroStatButton", FRAME_MAIN3, "ScriptDialogButton", 0)` |
| 4833 | WOS_CreatePickShell | `set FRAME_HeroAtk = BlzCreateFrameByType("TEXT", "MyHeroStatButton", FRAME_MAIN3, "ScriptDialogButton", 0)` |
| 4838 | WOS_CreatePickShell | `set FRAME_HeroArmor = BlzCreateFrameByType("TEXT", "MyHeroStatButton", FRAME_MAIN3, "ScriptDialogButton", 0)` |
| 4843 | WOS_CreatePickShell | `set FRAME_HeroMS = BlzCreateFrameByType("TEXT", "MyHeroStatButton", FRAME_MAIN3, "ScriptDialogButton", 0)` |
| 4848 | WOS_CreatePickShell | `set FRAME_HeroAS = BlzCreateFrameByType("TEXT", "MyHeroStatButton", FRAME_MAIN3, "ScriptDialogButton", 0)` |
| 4874 | WOS_CreatePickCatalogue | `set FRAME_Pick[k] = BlzCreateFrameByType("BUTTON", "MyIconButton", FRAME_MAIN2, "WOSIconButtonTemplate", 0)` |
| 4875 | WOS_CreatePickCatalogue | `set FRAME_ICON_Pick[k] = BlzCreateFrameByType("BACKDROP", "MyIconButtonIcon", FRAME_Pick[k], "", 0)` |
| 4919 | WOS_CreatePickCatalogue | `set FRAME_ICON[i] = BlzCreateFrameByType("BUTTON", "MyIconButton", FRAME_MAIN2, "WOSIconButtonTemplate", 0)` |
| 4920 | WOS_CreatePickCatalogue | `set FRAME_ICON2[i] = BlzCreateFrameByType("BACKDROP", "MyIconButtonIcon", FRAME_ICON[i], "", 0)` |
| 4967 | WOS_CreatePickCategories | `set Frame_PageHeroList[i] = BlzCreateFrameByType("BUTTON", "MyIconButton", FRAME_MAIN2, "WOSIconButtonTemplate", 0)` |
| 4968 | WOS_CreatePickCategories | `set Frame_PageHeroListImage[i] = BlzCreateFrameByType("BACKDROP", "MyIconButtonIcon", Frame_PageHeroList[i], "", 0)` |
| 4997 | WOS_CreatePickCategories | `set FRAME_Repick[i] = BlzCreateFrameByType("BUTTON", "MyIconButton", WUI_GetTopActionOwner(), "WOSIconButtonTemplate", 0)` |
| 5000 | WOS_CreatePickCategories | `set FRAME_RepickHover[i] = BlzCreateFrameByType("BACKDROP", "MyIconButtonIcon", FRAME_Repick[i], "", 0)` |
| 5004 | WOS_CreatePickCategories | `set FRAME_RepickText[i] = BlzCreateFrameByType("BACKDROP", "MyIconButtonIcon", FRAME_Repick[i], "", 0)` |
| 5010 | WOS_CreatePickCategories | `set FRAME_Swap[i] = BlzCreateFrameByType("BUTTON", "MyIconButton", WUI_GetTopActionOwner(), "WOSIconButtonTemplate", 0)` |
| 5013 | WOS_CreatePickCategories | `set FRAME_SwapHover[i] = BlzCreateFrameByType("BACKDROP", "MyIconButtonIcon", FRAME_Swap[i], "", 0)` |
| 5017 | WOS_CreatePickCategories | `set FRAME_SwapText[i] = BlzCreateFrameByType("BACKDROP", "MyIconButtonIcon", FRAME_Swap[i], "", 0)` |
| 5041 | WOS_CreatePickAbilities | `set FRAME_ICON5[i] = BlzCreateFrameByType("BUTTON", "MyIconButton", FRAME_MAIN3, "WOSIconButtonTemplate", 0)` |
| 5043 | WOS_CreatePickAbilities | `set FRAME_ICON6[i] = BlzCreateFrameByType("BACKDROP", "MyIconButtonIcon", FRAME_ICON5[i], "", 0)` |
| 5052 | WOS_CreatePickAbilities | `set FRAME_AbiText[i] = BlzCreateFrameByType("TEXT", "MyIconTextAbi", FRAME_ICON5[i], "", 0)` |
| 5100 | WOS_CreatePickPlayers | `set FRAME_PlayerPick[i] = BlzCreateFrameByType("BUTTON", "MyPickTeamButton", FRAME_MAIN, "", 0)` |
| 5103 | WOS_CreatePickPlayers | `set FRAME_PlayerPickBack[i] = BlzCreateFrameByType("BACKDROP", "MyPickTeamButton", FRAME_PlayerPick[i], "", 0)` |
| 5114 | WOS_CreatePickPlayers | `set FRAME_PlayerPickText[i] = BlzCreateFrameByType("TEXT", "MyIconTextAbi", FRAME_PlayerPick[i], "", 0)` |
| 5133 | WOS_CreatePickPlayers | `set FRAME_BanSpinSprite = BlzCreateFrameByType("SPRITE", "justAName", FRAME_MAIN, "WarCraftIIILogo", 0)` |
| 5142 | WOS_CreatePickPlayers | `set FRAME_BanHighlight[i] = BlzCreateFrameByType("SPRITE", "justAName", FRAME_MAIN, "WarCraftIIILogo", 0)` |
| 5151 | WOS_CreatePickPlayers | `set FRAME_TimerToStart = BlzCreateFrameByType("TEXT", "TextT", FRAME_MAIN2, "", 0)` |
| 5798 | PickChat_Build | `set PickChat_Panel = BlzCreateFrameByType("FRAME", "WOSPickChat", WUI_GetRoot(), "", 0)` |

## triggers/WOS_Start/WoS_Shop_Init.j

96 creation/TOC sites.

| Line | Function | Creation |
|---|---|---|
| 1277 | ShopCreateDescScroll | `set FRAME_ShopDescWheel = BlzCreateFrameByType("BUTTON", "ShopDescWheel", FRAME_ShopItemDescription, "", 0)` |
| 1285 | ShopCreateDescScroll | `set FRAME_ShopDescScroll = BlzCreateFrame("QuestMainListScrollBar", FRAME_ShopItemDescription, 0, 9152)` |
| 1347 | ShopCreateItemTooltip | `local framehandle tooltip = BlzCreateFrameByType("BACKDROP", "ShopNativeTooltip", FRAME_ShopMAIN, "", context)` |
| 1348 | ShopCreateItemTooltip | `local framehandle tooltipText = BlzCreateFrameByType("TEXT", "ShopNativeTooltipText", tooltip, "", context)` |
| 1357 | ShopCreateItemTooltip | `set manaIcon = BlzCreateFrameByType("BACKDROP", "ShopTooltipManaIcon", tooltip, "", context)` |
| 1363 | ShopCreateItemTooltip | `set manaText = BlzCreateFrameByType("TEXT", "ShopTooltipManaText", tooltip, "", context)` |
| 4268 | ShopVipText | `local framehandle frame = BlzCreateFrameByType("TEXT", "ShopVipText", parent, "", 0)` |
| 4297 | ShopVipIcons | `set icon = BlzCreateFrameByType("BACKDROP", "ShopVipEmoji", FRAME_ShopVipPage, "", tier * 16 + shown)` |
| 4325 | ShopVipCard | `set FRAME_ShopVipGlow = BlzCreateFrameByType("BACKDROP", "ShopVipGlow", FRAME_ShopVipPage, "", 0)` |
| 4333 | ShopVipCard | `set card = BlzCreateFrameByType("BACKDROP", "ShopVipCard", FRAME_ShopVipPage, "", tier)` |
| 4340 | ShopVipCard | `set FRAME_ShopVipSheen[tier] = BlzCreateFrameByType("BACKDROP", "ShopVipSheen", FRAME_ShopVipPage, "", tier)` |
| 4347 | ShopVipCard | `set part = BlzCreateFrameByType("BACKDROP", "ShopVipCardFrame", FRAME_ShopVipPage, "", tier)` |
| 4363 | ShopVipCard | `set part = BlzCreateFrameByType("BACKDROP", "ShopVipRibbon", FRAME_ShopVipPage, "", 0)` |
| 4376 | ShopVipCard | `set FRAME_ShopVipOwned[tier] = BlzCreateFrameByType("FRAME", "ShopVipOwned", FRAME_ShopVipPage, "", tier)` |
| 4383 | ShopVipCard | `set part = BlzCreateFrameByType("BACKDROP", "ShopVipHeart", FRAME_ShopVipOwned[tier], "", tier)` |
| 4437 | ShopCreateVipPage | `set FRAME_ShopVipPage = BlzCreateFrameByType("BACKDROP", "ShopVipPage", FRAME_ShopMAIN, "", 0)` |
| 6743 | QB_Decor | `local framehandle fr = BlzCreateFrameByType("BACKDROP", name, parent, "", 0)` |
| 6750 | QB_Text | `local framehandle fr = BlzCreateFrameByType("TEXT", name, parent, "", 0)` |
| 6771 | QB_Button | `local framehandle fr = BlzCreateFrameByType("BUTTON", name, parent, "WOSQB" + glyph + "Template", codeId)` |
| 7143 | QB_CreateUI | `set QB_Panel = WUI_Window("WOSQuickBuyPanel", FRAME_ShopMAIN, 92, 0)` |
| 7174 | QB_CreateUI | `set QB_Slot[i] = BlzCreateFrameByType("BUTTON", "WOSQuickBuySlot", QB_Panel, "WOSQBslotTemplate", i)` |
| 7256 | QB_CreateUI | `set QB_Preview[i] = BlzCreateFrameByType("FRAME", "WOSQuickBuyPreviewRoot", WUI_GetRoot(), "", i)` |
| 8045 | ShopCreateFastToggles | `set FRAME_FastBuyToggle = BlzCreateFrameByType("BUTTON", "ShopFastBuy", FRAME_ShopItemInventory, "WOSIconButtonTemplate", 0)` |
| 8047 | ShopCreateFastToggles | `set FRAME_FastBuyIcon = BlzCreateFrameByType("BACKDROP", "ShopFastBuyIcon", FRAME_FastBuyToggle, "", 0)` |
| 8052 | ShopCreateFastToggles | `set FRAME_FastSellToggle = BlzCreateFrameByType("BUTTON", "ShopFastSell", FRAME_ShopItemInventory, "WOSIconButtonTemplate", 0)` |
| 8054 | ShopCreateFastToggles | `set FRAME_FastSellIcon = BlzCreateFrameByType("BACKDROP", "ShopFastSellIcon", FRAME_FastSellToggle, "", 0)` |
| 8060 | ShopCreateFastToggles | `set FRAME_FastBuyCaption = BlzCreateFrameByType("TEXT", "ShopFastBuyCaption", FRAME_ShopItemInventory, "", 0)` |
| 8061 | ShopCreateFastToggles | `set FRAME_FastSellCaption = BlzCreateFrameByType("TEXT", "ShopFastSellCaption", FRAME_ShopItemInventory, "", 0)` |
| 8089 | ShopStylePageButton | `local framehandle plate = BlzCreateFrameByType("BACKDROP", "ShopPagePlate", control, "", 0)` |
| 8207 | WOS_LayoutShop | `set FRAME_ShopItemName[42] = BlzCreateFrameByType("TEXT", "ShopTreeItemName", FRAME_ShopItem[42], "", 42)` |
| 8231 | WOS_LayoutShop | `set FRAME_ShopItemName[branch] = BlzCreateFrameByType("TEXT", "ShopTreeItemName", FRAME_ShopItem[branch], "", branch)` |
| 8253 | WOS_LayoutShop | `set FRAME_ShopInventoryItemName[i] = BlzCreateFrameByType("TEXT", "WOSShopInventoryItemName", FRAME_ShopItemInventorySlot[i], "", i)` |
| 8353 | WOS_CreateShopShell | `set FRAME_ShopMAIN = WUI_Window("WOSWindow", WUI_GetRoot(), 0, 0)` |
| 8357 | WOS_CreateShopShell | `set Shop_Anchor = BlzCreateFrameByType("FRAME", "ShopMotionAnchor", WUI_GetRoot(), "", 0)` |
| 8358 | WOS_CreateShopShell | `set Shop_GridAnchor = BlzCreateFrameByType("FRAME", "ShopGridAnchor", Shop_Anchor, "", 0)` |
| 8374 | WOS_CreateShopShell | `set FRAME_ShopItemList = WUI_Window("WOSWindow", FRAME_ShopMAIN, 1, 0)` |
| 8379 | WOS_CreateShopShell | `set FRAME_ShopItemCraft = WUI_Window("WOSWindow", FRAME_ShopMAIN, 1, 0)` |
| 8388 | WOS_CreateShopShell | `set FRAME_ShopCraftUpgradeWheelArea = BlzCreateFrameByType("BUTTON", "ShopCraftUpgradeWheelArea", FRAME_ShopItemCraft, "", 5101)` |
| 8398 | WOS_CreateShopShell | `set FRAME_ShopCraftComponentWheelArea = BlzCreateFrameByType("BUTTON", "ShopCraftComponentWheelArea", FRAME_ShopItemCraft, "", 5102)` |
| 8408 | WOS_CreateShopShell | `set FRAME_ShopItemDescription = WUI_Window("WOSWindow", FRAME_ShopMAIN, 1, 0)` |
| 8413 | WOS_CreateShopShell | `set FRAME_ShopItemDescriptionName = BlzCreateFrameByType("TEXT", "MyIconButtonCost", FRAME_ShopItemDescription, "", 0)` |
| 8416 | WOS_CreateShopShell | `set FRAME_ShopDescriptionManaIcon = BlzCreateFrameByType("BACKDROP", "ShopDescriptionManaIcon", FRAME_ShopItemDescription, "", 0)` |
| 8420 | WOS_CreateShopShell | `set FRAME_ShopDescriptionManaText = BlzCreateFrameByType("TEXT", "ShopDescriptionManaText", FRAME_ShopItemDescription, "", 0)` |
| 8423 | WOS_CreateShopShell | `set FRAME_ShopItemDescriptionName2 = BlzCreateFrameByType("TEXT", "MyIconButtonCost", FRAME_ShopItemDescription, "", 0)` |
| 8427 | WOS_CreateShopShell | `set FRAME_ShopItemInventory = WUI_Window("WOSWindow", FRAME_ShopMAIN, 1, 0)` |
| 8432 | WOS_CreateShopShell | `set FRAME_ShopItemInventoryName = BlzCreateFrameByType("TEXT", "MyIconButtonCost", FRAME_ShopItemInventory, "", 0)` |
| 8435 | WOS_CreateShopShell | `set FRAME_ShopGoldPlate = WUI_Panel("ShopGoldPlate", FRAME_ShopItemInventory, 0.092, 0.020)` |
| 8440 | WOS_CreateShopShell | `set FRAME_ShopGoldText = BlzCreateFrameByType("BACKDROP", "ShopGoldCoin", FRAME_ShopGoldPlate, "", 0)` |
| 8445 | WOS_CreateShopShell | `set FRAME_ShopGoldText = BlzCreateFrameByType("TEXT", "ShopGoldText", FRAME_ShopGoldPlate, "", 0)` |
| 8452 | WOS_CreateShopShell | `set FRAME_ShopSearchLabel = BlzCreateFrameByType("TEXT", "ShopSearchLabel", FRAME_ShopMAIN, "", 0)` |
| 8475 | WOS_CreateShopShell | `set FRAME_ShopSearchClear = BlzCreateFrameByType("BUTTON", "ShopSearchClear", FRAME_ShopMAIN, "WOSIconButtonTemplate", 0)` |
| 8478 | WOS_CreateShopShell | `set FRAME_ShopSearchClearIcon = BlzCreateFrameByType("BACKDROP", "ShopSearchClearIcon", FRAME_ShopSearchClear, "", 0)` |
| 8483 | WOS_CreateShopShell | `set FRAME_ShopSearchPrevious = BlzCreateFrameByType("BUTTON", "ShopSearchPrevious", FRAME_ShopMAIN, "WOSIconButtonTemplate", 0)` |
| 8486 | WOS_CreateShopShell | `set FRAME_ShopSearchPreviousIcon = BlzCreateFrameByType("BACKDROP", "ShopSearchPreviousIcon", FRAME_ShopSearchPrevious, "", 0)` |
| 8491 | WOS_CreateShopShell | `set FRAME_ShopSearchPageText = BlzCreateFrameByType("TEXT", "ShopSearchPageText", FRAME_ShopMAIN, "", 0)` |
| 8497 | WOS_CreateShopShell | `set FRAME_ShopSearchNext = BlzCreateFrameByType("BUTTON", "ShopSearchNext", FRAME_ShopMAIN, "WOSIconButtonTemplate", 0)` |
| 8500 | WOS_CreateShopShell | `set FRAME_ShopSearchNextIcon = BlzCreateFrameByType("BACKDROP", "ShopSearchNextIcon", FRAME_ShopSearchNext, "", 0)` |
| 8510 | WOS_CreateShopShell | `set FRAME_ShopItemCraftSprite = WUI_Border("ShopSelectedRecipe", FRAME_ShopItemCraft)` |
| 8513 | WOS_CreateShopShell | `set FRAME_ShopItemCraftSprite2 = WUI_Border("ShopSelectedInventory", FRAME_ShopItemInventory)` |
| 8519 | WOS_CreateShopShell | `set FRAME_ShopClose = BlzCreateFrameByType("BUTTON", "ShopCloseButton", FRAME_ShopMAIN, "", 0)` |
| 8522 | WOS_CreateShopShell | `set border = BlzCreateFrameByType("BACKDROP", "ShopCloseBack", FRAME_ShopClose, "", 0)` |
| 8526 | WOS_CreateShopShell | `set border = BlzCreateFrameByType("BACKDROP", "ShopCloseGlyph", FRAME_ShopClose, "", 0)` |
| 8546 | WOS_CreateShopShell | `set border = BlzCreateFrameByType("BACKDROP", "ShopTreeDivider", FRAME_ShopItemDescription, "", 0)` |
| 8554 | WOS_CreateShopShell | `set FRAME_ShopRecipeTitle = BlzCreateFrameByType("TEXT", "ShopRecipeTitle", FRAME_ShopItemCraft, "", 0)` |
| 8560 | WOS_CreateShopShell | `set FRAME_ShopRecipeLine[line] = BlzCreateFrameByType("BACKDROP", "ShopRecipeEdge", FRAME_ShopItemCraft, "", line)` |
| 8600 | ShopTabTooltip | `local framehandle text = BlzCreateFrameByType("TEXT", "WOSShopTabTooltipText", box, "", 0)` |
| 8666 | WOS_CreateShopTabs | `set FRAME_AutoBuyCheckbox = BlzCreateFrame("QuestCheckBox2", FRAME_ShopMAIN, 0, 0)` |
| 8681 | WOS_CreateShopTabs | `set FRAME_AutoBuyText = BlzCreateFrameByType("TEXT", "MyPlayerName", FRAME_ShopMAIN, "", 0)` |
| 8695 | ShopCreateChips | `set ShopChipBar = BlzCreateFrameByType("FRAME", "WOSShopChipBar", FRAME_ShopItemList, "", 0)` |
| 8707 | ShopCreateChips | `set ShopChipMark[i] = BlzCreateFrameByType("BACKDROP", "WOSShopChipMark", ShopChip[i], "", i)` |
| 8728 | ShopCreateChips | `set ShopChipEmpty = BlzCreateFrameByType("TEXT", "WOSShopChipEmpty", FRAME_ShopItemList, "", 0)` |
| 8754 | WOS_CreateShopCatalogue | `set FRAME_ShopItemCard[i] = BlzCreateFrameByType("BACKDROP", "ShopItemCard", FRAME_ShopItemList, "", i)` |
| 8763 | WOS_CreateShopCatalogue | `set FRAME_ShopItem[i] = BlzCreateFrameByType("BUTTON", "MyIconButton", FRAME_ShopItemList, "WOSIconButtonTemplate", 0)` |
| 8765 | WOS_CreateShopCatalogue | `set FRAME_ShopItemBack[i] = BlzCreateFrameByType("BACKDROP", "MyIconButtonIcon", FRAME_ShopItem[i], "", 0)` |
| 8775 | WOS_CreateShopCatalogue | `set FRAME_ShopItemName[i] = BlzCreateFrameByType("TEXT", "ShopItemName", FRAME_ShopItem[i], "", i)` |
| 8779 | WOS_CreateShopCatalogue | `set FRAME_ShopItemPricePlate[i] = BlzCreateFrameByType("BACKDROP", "ShopPricePlate", FRAME_ShopItem[i], "", i)` |
| 8783 | WOS_CreateShopCatalogue | `set FRAME_ShopItemCost[i] = BlzCreateFrameByType("TEXT", "MyIconButtonCost", FRAME_ShopItem[i], "", 0)` |
| 8818 | WOS_CreateShopRecipes | `set FRAME_ShopItem[i] = BlzCreateFrameByType("BUTTON", "MyIconButton", FRAME_ShopItemCraft, "WOSIconButtonTemplate", 0)` |
| 8820 | WOS_CreateShopRecipes | `set FRAME_ShopItemBack[i] = BlzCreateFrameByType("BACKDROP", "MyIconButtonIcon", FRAME_ShopItem[i], "", 0)` |
| 8824 | WOS_CreateShopRecipes | `set FRAME_ShopItemPricePlate[i] = BlzCreateFrameByType("BACKDROP", "ShopTreePricePlate", FRAME_ShopItem[i], "", i)` |
| 8828 | WOS_CreateShopRecipes | `set FRAME_ShopItemCost[i] = BlzCreateFrameByType("TEXT", "MyIconButtonCost", FRAME_ShopItem[i], "", 0)` |
| 8860 | WOS_CreateShopRecipes | `set FRAME_ShopItem[i] = BlzCreateFrameByType("BUTTON", "MyIconButton", FRAME_ShopItemCraft, "WOSIconButtonTemplate", 0)` |
| 8862 | WOS_CreateShopRecipes | `set FRAME_ShopItemBack[i] = BlzCreateFrameByType("BACKDROP", "MyIconButtonIcon", FRAME_ShopItem[i], "", 0)` |
| 8865 | WOS_CreateShopRecipes | `set FRAME_ShopItemPricePlate[i] = BlzCreateFrameByType("BACKDROP", "ShopTreePricePlate", FRAME_ShopItem[i], "", i)` |
| 8869 | WOS_CreateShopRecipes | `set FRAME_ShopItemCost[i] = BlzCreateFrameByType("TEXT", "MyIconButtonCost", FRAME_ShopItem[i], "", 0)` |
| 8886 | WOS_CreateShopRecipes | `set FRAME_ShopCraftUpgradeScroll = BlzCreateFrame("QuestMainListScrollBar", FRAME_ShopItemCraft, 0, 9150)` |
| 8900 | WOS_CreateShopRecipes | `set FRAME_ShopCraftComponentScroll = BlzCreateFrame("QuestMainListScrollBar", FRAME_ShopItemCraft, 0, 9151)` |
| 8919 | ShopTradeSideText | `local framehandle text = BlzCreateFrameByType("TEXT", name, owner, "", 0)` |
| 8950 | WOS_CreateShopInventory | `set FRAME_ShopInventoryCard[i] = BlzCreateFrameByType("BACKDROP", "ShopInventoryCard", FRAME_ShopItemInventory, "", i)` |
| 8959 | WOS_CreateShopInventory | `set FRAME_ShopItemInventorySlot[i] = BlzCreateFrameByType("BUTTON", "MyIconButton", FRAME_ShopItemInventory, "WOSIconButtonTemplate", 0)` |
| 8961 | WOS_CreateShopInventory | `set FRAME_ShopItemInventorySlotBack[i] = BlzCreateFrameByType("BACKDROP", "MyIconButtonIcon", FRAME_ShopItemInventorySlot[i], "", 0)` |
| 8973 | WOS_CreateShopInventory | `set FRAME_ShopInventoryPricePlate[i] = BlzCreateFrameByType("BACKDROP", "ShopInventoryPricePlate", FRAME_ShopItemInventorySlot[i], "", i)` |
| 8978 | WOS_CreateShopInventory | `set FRAME_ShopItemInventorySlotCost[i] = BlzCreateFrameByType("TEXT", "MyIconButtonCost", FRAME_ShopItemInventorySlot[i], "", 0)` |
| 8995 | WOS_CreateShopInventory | `set ShopBuyNote = BlzCreateFrameByType("TEXT", "ShopBuyNote", FRAME_ShopItemCraft, "", 0)` |
| 8996 | WOS_CreateShopInventory | `set ShopSellNote = BlzCreateFrameByType("TEXT", "ShopSellNote", FRAME_ShopItemInventory, "", 0)` |
| 9021 | WOS_CreateShopInventory | `set ShopSellGlow = BlzCreateFrameByType("SPRITE", "ShopSellGlow", FRAME_ShopItemInventory, "WarCraftIIILogo", 0)` |

## triggers/WOS_Start/WOSUI.j

94 creation/TOC sites.

| Line | Function | Creation |
|---|---|---|
| 1962 | WUI_AnimCreateHelpers | `local framehandle probe = BlzCreateFrameByType("FRAME", "WOSAnimProbe", WUI_Root, "", 0)` |
| 1963 | WUI_AnimCreateHelpers | `local framehandle child = BlzCreateFrameByType("BACKDROP", "WOSAnimProbeChild", probe, "", 0)` |
| 2418 | WUI_ThemeCreate | `local framehandle target = BlzCreateFrame(name, parent, level, context)` |
| 2430 | WUI_ThemeCreateType | `local framehandle target = BlzCreateFrameByType(frameType, name, parent, template, context)` |
| 3031 | WUI_NewAreaWipeLayer | `local framehandle frame = BlzCreateFrameByType("BACKDROP", name, WUI_Root, "", 0)` |
| 3067 | WUI_IconCaption | `local framehandle text = BlzCreateFrameByType("TEXT", "WOSIconCaption", owner, "", 0)` |
| 3945 | WUI_Passive | `local framehandle container = BlzCreateFrameByType("BACKDROP", name, parent, "", 0)` |
| 4132 | WUI_Panel | `local framehandle panel = BlzCreateFrameByType("BACKDROP", name, parent, "", 0)` |
| 4141 | WUI_CreateFill | `local framehandle fill = BlzCreateFrameByType("BACKDROP", name, parent, "", 0)` |
| 4154 | WUI_Border | `local framehandle edge = BlzCreateFrameByType("BACKDROP", name, owner, "", 0)` |
| 4164 | WUI_Piece | `local framehandle piece = BlzCreateFrameByType("BACKDROP", name, parent, "", 0)` |
| 4279 | WUI_IconFrame | `local framehandle edge = BlzCreateFrameByType("BACKDROP", "WOSIconFrame", owner, "", 0)` |
| 4300 | WUI_Window | `local framehandle panel = BlzCreateFrameByType("BACKDROP", name, parent, "", context)` |
| 4301 | WUI_Window | `local framehandle edge = WUI_Border(name + "Edge", panel)` |
| 4315 | WUI_GlassWindow | `local framehandle panel = BlzCreateFrameByType("BACKDROP", name, parent, "", context)` |
| 4316 | WUI_GlassWindow | `local framehandle fill = BlzCreateFrameByType("BACKDROP", name + "Glass", panel, "", context)` |
| 4323 | WUI_GlassWindow | `set edge = WUI_Border(name + "Edge", panel)` |
| 4360 | WUI_HeroMeter | `set edge = BlzCreateFrameByType("BACKDROP", "WOSMeterFill", panel, "", 0)` |
| 4517 | WUI_SimpleBorder | `local framehandle edge = BlzCreateFrameByType("SIMPLESTATUSBAR", "WOSBuffBorder", owner, "", 0)` |
| 4605 | WUI_RenderHeroProgress | `set WUI_ProgressPanel[index] = WUI_Window("WOSAbilityProgress", WUI_Root, 0, 0)` |
| 4606 | WUI_RenderHeroProgress | `set back = BlzCreateFrameByType("BACKDROP", "WOSProgressBack", WUI_ProgressPanel[index], "", 0)` |
| 4607 | WUI_RenderHeroProgress | `set WUI_ProgressBar[index] = BlzCreateFrameByType("STATUSBAR", "WOSProgressBar", WUI_ProgressPanel[index], "", 0)` |
| 4608 | WUI_RenderHeroProgress | `set icon = BlzCreateFrameByType("BACKDROP", "WOSProgressIcon", WUI_ProgressPanel[index], "", 0)` |
| 4611 | WUI_RenderHeroProgress | `set caption = BlzCreateFrameByType("TEXT", "WOSProgressCaption", WUI_ProgressPanel[index], "", 0)` |
| 4614 | WUI_RenderHeroProgress | `set WUI_ProgressValue[index] = BlzCreateFrameByType("TEXT", "WOSProgressValue", WUI_ProgressPanel[index], "", 0)` |
| 4783 | WUI_HeroProgressPublicRoster | `set WUI_ProgressRosterIcon[key] = BlzCreateFrameByType("BACKDROP", "WOSProgressRosterIcon", panel, "", 0)` |
| 4854 | WUI_HeroDualRow | `call SaveFrameHandle(WUI_MeterEdges, key, 22, BlzCreateFrameByType("TEXT", "WOSDualValue", panel, "", 0))` |
| 5204 | WUI_TooltipBox | `local framehandle box = BlzCreateFrameByType("FRAME", "WOSTooltipRoot", parent, "", 0)` |
| 5212 | WUI_TooltipBox | `set surface = WUI_Panel("WOSToolbarTooltip", box, width, height)` |
| 5213 | WUI_TooltipBox | `call WUI_Border("WOSToolbarTooltipBorder", surface)` |
| 5225 | WUI_TooltipSized | `local framehandle text = BlzCreateFrameByType("TEXT", "WOSToolbarTooltipText", box, "", 0)` |
| 5245 | WUI_TooltipBelowSized | `local framehandle text = BlzCreateFrameByType("TEXT", "WOSToolbarTooltipText", box, "", 0)` |
| 5289 | WUI_TooltipBelowEx | `set text = BlzCreateFrameByType("TEXT", "WOSToolbarTooltipText", box, "", 0)` |
| 5895 | WUI_HiddenHotkeyParent | `set WUI_HiddenKeyParent = BlzCreateFrameByType("FRAME", "WOSHiddenKeyParent", WUI_Root, "", 0)` |
| 5942 | WUI_RegisterHotkeyEx | `set WUI_HotkeyButton[channel] = BlzCreateFrameByType("BUTTON", "WOSHotkeyBadge", parent, "", channel)` |
| 5959 | WUI_RegisterHotkeyEx | `set part = BlzCreateFrameByType("BACKDROP", "WOSHotkeyBadgeBack", WUI_HotkeyButton[channel], "", channel)` |
| 5963 | WUI_RegisterHotkeyEx | `set WUI_HotkeyLabel[channel] = BlzCreateFrameByType("TEXT", "WOSHotkeyBadgeText", WUI_HotkeyButton[channel], "", channel)` |
| 6370 | add | `set panel = WUI_Window("WOSHeroMeter", WUI_GetRoot(), 0, 0)` |
| 6371 | add | `set back = BlzCreateFrameByType("BACKDROP", "WOSMeterBack", panel, "", 0)` |
| 6373 | add | `set icon = BlzCreateFrameByType("BACKDROP", "WOSMeterIcon", panel, "", 0)` |
| 6374 | add | `set title = BlzCreateFrameByType("TEXT", "WOSMeterTitle", panel, "", 0)` |
| 6375 | add | `set value = BlzCreateFrameByType("TEXT", "WOSMeterValue", panel, "", 0)` |
| 6449 | WUI_BindNativePortrait | `set WUI_InvisBacking = BlzCreateFrameByType("BACKDROP", "WOSInvisBacking", parent, "", 0)` |
| 6456 | WUI_BindNativePortrait | `set WUI_InvisLabel = BlzCreateFrameByType("BACKDROP", "WOSInvisLabel", parent, "", 0)` |
| 6465 | WUI_BindNativePortrait | `set WUI_SilenceLabel = BlzCreateFrameByType("BACKDROP", "WOSSilenceLabel", parent, "", 0)` |
| 6994 | WUI_InstallNativeLayout | `set WUI_HiddenDetails = BlzCreateFrameByType("SIMPLEFRAME", "WOSHiddenNativeDetails", WUI_SimpleRoot, "", 0)` |
| 7248 | WUI_CreateTextButton | `set control = BlzCreateFrameByType("BUTTON", name, parent, "", 0)` |
| 7249 | WUI_CreateTextButton | `set back = BlzCreateFrameByType("BACKDROP", name + "Back", control, "", 0)` |
| 7254 | WUI_CreateTextButton | `set text = BlzCreateFrameByType("TEXT", name + "Text", control, "", 0)` |
| 7422 | WUI_ToggleButton | `local framehandle control = BlzCreateFrameByType("BUTTON", name, WUI_Root, "", 0)` |
| 7423 | WUI_ToggleButton | `local framehandle back = BlzCreateFrameByType("BACKDROP", name + "Back", control, "", 0)` |
| 7424 | WUI_ToggleButton | `local framehandle icon = BlzCreateFrameByType("BACKDROP", name + "Glyph", control, "", 0)` |
| 8104 | WUI_CreateHotkeyEditor | `set WUI_SlotOverlay[slot] = BlzCreateFrameByType("BUTTON", "WOSHotkeySlot", WUI_Root, "", slot)` |
| 8107 | WUI_CreateHotkeyEditor | `set WUI_SlotOverlayEdge[slot] = BlzCreateFrameByType("BACKDROP", "WOSHotkeySlotEdge", WUI_SlotOverlay[slot], "", slot)` |
| 8116 | WUI_CreateHotkeyEditor | `set WUI_SlotBadge[slot] = BlzCreateFrameByType("BACKDROP", "WOSHotkeySlotBadge", WUI_Root, "", slot)` |
| 8122 | WUI_CreateHotkeyEditor | `set WUI_SlotBadgeText[slot] = BlzCreateFrameByType("TEXT", "WOSHotkeySlotBadgeText", WUI_SlotBadge[slot], "", slot)` |
| 8131 | WUI_CreateHotkeyEditor | `set WUI_HotkeyHint = WUI_Panel("WOSHotkeyHint", WUI_Root, 0.330, 0.022)` |
| 8136 | WUI_CreateHotkeyEditor | `set part = BlzCreateFrameByType("TEXT", "WOSHotkeyHintText", WUI_HotkeyHint, "", 0)` |
| 8287 | WUI_CreateHUDChrome | `set edge = BlzCreateFrameByType("TEXT", "WOSInventoryTitle", panel, "", 0)` |
| 8301 | WUI_CreateHUDChrome | `set WUI_MinimapStub = BlzCreateFrameByType("BACKDROP", "WOSMinimapStub", panel, "", 0)` |
| 8464 | WUI_CreateControls | `set back = WUI_Panel("WOSTopActionsPanel", WUI_Root, 0.180, 0.072)` |
| 8495 | WUI_CreateControls | `set WUI_MenuActive = BlzCreateFrameByType("BACKDROP", "WOSMenuActive", WUI_Menu, "", 0)` |
| 8501 | WUI_CreateControls | `set back = BlzCreateFrameByType("BACKDROP", "WOSMenuGlyphIcon", WUI_Menu, "", 0)` |
| 8510 | WUI_CreateControls | `set text = BlzCreateFrameByType("TEXT", "WOSTopActionLabel", WUI_Root, "", i)` |
| 8532 | WUI_CreateControls | `set WUI_StatsButton = BlzCreateFrameByType("BUTTON", "WOSTopStatsButton", WUI_Root, "WOSIconButtonTemplate", 0)` |
| 8536 | WUI_CreateControls | `set back = BlzCreateFrameByType("BACKDROP", "WOSTopStatsIcon", WUI_StatsButton, "", 0)` |
| 8589 | WUI_CreateControls | `set WUI_MenuSkinF[i] = BlzCreateFrameByType("BACKDROP", "WOSMenuSkinFrame", WUI_Root, "", i)` |
| 8594 | WUI_CreateControls | `set label = BlzCreateFrameByType("BACKDROP", "WOSMenuSkinFrameEdge", WUI_MenuSkinF[i], "", i)` |
| 8598 | WUI_CreateControls | `set label = BlzCreateFrameByType("TEXT", "WOSMenuSkinFrameText", WUI_MenuSkinF[i], "", i)` |
| 8623 | WUI_CreateControls | `set WUI_MenuRowButton[i] = BlzCreateFrameByType("FRAME", "WOSMenuRowButton", WUI_Root, "", i)` |
| 8628 | WUI_CreateControls | `set WUI_MenuRowSkin[i] = BlzCreateFrameByType("BACKDROP", "WOSMenuRowSkin", WUI_MenuRowButton[i], "", i)` |
| 8634 | WUI_CreateControls | `set label = BlzCreateFrameByType("TEXT", "WOSMenuRowText", WUI_MenuRowSkin[i], "", i)` |
| 8900 | WUI_CreateTestHelp | `set WUI_TestPanel = BlzCreateFrameByType("BUTTON", "WOSTestHelpPanel", WUI_Root, "", 0)` |
| 8909 | WUI_CreateTestHelp | `set back = WUI_Panel("WOSTestHelpBack", WUI_TestPanel, 0.188, 0.205)` |
| 8915 | WUI_CreateTestHelp | `set WUI_TestText = BlzCreateFrameByType("TEXT", "WOSTestHelpText", WUI_TestPanel, "", 0)` |
| 8921 | WUI_CreateTestHelp | `set WUI_TestPageLabel = BlzCreateFrameByType("TEXT", "WOSTestPageLabel", WUI_TestPanel, "", 0)` |
| 9385 | WUI_CreateFeed | `set WUI_FeedText[i] = BlzCreateFrameByType("TEXT", "WOSFeedLine", WUI_Root, "", i)` |
| 9420 | WUI_CreateGameInfo | `set WUI_InfoPanel = BlzCreateFrameByType("BUTTON", "WOSGameInfoPanel", WUI_Root, "", 0)` |
| 9428 | WUI_CreateGameInfo | `set part = BlzCreateFrameByType("BACKDROP", "WOSGameInfoBack", WUI_InfoPanel, "", 0)` |
| 9433 | WUI_CreateGameInfo | `set WUI_InfoTitle = BlzCreateFrameByType("TEXT", "WOSGameInfoTitle", WUI_InfoPanel, "", 0)` |
| 9441 | WUI_CreateGameInfo | `set WUI_InfoIcon[i] = BlzCreateFrameByType("BACKDROP", "WOSGameInfoIcon", WUI_InfoPanel, "", i)` |
| 9447 | WUI_CreateGameInfo | `set WUI_InfoText[i] = BlzCreateFrameByType("TEXT", "WOSGameInfoText", WUI_InfoPanel, "", i)` |
| 9461 | WUI_CreateGameInfo | `set WUI_InfoPageLabel = BlzCreateFrameByType("TEXT", "WOSGameInfoPage", WUI_InfoPanel, "", 0)` |
| 9484 | WUI_GhostIcon | `local framehandle icon = BlzCreateFrameByType("BACKDROP", name, WUI_Root, "", 0)` |
| 9492 | WUI_GhostText | `local framehandle back = BlzCreateFrameByType("BACKDROP", name, WUI_Root, "", 0)` |
| 9493 | WUI_GhostText | `local framehandle text = BlzCreateFrameByType("TEXT", name + "Text", back, "", 0)` |
| 9586 | WUI_CreateGhostControls | `set WUI_Ghost[2] = BlzCreateFrameByType("BACKDROP", "WOSGhostDiscord", WUI_InfoOwner, "", 0)` |
| 9592 | WUI_CreateGhostControls | `set part = BlzCreateFrameByType("BACKDROP", "WOSGhostDiscordIcon", WUI_Ghost[2], "", 0)` |
| 9637 | WUI_FxStrip | `local framehandle strip = BlzCreateFrameByType("BACKDROP", "WOSPressHaloStrip", box, "", k)` |
| 9644 | WUI_VeilLayer | `local framehandle frame = BlzCreateFrameByType("BACKDROP", name, WUI_Root, "", k)` |
| 9664 | WUI_FxCreatePool | `set box = BlzCreateFrameByType("FRAME", "WOSPressHalo", WUI_Root, "", k)` |
| 9731 | WUI_Bootstrap | `set WUI_FrameDefinitionsReady = BlzLoadTOCFile("UI\\WOS\\Templates.toc")` |
| 9738 | WUI_Bootstrap | `set WUI_ServiceBoard = CreateLeaderboardBJ(bj_FORCE_ALL_PLAYERS, "WOS UI")` |
| 9761 | WUI_Bootstrap | `set WUI_TopActionOwner = BlzCreateFrameByType("FRAME", "WOSTopActions", WUI_Root, "", 0)` |


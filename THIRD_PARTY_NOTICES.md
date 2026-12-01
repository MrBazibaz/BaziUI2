# Bazi UI — third-party notices and credits

Release candidate: v1.19. This document records provenance and outstanding
distribution requirements. It does not grant rights to third-party material
or declare the current package cleared for publication.

## Credits and existing licenses

- **EverChat — Lokzsxf:** MIT. Original copyright and license in
  Modules/Chat/BaziChat/LICENSE. https://www.curseforge.com/wow/addons/everchat
- **Lueur — Armytille:** MIT. Original copyright and license in
  Modules/Gathering/BaziEffects/LICENSE.txt, covering the identified Lua and gathering
  textures. https://www.curseforge.com/wow/addons/lueur
- **FlareUI — Malkkav:** MIT-licensed code; design and behavior references and
  adapted minimap implementation. Credit to FlareUI.
  https://www.curseforge.com/wow/addons/flareui
  Upstream license and copyright notice reproduced in LICENSES/FlareUI.txt
  (source: https://github.com/Malkkav/FlareUI/blob/HEAD/LICENSE.txt).
  Its scope expressly excludes FlareUI artwork, bar textures and icons;
  verify that no excluded assets are distributed. Third-party dependencies
  remain separately licensed. Exact historical version remains to be confirmed.
- **Npc Icons / QuestieDB:** GPL-3.0 data provenance described in
  LICENSE-NPC-DATA.md. Full GPL text in LICENSE-GPL-3.0.txt.
  https://github.com/Questie/QuestieDB
- **ForeverQuestTint / Questie:** Classic quest ID range data in
  Modules/VanillaQuestIDs.lua, identified there as GPL-3.0.
  https://www.curseforge.com/wow/addons/forever-quest-tint
  Preserve original attribution and applicable source and modification notices.
- **LibActionButton-1.0, LibButtonGlow-1.0, LibStub:** retain original headers
  and applicable license notices in Modules/ActionBars/Libs.
- **CallbackHandler-1.0:** BSD license; retain upstream copyright and complete
  license text. https://www.curseforge.com/wow/addons/callbackhandler/license
  The upstream Ace3 license is reproduced in LICENSES/Ace3.txt
  (https://github.com/WoWUIDev/Ace3/blob/master/LICENSE.txt).
  It includes a restriction on standalone redistribution; review its
  applicability to the exact bundled CallbackHandler revision and GPL compatibility.
- Thanks to Blizzard Entertainment for the game and its UI APIs.
  Bazi UI is an independent fan project, not endorsed by Blizzard.

## Original artwork and media

Bazi UI's original branding and interface artwork are documented in
Assets/README.txt. The user's selected notification sound pack was obtained
as a reportedly free-to-use pack; its precise source and redistribution
terms have not yet been established. Do not infer permission from this
description. Verify separately sourced icons, textures and audio.

## Pending release requirements

- Leatrix Maps: All Rights Reserved. Review the origin and rights of
  Modules/MapData.lua; distinguish independent game facts from protected
  expression and database extraction.
- ilvl Forever (Vannx): All Rights Reserved. Existing item-level files
  require permission or an independently authored replacement before release.
- Confirm historical version-specific notices, review Ace3 license compatibility,
  and verify media sources and any remaining third-party notices.
- Proposed combined-work license: GPL-3.0, subject to the owner's approval
  and clearance of all incompatible components. Existing GPL obligations
  remain applicable; this proposal is not a license grant for Bazi UI.
  Preserve corresponding source, copyright notices and modification notices
  as required. Do not publish the current package as cleared until resolved.

## Audio provenance review

Development records dated 2026-11-27 identify 19 imported sounds from Universal UI Soundpack by Nathan Gibson (Cyrex Studios), licensed CC BY 4.0: https://cyrex-studios.itch.io/universal-ui-soundpack . License: https://creativecommons.org/licenses/by/4.0/ . Some imported sounds were renamed or adapted for Bazi UI. Credit: Sound effects by Nathan Gibson (Cyrex Studios). Other sounds are described in the development records as created for Bazi UI; individual file provenance has not been independently verified.

A comparison of Git blob hashes found no byte-identical images between the 224 Bazi UI images and 94 images in the current FlareUI repository. This does not establish provenance of modified images or historical versions. The Ace3 standalone redistribution restriction remains a potential GPL compatibility issue; no definitive compatibility finding has been made.

## GPL compatibility decision — 2026-11-30

CallbackHandler-1.0 has its own upstream project (https://www.wowace.com/projects/callbackhandler and https://www.curseforge.com/wow/addons/callbackhandler/license), identifying the library as BSD, without the Ace3 standalone-distribution restriction in the separate project's published license. Our bundled source identifies revision 26, minor 8, dated 2022-12-12; upstream lists r26-alpha on that date (https://www.wowace.com/projects/callbackhandler/files). ElvUI's third-party notices attribute CallbackHandler to Hendrik Leppkes under BSD-2-Clause (https://github.com/tukui-org/ElvUI/blob/main/ThirdPartyNotices.md). The separate project's CurseForge license page displays a generic BSD-3-Clause template. Both standard BSD variants are GPL-compatible (https://www.gnu.org/licenses/license-list.html). The exact revision's original copyright/license file could not yet be retrieved, and the alternative license has not been independently matched to our bundled source bytes. Do not treat the generic Ace3 license as definitive evidence of an incompatibility of CallbackHandler itself. Retain all existing notices pending exact-revision verification. No functional rewrite of action bars, NPC services or quest classification is indicated by this finding. The proposed release license remains GPL-3.0; final grant and distribution are pending resolution of remaining third-party rights.

## Map overlay replacement

Overlay rows converted from OpenMap's MIT-licensed Forever data (game build 1.60.1.70245), upstream commit 0c8c81273e454ae2a0079c9cdbe444fcf054d9c0, OpenMap/Data/Forever/Reveal.lua. Source: https://github.com/openmap-world/openmap/blob/0c8c81273e454ae2a0079c9cdbe444fcf054d9c0/OpenMap/Data/Forever/Reveal.lua . Original MIT notice in LICENSES/OpenMap.txt. No artwork imported. Other MapData tables remain pending provenance review. Client compatibility requires in-game testing.

## Zone level cross-check

40 existing zone ranges independently corroborated against OpenMap Forever Levels.lua (MIT; upstream 0c8c81273e454ae2a0079c9cdbe444fcf054d9c0, cited Warcraft Wiki zone-level sources). Remaining ranges are explicitly marked legacy pending verification. No numeric values changed in this step. https://github.com/openmap-world/openmap/blob/0c8c81273e454ae2a0079c9cdbe444fcf054d9c0/OpenMap/Data/Forever/Levels.lua

## Fishing data replacement

Fishing table reconstructed from OpenMap Forever Fishing.lua (MIT, 0c8c81273e454ae2a0079c9cdbe444fcf054d9c0), whose source is cMaNGOS classic-db game fishing values. Negative base values are clamped to 1 to preserve the UI's minimum display. The three exceptional subzone minimums are independently corroborated by https://wowcamp.fun/en/guides/fishing/ and https://hearthproof.com/professions/fishing/ (Jaguero Isle 205, Jademir Lake and Azshara Bay of Storms 330). All 43 displayed values match the previous table. No guide prose copied. https://github.com/openmap-world/openmap/blob/0c8c81273e454ae2a0079c9cdbe444fcf054d9c0/OpenMap/Data/Forever/Fishing.lua

## Additional zone recommendations

The three remaining zone ranges are retained as independently supported gameplay recommendations: Searing Gorge 43–50 (https://thewowdb.com/wow-forever/zone/searing-gorge-51/ and https://metaforge.app/wow-forever/database/zones/searing-gorge); Mount Hyjal 60 (endgame content, not an official zone band: https://metammo.com/wow-forever/map and https://games.cobaltgraphics.eu/wow-forever/leveling/zones/); Shen'dralas 35–45 (quest eligibility at 35, typical quest levels through 45: https://wow4ever.quest/en/articles/shendralas-guia-zona-wow-forever and https://db.icy-veins.com/wow-forever/quests/zones/shen-dralas/; map ID 2652 independently identified in OpenMap Forever Explore.lua). No numerical values changed. These are recommendations rather than authoritative server level restrictions. Map points remain pending.

## Flight marker migration (test stage)

All 65 existing flight markers uniquely matched by name and faction to OpenMap Forever FlightData.lua (MIT; 0c8c81273e454ae2a0079c9cdbe444fcf054d9c0, game build 1.60.1.70245). World coordinates are converted using the client's C_Map.GetMapPosFromWorldPos. Previous zone-local coordinates remain temporarily as a fallback pending in-game verification and removal; this stage does not clear the legacy point table for distribution. No artwork or flight paths imported. https://github.com/openmap-world/openmap/blob/0c8c81273e454ae2a0079c9cdbe444fcf054d9c0/OpenMap/Data/Forever/FlightData.lua

## Flight marker migration completion

The user confirmed visual appearance and successful client projection in the tested zone (1 projected, 0 fallback, no missing entries). Removed all 65 legacy flight marker coordinate pairs. Flight markers now use the OpenMap world coordinates exclusively; failed projections are skipped and recorded by GetProjectionStats(). Other zones still require runtime coverage testing. Other marker categories are not changed.

## Instance marker migration (partial)

26 existing dungeon/raid entrance coordinates sourced from OpenMap Forever Places.lua (MIT, 0c8c81273e454ae2a0079c9cdbe444fcf054d9c0). World positions use the previously tested client projection; zone-local positions match existing display coordinates exactly. Existing UI floor IDs are retained pending independent verification. Multiple-entrance complexes and unmatched markers remain pending: Stratholme (Main Gate), Stratholme (Service Gate), Naxxramas, Blackrock Mountain, Blackrock Mountain, Dire Maul (North), Dire Maul (West), Dire Maul (East), Dire Maul (East), Ahn'Qiraj. No art imported. https://github.com/openmap-world/openmap/blob/0c8c81273e454ae2a0079c9cdbe444fcf054d9c0/OpenMap/Data/Forever/Places.lua

## Additional instance entrance facts

Six entrance positions independently cross-checked against public gameplay references (individual coordinate facts only, no source code or prose imported): Blackrock Mountain, both approaches, https://wispxp.com/classic/dungeons/blackrock-depths (34.8,85.3 and 29.4,38.3); Ahn'Qiraj, https://wispxp.com/classic/raids/temple-of-ahn-qiraj (28.6,92.3); Dire Maul North, https://mmonster.co/wow-forever/guides/dungeons/dire-maul-north (62.9,24.9); Dire Maul West and East, https://www.wowhead.com/zone=2557/dire-maul (60.31,30.21 and 64.84,30.26, rounded to one decimal). The latter two are Classic-derived entrance references and require Forever in-game confirmation. Stratholme's two gates, Naxxramas and the second Dire Maul East marker remain pending. Floor IDs retained as before. Independent confirmation of individual facts does not alone establish clearance of the complete legacy database.

## Remaining instance entrance references

Stratholme main gate (26.5,10.4): https://mmonster.co/wow-forever/guides/dungeons/stratholme-main-gate ; service gate (41.5,17.3): https://wowbocho.com/forever/dungeon/strat-service/ . Dire Maul additional eastern entrance (77.06,36.95): https://wowforever.gg/en/atlas/knowledge/instances/dire-maul-d2557/ ; back entrance identity supported by https://mmonster.co/wow-forever/guides/dungeons/dire-maul-east . Naxxramas existing position (33.7,20.7) corroborated by https://azeroth.wiki/forever/map/eastern-plaguelands/naxxramas ; other sources differ, so retain as approximate pending game verification. These are individual location facts, not imported code. All 36 entrance positions now have alternative references; source independence of public guides and existing floor IDs remain unverified. In-game placement of changed coordinates requires testing.

## Transport migration

23 of 25 existing transport marker positions replaced with OpenMap Forever Places.lua MIT world coordinates (0c8c81273e454ae2a0079c9cdbe444fcf054d9c0), matched by route and departure endpoint. Existing destination UI map IDs, labels and faction icons retained. The two Deeprun Tram positions remain pending independent verification. Client projection uses the previously tested marker path; all transport locations require in-game confirmation, especially dock position changes. No fallback legacy coordinates retained for migrated rows. https://github.com/openmap-world/openmap/blob/0c8c81273e454ae2a0079c9cdbe444fcf054d9c0/OpenMap/Data/Forever/Places.lua

## Deeprun Tram references

Both remaining tram coordinates are corroborated by the Forever city-map route listing https://foreverwowmap.com/transport/ (Stormwind 66.6,34.7; Ironforge 73,50.2). https://wowbocho.com/forever/travel/?ui=en reports independent client AreaTrigger 2173 and 2175 evidence for the entrances, but other sources use different coordinates or maps. Existing city-map positions retained pending direct in-game confirmation. No external code imported. Source independence of the matching route listing is not established.

## Client-derived entrance coordinates

Three individual game coordinate facts sourced from Shortest Path Forever, GPL-3.0, Data/Portals.lua, commit e21632b6b49b11a9af7219be7c782bf7142ba6ff (https://github.com/cjber/shortest-path-forever/blob/e21632b6b49b11a9af7219be7c782bf7142ba6ff/Data/Portals.lua): AreaTrigger 2173 (Stormwind tram), 2175 (Ironforge tram), and instance 533 (Naxxramas). Source documents Wago DB2 build 1.60.1.71139 and classic-db. Existing names, destination map IDs and floor IDs preserved; old local coordinates removed. Full GPL text already included in LICENSE-GPL-3.0.txt. No routing implementation imported. Test all three positions in game. The Skyborne portal source uses world map 571; projection onto zone 1416 is not verified, so it remains pending along with 124 crossing markers. Earlier tram/Naxxramas position notes are superseded by this change.

## Zone crossing removal

At the project owner's request, all 124 legacy Arrow/zone crossing records, their display option, and associated marker rendering branches and preset defaults were removed. No replacement road data, code, or Polestar data imported. The existing portal marker and all other marker categories remain unchanged. Old saved profiles may retain an unused crossings key; it has no effect.

## Final portal coordinate reference

The single remaining Portal to Stormwind position (Alterac Mountains 12.0, 56.2) is corroborated by the published objective coordinates for quest 94947, Welcome to Azeroth: https://foreverquestlog.com/quests/94947/ . Object 631299 is identified at https://outof.games/realms/forever/object/631299-skyborne-portal-to-stormwind/ . The route is also described at https://www.wowhead.com/news/what-to-do-in-dalaran-in-wow-forever-383146 . Only the individual gameplay location fact is retained; no code, guide prose, assets or additional dependency imported. The public objective coordinate's upstream provenance is not independently established. In-game placement remains to be tested. This closes the point-coordinate review, not a blanket legal clearance of the complete addon or retained dungeon floor IDs.

## Item level replacement (runtime testing pending)

Removed both explicitly ported ilvl Forever player tooltip files from the tree and TOC, and removed the disabled adapted inspect workflow in ItemLevel.lua. A new single request driver uses client inspection and item APIs with per-GUID expiry and deferred item data events. Existing Bazi UI character labels, bag item level interface and item tooltip line retained. This is a replacement implementation, not a claim of certified clean-room development; client tests and comparison against upstream remain pending. Recovery baseline: a1d7382737f67c593b19b1de186ddc97453f26f8.

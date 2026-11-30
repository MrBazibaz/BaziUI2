# Third-party notices

Bazi UI includes adapted third-party components. Original copyright and license notices remain with the distributed components.

- Everchat: MIT, copyright (c) 2026 Lokzsxf. See `Modules/Chat/BaziChat/LICENSE`.
- Lueur 2.0.0: MIT, copyright (c) 2026 Armytille. See `Modules/Gathering/Lueur/LICENSE.txt`.
- NPC service data: derived from Npc Icons and QuestieDB. See `LICENSE-NPC-DATA.md` and `LICENSE-GPL-3.0.txt`.
- Bundled action-bar libraries: retain their original source headers and applicable license notices.

This list is not a certification of redistribution rights for every bundled artwork, font, or sound; those require a separate release audit.

## Additional provenance requiring verification before distribution

- FlareUI, `Modules/Minimap.lua`: earlier source comments identify adapted square minimap presentation, secure micro menu and map mouse behavior. Confirm the original license and preserve any required notices before releasing these components.
- Leatrix Maps 1.60.36: earlier source comments identify cross-checks of map IDs, coordinates and texture IDs and use of its zone table for UI map IDs and minimum fishing levels. Confirm the applicable data and code redistribution terms before release.

- UnitFrames, PartyFrames, RaidFrames and BossFrames: source comments identify FlareUI as a layout reference and describe the implementation as original to Bazi UI. Blizzard portrait atlases and masks are used rather than excluded FlareUI artwork. Tooltip comments also identify FlareUI as a behavior reference. These descriptions are not an independent code-provenance audit.

- MinimapInfo: original comments identify FlareUI as a reference for three-state visibility, stat stacking and anchoring to the minimap frame.

- ilvl Forever (Vannx): `Modules/ItemLevel.lua` identifies an adapted inspect workflow; `Modules/ILVLForeverPlayer.lua` explicitly identifies a port of `PlayerTooltip.lua`. Confirm original licensing and retain applicable copyright notices before distribution.
- ForeverQuestTint: `Modules/VanillaQuestIDs.lua` identifies Classic quest ID ranges generated from Questie's database, with GPL-3.0 source attribution at https://www.curseforge.com/wow/addons/forever-quest-tint. Review GPL obligations for the combined distribution; see `LICENSE-GPL-3.0.txt`.

## Release license review — 2026-11-30

- FlareUI: the project description states that its code is MIT-licensed (https://www.curseforge.com/wow/addons/flareui). Obtain the original applicable copyright and MIT license text for the version used, and separately check any artwork and third-party components.
- Leatrix Maps: the project license is All Rights Reserved unless explicitly stated otherwise (https://www.curseforge.com/wow/addons/leatrix-maps/license). Review MapData.lua for copied protected expression or database material; independently source game facts or obtain permission where necessary. Do not treat factual cross-checks alone as evidence of infringement.
- ilvl Forever: the project lists All Rights Reserved (https://www.curseforge.com/wow/addons/ilvl-forever). The port identified in ILVLForeverPlayer.lua and adapted inspect workflow in ItemLevel.lua require provenance review, permission or an independent replacement before public distribution. Renaming identifiers or excluding a file from the TOC alone is insufficient if the original code remains in the distributed package.
- Publication remains pending resolution of these issues, verification of original notices, and review of combined GPL obligations and remaining asset rights.

## Replacement status

The two identified ilvl Forever ports were removed from the current source tree. PlayerItemLevel.lua is a new native-API-only implementation; the old adapted inspection workflow was removed from ItemLevel.lua, leaving the independent character equipment labels and item tooltip helper. In-game verification and a further provenance review are required. Historical Git commits still contain the former implementation; do not distribute historical snapshots as release packages.

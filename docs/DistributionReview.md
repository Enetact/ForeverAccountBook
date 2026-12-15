# Distribution review

Reviewed December 13, 2026 against version 3.0.0 for WoW Forever build 1.60.1.71346. The [MIT license](../LICENSE) covers original code. The [credits](../THIRD_PARTY_NOTICES.md) identify third-party material. The 3.1.0 decision is recorded below. A citation alone cannot establish whether a database was copied or independently checked.

## 3.4.1 package review

The addon now ships the project's original gallery icons. The [icon generator](../tools/icon_art.py) draws Icons.tga from pixel masks and writes IconData.lua with item, category and file ID mappings. The equipment mappings use the existing catalog. The generator reads no client textures. The update adds no third-party library, external database or account records. The existing data tables, license and notices are unchanged from 3.4.0.

## 3.4.0 package review

Party Night and Raid Social add original Lua, short quiz questions, game rules and geometric silhouettes. Item questions use the existing atlas. The two original pixel art atlases can be rebuilt from `tools/hero_art.py` and `tools/landscape_art.py`. Live portraits use the client's own API. No third-party gameplay tables, bundled client art, libraries or player records were added. The licensing and notices from 3.3.0 remain in the package. The optional group protocol uses WoW's built-in addon messages.

## 3.3.0 package review

Raid Night adds original Lua code and player-entered notes. The loot, gear, quest, map, enchant and gathering data are unchanged from 3.2.0. The package uses the installed client's textures and the existing emblem. No additional database, art files, libraries or account records are included. The license, notices and existing data review remain applicable.

## 3.2.0 package review

The Coach modules use the existing quest, equipment, map and gathering data, character snapshots and player-entered observations. The release adds no external data tables, packaged map art or third-party runtime dependencies. The map uses client-provided art when available. The existing license and third-party notices remain in the archive. The 3.1.0 clearance below covers the unchanged data inputs.

## 3.1.1 package review on December 15, 2026

The update corrects individual game facts in the shipped catalog and removes an unavailable quest and its reputation link. The [equipment guide](Catalog.md) describes the stat conversions and the [credits](../THIRD_PARTY_NOTICES.md) identify the references. No external guides, images, executable dependencies or database files were added to the archive. Earlier decisions are recorded below.

## 3.1.0 package review on December 14, 2026

On December 14, 2026 the maintainer confirmed that the existing data files are cleared for redistribution in 3.1.0. The historical source questions below remain for future provenance work. This confirmation applies to this release and does not change upstream licenses.

The 93-file release archive adds `GatherData.lua`, `GatherRoutes.lua`, `QuestMap.lua`, `SessionPlan.lua`, `LICENSE` and `THIRD_PARTY_NOTICES.md` to the 87 filenames in the 3.0.0 backup. The [gathering guide](GatherRoutes.md) lists the region and training references for the 42 original scouting loops. The package credits identify the additional gathering sources.

The uncompressed bytes of LootData, QuestData, MapData, BisData, Catalog, Enchants, Renown and Upgrades match the 3.0.0 backup. That comparison establishes continuity only. It does not establish how those files were originally assembled.

## Historical source questions

1. **How was the dungeon atlas assembled?** [Atlas](Atlas.md) cites Forever Quest Log for rosters, quest IDs, level ranges and many item associations in `LootData.lua`. [Forever Quest Log's terms](https://foreverquestlog.com/data-sources/) require credits and GPL-3.0 for versions of reused database files, including `instances.json` and `items.json`. The site also describes permission from Exehn for ForeverDungeonJournal. Confirm whether anyone imported or adapted those files or tables. If so, check the scope of permission and provide the applicable license, credits and corresponding source, obtain separate permission or replace affected records. The evidence here does not establish a license for the whole addon from this reference.
2. **Which EverlookDB fields came from the client?** The [quest builder](../tools/build_questdata.py) reads chain, giver and turn-in fields from [downloads](https://everlookdb.com/data.html). [EverlookDB's credits](https://everlookdb.com/credits.html) attribute overlapping fields to CMaNGOS classic-db (GPL-3.0), AllTheThings (MIT) and player projects. Trace the actual snapshot, including `previous`, `next`, `giver_id`, `ender_id` and `end_at`. Check [catalog and enchantments](Catalog.md), [professions](Fieldwork.md) and [reputation](Reputation.md) too. Keep required notices and replace any fields of uncertain origin with independently verified client data.
3. **Which licenses cover the coordinates?** [Polestar's credits](https://github.com/Polestar-Guides/polestar/blob/987efd2046963387fe29342613a9d3d5ed41f90c/THIRD_PARTY.md) describe its own recordings as CC BY 4.0. Keep the [builder's description of `data/recorded/quests.json`](https://github.com/Polestar-Guides/polestar/blob/987efd2046963387fe29342613a9d3d5ed41f90c/docs/forge/learn.md#L106) and the [file-specific secondary notice](https://everlookdb.com/licenses/Polestar.txt) with the snapshot. For the 73 legacy spawn positions in [Dungeon Maps](DungeonMaps.md), pin the AzerothCore SQL revision and verify its data terms. The [project license section](https://github.com/azerothcore/azerothcore-wotlk#license) describes GPLv2 for source code. Reobserve uncertain positions in game.
4. **Were tables or rankings copied?** Record how [upgrade hints](Upgrades.md) and [equipment plans](BiS.md) were compiled. [TimeSaver's terms](https://timesaver.gg/terms) describe personal use of services and give no clear permission to republish tables. Verify any extracts from TimeSaver, Forever Compass and other guides or rebuild from client observations and original recommendations.

## What the package preserves

[Quest data](QuestData.md) identifies pinned inputs. In 3.0.0 the 6,864 packed quests include 7,089 EG Link position fields, 2,292 pfQuest fallbacks, 1,999 Polestar objective positions and 22 EverlookDB turn-ins. These counts refer to positions, so a quest can contribute several. `QuestData.lua` embeds the [pfQuest MIT notice](https://github.com/shagu/pfQuest/blob/104f35678ca39ab1fb78b655f815cc7016f5e0c8/LICENSE). It and `Renown.lua` credit [EG Link](https://github.com/JIVESCORP/eg-link-output-wowf/blob/43c4fad7a951768df74451aa78a1afc411db26d8/README.md) and describe adaptations under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).

Keep 3.0.0 unchanged. For later releases, inspect the ZIP for both root notices inside `ForeverAccountBook/` and the embedded credits. Record each input revision or digest, transformation, distribution basis and any replacement in the release review. Apply the [CurseForge moderation policy](https://support.curseforge.com/support/solutions/articles/9000197279-moderation-policies) and [Blizzard addon policy](https://us.forums.blizzard.com/en/wow/t/ui-add-on-development-policy/24534). Offline tests can check package contents. They cannot determine redistribution rights.

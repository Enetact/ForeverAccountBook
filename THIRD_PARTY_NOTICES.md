# Forever AccountBook credits and licenses

The [MIT license](LICENSE) covers original Forever AccountBook code. Third-party contributions retain their respective terms. Keep the source notices in `QuestData.lua` and `Renown.lua` when redistributing the addon.

## Player observations and quest locations

- Data from [Efficient Games](https://efficient.games), licensed under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). The addon matches [EG Link observations](https://github.com/JIVESCORP/eg-link-output-wowf/tree/43c4fad7a951768df74451aa78a1afc411db26d8/data/wowf) to quest and faction IDs, filters and combines records, converts coordinates, packs quest rows and indexes reputation changes. This attribution covers player observations. Blizzard retains its rights in game content.
- Fitz and the Polestar contributors recorded objective positions. The quest builder selects corroborated entries from [Polestar's recorded quests](https://github.com/Polestar-Guides/polestar/tree/987efd2046963387fe29342613a9d3d5ed41f90c/data/recorded), prefers matching zones and rounds positions. EG Link contributes corroborating observations. The [recordings notice](https://everlookdb.com/licenses/Polestar.txt) identifies the player recordings as [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). This credit excludes Polestar's program, guides and broader database.
- [pfQuest](https://github.com/shagu/pfQuest) by Eric Mauser (Shagu) supplies fallback quest, NPC and object positions. Copyright (c) 2017-2021 Eric Mauser (Shagu). The complete [MIT notice](https://github.com/shagu/pfQuest/blob/104f35678ca39ab1fb78b655f815cc7016f5e0c8/LICENSE) is preserved near the top of `QuestData.lua`.

## Game data and maps

World of Warcraft and its game content belong to Blizzard Entertainment, Inc. Forever AccountBook is an independent community addon. [EverlookDB downloads](https://everlookdb.com/data.html) inform quest details, item and enchant records, professions and reputation. [EverlookDB's credits](https://everlookdb.com/credits.html) identify several upstream projects, including CMaNGOS classic-db and AllTheThings, for supplemental data.

`MapData.lua` uses Forever and Mists of Pandaria Classic records from [wago.tools](https://wago.tools/db2/Map?build=1.60.1.71346). Map texture IDs refer to art in the game client. The addon converts selected [AzerothCore creature locations](https://github.com/azerothcore/azerothcore-wotlk/blob/master/data/sql/base/db_world/creature.sql) to rounded percentages for legacy encounters.

## Gathering references

The 42 scouting circuits in `GatherData.lua` use original, approximate waypoints. Region and training references include [WoW Professions](https://www.wow-professions.com/forever/mining-leveling-guide), [Almost Gaming’s Devilsaur guide](https://www.almostgaming.com/forever/devilsaur-leather-skinning-guide/) and [Forever Fishing](https://foreverfishing.co/fish/stonescale-eel/?at=azshara).

## Build 71427 corrections

The [Blizzard hotfix notes](https://worldofwarcraft.blizzard.com/en-us/news/24315281) identify the raid reward changes, Silithus quest availability and unique-equipped restriction. Selected numeric item facts were checked against [wow.gg’s December comparison](https://wow.gg/guides/wow-forever-item-buffs-december-2026) and the [MaxDPS build comparison and linked item tooltips](https://maxdps.com/forever/patch-notes/1-60-1-71427). The catalog uses its own item and stat format. See the project’s equipment guide for the conversion rules and limitations.

## Loot and gear references

[Forever Quest Log](https://foreverquestlog.com/dungeons/), [TimeSaver](https://timesaver.gg/tools/wow-forever/dungeon-loot), [Forever Compass](https://wowforevercompass.com/dungeon-loot/) and Method inform the dungeon and raid references. [Forever Quest Log's credits and database terms](https://foreverquestlog.com/data-sources/) name NorgannonDB by Maro and its Collector contributors, Questie contributors, Shagu, Exehn (ForeverDungeonJournal), CMaNGOS, tyler3497 (forever-quests), advocaite (TrinityCore Forever), wago.tools and Blizzard. Forever Quest Log publishes its database files under GPL-3.0.

The equipment plans also reference WoW Forever Progress, WoW Forever BiS List, LootGuard, Kovarel, METAMMO, Forever tier sets and PullPlan. Attunement, reputation, profession and farming guides draw on Blizzard, Wowhead, wowforever.fit, Forever Tavern, Icy Veins, WoW Professions, Games.gg, WowCalc, Forever Goldcraft and other community sources.

See the [project repository](https://github.com/Enetact/ForeverAccountBook) for source links in `Access.lua` and the Atlas, BiS, Upgrades, Rewards, Farming and Fieldwork guides. `docs/DistributionReview.md` lists open redistribution questions. These credits do not grant permission to reuse third-party tables.

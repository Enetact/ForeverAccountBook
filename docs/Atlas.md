# Forever AccountBook loot atlas

This snapshot covers WoW Forever 1.60.1 as of December 13, 2026. The add-on ships with its data in `LootData.lua`. The game does not need a connection to any of the reference sites.

| Coverage | Dungeon wings | Raids | Total |
| --- | ---: | ---: | ---: |
| Locations | 34 | 3 | 37 |
| Core boss entries | 280 | 22 | 302 |
| Additional loot sources | 52 | 2 | 54 |
| Item and source pairs | 1,707 | 290 | 1,997 |
| Distinct item IDs | 1,497 | 290 | 1,787 |
| Quest associations | 560 | 2 | 562 |
| Distinct quest IDs | 435 | 2 | 437 |

## Reading the atlas

- Each Scarlet Monastery and Dire Maul wing has a separate entry. Lower and Upper Blackrock Spire also have separate entries. Level bands are planning guides based on dungeon quests and enemies. Verify actual entry and quest restrictions in game.
- Coordinates are percentages on the listed zone map. They indicate the approach or one known entrance. Blackrock Mountain instances share an approach, and Barrow Deeps has multiple ways in.
- Some quests concern an entire complex, a chain or a follow-up outside the instance. Related quests can therefore appear on more than one wing. Side indicates faction eligibility only. Class, race, quest chain and other requirements may still apply.
- The atlas includes reported bonus encounters, world drops seen on enemies, and separate loot sources such as the Gordok Tribute chest. Drops can depend on group choices, difficulty, or progression. No drop probability or guaranteed item count is assumed.
- Item levels shown in the raw `level` field mean the **minimum character level** for that item. Slot text can indicate a weapon type, armor location or item category. Fields with no trustworthy value are omitted. Consult the live tooltip before choosing an upgrade.
- Barrow Deeps has eight boss entries. At the snapshot date, five have documented drop lists. Del'lynar Songwood, Ravus and Darlissa, and Sonya Darkhollow have empty lists until verified reports are available. The three blank lists indicate missing evidence. They do not imply those bosses drop nothing.
- Onyxia uses the Forever raid table with helm tokens. Older class-specific helm drops from legacy tables are excluded. Hotfixes and new discoveries can change item availability and stats.

## Data references

[Forever Quest Log's dungeon index](https://foreverquestlog.com/dungeons/) and its individual dungeon pages provide the roster, zones, character level bands, NPC references, quests and many item associations. [TimeSaver's dungeon tables](https://timesaver.gg/tools/wow-forever/dungeon-loot) and [Forever Compass](https://wowforevercompass.com/dungeon-loot/) supplement item IDs, requirements, slots and encounters, including the nine new Forever dungeons. The [Forever quest database](https://foreverquestlog.com/quests/) and [The Twin Bears](https://thewowdb.com/wow-forever/quest/the-twin-bears-92066/) supply additional quest details.

The [Blizzard raid overview](https://news.blizzard.com/en-us/article/24303009/world-of-warcraft-forever-raid-overviewlocations-raid-sizes-and-attunement) establishes launch raid sizes and counts. [Method's December 12 raid loot tables](https://www.method.gg/wow-forever/all-wow-forever-phase-1-raid-loot-hyjal-summit-the-barrow-deeps-and-onyxias-lair), [Forever Quest Log's raid index](https://foreverquestlog.com/raids/), and [TimeSaver's Barrow Deeps roster](https://timesaver.gg/guides/wow-forever/barrow-deeps) provide raid encounter and loot references.

Additional checks covered the [Sunken Temple altar encounter](https://wowcensus.io/forever/npc/altar-bosses), [Scholomance drops](https://senseos.gg/wiki/wow-forever/loot-tables/scholomance/), [Deathless Marrow](https://www.wowhead.com/forever/npc=260202/deathless-marrow) and the separation of [Gordok Tribute](https://theforeverera.com/en/dungeons/dire-maul/) from Cho'Rush, including [Treant's Bane](https://www.wowhead.com/forever/gear-planner?item=18538).

Alternative location sources for missing map points include [Krol'dok Stronghold](https://wowfwiki.com/wiki/Krol%27dok_Stronghold), [Alcaz Prison](https://www.wofwforever.com/en/dungeons/alcaz-prison/), [Blackmaw Hold](https://www.warcrafttavern.com/forever/guides/blackmaw-hold/) and [Shaper's Terrace](https://wowbocho.com/forever/dungeon/shapers-terrace/?ui=en).

## Updating the snapshot

Use the Forever client name when legacy names conflict. For example, [Nacreous Shell Necklace](https://www.wowhead.com/forever/item=22403/nacreous-shell-necklace) is item 22403, shared by the Stratholme and BiS records.

Edit only the factual records in `ForeverAccountBook/LootData.lua` and cite any new evidence here. Each location has `name`, `zone`, `x`, `y`, `min`, `max`, `players`, `bosses` and `quests`. Raids have `raid=true`. Set `extra=true` on additional loot sources. Bosses and items use separate game IDs. Do not use encounter IDs as NPC IDs. Preserve item and quest IDs across name changes. Deduplicate by item ID within each source and by quest ID within each location. Keep empty loot tables for known encounters awaiting confirmation.

Run `python tests/test_atlas.py` with the Lua 5.1 test dependency installed. Review and update the expected coverage, unknown encounters and spot checks when adding verified data. The tests check structure and selected facts offline. In-game testing remains necessary for item tooltips, localization, navigation and recent game changes.


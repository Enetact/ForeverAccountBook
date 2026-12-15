# Offline quest reference

The December 13, 2026 snapshot targets WoW Forever 1.60.1.71346. All data used in the game ships in `QuestData.lua`. The add-on does not access these reference sites.

Blizzard’s [December 14 hotfix](https://worldofwarcraft.blizzard.com/en-us/news/24315281) confirms that **Encrypted Twilight Texts** (quest 8319) is unavailable for Cenarion Circle reputation. The compiler omits that quest and removes the obsolete second step from **Secret Communication** (8318). **True Believers** (8323) and **Still Believing** (8324) still use the same quest item. Still Believing can award a recipe by mail. The counts below reflect this correction to the December 13 data.

| Coverage | Entries |
| --- | ---: |
| Quests, with every level from 1 through 60 represented | 6,863 |
| Quest IDs and titles matched to EG Link's recorded client data | 5,543 |
| Quests in chains | 4,214 |
| Directed connections between quests | 3,465 |
| Quests with at least one item reward or choice | 2,596 |
| Quests with a defined objective target | 3,857 |
| Individual objective targets | 5,539 |
| Quests with a recorded position for at least one objective | 1,478 |
| Repeatable quests, including 87 daily and 13 weekly quests | 604 |

The reference includes event, seasonal, old and potentially unavailable entries. A matching recorded client entry means the game provided data for that quest. It does not guarantee the quest can be accepted on a particular realm, character or phase. Prioritize the current quest log, available quest markers and in-game text.

## Reading markers

| Position | Forever observations | Classic fallback | Total |
| --- | ---: | ---: | ---: |
| Start | 3,375 | 1,092 | 4,467 |
| Turn-in | 3,532 | 1,198 | 4,730 |
| Objective | 2,203 | 0 | 2,203 |

The 11,400 position records cover 49 map IDs. Multiple quests can point to the same NPC. Coordinates are percentages of the specified UI map, with X first and Y second. Start, objective and turn-in points may lie in different zones. An empty field indicates missing or ambiguous evidence. No zone center or estimated spawn has been substituted.

* **EG Link** positions come from recorded quest offers, turn-ins, objective progress or matching NPC sightings. A point near a roaming NPC or a cluster of enemies represents one sighting. A recorded item pickup can occur far from its usual drop source.
* **Polestar** positions use only trusted, player-recorded observations matching the quest, objective line, type and quantity. The snapshot contains 1,999 such points and 204 objective points from EG Link. The compiler gives priority to clusters in the quest zone and excludes isolated Polestar observations. Item pickups in an unrelated capital can reflect a visit to the auction house or bank, so the compiler skips those positions.
* **EverlookDB** directly identifies 22 turn-in points.
* **Classic** is a lower-confidence hint. The old record must agree on quest ID, endpoint and NPC ID, and the location must resolve to one mapped zone. Terrain, NPCs and quests can change in Forever. Prefer live guidance. Classic hints are never used for objective targets.

For example, **Kobold Camp Cleanup** starts in Elwynn Forest on map 1429 and has a separate point for Kobold Vermin. **Down the Scarlet Path** connects quest 261 to 1053 and crosses from Desolace to Hillsbrad Foothills. **Sharptalon's Claw** begins with item 16305 and has no fixed starter marker. **Coming of Age** uses Forever's Zephras Isle map 2521.

## Data contract

Iterate the dense array `ns.QuestIDs` in ascending ID order. Look up each shared, read-only record in `ns.QuestIndex[id]`. Common filter fields are available immediately. A first detailed read fills the remaining fields. Avoid storing copies in SavedVariables.

- `id`, `name`, `level`, `min`, optional `max`, `zone`, `kind`, `observed`, `event`, `repeatable` and optional `cadence` describe the record. A level of zero indicates missing or scaling data. For missing quest zones the reader uses a recorded endpoint zone where available, then "Unassigned". Cadence is daily, weekly or repeatable.
- `faction` is Alliance, Horde or absent. `class` is an uppercase single class token. `classes` contains all permitted tokens as keys with true values when restrictions are known. `race` is an optional comma-separated English list. `repReq` is the raw reputation requirement string. Some multi-faction thresholds can have different meanings. Verify their direction in game.
- `parents` and `children` are dense ID arrays. `prev` and `next` are their first members. A branching chain can offer alternate paths, class variants or mutually exclusive quests. The connections do not establish that every predecessor must be completed. `step` and `steps` are optional source hints.
- `starter`, `finisher`, `starterID`, `finisherID`, `startKind`, `finishKind` and `startItem` distinguish NPCs, objects and items. `start` and `finish` points contain `map`, `x`, `y`, `label`, `zone`, `source` and `legacy`. An NPC ID alone does not identify a map.
- Each `objectives` entry contains a target `name`, `kind`, `id`, `count`, original `line` and any position fields. Targets include items, monsters, game objects and conversations. The list omits unresolved event scripts, unnamed targets, criteria trees and narrative instructions. Match by original line when comparing against live progress.
- `guaranteed` and `choices` hold separate item ID lists. `rewards` is their deduplicated union. Choice rewards are alternatives. Optional `xp`, `money` in copper, `reputation`, `currency` and `spellID` give additional reward facts. Actual values can vary with level and settings.

## Sources and licenses

The baseline uses [EverlookDB's client downloads](https://everlookdb.com/data.html) for quests, NPCs, items and zone IDs. Its [data schema](https://everlookdb.com/api/v1/schema) and [credits](https://everlookdb.com/credits.html) describe the columns and provenance. Game content belongs to Blizzard Entertainment. The filter excludes seven records with a listed quest or minimum level above 60 and one unfinished record marked NYI.

Data from [Efficient Games](https://efficient.games), licensed under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). The source is the [EG Link WoW Forever output](https://github.com/JIVESCORP/eg-link-output-wowf/tree/43c4fad7a951768df74451aa78a1afc411db26d8/data/wowf). The build uses player sightings and structured game facts, prefers newer builds, matches IDs and titles, and converts normalized coordinates to percentage points. Quest story text is excluded.

Trusted objective locations come from [Fitz and the Polestar contributors' own recordings](https://github.com/Polestar-Guides/polestar/tree/987efd2046963387fe29342613a9d3d5ed41f90c/data/recorded), licensed under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). Only matching observations are retained. The build omits guide text, route instructions and the combined quest database. The legacy NPC fallback uses selected position and quest ID facts from [pfQuest by Eric Mauser (Shagu)](https://github.com/shagu/pfQuest/tree/104f35678ca39ab1fb78b655f815cc7016f5e0c8/db), licensed under MIT. Attribution, modifications and the MIT notice appear in the packaged Lua file.

## Rebuilding and testing

The optional compiler reads an offline directory of public data. It does not execute downloaded Lua. Keep the existing `ForeverAccountBook/QuestData.lua` in place as the template for the reader and notices. Supply these files in the input directory.

| Download | Local name |
| --- | --- |
| EverlookDB quests.json, items.json, npcs.json, zones.json | `eq.html`, `ei.html`, `qnpcs.json`, `qzones.json` respectively. All four files contain JSON. |
| EG Link data/wowf build folders from 1.60.1.70790 through 1.60.1.71346 | Prefix quests.enUS.json, objectives.json, npcs.json and creatures.json with the build and a dash, for example `1.60.1.71346-npcs.json`. Include creature_details.enUS.json and object_details.enUS.json for the final build with the same prefix. |
| Polestar data/recorded/quests.json | `polestar-quests.json` |
| pfQuest db/quests.lua, db/units.lua, db/objects.lua | `pf-quests.lua`, `pf-units.lua`, `pf-objects.lua` |

Run `python tools/build_questdata.py SNAPSHOT QuestData.preview.lua` from the project directory and review the preview, attribution, build range and counts before replacing the packaged data. The public EverlookDB downloads change over time. For an exact rebuild preserve the same dated inputs. Run `python tests/test_questdata.py` with Lupa's Lua 5.1 runtime installed. The test checks every record, chain reciprocity, map bounds, access filters, selected quest facts and totals. Realm availability and live quest tracking still require in-game verification.


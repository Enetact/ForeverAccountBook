# Dungeon maps

Open **Dungeon maps → Instances** and select a dungeon wing or raid. The pane uses textures from the installed client. Browsing floors stays inside AccountBook. Right-click an instance to open preparation.

## From the entrance to a quest objective

1. Select the exact wing. Click **Entrance** for the outdoor approach or Ctrl-click **Entrance** or **E** for a temporary World Map preview. **[Dungeon board](DungeonPrep.md) → Checklist → Entrance** also supports Ctrl-click. This preview requires the logged-in character outdoors and out of combat. It leaves your compass and existing Blizzard waypoint alone.
2. Click **Quests** at the top of the map for the selected wing’s quest list. Click a quest for its steps or right-click for its chain. Ctrl-click asks the quest guide for its next World Map destination, which may be a pickup or turn-in elsewhere.
3. Look for a boss and floor beside **Alt-click**. Alt-click that quest in the map’s list or **Dungeon board → Quests** to focus its matching boss on the interior map. Return via **Quests** and repeat to cycle through additional matching bosses. The tooltip lists the available targets. A completed objective line or quest stops offering that target.
4. Click **Entrance** to return to the outdoor approach. Use the floor arrows to inspect other rooms. The addon never chooses a route through a dungeon or switches floors when you cross a portal.

For example, **In the Name of the Light** spans multiple Scarlet Monastery wings. Library shows Houndmaster Loksey, Armory shows Herod and Cathedral can show two targets. The link requires an exact monster objective ID, a quest associated with that wing, a matching atlas NPC and a floor position. Your personal pin for that NPC takes priority. Missing or ambiguous references leave the normal quest controls available. Item objectives do not establish which boss drops an item.

## Using a map

- **Map** displays the selected floor and six loot sources per page. Use the arrow buttons to cycle through floors and the outdoor approach. The list prioritizes the selected boss, then entries on this floor. Search for boss names, NPC IDs, items or item IDs. Numbered pins refer to the visible rows. A plus sign groups overlapping pins. The list still opens every entry individually.
- **Bosses** includes the entire atlas roster, including rare, optional and extra sources. Click a row to select it and focus its map when known. Click a map pin or right-click a boss row for that source’s loot. Missing coordinates and missing drop lists are both valid. The atlas order does not imply a required route.
- **Quests** filters the atlas links for the selected character and puts quests in the log first. Click a quest to inspect details or right-click for the chain. A linked quest can involve another wing or steps outside the instance. Check the live quest log for availability.
- **Entrance** shows the zone and the approach recorded in [the loot atlas](Atlas.md). Click **E** to set the local compass for your current character. An approach may be shared by several instances or stop short of the portal.
- A mint square marks your position on a matching native map when the client permits it. It disappears in combat or when position data is missing. Historical floor images have independent coordinate systems. The addon never projects your outdoor position onto those images.

## Personal pins

Select a boss, switch to the appropriate Classic floor and **Shift-click** a spot to add or replace that character’s marker. To restore the reference, **Shift-right-click** the row. Each character stores at most one marker per atlas source, keyed by wing and NPC ID or source name. Manual placement also works on the coordinate grid if the image fails to load.

**Save here** records your actual position only when the client exposes an interior UI map for the selected instance and an accessible player position outside combat. A native floor with a saved pin stays available in the floor selector after leaving. For complexes with shared instance IDs, choose the correct wing yourself. Selecting an alt cannot record the current character’s position on that alt.

The Forever build examined has outdoor UI maps but no native dungeon interiors in its UI map table. Expect **Save here** to be unavailable inside many instances. The addon does not try to bypass restricted location data. It never exchanges coordinates, targets enemies, moves the player or handles combat.

## Coverage for Forever 1.60.1.71346

All **37** atlas entries have outdoor approaches and linked boss and quest views. **26** have Classic interior references covering **53** distinct floor images, **636** client file references and **190** NPC entries with positions. Upper and Lower Blackrock Spire share one image. Eleven Forever-specific entries have an entrance map and their roster. The atlas contains 1,997 item and source pairs and 562 quest associations before character filters.

The references have historical provenance. They have **not** been verified in a live Forever run. Blizzard changed layouts and encounters between versions. A missing room, a roaming boss, an optional event or a different spawn point can all explain a mismatch. The Temple of Atal’Hakkar image covers the upper temple. The Classic Wailing Caverns layout differs enough that two conflicting encounter markers were omitted.

| Instance or wing | Classic floor images | Positioned NPC entries |
|---|---:|---:|
| Ragefire Chasm | 1 | 4 |
| The Hall of Thanes | 0 | 0 |
| Ruins of Lordaeron | 0 | 0 |
| Wailing Caverns | 1 | 6 |
| The Deadmines | 2 | 7 |
| Shadowfang Keep | 7 | 8 |
| Blackfathom Deeps | 3 | 7 |
| The Stockade | 1 | 6 |
| Excavation Site: Wetlands | 0 | 0 |
| City of Dalaran | 0 | 0 |
| Gnomeregan | 4 | 6 |
| Razorfen Kraul | 1 | 8 |
| Scarlet Monastery: Graveyard | 1 | 5 |
| Scarlet Monastery: Library | 1 | 2 |
| Scarlet Monastery: Armory | 1 | 1 |
| The Drowned City | 0 | 0 |
| Scarlet Monastery: Cathedral | 1 | 3 |
| Razorfen Downs | 1 | 6 |
| Uldaman | 2 | 10 |
| Krol'dok Stronghold | 0 | 0 |
| Zul'Farrak | 1 | 12 |
| Maraudon | 2 | 8 |
| Alcaz Prison | 0 | 0 |
| The Temple of Atal'Hakkar | 1 | 8 |
| Blackrock Depths | 2 | 26 |
| Blackmaw Hold | 0 | 0 |
| Dire Maul: East (Warpwood Quarter) | 2 | 4 |
| Lower Blackrock Spire | 6 | 9 |
| Upper Blackrock Spire | 2 | 5 |
| Dire Maul: North (Gordok Commons) | 1 | 7 |
| Dire Maul: West (Capital Gardens) | 3 | 5 |
| Scholomance | 4 | 11 |
| Stratholme | 2 | 15 |
| Shaper's Terrace | 0 | 0 |
| Hyjal Summit | 0 | 0 |
| Barrow Deeps | 0 | 0 |
| Onyxia's Lair | 1 | 1 |

## Provenance and maintenance

- [Forever Map](https://wago.tools/db2/Map?build=1.60.1.71346) supplies instance IDs. [Forever UiMap](https://wago.tools/db2/UiMap?build=1.60.1.71346) identifies outdoor UI maps. Every referenced texture ID was checked against [Forever ManifestInterfaceData](https://wago.tools/db2/ManifestInterfaceData?build=1.60.1.71346). All images belong to the game client. The addon includes only numeric references.
- For Mists of Pandaria Classic 5.5.4.71317, [UiMapAssignment](https://wago.tools/db2/UiMapAssignment?build=5.5.4.71317) links floors to instances. [UiMapGroupMember](https://wago.tools/db2/UiMapGroupMember?build=5.5.4.71317), [UiMapXMapArt](https://wago.tools/db2/UiMapXMapArt?build=5.5.4.71317), [UiMapArtTile](https://wago.tools/db2/UiMapArtTile?build=5.5.4.71317) and [UiMapArtStyleLayer](https://wago.tools/db2/UiMapArtStyleLayer?build=5.5.4.71317) supply titles, artwork references and geometry. Historical keys are strings, separate from numeric live UI map IDs. Clip the last tile row and column to the 1002 by 668 layer.
- **Classic journal** covers 107 direct matches against [JournalEncounter](https://wago.tools/db2/JournalEncounter?build=5.5.4.71317). **Shared encounter** covers ten NPC links to a group or named encounter, including the Ring of Law. Journal Map_0 and Map_1 are normalized coordinates. For the upper spire, the last three journal records have coordinates but no UI map ID. They use the [seventh floor](https://www.theoutfitguild.com/dungeons/blackrock-spire.html) references identified in the Forever manifest as BlackrockSpire7. The floor key `spire7` is local.
- **Legacy spawn** covers 73 older locations. We matched historical NPC and instance IDs to individual location facts from [AzerothCore’s creature table](https://github.com/azerothcore/azerothcore-wotlk/blob/master/data/sql/base/db_world/creature.sql), interpreted using its [coordinate schema](https://www.azerothcore.org/wiki/creature). Only transformed, rounded percentages are included. No server code or database dump is bundled. For a matching floor’s full UI region, horizontal percentage is `100 × (Region_4 − worldY) / (Region_4 − Region_1)` and vertical percentage is `100 × (Region_3 − worldX) / (Region_3 − Region_0)`. Reject results outside the floor. Some rooms overlap vertically. Floor checks included [Scholomance](https://wowcalc.net/en/classic/wiki/dungeons/scholomance), [Shadowfang Keep](https://wowcalc.net/en/classic/wiki/dungeons/shadowfang-keep), [The Deadmines](https://wowcalc.net/en/classic/wiki/dungeons/deadmines), [Gnomeregan](https://wowcalc.net/en/classic/wiki/dungeons/gnomeregan) and [Blackfathom Deeps](https://wowcalc.net/en/classic/wiki/dungeons/blackfathom-deeps).
- The native map path uses [GetInstanceInfo](https://warcraft.wiki.gg/wiki/API%3AGetInstanceInfo), [C_Map.GetBestMapForUnit](https://warcraft.wiki.gg/wiki/API%3AC_Map.GetBestMapForUnit), [C_Map.GetMapInfo](https://warcraft.wiki.gg/wiki/API%3AC_Map.GetMapInfo) and [C_Map.GetMapArtLayerTextures](https://warcraft.wiki.gg/wiki/API%3AC_Map.GetMapArtLayerTextures). Instance IDs and UI map IDs are distinct. The UI falls back to a labeled grid when a layer is missing, malformed, oversized or rejected by the texture API.

Run `python tests/test_dungeonmaps.py`, `python tests/test_dungeonprep.py` and `python tests/test_transition31.py` with Lupa’s Lua 5.1 bindings. These check reference joins, synthetic UI interactions, all 37 outdoor approaches, multi-wing objectives, completed lines and personal pins. Verify visible art, crop edges, click positions, entrance placement and boss locations in the client before claiming live accuracy.

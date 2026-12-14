# Map layers

Open **Map layers → Display** on the character that will use the overlays. **World map** and **Minimap** are independent switches. Both start off for every character. Turning on a map enables the selected layers on that surface. **Hide both overlays** keeps all layer choices and saved locations.

Markers pass clicks through to the game by default. Use **Points** for directions and details, or enable **Inspect quest pins** to interact with quest markers on the World Map. Minimap markers always pass clicks through.

## See quests on the World Map

For a single destination, preview a quest on the World Map. A gold **!** with a pale outline and amber halo marks the selected step even if both permanent overlays are off. This temporary marker appears above the game’s map pins and passes clicks through to them, including when **Inspect quest pins** is enabled. Zoom out if the position is outside your current view. The highlight leaves your compass, layer settings and minimap alone. Closing the map, choosing another zone, changing character, loading, entering an instance or starting combat clears it.

For the logged-in character's quest log, open `/fabook pins` outdoors after combat and choose **Display → Show quest log pins**. Open the World Map on the zone you want to inspect. This shortcut enables the World Map switch, so other layers already configured for that map can appear too. To see only the quest markers, set the other layers to **Off**. **Hide quest log pins** turns off just the Quest log layer on both surfaces.

To include nearby steps on the minimap, enable **Display → Minimap** and choose **Layers → Quest log → Both**. **Mini** limits the layer to the minimap. The shortcut preserves an existing minimap selection.

Each logged quest contributes at most one known next step. The guide prefers a waypoint from the client, then a recorded turn-in for a completed quest or a remaining objective for an unfinished quest. Missing or unusable coordinates leave the quest unmarked. The **Points** list shows the stage and flags older Classic hints. Click the row to follow that quest with the compass, or right-click to inspect the guide. If the step changed, select its updated row. The [Activity map](ActivityMap.md) has independent filters for quest leads and reward suggestions.

## Preview a gathering route

Choose **Gather routes → Route map → World map** outdoors after combat. The selected loop appears on the native World Map even when both saved overlays are off. Gold marks stop **1**. Mint markers show the remaining stops in order. When nearby stops share a label such as **2/3**, zoom in to separate them. Panning keeps the original numbering. Zoom out if no stops are in view.

This preview temporarily shows only the selected loop’s AccountBook markers on the World Map. All route markers pass clicks through. The minimap, compass, Blizzard waypoint and saved layer choices stay unchanged. Closing the map, leaving the zone view, switching previews, entering combat or an instance, loading or logging out clears the preview. These stops are approximate scouting locations. Travel between them manually.

## Inspect nearby quests

1. Use `/fabook questpins on` on the character you are playing. Open **Map layers → Display** and select **Inspect quest pins**. Advance to the next page of settings if needed.
2. Open the World Map and hover over a quest marker. The tooltip lists up to four next steps, their zone coordinates and any known gear upgrades. A count shows how many more quests share the spot.
3. Click a single pin to preview its current step. Right-click to open that quest in the guide. A cluster opens a list with four quests per page. Use **<** and **>** to page through them. Click a row to preview it or right-click to open its guide. **Close** dismisses the list. A quest that leaves the log cannot launch from a stale list.
4. Turn off **Inspect quest pins** to restore normal World Map clicks everywhere. This retains your quest layer and filter.

The World Map shows **2Q** through **9Q** for overlapping quests and **9+** for ten or more. With inspection enabled, **Q+** means one quest shares another layer’s marker. A temporary **!** retains its symbol even when it overlaps a quest. Zooming can separate nearby markers. The **Points** list always shows the individual filtered entries before overlap checks.

### Filter the Quest log layer

Click **Display → Quest filter** to cycle forward or right-click to reverse. The filter applies to both native maps and **Points**. A specific preview, the guide and the Activity map keep their own selections.

| Filter | What appears |
|---|---|
| All | All known next steps in the current log |
| In progress | Quests without a recorded completion in the log |
| Turn-in | Quests flagged complete in the log, including ones with a live waypoint |
| Live | Only client-provided waypoints |
| Upgrades | Quests with a known positive gear upgrade for the current equipment and scoring profile |

Reward hints show the best qualifying item, estimated score gain and slot when known. The addon uses the guide’s existing gear comparisons on hover, when opening the list or when filtering by upgrades. A future reward or uncertain comparison is excluded. With no equipment snapshot the **Upgrades** filter will be empty. Check the live reward panel before choosing a reward.

The addon draws a point for the next known step. It leaves the game’s objective area shading intact. A single coordinate does not establish the edges of a search area.

## Controls

- **Display** changes the two surfaces, marker size, level filter, gathering type, quest inspection and quest filter. **Refresh markers** rebuilds the list and retries a map that rejected an overlay.
- **Layers** cycles each category through **Both**, **World**, **Mini** and **Off**. Right-click to cycle backwards. The map’s master switch still applies.
- **Points** previews the currently viewed world map or the player’s zone. When neither is available, a saved destination or the map with the most saved entries supplies the preview. The list includes eligible entries before display limits, range and collision checks. It works with the overlay switches off.
- **Status** reports each surface’s latest state and the number of markers drawn. A zoomed world map may show only part of its canvas. Open **Zone map** here if the native overlay is unavailable.

| Letter or number | Layer | Initial selection | Source |
|---|---|---|---|
| ! | Selected quest | Temporary | World Map preview of one step |
| 1 to 6 | Gather route | Temporary | Numbered scouting stops on the selected loop |
| + | Compass | Both | Current AccountBook compass destination |
| T1 to T36 | Trail stops | Off | Stops on the selected [custom trail](Trails.md) |
| 1 to 24 | Quest circuit | Both | [Quest circuit](Circuits.md) stops, in planned order |
| W, ?, Q | Quest log | Off | Live waypoint (W), recorded turn-in (?), next objective (Q) |
| D | Entrances | Both | Outdoor [atlas approaches](DungeonMaps.md), including shared entrances |
| S | Saved places | Off | Places saved in the compass |
| G | Gathering | Off | Field notes manually recorded by this character |
| F | Farm landmarks | Off | Approximate outdoor scouting locations from the farm guide |

Choose **Trail stops** in **Layers** to display your saved route. Under **Points**, click a trail entry to follow it or right-click to open the trail.

Click a point to set the local compass. A compass row opens the existing destination. A circuit row uses the quest planner’s readiness check and follow action. Right-click to inspect the linked guide, dungeon, saved place list or quest. An alt’s records can be reviewed without changing the current character’s compass. Marks indicate destinations and scouting references. They do not establish that a node, NPC or event is present.

**Level fit** includes dungeon and farm locations within the selected character’s planning range. **All** includes earlier and later content. Faction-specific farm routes still match the character’s faction. The gathering filter selects one profession or mark type independently of the journal’s own filter.

## Privacy, limits and map behavior

Only the logged-in character’s markers appear on the native maps. Even when the gathering journal shares alt records, the overlay reads this character’s own marks. Markers display category symbols and circuit numbers. The module sends no messages, scans no entities and saves no additional location history. It stores only per-character display choices in `mapLayers`.

The overlays hide during combat, instance visits and loading screens. Map positions stay on their exact UI map. Changing maps, disabling an overlay or losing required data clears its markers. If the world map is closed, its markers stay hidden. Missing APIs or unsupported custom map frames can leave one surface unavailable while the other works.

The world map draws up to 48 markers. The minimap draws up to 12, leaves the player arrow clear and uses the interior of a circle even on square skins. A non-square minimap pauses the overlay. Earlier layers in the table have priority when symbols overlap. World Map quest clusters share a single marker. Zoom in or disable a higher layer to reveal nearby entries. The Points list retains individual records including shared entrances.

The overlay checks active surfaces at most five times per second during regular updates. It reuses frames, skips unchanged projections and shares a snapshot of up to 448 candidate points. Normal refreshes can take up to four seconds to reflect a new field note or route. The compass destination and quest log can trigger earlier refreshes. The update callback stops once both surfaces and any temporary highlight are off. **Hide both overlays** clears the highlight too.

## Client references and checks

- The [Forever pin frame level manager](https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_MapCanvas/MapCanvas_PinFrameLevelsManager.lua) and [native map pin implementation](https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_MapCanvas/MapCanvas_DataProviderBase.lua) define the drawing order. Temporary markers read the highest pin level and draw above it. A custom map that omits this service uses a fallback level. The addon leaves Blizzard’s levels unchanged.
- The [Forever MapCanvas source](https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_MapCanvas/Blizzard_MapCanvas.lua) documents the canvas, displayed map ID and zoom scale. Each marker anchors to the native canvas using local percentages. Its symbol scales inversely with zoom. When the client provides [viewport bounds](https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_MapCanvas/MapCanvas_ScrollContainerMixin.lua), off-screen points do not consume the drawing limit.
- [C_Minimap.GetUiMapID](https://warcraft.wiki.gg/wiki/API%3AC_Minimap.GetUiMapID) and [C_Minimap.GetViewRadius](https://warcraft.wiki.gg/wiki/API%3AC_Minimap.GetViewRadius) identify the current minimap and its radius in yards. The existing compass projection measures map dimensions. The minimap layer pauses when the map differs, scale is unknown, or the client withholds the player’s position.
- For rotating minimaps, the addon reads [rotateMinimap](https://warcraft.wiki.gg/wiki/Cvars), checks whether rotation is ignored and uses [GetPlayerFacing](https://warcraft.wiki.gg/wiki/API%3AGetPlayerFacing) to orient the offsets. When facing is required but hidden, the overlay waits. It never changes a console variable.
- [InCombatLockdown](https://warcraft.wiki.gg/wiki/API%3AInCombatLockdown) and [IsInInstance](https://warcraft.wiki.gg/wiki/API_IsInInstance) govern suspension. The overlay makes no attempt to reconstruct restricted values.

Run `python tests/test_mappins.py` with Lupa’s Lua 5.1 bindings. The tests use the quest guide, bundled atlas and farm data with simulated frames and API returns. They exercise every bundled gathering loop at a small map size, merged stop numbers, zoom, panning, a six-quest overlap, reward choices, page changes, combat, stale clicks and all five filters.

In a live Forever client, compare a known quest before and after its final objective. Verify the correct zone, marker clipping, custom skins, zoom, minimap rotation and normal clicks with inspection off. Preview a quest directly over a native turn-in icon and check that the gold **!** is visible while the native icon still accepts clicks. Enable inspection, preview a quest in a cluster, check the guide and enter combat with the picker open. Confirm it hides and that only persistent layers return after closing and reopening the map.

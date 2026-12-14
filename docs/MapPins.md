# Map layers

Open **Map layers → Display** on the character that will use the overlays. **World map** and **Minimap** are independent switches. Both start off for every character. Turning on a map enables the selected layers on that surface. **Hide both overlays** keeps all layer choices and saved locations.

The markers pass clicks through to the game. Use **Points** for directions and details. This keeps the native map’s pan, zoom, tracking and waypoint controls available.

## Controls

- **Display** changes the two surfaces, marker size, level filter and gathering type. **Refresh markers** rebuilds the list and retries a map that rejected an overlay.
- **Layers** cycles each category through **Both**, **World**, **Mini** and **Off**. Right-click to cycle backwards. The map’s master switch still applies.
- **Points** previews the currently viewed world map or the player’s zone. When neither is available, a saved destination or the map with the most saved entries supplies the preview. The list includes eligible entries before display limits, range and collision checks. It works with the overlay switches off.
- **Status** reports each surface’s latest state and the number of markers drawn. A zoomed world map may show only part of its canvas. Open **Zone map** here if the native overlay is unavailable.

| Letter or number | Layer | Initial selection | Source |
|---|---|---|---|
| + | Compass | Both | Current AccountBook compass destination |
| 1 to 24 | Quest circuit | Both | [Quest circuit](Circuits.md) stops, in planned order |
| D | Entrances | Both | Outdoor [atlas approaches](DungeonMaps.md), including shared entrances |
| S | Saved places | Off | Places saved in the compass |
| G | Gathering | Off | Field notes manually recorded by this character |
| F | Farm landmarks | Off | Approximate outdoor scouting locations from the farm guide |
| T1 to T36 | Trail stops | Off | Stops on the selected [custom trail](Trails.md) |

Choose **Trail stops** in **Layers** to display your saved route. Under **Points**, click a trail entry to follow it or right-click to open the trail. The markers on the game map are visual only.

Click a point to set the local compass. A compass row opens the existing destination. A circuit row uses the quest planner’s readiness check and follow action. Right-click to inspect the linked guide, dungeon, saved place list or quest. An alt’s records can be reviewed without changing the current character’s compass. Marks indicate destinations and scouting references. They do not establish that a node, NPC or event is present.

**Level fit** includes dungeon and farm locations within the selected character’s planning range. **All** includes earlier and later content. Faction-specific farm routes still match the character’s faction. The gathering filter selects one profession or mark type independently of the journal’s own filter.

## Privacy, limits and map behavior

Only the logged-in character’s markers appear on the native maps. Even when the gathering journal shares alt records, the overlay reads this character’s own marks. Markers display category symbols and circuit numbers. The module sends no messages, scans no entities and saves no additional location history. It stores only per-character display choices in `mapLayers`.

The overlays hide during combat, instance visits and loading screens. Map positions stay on their exact UI map. Changing maps, disabling an overlay or losing required data clears its markers. If the world map is closed, its markers stay hidden. Missing APIs or unsupported custom map frames can leave one surface unavailable while the other works.

The world map draws up to 48 markers. The minimap draws up to 12, leaves the player arrow clear and uses the interior of a circle even on square skins. A non-square minimap pauses the overlay. When symbols would overlap, earlier layers in the table win. Zoom in or disable a higher layer to reveal nearby entries. The Points list retains individual records including shared entrances.

The overlay checks active surfaces at most five times per second during regular updates. It reuses frames, skips unchanged projections and shares a snapshot of up to 448 candidate points. Normal refreshes can take up to four seconds to reflect a new field note or route. The compass destination and quest log can trigger earlier refreshes. Turning both surfaces off removes the update callback.

## Client references and checks

- The [Forever MapCanvas source](https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_MapCanvas/Blizzard_MapCanvas.lua) documents the canvas, displayed map ID and zoom scale. Each marker anchors to the native canvas using local percentages. Its symbol scales inversely with zoom. When the client provides [viewport bounds](https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_MapCanvas/MapCanvas_ScrollContainerMixin.lua), off-screen points do not consume the drawing limit.
- [C_Minimap.GetUiMapID](https://warcraft.wiki.gg/wiki/API%3AC_Minimap.GetUiMapID) and [C_Minimap.GetViewRadius](https://warcraft.wiki.gg/wiki/API%3AC_Minimap.GetViewRadius) identify the current minimap and its radius in yards. The existing compass projection measures map dimensions. The minimap layer pauses when the map differs, scale is unknown, or the client withholds the player’s position.
- For rotating minimaps, the addon reads [rotateMinimap](https://warcraft.wiki.gg/wiki/Cvars), checks whether rotation is ignored and uses [GetPlayerFacing](https://warcraft.wiki.gg/wiki/API%3AGetPlayerFacing) to orient the offsets. When facing is required but hidden, the overlay waits. It never changes a console variable.
- [InCombatLockdown](https://warcraft.wiki.gg/wiki/API%3AInCombatLockdown) and [IsInInstance](https://warcraft.wiki.gg/wiki/API_IsInInstance) govern suspension. The overlay makes no attempt to reconstruct restricted values.

Run `python tests/test_mappins.py` with Lupa’s Lua 5.1 bindings. The tests use simulated frames and API returns with the bundled atlas and farm data. Verify rendering, clipping, custom skins, zoom and orientation on a live Forever client before relying on the display.

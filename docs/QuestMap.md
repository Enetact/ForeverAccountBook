# Quest previews on the World Map

Use **Current** while outdoors and out of combat. Open `/fabook quests` and **Ctrl-left-click** an active quest. WoW opens the destination zone and AccountBook draws a temporary gold **!** at the next known step. Check the chat line for the step, name, zone and coordinates. An earlier quest may be the one you need first.

For a mouse-only route, click the quest normally and choose **Show next step on World Map**. The preview never sets Blizzard's waypoint, changes supertracking, replaces your AccountBook compass or adds a route stop. Close the map or switch zones to dismiss the marker. Reopen AccountBook with `/fabook`.

## Choose the right control

| What you want | What to do |
| --- | --- |
| Inspect your current zone | Choose **World Map → My zone** in Quests or use `/fabook worldmap`. |
| Inspect a specific quest | Use `/fabook questmap 7` with the quest ID. Ctrl-click also works on supported guide, tracker, path, Activity map and Zone map quest rows. |
| Check the next planned step | Use `/fabook questmap` without an ID. It tries your followed quest, then your selection, then the suggested step. |
| Check one pickup, objective or turn-in | Open the quest's locations and Ctrl-click that position. A fixed position stays fixed. Ordinary clicks still set directions. |
| Inspect a different area | Open the [Activity map](ActivityMap.md), Zone map, Trails or Quest circuit and select **World map** to open the displayed zone. |
| See all mapped steps in your log | Use `/fabook questpins on`. This enables the World Map surface, which also displays other layers you have set to World or Both. Use `/fabook questpins off` to hide just quest log markers on both surfaces. |
| See steps on the minimap | Use `/fabook questpins` to open [Map layers](MapPins.md). Enable the minimap under Display and set **Quest log** to **Mini** or **Both** under Layers. |

**Next step** on the Quests page picks a followed logged quest with coordinates first. Otherwise, it favors local steps, then turn-ins. Within the same priority, the nearest measured point wins. Ties without distances follow log order. A yard estimate is a straight line and cannot account for terrain, roads, boats or doors. **Mapped steps** counts log entries with known coordinates. A crowded map can display fewer distinct symbols.

## Read the map

| Symbol | Meaning |
| --- | --- |
| Gold **!** | Temporary AccountBook preview. This marker can also represent an objective or turn-in. |
| **W** | A waypoint or matching quest position supplied by the client. |
| **Q** | A recorded objective for an unfinished logged quest. |
| **?** | A recorded turn-in for a ready quest. |

The quest log layer starts off. Each logged quest contributes at most one marker. Symbols let clicks pass through to the map by default. With **Inspect quest pins** enabled in [Map layers](MapPins.md), hover to review rewards and click a cluster to pick one of its quests. A selected preview has priority over overlapping markers. A live waypoint can be an intermediate travel stop. Recorded **Classic hint** positions are approximate and may differ on Forever.

## When a marker is missing

- **Zone only** means the live quest supplies a usable map ID but lacks known coordinates. The addon opens that zone without placing an invented point.
- **No verified location** can mean an item starts the quest, a branch is unresolved or the available position belongs to another map. Check the quest text and **Steps**. Quests without dependable positions still appear in the log.
- **Canvas unavailable** means WoW opened the zone but the addon could not draw there. Check the printed coordinates or the embedded map. When game tiles are unavailable, that view labels its **Coordinate grid**.
- A preview can update as you progress in the same zone. If the new step moves off the displayed map, finish or abandon the quest, or enter combat, the temporary preview clears. Use the command again when ready. Events never open the map for you.
- Stored characters remain useful for browsing. Switch to **Current** for live map actions.

## Implementation and verification

The implementation checks the visible map ID after calling the [Forever World Map opener](https://github.com/Gethe/wow-ui-source/blob/733304ddcbc8d5253be566457fd2e95f59985d76/Interface/AddOns/Blizzard_WorldMap/Blizzard_WorldMap.lua#L1454-L1460). Available [quest APIs](https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_APIDocumentationGenerated/QuestLogDocumentation.lua) vary by client. The addon checks direct waypoints, map-specific steps and exact-map quest positions before using the guide's recorded locations. It rejects projected child-map coordinates and does not draw a guessed point at the player.

The Lua tests use synthetic frames and quest records. Follow the [release checklist](Release.md) for actual client checks. The addon reads the game's artwork at runtime and ships no new Blizzard map textures.

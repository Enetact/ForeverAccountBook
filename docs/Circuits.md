# Quest circuit

Use **Quest circuit** or `/fabook circuit` to plan the next part of a trip. The plan belongs to the selected character. It reads the quest log snapshot, the quest currently followed in AccountBook, **My route**, quest tracker pins, quest goals and tracked items with a known catalog quest source. Item goals already covered by scanned possessions are skipped. Bank information can be incomplete.

## Planning a trip

- **Nearby** shows one row for each actionable quest step on the chosen map. With a player position, it orders steps by direct distance from you. Use this view to select one quest within a grouped stop.
- **Stops** groups nearby steps and orders the trip. Each number is one stop. The highlighted quest supplies the destination. For a stop with several quests, hover to inspect the group or open Nearby for the full list. The directions follow one quest at a time.
- **Deferred** explains missing coordinates, uncertain branches, requirements, other maps and the stop limit. Choose a stop on another map to plan there, or a stop past the limit to start with that one. Open an unresolved quest to check the blocker. Right-click to inspect its chain.
- **Options** lets you rebuild from your position, switch priorities, adjust grouping, preview more pickups or append missing steps to My route. Append preserves the existing order, avoids duplicate IDs and checks the 60-quest limit before changing anything.

Click a quest or stop to follow its current step in the local compass. Right-click to inspect it. **Shift-click** to choose the first stop and recalculate the rest of the trip. **Rebuild from here** clears that choice. Clicking on an alt opens its quest details. The addon never moves the character, accepts or turns in quests, or changes the saved queue during a preview.

## What the planner knows

The underlying [quest guide](QuestData.md) supplies quest links, eligibility checks and coordinates. Live waypoints take priority when exposed. Otherwise the planner uses a known starter, an unfinished objective or the turn-in point of a quest marked ready. It will not send a character to a reference turn-in when objectives are unfinished. Unknown positions stay in Deferred. Classic endpoints are excluded by default. Enable **Allow Classic hints** to include them with a visible label.

A queued future quest contributes its earliest known actionable step. Requests sharing that step count once. Branches, reputation requirements, event availability and starting items can need a manual check. A quest already in the character’s log takes precedence over a conflicting reference. Recorded turn-ins drop out unless the quest is active again. Clicking for directions checks the selected step again before replacing the compass target.

**Suggest local pickups** is optional. It adds up to twelve observed, level-matched, mapped leads from the guide on your current map. It skips repeatables and dungeon, raid and PvP leads. It does not establish availability. Gear scores reuse the character’s estimated quest comparisons. A later reward can prioritize the prerequisite that leads to it. The estimate does not promise an award or a usable upgrade.

## Distance and priorities

The circuit stays on one UI map. By default it favors the player's current map when that map has available steps. Otherwise it previews the map with the most steps. An explicit first stop takes precedence. Alts and remote previews do not borrow the current player's coordinates.

The default plan includes up to 12 stops, favors ready turn-ins and groups steps within 25 yards of a stop’s actual destination. Other choices are 6, 18 or 24 stops and grouping at the same point, 50 yards or 100 yards. The destination is always an actual quest point. No group centroid is used.

The planner selects the nearest next stop within the preferred priority tier, then makes up to three passes of open-route 2-opt. It reverses a segment only if that shortens the path and preserves the selected first stop and priority tiers. These are heuristics. The result can still include detours. **Nearest first** removes priority tiers. **Upgrades first** favors steps associated with a positive estimated gear gain.

Distances use the existing navigation projection. They represent direct lines. Roads, vertical separation, walls, ferries, portals, flight paths and travel times are outside the model. When map scale is unavailable, ordering falls back to relative positions on the map. Only identical positions merge and yardage stays blank. Without a known origin the planner omits total distance.

## Validation

Run `python tests/test_circuits.py` with Lupa’s Lua 5.1 bindings. It exercises the bundled quest guide and a synthetic quest log, including a route where a segment reversal reduces the direct distance from 130 to 110 yards. It checks live readiness, unfinished objectives, gear priority, quest gates, duplicate roots, map switching, pinned starts, grouping, queue capacity, alt isolation and missing map data. A client run remains necessary to verify real waypoint availability and travel conditions.

# Forever AccountBook roadmap

These priorities may change as players report what they see in WoW Forever. They describe work to verify or explore, without scheduled release dates.

## Next releases — Quest Coach

The [Quest Coach roadmap](docs/QuestCoachRoadmap.md) starts with a reproducible problem in 3.5.0. After a final hand-in, **View trip** can return to an empty route even when there are other possible givers. An expired timer can also keep every remaining quest out of the plan. [Current workarounds](docs/LevelingBeta.md#when-the-trail-stops-in-350) are available now.

| Proposed release | First player outcome |
| --- | --- |
| 3.5.1 | Show the next useful action after a hand-in, a deadline or incomplete quest data. Keep the coach, tracker and map in sync. |
| 3.5.2 | Choose **Keep leveling** for a rolling plan or retain a fixed trip length. |
| 3.6 | Compare complete quest loops, follow-ups and the next hub on the road to 60. |
| 3.7 | Prepare dungeon detours, party objectives and gathering stops using measured pace. |
| 3.8 | Carry guidance into alt recovery, gear choices, attunements and level 60 goals. |

## 3.5.0 — Smart leveling

Read the [3.5 player guide](docs/LevelingBeta.md) for Analyze quests, Road to 60, the minimap trail, tracker and trip controls. The [original design proposal](docs/SmartLeveling.md) records the intent and alternatives considered. The [live verification record](docs/LiveCheck.md) describes what was checked in the game.

## 3.3 — Raid Night

The [Raid Night guide](docs/RaidNight.md) covers the private raid window, loot decisions, supply history, errands, postcards, museum, bingo, and weekly recap. The first release combines these features. Further work depends on live observations of roster restrictions, reconnects, location availability, layout at different scales and performance during full raid nights.

## 3.1 — Questing on WoW’s World Map

The [3.1 quest guide](docs/QuestMap.md) focuses on the decision players make after opening the quest log. Where can I go next, and what will I do there?

| Stage | Player outcome | State |
| --- | --- | --- |
| Resolve the next step | Prefer a live waypoint, respect prerequisite chains and unfinished objectives, and distinguish a known zone from a known point. | Implemented in 3.1 |
| Preview on the real map | Use Ctrl-click, a visible quest detail action or a slash command. Keep existing directions. Open the zone shown on any of four embedded maps. | Implemented in 3.1 |
| Plan a session | See the mapped count, approximate yards where measurable, nearby turn-ins and a suggested step. Opt into quest log markers separately for World Map and minimap. | Implemented in 3.1 |
| Handle unavailable data | Use validated map art or a labeled grid. Pause map actions in combat and instances. Batch map queries and retire stale previews. | Implemented in 3.1 |
| Verify on Forever | Run the [client checklist](docs/Release.md) on an upgraded profile and a new character. Check scale, overlays, blocked actions, map changes and responsiveness in a busy zone. | [Live checks](docs/LiveCheck.md) on an existing character. Fresh character and combat checks remain. |
| Expand the player guide | Review translations and capture in-game screenshots with personal details hidden. | Planned |

### Other features in 3.1

- [Interactive quest pins](docs/MapPins.md) with hover details, a paged overlap picker and quest filters. Blizzard still controls native objective shading.
- [Quest sessions](docs/SessionPlan.md) with eight priorities, manual edits, gathering detours and time allowances.
- [Gathering circuits](docs/GatherRoutes.md) for skill-up and max-skill scouting, editable trail copies, and personal wallet and material comparisons.
- [Floating tracker](docs/Tracker.md) readability and zone controls, [dungeon floor links](docs/DungeonMaps.md) and [personal service and rare bookmarks](docs/Sightings.md).

### Candidates for the next iteration

1. Verify overlapping markers with real game-scale changes. Check that default map interactions and other addons still work at each zoom level.
2. Compare estimated times with completed sessions across varied terrain. Verify travel allowances and player-confirmed shortcuts before recommending any route through a door, transport or instance.
3. Audit missing coordinates by zone against Forever observations. Track provenance for each corrected position and label uncertain legacy hints. Test at least one chain from each faction before expanding coverage.

## Verify the 3.0 experience

| Player task | What to check |
| --- | --- |
| Upgrade from an older installation | Keep Personal shortcuts and saved history through a reload. Edit one preset and confirm a second character keeps its own choices. |
| Decide which item to equip | Compare the native tooltip, equipped slot and score breakdown. Repeat after changing talents and after gaining a level. |
| Follow a reward chain | Confirm the map marks the reachable prerequisite. Check overlapping points, directions and a saved trail against the actual zone. |
| Prepare for a run | Compare missing quantities before and after a bank visit. Verify that incomplete prices and items held by alts stay distinguishable. |
| Finish a dungeon | Check boss marks and personal drops against observed events. Verify that the optional display hides in combat and resumes afterward. |

The [client checklist](docs/Release.md) describes the checks for each release. The [in-game test record](docs/LiveCheck.md) identifies which build was actually observed.

## Improve everyday use

- Measure dashboard opening time, refresh cost and memory during longer sessions with multiple characters.
- Review placement at different UI scales, text clipping in translated menus and readability without relying on color.
- Test first login with empty storage and clarify which scans a player needs for reliable suggestions.
- Add current gameplay screenshots and brief examples of finding the next attainable gear upgrade.

## Keep recommendations reliable

Prioritize reports with a reproducible quest step, drop source, slot mismatch or incorrect map marker. Correct the data, record its source and add a regression check. [Share an observation or request a feature](https://github.com/Enetact/ForeverAccountBook/issues/new/choose).

# Plan my next hour

Open **Hub → Quest session** with `/fabook hour` or `/fabook questsession`. Pick a goal and a time budget from 15 to 120 minutes. The first visit uses Balanced and 60 minutes. The plan refreshes when you revisit it. Your existing itinerary, quest route, saved paths and Blizzard tracking stay intact.

## Read and edit a plan

- **Plan** shows up to twelve stops. Each row explains the recommendation and gives the approximate time for that stop. The bar shows the cumulative share of your budget. Hover for coordinates, source and elapsed estimate.
- Click a stop to **Inspect** its map, directions, objectives, rewards, gear comparison and available chain details. A **Later** label ties a possible gain to a future quest. Check the live reward panel before making a choice.
- Ctrl-click a quest to preview it on the World Map. **Follow this stop** replaces the AccountBook compass destination after checking that the step still matches the plan. Both actions require the current character outdoors and out of combat.
- Shift-click a stop to move it first. Use **Edit** in Inspect to move it earlier or later. Moving stops changes travel time, so the set that fits may change. Choosing a different goal resumes automatic ordering and keeps your exclusions.
- Right-click to exclude a stop. Restore hidden stops from **Excluded** or use **Undo** for up to twenty edits. Excluded also lists tracked quests that need review, such as a missing position or a reputation requirement.
- **Options** controls local pickup leads, current-map filtering, group leads and gathering detours. Reset order and exclusions to resume automatic ranking. Preferences are saved per character. Order, exclusions and undo history last until the UI reloads.

## Before you leave

**Options** shows the last free-slot count, excluding empty key slots, and the lowest recorded equipment durability. Click **Bag space** to review your bags or **Repairs and supplies** for your shopping list. At 25% durability or below, check repairs. If no bag slots remain, optional gathering pauses until the next scan sees space. Your gathering preference stays on and quests remain eligible. Specialty bags may limit what fits.

**Inspect** can show a hearth bind and a known flight point on the destination map for the current character outdoors. AccountBook reads these hints only when the client provides them. It never saves the bind or flight network. Verify connections, fare and hearthstone cooldown in game. Travel hints never change the budget or assume a flight is available.

Use `/fabook mark flight` to save a personal note at your position. Inspect prefers your mark on the destination map and otherwise looks on your current map. Click the note to preview it. A personal mark does not establish flight access. For gathering stops, **Gathering patrol** opens the corresponding Gather routes map.

## What affects the order

| Goal | Priorities |
| --- | --- |
| Balanced | Turn-ins, partial objective progress, tracked quests, near-level tasks and potential upgrades |
| Leveling | Near-level quests, recorded base XP and turn-ins that may cover the remaining XP to level |
| Gear | Positive upgrade verdicts from the character's equipment and talent comparison, including prerequisites marked Later |
| Reputation | Recorded gains, with preference for the faction selected in the reputation guide. Check competing losses. |
| Dungeons | Dungeon quests and their prerequisites. Includes group leads. |
| Attunements | Unfinished access and key chains. Includes group leads. |
| Completion | Ready turn-ins, active quests and steps that advance a chain |
| Gold | Recorded base money and optional gathering patrols. Required payments lower priority. |

These goals change ranking. Other useful stops may fill the remaining time. The guide checks known class, faction, race, level, completion and prerequisite information. It considers the live log, saved choices, goals and up to 64 local leads. Linked targets sharing one prerequisite share one stop. Event, item-start, uncertain branch and other unverified pickups stay out of the automatic route. The player must confirm availability at the giver.

## Estimates and limitations

A stop represents one next action. The planner budgets two minutes for a hand-in, three for a pickup, about five to twelve for an objective block or 25 for a group objective. An optional gathering detour adds five minutes, up to two patrols on the current map. Select **Gathering patrol** in Inspect to review scouting advice. Patrols are search areas. Respawns, loot, prices and earnings are uncertain.

Travel uses direct same-map distance at a planning rate of 300 yards per minute when map scale is available. Unknown origin or scale reserves three minutes. Changing maps reserves eight minutes without drawing a route through portals or assuming a flight path. Terrain, queues, instance clears and other delays can exceed these allowances.

Offline characters use their last captured progress. Local leads, patrols and current-map filtering need a live outdoor position. If no stops appear, review **Excluded**, increase the budget or disable **Current map only**. Reopen the plan after each objective to see the next eligible step.

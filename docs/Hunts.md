# Dungeon hunts

Open **Dungeon hunts** with `/fabook hunts`. This is a per-character planner built from the [loot atlas](Atlas.md), saved inventory, selected gear plan, [encounter journal](Encounters.md) and dungeon prep. Switching characters changes the plan and visit evidence. The hunt planner sends no messages and makes no movement, targeting or loot decisions.

## Plan one session

1. In **Targets**, pick an item to focus its source. Each source gets a row, so an item that appears twice may offer two ways to get it. The fraction shows copies held and wanted. Right-click an item to toggle an explicit goal.
2. In **Instances**, select a destination for its full plan. Right-click for dungeon prep. Every atlas instance is available, including destinations with no targets. The time in minutes comes from this character's prior visits.
3. In **Plan**, check access, the group size, lockouts and travel before leaving. Click **Entrance** for an approach waypoint on the current character, or right-click to view the dungeon map. On an alt this opens the map only.
4. Click a source to view its [map](DungeonMaps.md) or right-click for the boss journal. The list follows atlas order. Terrain, door requirements and the actual route can differ. Extra sources include non-boss enemies. Click a target item for its personal loot history.
5. Open **Time to allow** to inspect **Attempts** for the selected destination or source. Click a report for the boss journal or right-click for run review. Select **Show all** to clear the focus. In a focused plan, **All targets** restores the instance view.

A level 30 priest looking for Royal Diplomatic Scepter can track it in Gnomeregan, select Dark Iron Ambassador and inspect the Workshop Key status. The key is a shortcut. A bank record is a reason to check the route with the group. It does not prove entry is blocked.

## Which hunts come first?

A target is a tracked item, a favorite or a primary item in the selected gear plan. The same ID counts once per instance even if several enemies list it. The desired count is the larger of the goal quantity and the number of plan slots using the item, with a minimum of one. Removing an explicit goal leaves a favorite or plan target visible.

Counts include equipped gear, bags and the last bank snapshot. Enough recorded copies count as held. If the recorded quantity is short and any of those three snapshots is missing, a question mark means the shortfall needs checking. Open the bank to refresh old records. Historical receipts never substitute for inventory.

The instance list prioritizes confirmed shortfalls, then uncertain ones, then places requiring extra checks, followed by fully held targets and other destinations. Within a priority group, the planner prefers more outstanding explicit goals, more confirmed shortfalls, more outstanding plan items, more items needing verification, the local area and shorter known visits. For browsing it also favors a suitable level range. An opposing city, an unverified Onyxia amulet, a future or unknown level and an active saved-instance record all prompt an extra check. Level ranges are planning guidance. Verify entry, keys, group access and lockouts in game.

On a suitable plan, **Consider** lists up to four additional positive gear comparisons from the upgrade finder. These are individual comparisons against current equipment. Click to compare, or right-click to track. Suggestions become targets only through your choices.

## How to read the evidence

- The instance estimate takes the median elapsed time of past timed visits with at least one recorded kill linked to a currently outstanding target. A visit counts once, even if several goals share that run. The result rounds up to whole minutes. A single timed visit is one sample. No qualifying time yields **Untimed**.
- The estimate can include breaks, other bosses or a partial clear. It excludes outside travel, current visits and visits without a qualifying kill. Whole-instance totals still apply when focusing a single source.
- **First kill** uses the median time from entry to the first recorded kill of that source in each past visit with a valid split. It measures elapsed visit time, including the approach inside the instance.
- **Attempts** groups observed kills, failures and unresolved starts by source and visit. Legacy visits contribute recorded kill splits only. Shared instances with no uniquely identifiable wing are excluded.
- A linked receipt requires the tracked item, a matching positive encounter ID, one identifiable boss and an observed kill in the same visit. Counts are receipt events, with quantities shown separately when available. Missing or ambiguous reports cannot establish drop rates, a dry streak or other players' loot.
- The active visit can appear in Attempts. The underlying journal retains up to 60 completed visits per character and has per-visit limits. Timing and attempts can change as history rolls over or goals change.

## Verification

Run `python tests/test_hunts.py` with Lupa's Lua 5.1 runtime. The offline test uses the bundled atlas, actual gear comparisons, inventory, journal, maps and navigation modules. It covers duplicate targets, missing snapshots, access flags, shared wings, median timing, active and legacy visits, ambiguous receipts, tracking and character isolation. Live event availability, waypoint behavior and map positions require confirmation in the game.

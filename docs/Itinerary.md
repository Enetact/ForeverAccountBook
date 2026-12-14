# Upgrade trips

**Upgrade trips** groups positive gear comparisons into places to visit and sources to check. The result uses one character's worn gear, current talent profile, scoring style, inventory and quest records. Open **Best trips** for the full list, or choose **Quests**, **Dungeons** or **Other**. If the character has no equipment snapshot, log in on that character first.

Choose a destination to open **Trip details**. The lead item shows a gain against the equipped slot in weighted points. For instance, a Gnomeregan suggestion can link directly to the drop source, the party and access checklist, and a comparison with your equipped weapon. Your list will vary with your build and gear.

| View | What to do |
| --- | --- |
| Overview | Inspect the lead comparison, ranking explanation and up to three other destinations for that same item when available. |
| Upgrades | Review the main picks first and conflicting choices below. Click an item to inspect the comparison. Right-click to track or untrack it in My goals. |
| Before going | Review inventory, current build, quest prerequisites, recorded keys, lockouts or applicable costs. For a quest, click an earlier step to inspect it or right-click to review its chain. |
| Route | Inspect quest steps, dungeon bosses, stored equipment or other sources. On a quest row, right-click to toggle the stop in My route. Shift-click on the current character to request directions when a position is available. |

## How the list is built

The [gear finder](Upgrades.md) supplies the current comparisons. A suggestion needs a positive estimated gain, a known score on both sides and a level requirement the character meets. A confirmed empty slot uses zero as its starting score. An unavailable gear scan, unscored target or unresolved weapon pairing cannot qualify by itself. Inspect tooltips for procs, set effects, training and other restrictions.

If you selected a slot, source, **Tracked** or **Unowned** in Slot finder, click **Apply** on the optional filter row. This also lets you compare the second ring or trinket slot explicitly. **Clear** returns to all eligible gains and leaves Slot finder settings intact. This focus is temporary and applies to this character's trip suggestions, including the dashboard recommendation.

- **Quests** groups rewards by the quest's recorded zone. The [quest guide](Guide.md) supplies faction, class, level, completion and prerequisite checks. A starter or earlier quest can be elsewhere. Only quests in the current log can bypass a missing zone, an event flag or an unverified quest record. A dungeon quest can appear under Quests separately from that dungeon's boss drops.
- **Dungeons** groups [atlas drops](Atlas.md) by instance or raid. A named boss links to its drop table. The route follows atlas order. Use [Dungeon prep](Expeditions.md) to check group size, access and the entrance. A past bank scan or recorded lockout can be stale.
- **Other** includes inventory, bank records, observed auction offers, crafting professions, vendors, reputation and PvP sources, and named world sources. Generic world drops with no specific destination are left out. Verify skill, recipe, rank, currency and availability in game. A named source may have no known coordinates.

## Ranking and conflicting choices

The planner prioritizes the lead item's source tier. Each tier lists stronger individual gains first within a trip.

| Priority | Source evidence |
| --- | --- |
| 1 | In the bags or a quest ready to turn in |
| 2 | Last recorded in the personal bank or a quest currently active |
| 3 | A dungeon, a standard quest lead or an observed auction offer within the recorded wallet |
| 4 | A crafting lead with sufficient recorded training or a vendor price with a known budget |
| 5 | Additional checks such as a chain, elite quest, raid, reputation, PvP, uncertain costs or world source |

For destinations in the same tier, the ranking starts with the lead gain. Each additional independent pick adds 6% to that ranking weight, up to four extra picks. A local zone match adds 12%. A tracked item, favorite or primary plan target among the picks adds 5% once. These are sorting preferences. They never increase an item's displayed points or predict drop rates.

Within a destination, the planner keeps one pick per replacement slot, item ID and quest ID. A two-handed replacement also occupies the off hand. Purchases share the character's recorded money and Reals when prices are known. A single unaffordable offer is skipped. Conflicts with earlier picks stay visible as alternatives, including competing quest rewards. The displayed gain always belongs to one item. The planner never adds those gains together. Branches, unknown prices, travel and changes to vendor stock can still affect which choices are possible.

Trip selection is local to the character. Grouping retains one query for up to 15 seconds and reuses the existing finder cache, which can retain observations for about 20 seconds. Item tracking and quest queue changes require a click. The feature sends no network requests, moves no characters and performs no purchases or equipment changes.

## Verification

`tests/test_itinerary.py` loads the add-on's comparison engine, catalog, quest records and dungeon planner under Lua 5.1 with simulated client APIs. It exercises all four list and detail views, cross-links and alternate characters. Controlled fixtures cover shared quest choices, conflicting hand slots, restricted quests, affordability, tracking, alternate sources and cache invalidation. Live availability and vendor prices require confirmation in game.

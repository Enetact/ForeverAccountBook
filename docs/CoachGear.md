# Upgrade advisor and Build outlook

Open **Coach** in the AccountBook window. Choose **Upgrade advisor** to decide what to get next, or **Build outlook** to compare specializations and phase targets. Both use the selected character. Log into an alt and visit the bank to update its equipment and storage records.

## Find an upgrade

Type `/fabook advisor`. **Picks** shows one recommendation per slot. The point change compares the candidate with what you wear. The bar shows relative priority under the current ranking. A smaller gain in your bags can outrank a larger gain from a raid.

1. Click an item to compare it with your current gear. Right-click for **Why**, including a stat breakdown, source, access, travel and spending checks.
2. Use **By slot** or the **Slot** selector to see every positive comparison for one position. Selecting Ring 1 or Ring 2 reruns the comparison against that exact position. The default scorer normally prefers the weaker position.
3. Pick a **Source** to narrow the search. Try **Owned** first. Choose **Any source** to bring back quest rewards, drops, purchases and other leads.
4. Choose **Priority** and adjust **Filters**. These choices also affect the Level coach gear suggestion for this character. A solo itinerary additionally skips known group leads. **Tools → Reset all filters** restores the advisor defaults. The selections last until a UI reload or logout.

| Priority | When to use it |
| --- | --- |
| Balanced | Weigh the estimated gain against effort, access, cost and travel. |
| Easy first | Give more weight to gear on hand, rewards ready to claim and affordable offers. |
| Nearby | Give a stronger preference to close quest steps and dungeon approaches. |
| Big gains | Sort by the weighted stat gain alone, with your filters still applied. |

**Skip group leads** hides known group sources including group quests. Some content still requires help. **Check spending** hides incomplete purchase costs, missing balances and unpriced crafts. **Fewer unknowns** screens out flagged leads such as unresolved quest chains and uncertain reputation requirements. **Include over budget** lets you plan for items that cost more than your recorded gold or Reals.

The budget bar uses the larger share of your available gold or Reals needed for one item. A full bar can mean the item uses the entire balance. Read the **Over budget** label before shopping. Individual picks can compete for the same funds or the same quest reward choice. No list price means the source has no purchase estimate. Materials, auction quantities, vendor stock and extra currencies need an in-game check.

Travel uses rough straight-line bands only when the player and destination share a map with a known scale. A quest may point to an earlier requirement. A dungeon location describes its approach. Saved characters use recorded zones. Terrain, portals, travel time, drop chances and group availability remain uncertain. Open [Quest paths](QuestPaths.md) or the [Dungeon board](DungeonPrep.md) from the source row to inspect the route.

## Compare builds

Type `/fabook builds`. The first profile follows the committed talent tree. **Saved** refers to a recorded character. **Plan** means a usable talent split is missing or ambiguous. Hover the build for talent points and weighting style. The blue profile supplies the baseline. Choose a violet **Preview** from the list or toolbar. This keeps your active talents, selected profile, equipment plan and custom weights intact.

- **Builds** counts primary phase targets you already have in equipment, bags and recorded bank inventory. Right-click a build for its targets.
- **Side by side** shows the best estimated gain in each position for each build. The top blue and lower violet bars each scale to that build's largest gain. Read the two point changes independently. Shared gear can have different values. Click a slot for both items, sources and phase goals.
- **Next levels** starts with the next five levels. Use the top-right tile to choose the baseline or preview and a five-level, ten-level or through-60 range. Each bar shows the share of slots with a new potential gain at that level. Click a level for its slot winners. A level with no positive comparisons is omitted.
- **Targets** compares primary phase goals. **Yes** means owned, **No** means absent from scanned equipment, bags and bank, **?** means incomplete records and **—** means no separate target. Click a slot and hover an item for its source and suggested enchant where available.

Build outlook compares [weighted gains](GearReasons.md) independently of the advisor's cost and travel priorities. Scoring styles and custom overrides apply to both profiles. Some builds share weights, and changing only the phase may change targets while leaving the estimated gains identical. Forecasts keep today's equipment and weights. Check training, access and availability again after leveling or changing talents. At level 60 the forecast links to endgame targets and current gains.

## Verification

Run `python tests/test_coach_gear.py` in the repository test environment for the Lua 5.1 fixture checks. For a client smoke test, compare a ring in each position, inspect a nearby quest reward and check an offline alt. Preview another role, open a future level and return to your regular plan. Verify the original profile remains selected and use `/faberrors` to inspect the addon's diagnostic log.

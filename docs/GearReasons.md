# Upgrade details

Type `/fabook why` to see how the [upgrade scorer](Upgrades.md) reached a result. Choose the character first. Equipment, talents, custom weights, available sources and saved profiles can all change the answer.

## Pick a comparison

**Candidates** lists recommendations from the upgrade engine. Choose a specific slot to include alternatives with lower scores. A source filter narrows the search to owned items, quests, dungeons or other supported sources. Click a result for **Breakdown**. Right-click for item actions.

Use **Options** to check the talent split and scoring style. If a committed tree is available, active scoring follows it. A missing or tied tree can leave the planner using a saved profile. Switch to **Saved plan** to preview the class profile chosen for planning. Both views compare the item with what this character is wearing. Previewing another profile leaves talents and the equipment plan unchanged.

A custom equipment set can supply item targets. Stat weights still come from the class profile, current style and any character overrides. Changing weights or style on the Scoring page affects the rest of the addon's recommendations for that character.

## Read the points

Each row shows the old and new stat amounts, the effective weight and the resulting point change. The largest absolute change sets the chart scale. Positive and negative contributions offset each other. A zero-weight stat stays visible so you can see what the score ignores. Click a stat to inspect weight settings.

For example, suppose a candidate adds five Intellect and loses four Spirit. With weights of 0.6 for Intellect and 0.25 for Spirit, the comparison gains three points and loses one. The net estimate is **+2 points**. Each contribution uses unrounded values. The scorer treats a total difference below 0.005 points in either direction as a tie.

When a two-handed weapon replaces two items, the comparison includes both old items. Weapon DPS can have a different multiplier in each hand. For example, at a main-hand DPS weight of 2, a 10 DPS main hand and a 12 DPS off hand contribute 20 and 12 points. A 19 DPS two-hander contributes 38 points. The resulting DPS change is **+6 points** before other stats. Hover the DPS row to inspect the two old contributions.

If the comparison needs a complete replacement pair, the breakdown withholds the net gain. Open **Options → Plan both hands** to try the combination in [Loadout lab](Loadouts.md). Missing equipment data, uncertain requirements, partial weapon data and random bonuses can also require manual inspection. A displayed point change is an estimate. Actual results depend on rotations, procs, set bonuses and other effects beyond the weighted stats.

## Check the source

**Sources** identifies the replacement slot and available acquisition details. Use the alternate position row for a second ring, trinket or weapon position when the scorer accepts that placement. The result can change because the other position replaces a different item. Unique equipment limits can rule out a position.

Open a [quest path](QuestPaths.md), [dungeon board](DungeonPrep.md), [bag atlas](BagAtlas.md), crafting route or price record when the corresponding evidence exists. Check the quest giver, item tooltip and current offer before spending. The minimum equipment level may differ from the level needed to obtain the item.

Below level 60, the wider planning range adds later candidates. They use your current equipment and scoring weights. Recheck after leveling, changing talents or replacing gear. A vanished listing or changed item variant can invalidate a selection. Choose a current result to continue.

## In-game checks

1. Compare one item with Slot finder. Match the replaced slot, total change and signs of the largest contributions.
2. Try a ring against both eligible positions. Compare a two-handed weapon with separate main-hand and off-hand items.
3. Preview the saved profile. Check that your talents, equipment and default plan stay unchanged. Verify that a deliberate zero weight appears as zero.
4. Inspect a quest source, an owned item on an alt and an unavailable or incomplete comparison. Run `/faberrors` after checking the views.

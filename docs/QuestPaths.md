# Quest paths

Open **Track → Quest paths** or type `/fabook questpaths`. To jump straight to an ID, try `/fabook path 4771` for Dawn's Gambit. The selected character's quest log, completed quests, equipment and comparison profile shape this view. Alts use their most recent scans.

## Find a target

In **Targets**, click **Target list** to choose a starting point.

| List | What you get |
| --- | --- |
| Quest log | Logged quests, with ready turn-ins first. An empty log falls back to nearby level suggestions. |
| Gear gains | Quests with a positive estimated equipment gain, ranked by the strongest scored item for each quest. |
| Access | Recorded chain targets for keys, attunements and other tracked quest sequences. |
| Nearby level | Up to 80 leads from the quest guide's character and level ranking. |

Search **Targets** by name, zone or quest ID, including forms like `#6502`. A search temporarily replaces the selected list. Names and zones return up to 120 matching results, subject to character restrictions. Clear the search to restore the list. Quests found only in your log can still appear, even if the [bundled reference](QuestData.md) lacks their objectives, rewards or links.

## Follow a path

Click a target to open **Path**. The **Quest path** card returns to this view and shows recorded turn-ins across the related entries. **Turn in** means a logged quest looks ready. **Turned in** means the character's completion history contains it.

Earlier and later steps follow recorded links around the target. **Branch** marks multiple entries at the same distance. Some may be alternatives or parallel objectives. Check the giver or log before treating them as prerequisites. For a recorded access sequence the planner uses its saved order. For example, the Alliance and Horde routes to Onyxia's Lair have different starting quests. Check **Account → Access & keys** separately for actual key ownership.

- **Click** a step to read [quest details](Guide.md).
- **Right-click** a step to add it to or remove it from **My route**.
- **Shift-click** a step to check directions for the logged-in character. The guide checks for known positions and can point to an earlier step. Completed steps and uncertain branch choices require review. Movement is always manual.

If the planner reports a trimmed path, search for a later quest ID as a new target. Long paths have limits of 120 entries and 48 links in either direction.

## Compare rewards

Click **Gear rewards** for the **Rewards** view. The card counts unfinished quests with at least one positive estimated gain. **Choice** marks a reward option. **Reward** marks a listed grant. Check the live offer before deciding what to take.

Below level 60, **Gear range** switches between **Current level** and **Through 60**. The wider range scores later gear against your recorded equipment. It keeps the actual character level for quest steps. A high score alone says nothing about whether you can start a quest, equip the item today or finish the encounter solo.

Click a scored item for comparison. Items without scoring data lead to the source quest's reward details. Right-click a reward to center the path on its source quest. For a decision at the quest giver, see [Reward choices](RewardChoices.md).

## Save a path

Use **Save** or **Unsave** for the current target, or right-click a target in the list. **Saved** holds up to 24 paths per character with the newest first. Saving a target leaves **My route** unchanged. A log-only quest can become **Unavailable** after it leaves the log. Right-click that entry in **Saved** to free the slot.

## In-game checks

1. Compare a logged quest and a ready turn-in with the quest log. Confirm the path progress changes after an actual turn-in.
2. Inspect a branch, queue one step, then remove it again. Confirm that saving the target preserves the route.
3. On a leveling character, compare both gear ranges. Check a real reward tooltip and revisit the path after changing equipment or talents.
4. Switch to an alt and verify the saved list and access sequences. Return to the active character before trying directions. Check `/faberrors` for Lua errors.

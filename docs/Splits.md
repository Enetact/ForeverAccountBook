# Run splits

Open **Track → Run splits** or type `/fabook splits`. The clock starts when the addon observes entry into a dungeon or raid. Each boss’s first recorded kill in the visit adds a timed checkpoint. An exit ends the visit. Joining partway through, leaving and re-entering or logging out can split one dungeon into multiple visits. A visit can have no kills. This feature never infers a full clear, a fresh reset or a lockout from those events.

## Compare your pace

- **Pace** follows your current visit, falling back to your latest saved visit. Each checkpoint shows the elapsed time since entry, the interval from the previous checkpoint and the difference in cumulative time against one earlier visit. For the first boss, the interval starts at observed entry.
- A negative difference means you arrived sooner than in the reference. A positive difference means it took longer. A dash or **No match** means the addon lacks comparable evidence. Click a checkpoint to inspect the boss journal.
- **Visits** includes the current visit and up to 60 saved visits for the selected character. Click to inspect a different run. Right-click an earlier visit to pin that particular reference. Right-click it again to release. Selections and reference pins last for this UI session. **Follow current visit** under Options returns to the live or latest visit.
- **Records** shows the fastest saved time to each boss in the same recorded order. Different paths to a boss are separate records. Hover to inspect the order. Click for the timed visit or right-click for its [run report](Expeditions.md). Records can change as older visits leave the journal.

The comparison uses the earlier visit with the longest matching sequence of first kills from the start. Among equally long matches, the fastest cumulative time to the last matched boss wins. Switch **Reference** to **Most recent** to break ties by recency. A pinned visit must also be older, have ended before the viewed visit started and match the same wing and order. One reference supplies all differences on the page. New kills can change which prior visit is the best match.

For example, if a prior run reached the first two bosses at 01:50 and 03:05 and you reached them at 01:45 and 03:10, the differences are −00:05 and +00:05. Your second interval took 01:25. A run that reached the bosses in reverse order can't supply that comparison.

Only identifiable atlas locations contribute comparisons. The addon reuses Dungeon hunts to distinguish wings in shared locations. Conflicting known encounter IDs or difficulties end the match. Older logs can lack either detail. Times use server seconds. Same-second kills make the order uncertain, so the comparisons stop before the tie. Incomplete timing records and unresolved wings can still be inspected. Missing game events, changes in party or difficulty and a different starting point can affect times.

Enable **Match group size** to compare the same recorded minimum and maximum party sizes and separate their record lists. With this option enabled, visits without observed group sizes are excluded. The book uses the numbers already captured by the session journal. It does not infer party composition or save additional names.

## Set a boss-time goal

Right-click a timed checkpoint in an identified wing to save one boss and target time for this character. **Options** lets you add 30 seconds with a click or subtract 30 seconds with a right-click. Hold Shift for five-minute steps. **Clear goal** removes the target. The goal applies to that boss in the same wing, even when a different route or party size leaves you without a matching reference.

## Live split timer

Enable **Live split timer** in Options to show a movable panel while you are in a dungeon or raid. It starts disabled. Drag the header to move it and click the body to return to the logged-in character's live pace. The global lock prevents dragging. **Center timer** restores the original position. The panel shows the live visit even if you're browsing an older one. It pauses display in combat, hides on exit and never starts or stops a gameplay action.

## Validation

Run `python tests/test_splits.py` with Lupa’s Lua 5.1 bindings. The fixtures use the actual Journey and Encounters event handlers, synthetic game events, a controlled clock and simulated frames. Check the real client during an instance visit for event availability, panel positioning, hiding during combat and reappearance after a boss. Repeat the same route to check comparison timing and inspect **Visits** after leaving.

# Focus in Forever AccountBook 2.5

Start with **Focus** in the header or type `/fabook focus 30`. Pick an activity on the left or one of the alternatives. The sidebar buttons switch the planning window. The timer is optional.

| Command | What to try |
| --- | --- |
| `/fabook focus 15` | Look for a short activity and save a page to your agenda with a right-click. |
| `/fabook timer 30` | Review the budget, then click Start timer. |
| `/fabook circuit` | Follow a [quest circuit](Circuits.md) on a numbered map. |
| `/fabook hunts` | Find a [dungeon hunt](Hunts.md) for a target item. |
| `/fabook pair chest` | Pick two chest items and inspect their stats. |
| `/fabook spares` | Find [alt supplies](Transfers.md) for packing or planned recipes. |
| `/fabook yields` | Review changes from your timed farms. |

## Quick plan

Use **Best fit** for an overview. **Gear**, **Adventure** and **Errands** narrow the choices. If an instance or farm trial is already active, the book puts that activity near the top. Other signals include an upgrade in storage, free bag space, quest readiness, current goals, outstanding pickups, recorded profession materials and experience pace. **Dungeon hunts** on the second card toggles dungeon suggestions. You can pin these screens to [My home](Explore.md).

The 15, 30, 60 and 120 minute windows are scheduling suggestions. Each card is an alternative. The book does not know travel delays, queue times or future drops. For a dungeon it uses elapsed time from previous visits that reached a relevant target boss, rounded up to a 15 minute block. Without comparable history, dungeon suggestions require a window of an hour or more. Destinations with a known access problem and raid hunts stay out of Quick plan. Review the complete list under Dungeon hunts. Other activities use short planning blocks. An XP estimate needs an observed pace.

A right-click on a suggestion saves a shortcut and its title in My agenda. The underlying page can change as observations update. Use an item goal or Field note to retain a specific item.

## Time budget

1. Open **Time budget** on the current character and choose the duration. Click **Start timer**. The time appears in the header and in the Focus sidebar.
2. Close the book and keep playing. The timer counts elapsed wall time while running, including travel, queues and idle time. Click **Pause** to omit a break, then **Resume** to start a fresh segment.
3. Left-click the header countdown to reopen the timer. Right-click it to return to Quick plan. A local notice can appear once when the budget is reached. If you keep playing, the clock shows overtime. Set notices in Options or use the existing alert preferences.
4. **Checklist** uses your existing agenda. Type into the timer search box to switch to task search. Click **Finish** to save the total of active segments. **History** keeps the last 30 completed timers for this character. Discarding from Options requires a second click.

Changing the planning window leaves an active timer intact. Logging out or reloading normally stores it paused. A client crash can lose unsaved progress. XP and quest turn-ins come from observed session counters. The wallet counts all transactions, including transfers and spending. A missing balance at either end leaves the change unknown. Timers are independent of Farm log.

## Compare gear

Open **Compare gear**, or use **Pair** on a non-quest equipment comparison. Quest comparisons keep their quest button. The item menu lets you choose a side whenever a slot is known. The command accepts a slot number or part of its English label, including `/fabook pair ring 2`.

- Use **Slot** to pick a position. Click either item heading to replace it. Right-click an item for its actions. **Levels** includes or hides upcoming equipment through level 60.
- The two colored bars compare the magnitude of a stat on the same row. The signed number is right minus left. The score uses the selected character's current profile and weights. Inspect native tooltips for random properties, procs, training, item sets and unusual restrictions. A different hand configuration requires a separate check of both hands.
- Quest labels use the known minimum or current quest status where available. Equipment level alone does not establish quest access.
- **Save** keeps up to 24 pairs per character. A saved pair stores references. Reopening resolves the items against current sources and scores. A missing listing, changed eligibility or unavailable item may require selecting a replacement. Right-click a saved pair and confirm to remove it.

## Farm results

Start and stop a trial in Gold farms or Farm log. **By route** compares wallet change per hour over eligible trials. Total change divided by total hours gives longer trials more weight. The median is the middle individual hourly rate, averaging the two middle rates for even counts. Hover for the range. **Repeated** requires at least two runs and 20 minutes of eligible trials. Treat smaller samples as preliminary.

Click a route to filter individual runs, materials and sample quality. Right-click to revisit the route guide. **Data quality** shows excluded or short runs. Trials shorter than five minutes never contribute to the rates. Open Farm log history to change inclusion for eligible runs.

**Materials** compares start and finish bag counts. Gains and losses can include gathering, crafting, buying and moving items to storage. A quoted value requires an unexpired observation with adequate supply. It is a reference for a positive bag balance, separate from actual wallet change. No auction search, sale or purchase is performed.

## Client verification

1. With WoW closed, update the single ForeverAccountBook folder. Leave the existing WTF folder in place. Check version 3.6.0-beta.1 after login. Run `/fabook check` outside combat. Expect 473 successful views and inspect `/faberrors`.
2. Change the plan budget, pin a card and save an agenda item. Check another character for isolation.
3. Start a timer. Gain XP or turn in a quest, pause, resume and finish. Test a normal reload during another timer and verify it reopens paused.
4. Verify a known quest waypoint against the map. Check the next step after a turn-in. Follow the [circuit checks](Circuits.md) for multiple stops and alternate maps.
5. Compare two items in the same slot against their tooltips. Change gear or talents and reopen the pair. Check a quest source and a weapon combination separately.
6. Review the [hunt](Hunts.md) and [stock](Transfers.md) checks with the game client. Inspect a farm run of at least five minutes. Confirm that unsold materials stay separate from gold.
7. Recheck the [earlier release features](Explore.md#client-verification), large text, the supported interface languages, theme changes and a second character before distributing publicly.

This release uses local character observations and player-controlled actions. Review the [UI Add-On Development Policy](https://us.forums.blizzard.com/en/wow/t/ui-add-on-development-policy/24534) before publication.

# Quest Coach after the last hand-in

**Proposal for 3.5.1 through 3.8 · December 16, 2026**

A player should be able to press **Analyze quests** once, play through the recommended stops, then see what to do next without reopening the planner. When the game cannot confirm a next step, the coach should say what is missing and offer one useful action. The player still moves, interacts, accepts, selects rewards and turns in quests.

[Current player instructions](LevelingBeta.md) · [What failed](#what-failed-in-350) · [First patch](#351--recover-an-empty-trip) · [Later releases](#352--keep-going-when-the-player-wants-to) · [Acceptance tests](#acceptance-tests)

**Immediate workaround in 3.5.0.** If the clock has run out, use `/fabook level end` to save the trip and clear temporary skips. Then run `/fabook analyze`. If time remains, use **Find quests → Map giver** without ending the trip. A giver marker is a preview. Check the actual offer yourself.

| Priority | Release | Player outcome |
| --- | --- | --- |
| Fix first | 3.5.1 | A hand-in, an expired trip or missing quest details always leave a useful action. |
| Next | 3.5.2 | Choose a timed outing or keep leveling until you decide to stop. |
| Then | 3.6 | Pick the best chain and hub for the next stretch of leveling. |
| Expand | 3.7 | Weigh travel, dungeon waits and optional gathering against the next quest loop. |
| Extend | 3.8 | Keep the same guidance for upgrades, alts and level 60 goals. |

## What failed in 3.5.0

Two independent cases can look exactly the same. Both were reproduced offline with the shipped Lua 5.1 files. A third case affects the display.

| Situation | What the player sees | What the code does |
| --- | --- | --- |
| Last confirmed stop disappears with time left | No confirmed stops, then **View trip** takes the player back to the empty list | The route keeps refreshing. Its normal refresh builds confirmed steps. It does not run the wider giver and zone search. The trip clock still exists, which wins the primary button. |
| No remaining time, or too little for any full leg | **Resume** works but there is still no arrow | The solver only schedules work that fits. Elapsed time can keep growing past the deadline. Analyzing or resuming inherits that elapsed time. |
| A new quest offer appears during a deferred refresh | The compass shows a pickup while the open coach still says there are no stops | The route publishes to the HUD. A visible coach page can keep the previous result until another render. |

### Why these paths diverge

- [Collector](../ForeverAccountBook/Collector.lua) already watches quest log, acceptance, removal and turn-in events. It batches scans over 0.25 seconds when timers are available. [Quest eligibility](../ForeverAccountBook/QuestEligibility.lua) also invalidates on changes to the current conversation. Adding another listener for every event risks duplicate work.
- [LevelRoute](../ForeverAccountBook/LevelRoute.lua) uses `snapshot`, `publish`, `invalidate` and `onPulse`. The pulse checks every three seconds and can trigger a new snapshot after 30 seconds, movement or other changes. `goals` considers held quests, offers, tracked goals, dungeon links and a bounded local sample. Only confirmed actions with usable destinations can become ordinary route stops. A possible giver stays outside this list.
- [QuestAnalysis](../ForeverAccountBook/QuestAnalysis.lua) calls `evaluate` for the wider comparison. That adds `QuestEligibility.find`, dungeon analysis and, for a full analysis, [LevelHorizon](../ForeverAccountBook/LevelHorizon.lua). The current `overview`, `primary` and `planRows` give the existing run priority even when it has nothing to follow. The first useful alternative can sit below the trip controls.
- [Activity](../ForeverAccountBook/Activity.lua) keeps a per-character clock and restores it paused after reconnecting. The default budget is 60 minutes. `LevelRoute.snapshot` computes `max(0, budget - elapsedSeconds / 60)`. [RouteSolver](../ForeverAccountBook/RouteSolver.lua) requires travel plus work to fit. Changing a 60-minute budget to 90 sets the total to 90 minutes. It adds 30 minutes.
- [QuestTracker](../ForeverAccountBook/QuestTracker.lua) and [LevelingViews](../ForeverAccountBook/LevelingViews.lua) currently use different empty messages. The latter can mention time, while the tracker sends the player back to Analyze. The tracker may also be switched off. The main coach must work independently.

### Baseline that a fix must beat

These are synthetic scenarios. No character exports or account records belong in fixtures.

1. Reuse the level 31 Stonetalon fixture from [test_quest_analysis.py](../tests/test_quest_analysis.py). Start with only quest 1087 ready. Turn it in, remove it from the mock log, report completion and advance 20 pulses of three seconds each. Snapshots continue but the wider finder never runs. Manual Analyze returns five possible giver groups in this fixture. **View trip** leads straight back to zero stops. Opening an eligible giver dialog restores a confirmed pickup.
2. Repeat with quest 6393. Advance from 3 of 10 items to a ready hand-in, then confirm the reward. The old pin clears correctly. No direct child exists. Another giver is needed even though the trip still has time.
3. Use two feasible steps, one objective and one turn-in. With a fresh 60-minute clock both fit. At 3,599 seconds neither fits. At and beyond 3,600 seconds the clock has no time left. Pause, resume and Analyze return zero steps. Ending the trip and analyzing again restores both steps and records one report.
4. Keep the coach open, use the delayed timer path and open an offer. Check the visible coach title as well as the active route, compass and minimap. A correct pin alone misses the stale panel.

Fourteen related suites passed against 3.5.0. In [test_levelroute35.py](../tests/test_levelroute35.py) the empty route test checks that the pin clears, then ends the trip. The new test must keep it running through the next offer, the player's manual acceptance and a new objective.

## 3.5.1 — Recover an empty trip

**First release goal.** Preserve timed trips and existing preferences. Automatically look for the next action when the last stop disappears. Always explain a deadline or a blocked route. No new dashboard, dependency or external service is needed.

### One decision across the interface

Have `LevelRoute` own a small, per-character result for the current trip. Make it available to the main coach, analysis, floating tracker, map and arrow. Keep this result separate from the route's confirmed `steps`. A suggestion must never be converted into a fake quest.

| Decision | Player-facing instruction | Primary action | Map behavior |
| --- | --- | --- | --- |
| Objective ready | **Turn in to Tsunaman** | Show turn-in | Gold marker on the confirmed turn-in |
| Current step confirmed | **Collect Incendrites · 7 left** | Show objective | Current pin and trail |
| Follow-up offered in current dialog | **Ordanus is offered here** | Show quest | Current interaction only. The player accepts in game. |
| Likely follow-up at the same giver | **Check Braelyn Firehand before leaving** | Check giver | Blue question mark and optional preview |
| More work at another hub | **Check the next quest hub** | Map giver | Preview with location confidence, never a confirmed route |
| Time spent | **This trip is finished** | Plan next trip | Clear only the trip's pin. Keep the report. |
| Some time remains but nothing fits | **4 min left · shortest known leg takes about 8 min** | Add 15 min | Show the estimate only when known. Offer End as well. |
| Log full | **Turn in a quest to free a slot** or **Finish a quest first** | Show best held quest | Suppress pickup directions. Never suggest abandoning automatically. |
| Incomplete log or map | **Checking your quest log** then **Open your log to check progress** | Check log / Retry | No guessed destination |
| No suitable candidate | **No matching solo quests found here** | Compare zones | Show other zones, unmet requirements or the current filter |
| Paused or player chose another pin | **Your trip is paused** | Resume or review time | Leave the player's pin alone |
| In combat or an instance | **Guidance will return after combat** or **Continue in Run companion** | Wait or view run | Suspend outdoor guidance until a valid scan |

Use one primary action, a short reason and a small **Why?** link. Show **Alternatives** only on demand. The verbs and icons must work without color. Reuse the current theme palette and pixel icons. Keep the main action visible when the tracker, arrow or minimap trail is off. Do not open windows, change pages, send chat or play repeated alerts on a background refresh.

### Order of decisions

1. **Protect player intent.** If the trip ended, the player changed character, selected a personal destination or paused, cancel any in-flight result. A paused, expired trip gets **Plan next trip** when the player opens it. No automatic resume on login. Keep the original personal waypoint available under the existing ownership rules.
2. **Wait for a consistent scan.** Immediately invalidate a disappeared offer or obsolete destination. Let the collector settle the log, progress, turn-ins, level, bag items and location before choosing a replacement. A removed quest can mean abandonment. Reaching a marker and finishing objectives do not count as a hand-in.
3. **Check the clock.** A fixed deadline must never be extended silently. Show a finished state once at expiry. Stop accumulating time after the cut-off, preserve measured XP and the report, and handle an already overrun save without rewriting its history. If positive time remains, distinguish a leg that does not fit from missing data or an empty candidate set.
4. **Preserve valid work.** Keep a valid manual pin or an in-progress objective. When the current step finishes, revalidate the existing order and use the best next confirmed step. Check the current giver for follow-ups after every confirmed hand-in. If another valid step exists, surface the optional pickup as a small **Before you leave** hint without stealing the destination.
5. **Recover when no stop is valid.** Check same-giver opportunities, other confirmed offers, held objectives with missing map data and real constraints such as log space. Run the indexed giver search once for the settled input. If no useful result remains, compare eligible hubs and relevant dungeon preparation. Never send a solo player into an unverified group objective.
6. **Publish one answer.** Display the reason and the first useful action on every visible surface. When a player accepts an offer, wait for the active log to confirm it, replace the preview with its real objective, then update the trail. Closing the dialog immediately retires the confirmed offer. Do not repeatedly recommend a giver the player just marked unavailable.

### Engineering work in merge order

| Change | Where | Definition of done |
| --- | --- | --- |
| 1. Pin the failure down | Add `tests/test_quest_continuation.py` using the existing mock and timer queue | Both timing and discovery cases fail on 3.5.0 for the expected reason. Assert the primary button, its destination and the next player action. |
| 2. Separate clock and route | `Activity.route`, `LevelRoute.snapshot`, `LevelingViews.control` | Distinguish paused, expired, too short, refreshing, blocked and genuinely exhausted. **Plan next trip** finalizes the old report once and opens a fresh analysis. **Add 15 min** adds to the current remaining window, scoped to this trip. It leaves the default and unrelated Coach itinerary unchanged. |
| 3. Add continuation logic | `LevelRoute.publish`, `QuestEligibility.resolve/find`, `QuestAnalysis.evaluate` | Reuse a side-effect-free candidate search. Return reason, confidence, action, target ID, optional preview point, input revision and trip identity. Do not recursively call full Analyze from publish or enter the solver through a render callback. |
| 4. Reconcile the UI | `QuestAnalysis.overview/primary/planRows`, `LevelingViews`, `QuestTracker.drawStrip`, `MinimapRoute`, `QuestMap` | **View trip** cannot be the primary action for an empty trip. The active page, tracker and map agree after a deferred publish. A late click refreshes a changed offer instead of using the old action. Preserve scroll, selection and manual pins. |
| 5. Harden partial reads | `Collector.quests`, `Guide.context`, `QuestEligibility.resolve` | Track unavailable, partial and complete reads separately. Do not overwrite reliable progress with a blank logout scan. Keep prior details only as dated hints for the same quest and objective. Never use stale counts to mark a task done. |
| 6. Add local explanations | Existing **Why?** and **Settings → Checks** patterns | Display the last successful scan, last meaningful change, remaining time, number of held, ready, offered and possible quests, and the top exclusion reason. Store no account identifiers, chat or raw logs. |

### Handling partial quest data

Test an entire log that still has IDs but reports level zero and empty objective arrays. Some quests genuinely have no objectives. Treat missing counts as unknown and prefer an authoritative live completion flag. A valid turn-in can still be shown. Retain the quest name and safe text guidance when no point is known. For an uncertain objective show **Check quest log** instead of a fabricated count or coordinates.

For an unready API result, coalesce one short retry and one later retry, then wait for a meaningful event or **Retry**. Do not retry confirmed absence endlessly. Never clear completion history because a single scan returned an empty list. Verify logout, reload and delayed quest text separately before blaming a client API.

## 3.5.2 — Keep going when the player wants to

Offer two choices beside **Start route**. Keep existing saves in **Timed trip**. Recommend **Keep leveling** on a new Road to 60 plan, with the behavior explained before the player starts. Keep the choice per character.

| Mode | When the current batch runs out | At the time boundary |
| --- | --- | --- |
| Timed trip | Find more work that fits and surface the best lead or blocker | Offer **Plan next trip** and **End and review**. The player chooses whether to continue. |
| Keep leveling | Continue confirmed work subject to the same restrictions. Offer one next giver or zone when confirmation is missing. | Roll the planning window forward without ending the play session. Keep the session XP meter and history continuous. Pause when the player asks. |

Use a rolling 30 to 60 minute look-ahead for **Keep leveling**. The planning window is a limit on how much work to compare. The elapsed play clock records what actually happened. An old timer must never erase all future recommendations. Do not create a fresh report on every replan or award XP twice. Save the chosen mode and a minimal paused summary. Rebuild live guidance on resume, discard any old dialog evidence, and recheck pins, exclusions and character identity.

**Small player conveniences**

- **Before you leave** groups turn-ins, possible follow-ups, nearby dungeon prerequisites and relevant trainer or supply reminders by giver. Show one line by default. Drop it when the player leaves or declines.
- **I can't find it** offers **Show clue**, **Check prerequisites**, **Not offered here** and **Skip for now**. Use the existing missing-giver and undo behavior. Explain what evidence can bring it back.
- **Keep my place** remembers the intended quest while a player detours, previews an upgrade or joins an instance. On return, recheck the quest rather than restoring coordinates from the previous stage.
- **Why did it change?** shows the last meaningful reason, such as a turn-in, level-up, new offer or completed detour. Keep a small in-memory history. No chat spam or account-wide sharing.
- **Approaching 60** prioritizes reliable remaining XP. At 60 show **Keep questing**, **Prepare dungeons**, **Attunements** and **Gear upgrades**. Do not switch goals without the player choosing.

## 3.6 — Make every trip set up the next one

### Resolve chains before comparing destinations

The bundled [quest atlas](../ForeverAccountBook/QuestData.lua) contains 6,863 quests and 3,465 directed parent-to-child links. Of those links, 2,833 share an NPC ID between the old finisher and the next starter, about 82%. There are 285 records with multiple children, and 596 links lack a mapped start for the successor. These are counts of reference links. They cannot predict the percentage of players who will see an offer.

Use every entry in `q.children`. The single `q.next` contains only the first child. Resolve each child using the current context and the existing eligibility rules. Check all required parents, known alternative parents, mutually exclusive choices, minimum and maximum levels, faction, class, race, reputation, professions, items, access, repeat limits and live log capacity where evidence exists. If the relationship is ambiguous, show the uncertainty. A story sequence is not proof of a mandatory dependency. If a prerequisite is missing, name the earliest verifiable step and explain what it unlocks. Guard cycles, repeated records and missing IDs.

| Example from the atlas | Expected behavior |
| --- | --- |
| 1087 Cenarius' Legacy → 1088 Ordanus | After hand-in, check Braelyn Firehand before sending the player away. A possible lead becomes **Offered here** only with an eligible live offer. |
| 6393 Elemental War | No direct child. Continue with held work or compare other givers. Do not keep pointing at Tsunaman. |
| 6282 → 6283 | Respect the elite restriction. Explain the group option without turning it on. |
| 1109 → 1113 | Check the actual next dungeon before carrying a quest into the current wing. |
| Two branches at one giver | Display the alternatives together. Do not promise both rewards or silently choose a mutually exclusive branch. |

### Rank complete loops for the level-60 goal

1. **Remove infeasible actions first.** Preserve manual order, valid locks, skips, available log slots, instance restrictions and deadlines. Protect the current objective while progress is observed. Expose excluded choices and plain-language reasons.
2. **Compare complete trips on a common horizon.** Start with the existing beam width of eight and normal fan-out of six. Include approach, work, travel between camps, return and hand-in. Compare a short local loop with a larger hub that sets up the following level. Do not automatically prefer a closer marker. A player with a short deadline can still prefer a nearby guaranteed hand-in.
3. **Separate earned, estimated and conditional XP.** Rank realizable turn-in XP plus attributable remaining kill XP. Count a shared mob once, including when it serves a kill counter and a drop. Estimate remaining kills from remaining items and observed yield, with a range for sparse samples. Unknown drop rates remain unknown. A speculative yield selected in **What if?** must not become a learned rate. Keep quest offers, later rewards and estimates from the zone comparison out of earned XP.
4. **Use time and uncertainty honestly.** Include known travel, combat, recovery, interaction, group wait and return time. Show an expected range and explain unknown crossings. Use comparable personal observations only after enough clean samples. Do not invent routes through a wall or assume a flight path, hearth or shortcut. Preserve the existing cross-zone and floor restrictions.
5. **Keep upgrades separate from XP.** Show the relevant slot, active talent profile, currently equipped item, possible upgrade and any trade-off in minutes. Keep small bounded gear and coin preferences for close choices. A gear bonus cannot trigger a predicted level-up.
6. **Explain route changes.** Use the current 10% XP improvement or two minutes saved as an initial threshold for optional changes. Compare the same time horizon. Replace a confirmed impossible step immediately. Ask before replacing a valid manually selected destination. Break ties deterministically so the arrow does not oscillate.

**Synthetic comparison.** A nearby quest pays 900 XP after 11 minutes, then leaves no useful follow-up. A second hub pays 2,400 XP in 23 minutes including the return. With 30 minutes and known travel, prefer the second hub. With 15 minutes left, prefer the first. If the second hub is only a possible offer, show it as a preview. Never spend the player's confirmed route on an unverified reward.

### Better navigation without more clutter

- Put one large verb and the remaining count over the next two stops. Use a check mark for turn-ins, a question mark for previews, a doorway for entrances and a pause icon for suspended guidance. Respect existing themes, contrast, opacity and per-surface switches.
- At a camp, group objectives with verified shared locations. On arrival, replace raw distance with the clue and remaining count. Do not complete the task because the player crossed an arrival radius.
- For a different zone, show the next verified crossing or a world-map preview. If the transition is unknown, say **Check the route to this zone**. Restore local directions only after the player and destination share a usable map.
- If progress stalls, offer a clue, another camp or a report of missing information. Exclude explicit waiting, combat, loading and paused time from the stall prompt. Dismiss once per unchanged task.

## 3.7 — Dungeon detours, party plans and personal pace

| Feature | Player outcome | Guardrail |
| --- | --- | --- |
| Dungeon-ready checklist | See held quests, missing prerequisites, turn-ins, bag items, access, wing and grouped pickups before traveling | A related quest is not automatically an in-instance objective. Respect keys, lockouts and uncertain entrances. |
| Quest while waiting | Compare a short outdoor loop to the full cost of waiting, traveling, clearing, exiting and handing in | Keep the selected wing. Never assume group readiness, teleport access or a full clear. |
| Return from an instance | Show pending rewards and unfinished objectives, then rebuild the outdoor route | Partial runs stay incomplete. Check current floor, player position and manual pins. |
| Shared next step | Identify a common quest stage or a prerequisite that lets a party catch up | Retain opt-in sharing and **Send once**. Missing replies mean unknown. Do not send locations, financial information or messages automatically. |
| Pace and forecast review | Compare estimated and observed duration, XP per hour, travel and drop effort per loop | Preserve the 5, 15 and 30-minute views and the elapsed session average. Label sparse data. Exclude interrupted or manually discarded runs from calibration. |
| Gathering detours | Show a trained profession stop if the added time fits, including a return to the planned route | Keep it optional. Validate bag space, skill, time and map. A known route is not a guarantee that a node has spawned. |

## 3.8 — Carry progress across the rest of AccountBook

- **Welcome back.** Show what changed since the last visit, the last completed step, one useful next action and the reason a former target disappeared. Treat offline alts as snapshots. Only the active character can own directions.
- **Quest reward planner.** Connect the paper doll and per-slot upgrade list to actual quest chains. Highlight choices relevant to current talents, what the player gives up, and the next useful enchant. Never select a reward or equip an item.
- **Level 60 projects.** Build a single route for a chosen attunement, reputation threshold or pre-raid upgrade. Group errands by hub and wing. Make reset uncertainty and missing prerequisites visible.
- **Town trips.** Combine selected shopping, bag space, training, turn-ins and known bank items into a short checklist. Show when bank data was last observed. Mail, inventory and wallet accounting remain read-only.
- **Map corrections.** Let a player mark an unreliable NPC, doorway or coordinate for local review. Preserve origin and date. Keep personal corrections separate from shipped data and never upload them automatically.

## Performance and consistency

A single local Lua 5.1 timing pass on a synthetic empty-log case measured median warm calls of roughly 5 ms for giver discovery, 5 ms for quick analysis and 24 ms for full analysis across 15 samples each. The full pass peaked at 52 ms. These are coarse offline timings on one machine. Measure again in the live client. Do not put any of these whole calls on a per-frame path.

- **Fast path.** Use current dialog and log evidence for the active step. On a hand-in, visit immediate children through the existing index. Keep `onPulse` for time and movement checks. No full-atlas scans from rendering, minimap rotation or a stationary heartbeat.
- **Escalation.** After a settled empty route, run a bounded local and indexed giver pass. Expand to connected zones and eligible dungeon options on demand. Refresh the longer comparison only after meaningful changes such as new completion, level, hub, relevant preferences or exhausted local opportunities. Keep the old horizon labeled as stale while replacing it.
- **Cancellation.** Reuse the current coroutine serial. Key work by character, trip, material log and completion changes, dialog identity, location band, level, settings, time viability and party constraints. A new table with identical data is not a new quest. Avoid scheduling a full search for every second that passes. Compare tokens again before publishing, including on an empty result.
- **Frame budget.** Start with a proposed 2 ms slice where profiling is available. Yield inside candidate enumeration, ranking and zone expansion as well as solver expansion. Use capped batches when timing is unavailable. If neither timers nor coroutines exist, keep the cheap check and offer **Search more**. Never leave a permanent spinner.
- **Atomic display.** Publish one completed revision. Redraw only visible affected views. Preserve the selected tab, scroll offset and any personal destination. Invalidate an impossible pin immediately. A stale callback must never restore it or reopen a window.
- **Limits.** Preserve bounded trip history and session-scoped exclusions. Keep cached results in memory and drop them on character changes. Add no network calls or new SavedVariables database. A missing new preference must be safe on an older save.

## Acceptance tests

Run each handoff with synchronous mock callbacks and with the deferred timer queue. Record the primary action, route revision, candidate type, clock, ownership of directions and actual next screen. Assert the visible instruction after clicking, not just the number of route entries.

| Case | Pass condition |
| --- | --- |
| Last objective becomes ready | Objective → hand-in. No child becomes eligible from completion text alone. |
| Last reward claimed, no direct child | After the log settles, show one relevant lead, alternate zone or exact blocker without another Analyze click. No stale turn-in pin. |
| Same giver, several children | Check every branch. A live eligible offer outranks a speculative lead. Uncertain or conflicting parents stay conditional. |
| Offer closes or switches NPC | Retire the pickup immediately. A click on the old card cannot follow it. |
| Player accepts manually | Once present in the log, advance to the actual objective. Tracker, compass, minimap and open page agree. |
| Event burst | Vary turn-in, log update, level-up and removal order. Duplicate signals do not double-count XP, add duplicate reports or launch repeated deep searches. |
| Removal without hand-in | Abandonment never unlocks a child or re-pins the abandoned quest from stale data. |
| Empty, partial or full log | Preserve valid held tasks, handle unknown capacity, prefer freeing a slot via turn-in and suppress impossible pickups. No false completion from blank objectives. |
| Tight, zero and overrun budgets | Compare just before, exactly at and beyond the limit. Offer a new trip or an explicit extension once. Opening Analyze cannot route back into a dead end. |
| Old save and reconnect | Preserve the original report and history. Restore paused. Do not use old offers, stale counts or a previous character's directions. |
| Personal pin during a deferred search | Pausing, ending, manual takeover or a character switch cancels publication. Never leave a route-owned pin behind or overwrite a newer destination. |
| Hidden or compact UI | With tracker off, arrow off, both off, large text or compact mode, a player can still find the next action. No unsolicited window or chat output. |
| Combat, loading and map changes | Suspend unsafe directions. Revalidate once on return. A new zone, unmatched floor or absent map must not produce a misleading arrow. |
| All filtered or skipped | Explain why. Respect the player's settings and offer review or undo. Do not silently relax filters or repeat a declined giver. |
| Multi-level and level 60 | Re-evaluate level gates, avoid duplicate awards and suppress XP-to-level forecasts at cap. |
| Long session | Keep leveling can run for three planning windows with one uninterrupted session report and no duplicate objectives. Timed mode still honors its original deadline. |

### Release gates

1. **Before implementation**, preserve the two failure cases as red tests. For the first use the UI mock around `QUEST_TURNED_IN`, `QUEST_REMOVED`, `QUEST_LOG_UPDATE`, `GOSSIP_SHOW`, `GOSSIP_CLOSED` and `QUEST_ACCEPTED`. Drive the pulse with a monotonic fake clock. For the second, hold the log constant and vary the clock so discovery and budget regressions cannot hide each other.
2. **Before beta**, pass the new cases and the existing collector, eligibility, route, analysis, finder, dungeon, horizon, effort, walkthrough, tracker, arrow, minimap, pace and party suites. Run the complete [Lua suite](../tools/check.py), [level sweep](../tools/check_levels.py), release-tool tests and clean-install verification. Add the new continuation state to the UI checks. If a module is added, update both the manifest and package allowlist.
3. **Performance targets for beta.** After the collector has settled in a normal outdoor case, show the next action or a reason within one second for at least 95% of tested transitions. Measure time to the first useful instruction separately from full zone ranking. Target one deep search per meaningful evidence change, zero stale publications, zero repeated full-atlas searches while stationary with unchanged inputs for five minutes and zero lost personal pins. Profile on the actual client before claiming these targets.
4. **Live player checks.** With a player controlling movement and interaction, use one same-giver chain and one unrelated final quest. Leave the panel open for one test and hide the tracker for the other. Complete the last objective, turn in, check a giver, manually accept, watch the next task appear, pause, reload and resume. Repeat with an expired save, a fresh character, a full log, a group and a zone transition. Include both factions before expanding chain coverage. Record skipped scenarios explicitly.
5. **Release separately.** Ship the recovery patch before changing scoring. Use the [distribution review](DistributionReview.md), [live record](LiveCheck.md) and [publishing checklist](Publishing.md). Keep a fallback to explicit Analyze if the new search fails. Preserve old saves and avoid irreversible migrations.

The release criterion is simple. After the last hand-in, a player can see what to do next, why it is suggested and what to click without needing to know that a trip timer exists.

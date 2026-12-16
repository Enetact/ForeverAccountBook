# Smart leveling for Forever AccountBook

**Proposed 3.5 update · Design based on v3.4.1 · No runtime changes yet**

The tracker should answer three questions in one glance. What can I do right now? Why is it worth the trip? What does it unlock? A quest can be valuable enough to save for later while being completely wrong for the current arrow.

[Eligibility](#prevent-wasted-trips) · [Dungeon example](#a-concrete-dungeon-chain-to-test) · [Routing](#choose-the-best-use-of-the-remaining-time) · [XP](#xp-and-time-to-level) · [Compass](#directional-graphics-and-map) · [Engineering](#engineering-plan) · [Delivery](#delivery-and-acceptance)

## The player experience

Open **Coach** with `/fabook coach`, choose **Leveling**, set a time budget and select **Start guidance**. Keep the existing 15, 30, 45, 60, 90 and 120 minute choices. Default to solo play, the current map and confirmed steps. Use the existing [floating tracker](Tracker.md), [compass](Guide.md) and [World Map](QuestMap.md). No new permanent window.

1. **Now** shows one action, the objective count, the destination, distance when measurable and the reason to go. At a cluster, show every useful action at the stop. Example copy would read “Finish the last 2 drops here · 2 quests share this camp”.
2. **Next** shows the next two stops. Conditional steps carry a lock or a question mark. Opening **Why?** shows the chain, eligibility evidence, XP estimate and extra travel. A preview never claims the compass.
3. **On the way** offers a short list of dungeon pickups, optional gathering and useful services along the trip. Choose **Prepare for later** while solo or **Run now** if committed to a group. Leave both off for a quest-only trip.
4. **Pace** shows recent measured XP/hour and time to level. Expand to compare recent pace, whole-session pace, route forecast and a level progress bar. Finish the session to see time spent traveling, questing, waiting and inside dungeons, plus a better next trip if enough personal history exists.
5. **Player controls** include Follow, Pin first, Skip for now, Not offered, Pause, Resume, Undo and End. A skip lasts for the session. A missing offer is scoped to that character, quest and giver and expires when the relevant evidence changes. Preserve existing saved paths and manual ordering. After a reload offer to resume following a fresh validation.

## Prevent wasted trips

Use one eligibility decision for Coach, Quest session, Quest circuit, Quest lens, level bands, dungeon checklists, map pins, tracker, upgrade sources and the final **Follow** action. The detail page can show future rewards while the arrow follows a different quest. Keep reference browsing available. No priority, pin, item goal or XP score can override a failed prerequisite.

### What each state permits

| State | What the player sees | Allowed next action |
| --- | --- | --- |
| In log | Current objective, count and source | Guide to a known unfinished objective. Preserve a real log entry even if the reference disagrees. |
| Ready | Turn in to the recorded NPC | Follow a verified hand-in point. The child stays locked until completion is confirmed. |
| Offered here | Current interaction lists this exact quest ID | Show the offer if space and other checks pass. Wait for actual acceptance before showing its objectives. |
| Likely pickup | Known checks pass, current offer unseen | Show as an optional lead. Strict guidance never sends the player on a speculative trip. A deliberate map preview can show a known giver. |
| Locked | “Needs level 33”, “Turn in Going, Going, Guano!” or another specific reason | Resolve an eligible prerequisite or choose other work. Show the unlock condition. |
| Check first | Unknown minimum, ambiguous branch, conflicting data, stale log, missing location or unverified access | Explain the uncertainty and how to check it. No automatic pickup arrow. |
| Already done or unavailable | Completed once, mutually exclusive choice, wrong character or unavailable event | Suppress from automatic recommendations. Revisit eligible repeats only with valid reset or current offer evidence. |

Availability and location are separate. The client may confirm a quest while giving no destination. Show its text and **Open log** in that case. A coordinate alone proves neither current availability nor a walkable path. Conversely, a missing quest from a failed scan proves nothing. If the only useful options are uncertain, say “No confirmed steps nearby” and offer the log, a zone preview and optional leads.

### Resolve dependencies before ranking

1. Build an immutable snapshot for one character. Include current level, faction, class, stable race token, quest log and objective lines, turn-ins, explicit completion flags, current giver offers, inventory, reputation, reset information, log capacity and map context. Record freshness and distinguish unavailable values from false. An offline alt can preview its saved state only.
2. Use quest IDs as identity. Keep the final goal ID, actionable quest ID, objective line, stage and destination separate. Live in-log and completed evidence takes priority over older references. If contradictory snapshots arrive together, wait for a coherent refresh. A missing entry after an abandon, log collapse or reload is never a turn-in.
3. Check pickup minimum and any applicable maximum separately from displayed quest level, dungeon entry level, recommended level and item equip level. Zero or missing minimum is unknown unless supported by positive evidence. Check character restrictions, reputation, required item actually carried, access flags, profession, event, reset, mutually exclusive choices and quest-log space when applicable. Wrong faction or a permanently excluded branch ends the pursuit. For a temporary future-level lock, earlier work may still be worthwhile if it independently qualifies.
4. Build incoming and outgoing links from the bundled quest index, recorded access chains and reviewed corrections. Distinguish **all required**, **any one**, **exclusive alternatives**, **suggested follow-up** and **unknown**. A story sequence or several incoming links alone cannot establish a mandatory chain. Never guess the first parent. Preserve alternative branches until live evidence or reviewed metadata resolves them. Check every parent using its own restrictions. A prerequisite that is ready still requires a turn-in.
5. Walk backward to the first actionable frontier. Detect cycles with a path-local visiting set, memoize shared ancestors once per snapshot, and preserve all goals each ancestor unlocks. Retain the existing 120-node and depth-48 traversal limits. Defer missing, cyclic, ambiguous or truncated paths. Never jump past those gaps to a downstream giver.
6. Recheck after level changes, accepts, objective changes, hand-ins, removals, reputation, bag and capacity changes, daily/weekly resets, travel, group changes, new offers and client reloads. Revalidate immediately before showing or following a step. Keep the prior step only if still valid. Invalidate a known bad arrow immediately even while the replacement plan is computing.

**Strict guidance is the default.** Full remote offer availability cannot be guaranteed. Nearby optional leads can be shown while already passing a giver. Let a player explicitly inspect them without silently mixing them into the confirmed route. Seeing an actual offer can resolve stale reference data, but a full log or a live restriction still takes precedence. Never accept, abandon, share, turn in, choose a reward or move the character automatically.

### A concrete dungeon chain to test

These examples use the shipped [quest records](../ForeverAccountBook/QuestData.lua) and [wing associations](../ForeverAccountBook/LootData.lua). Treat a reference link as a test case to verify on Forever.

| Situation | Expected behavior |
| --- | --- |
| Level 29 Horde character wants Hearts of Zeal (#1113) | Both it and its recorded predecessor Going, Going, Guano! (#1109) have a minimum of 30. Keep both pickups out of directions. Suggest reachable logged work until level 30. |
| Level 31, #1109 active in Razorfen Kraul | Show its unfinished objective and the Scarlet Monastery follow-up as **Later**. Do not guide to the next giver yet. If the objective location is unknown, use the run checklist. |
| #1109 ready | Guide toward the hand-in when there is a valid route. Completing the objective alone leaves #1113 locked. |
| #1109 turned in | Recheck the current NPC's offers. Without evidence, show #1113 as a lead. With the matching offer and space, surface it once despite four wing links. Wait for acceptance. |
| Level 31, Into the Scarlet Monastery (#1048) | Show **Needs level 33**. Its displayed level is 42. At 33, recheck all conditions. Do not infer an offer or suitability for a particular group. |
| Passing Ratchet before Razorfen Kraul | If eligible, surface Blueleaf Tubers (#1221) near 62.39, 37.64 as a nearby check. Keep A Vengeful Fate (#1102) on a future Thunder Bluff errand. Willix the Importer (#1144) lacks a mapped start, so show a checklist clue only. |

## Choose the best use of the remaining time

Build the first version around **XP earned before the budget expires**, with a separate **Reach next level** choice that minimizes estimated minutes to the next level. Include travel and any planned return to town. Give players **Stay nearby**, **Avoid elite objectives**, **Finish at a hub** and a dungeon shortlist. Keep gear, gathering and gold optional. A gear score is never a quantity of XP.

### Plan complete trips

* Reuse the current log, pins, manual queue, saved paths, gear and access goals, local candidates and selected wings. For each goal model pickup, objective groups, turn-in and possible unlocks. Mark unknown future steps as conditional. Simulated progress can inform a forecast but never mutate player state or drive the arrow.
* Cluster compatible objectives at actual points on the same map and floor. Reuse the circuit's 25-yard starting radius. Share travel to a camp once. Share objective work only when the target and credit rules support it. Two independent drops from one creature can require different work. Use fractional counts such as 9/10 versus 0/10 to estimate what remains.
* Use the current greedy ordering as a baseline. Compare it with a bounded search that keeps up to eight promising partial trips and extends each by up to six feasible next stops. Cap the result at 12 visible stops and use a short rolling horizon. Keep time, available log slots, active prerequisites, planned hand-ins, return cost, exclusions and manual order in the search state. Only shorten paths when the revised order still satisfies every constraint.
* Compare expected **realizable** XP inside a common budget. Award a projected quest reward once at its hand-in. Keep conditional or late rewards separate as **Later**. Use observed non-quest XP only when reliably separable. Avoid counting a historical run total and its included quest awards twice. Break ties by less uncertain travel, fewer detours, then stable IDs. Where evidence cannot support an XP estimate, use known progress, unlocks and distance, and label the estimate incomplete.
* Start travel estimates with the existing measured same-map model. Calibrate using recent comparable journeys by character, zone, movement mode and route type. Use known entrances, connectors, hearth or flight hints only with evidence of availability. Never assume a straight walk across a cliff, water, an instance boundary or different floors. Reserve unknown travel separately and flag it. Offer a player-confirmed link when travel data is missing.
* Keep the active objective stable while the player makes progress. Immediately repair an impossible step. Otherwise, suggest a materially better plan before switching. Start with a 10% projected gain or two minutes saved and tune via replay. Explain the change, e.g. “Finish here first · saves a second trip to Ratchet”. A player override remains authoritative among valid options.

**Synthetic 30-minute example.** One distant turn-in offers 3,000 XP and leaves too little time for another reward. Two nearby quests share a camp, take 24 minutes including both returns and offer 2,100 XP each. Prefer the 4,200 XP trip if both hand-ins are feasible. A 90-second dungeon pickup along that trip can fit a two-minute detour allowance. Its eventual reward remains outside the estimate. If the second hand-in would land at minute 32, compare again with just 2,100 XP for that route. No XP is booked before the game reports it.

### Collect dungeon quests while leveling

Use the [Dungeon board](DungeonPrep.md) shortlist to build a reverse index from quest ID to a set of wings, source and confidence. Separate pickup location, current objective, actual wing, access requirements and eventual turn-in. Distinguish a quest **associated with** a dungeon from one that actually requires entering it.

* **Prepare for later** works while solo. Compare the extra travel via a giver against continuing directly to the next stop. Include interaction time, log space and prerequisite work. Start with an adjustable two-minute extra time limit per pickup and a five-minute session cap. Never equate a short distance through a wall with a cheap detour. If the time cannot be measured, offer a manual lead at the hub. Apply the same limits to optional gathering, gated by skill, bag space and the player's preferences.
* **Before leaving town** list quests held, offers visible here, prerequisites in progress, remote errands, locks and unknowns. Simulate log space after each planned action and recheck the real capacity before every pickup. Prefer useful turn-ins if full. Never suggest dropping a quest solely to make a model fit. Flag required items stored in the bank separately from items in bags.
* **Run now** adds a single wing visit with prep, expected wait, approach, instance time, exit and return. Multiple objectives share one clear. Show missing keys, lockouts and recommended level separately from whether a pickup is valid. Use [Run companion](RunCompanion.md) inside the instance, switch to the correct floor only with reliable evidence, and group hand-ins by destination on exit. An incomplete run leaves unfinished work on the checklist.
* Compare in-instance XP/hour with **whole-trip XP/hour**. Learn from comparable complete visits to the same wing, with group-size and level bands when known. Separate interrupted runs, idle periods and unknown wings. No assumed group availability, queue time or guaranteed clear. Offer a quest loop while waiting and recalculate when the player chooses to leave.

## XP and time to level

| Display | Calculation and behavior |
| --- | --- |
| Session XP/hour | Preserve the existing elapsed-time rate. Use measured gain × 3,600 / valid elapsed seconds, including travel and normal downtime. Start after 60 seconds. Zero gained over valid time is a real zero. |
| Last 5 / 15 / 30 min | Default to 15 minutes. Keep a bounded rolling history with 10-second buckets, including empty periods. Show actual window length while warming up. A short burst of turn-ins should be visible without silently replacing the session average. |
| XP remaining and ETA | Use the coherent level, current XP and level maximum with the selected positive measured pace. Suppress ETA during inconsistent reads, at cap and when no usable rate exists. Show rested XP separately when known. |
| Quest and other gains | Count XP changes once from coherent player readings. Use attributed hand-in XP as a breakdown only when it reconciles. Assign ambiguous gains to **Other / unknown**. Never treat unexplained gains automatically as kills or multiply measured XP by rested bonuses. |
| Forecast | Show remaining minutes, known hand-in XP and separately labeled conditional rewards. Show a personal range only after enough comparable trips. Otherwise show base XP and coverage, e.g. “3 of 5 rewards known”. Never present a catalog value as a guaranteed award. |

Handle level-before-XP and XP-before-level event order. With one confirmed transition, gain equals the old level's remaining XP plus the new reading. Delay the sample while either side is stale. Mark unresolved jumps and missing caps as gaps, reset the baseline and resume. Avoid double-counting across reloads, pauses or reconnects. Preserve the inclusive session timer and label a separately paused route timer explicitly. At level 60 switch the goal to dungeon preparation, gear, reputation or gold.

## Directional graphics and map

Use the existing movable compass and pixel style. Give the 56-pixel dial a 32-direction original arrow with a dark outline, bright tip, contrast edge and stage emblem. Keep the existing line and text fallback. Preserve theme, scale and position. Offer compact, high-contrast and still modes. Arrow direction is relative to player facing. Show the cardinal direction separately.

| Situation | Visible guidance |
| --- | --- |
| Confirmed objective or hand-in | Direction, stop number, verb, title, distance and count. Blue objective, gold question mark for turn-in, purple chain link for a prerequisite. Always include text. |
| Near destination | Replace the arrow with the interaction or search cue at the measured 12-yard threshold. Resume bearing outside 18 yards to prevent flicker. Entering the radius never completes the step. |
| Missing scale, facing or position | Show approximate direction without yards if possible. Without facing, use a cardinal label. Without a trustworthy position, clear the arrow and show a zone or log action. |
| Other map, transport or instance | Guide only to a known transition on this leg. Otherwise show the zone and **Review travel**. Suppress the outdoor arrow inside. Never draw a connecting line through unknown terrain or floors. |
| Combat, manual destination or pause | Respect the current combat hide behavior. A manual destination takes over immediately. Resume only after validation and preserve the player's own map waypoint. |

World Map, minimap, tracker and Coach read the same stop IDs and revision. Show up to six numbered points per zone page, merge overlapping pins with a count, and emphasize the active one. Show only the next destination on the minimap by default when enabled. Keep the current Ctrl-click preview, Shift-click pin and right-click follow controls. Use optional, click-through map layers. Hide stale markers when a quest changes or an objective moves, even if the map was closed.

## Engineering plan

### Extend the existing addon

| Current code | Change |
| --- | --- |
| [Collector](../ForeverAccountBook/Collector.lua), [Sources](../ForeverAccountBook/Sources.lua) and [Access](../ForeverAccountBook/Access.lua) | Collect read-only signals with character, revision, time and availability. Capture valid hand-in payloads before the 250 ms scan batches events. Expire offer evidence when the dialog or giver changes. |
| [Guide](../ForeverAccountBook/Guide.lua), [Quest paths](../ForeverAccountBook/QuestPaths.lua), [Circuits](../ForeverAccountBook/Circuits.lua) | Add a shared QuestEligibility module. Currently the circuit treats “Check log” and “Check giver” as candidate outcomes. Direct Follow resolves a point without the full pickup check. Return typed decisions from one resolver. Keep display strings out of control flow. |
| [Activity](../ForeverAccountBook/Activity.lua), [Journey](../ForeverAccountBook/Journey.lua), [Focus](../ForeverAccountBook/Focus.lua) | Extend the existing XP history and coherent samples. Have the tracker, mini dashboard and Coach consume the same measured values. Preserve historical session reports. |
| [Session plan](../ForeverAccountBook/SessionPlan.lua), [Level coach](../ForeverAccountBook/LevelCoach.lua) and [Leveling path](../ForeverAccountBook/LevelRoad.lua) | Add a route solver and a single active plan. Share fractional progress with the tracker. Replace flat planning estimates gradually. Today sessions use 2 minutes per hand-in, 3 per pickup, 25 per group objective and 300 yd/min direct travel. Coach separately allows 45 minutes for a dungeon. |
| [Expeditions](../ForeverAccountBook/Expeditions.lua), [Dungeon board](../ForeverAccountBook/DungeonPrep.lua), [Dungeon maps](../ForeverAccountBook/DungeonMaps.lua) and [Readiness](../ForeverAccountBook/Readiness.lua) | Reuse the wing shortlist, existing quest links, access checks and exact NPC/floor matches. Emit prep stops and a single visit per intended run. Share quest identity across wings. |
| [Tracker](../ForeverAccountBook/QuestTracker.lua), [Navigation](../ForeverAccountBook/Navigation.lua), [Quest map](../ForeverAccountBook/QuestMap.lua), [Map layers](../ForeverAccountBook/MapPins.lua) | Publish a single plan revision. Own a compass destination only while the user follows the route. Store ownership outside coordinate copies. Subscribe to waypoint changes independently of map visibility. |

**Runtime contract.** Each decision returns character, snapshot revision, goal IDs, actual quest ID, stage, objective line, blockers, missing evidence, reason, location source, expiry and allowed actions. Keep a stable action ID across coordinate corrections. Include wing or floor where necessary. Each stop contains action IDs, position, travel and work estimates, reward provenance and dependencies. A UI command carrying an old revision must re-resolve before acting. Separate factual eligibility from travel feasibility and player preferences.

**Client capability checks.** Use the generated Forever [quest log definitions](https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_APIDocumentationGenerated/QuestLogDocumentation.lua) and [giver interface definitions](https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_APIDocumentationGenerated/GossipInfoDocumentation.lua) as candidates for live verification. Test the second return of `C_QuestLog.GetNumQuestLogEntries` against `GetMaxNumQuestsCanAccept` and the visible log including headers and special quests before showing a free-slot count. Check quest IDs in `C_GossipInfo.GetAvailableQuests` and actual quest detail events during the interaction. Check `QUEST_TURNED_IN` XP, completion and waypoint payloads on the installed build. Guard missing, restricted and inconsistent responses. Never assume a universal slot limit, query another character through live APIs or treat an absent offer list as proof of a lock.

**Performance and storage.** Keep the planner out of the 0.15-second compass paint loop. Cache candidate lookups by quest ID, wing and map without forcing a full decode at login. Recompute only affected goals. Use short deferred work slices with a proposed 2 ms budget and cancellation on revision changes. Profile on the real client before setting a final threshold. Keep a validated greedy fallback if the search runs out of time. No background polling when hidden and inactive. Save per-character preferences, bounded local observations and a compact resume checkpoint. Rebuild eligibility and coordinates after login. Preserve existing SavedVariables, reset only the new history on request and keep the addon independent of external services.

### Data quality before coverage claims

The v3.4.1 [quest index](QuestData.md) contains 6,863 records. A local count found 755 with a zero minimum level, 132 with several incoming links, 5,538 with positive base XP and 1,478 with at least one positioned objective. Only 1,333 have positive XP plus a start, a finish and at least one positioned objective. Even those can have unmapped steps. Live waypoints, log progress and the separate floor guide can improve coverage.

Across 34 non-raid wings, the [loot atlas](../ForeverAccountBook/LootData.lua) has 560 quest associations for 435 distinct IDs. Of those IDs, 82 appear in multiple wings and 45 lack the dungeon type. Only 22 have a positioned objective in the quest index. Seventeen association rows disagree with the reference minimum and three lack a minimum. For example, #2842 lists 20 in the atlas and 25 in the quest index. Flag the discrepancy and withhold automated pickup guidance until resolved.

Create an offline audit in CI that reports missing endpoints, partial objectives, absent or zero minimums, conflicting gates, alternative parents, loops, orphan links, faction mismatches and duplicated cross-wing quests. Compare against a reviewed baseline. Reject newly introduced broken links and unsafe gate changes. Require build, source, verification date, affected IDs and redistribution basis for overrides. Start with both factions' early hubs and the level 25–40 Razorfen and Scarlet routes. Report coverage by zone, faction and level band. Keep uncertain records visible for research.

## Delivery and acceptance

Each milestone is a proposed pull request with an independently testable outcome. Ship the safety checks first. Keep assisted routing opt-in through beta.

| Order | Scope | Evidence to pass |
| --- | --- | --- |
| 1 | Data audit, typed dependencies and live state | Level boundary, missing minimum, ALL/ANY/exclusive, cycles, missing parents, wrong class/faction/race, reputation, event, daily reset, missing starter item, full log, conflicting sources and abandoned quest fixtures. Zero blocked or uncertain pickups promoted to confirmed guidance across all entry points. |
| 2 | Shared progress and pace | Exact deterministic XP totals for both level-up event orders, simultaneous gains, rapid hand-ins, idle time, reset, reload, level cap and alt switch. One valid 2,500 XP gain in 10 minutes must show 15,000 XP/hour. With 7,500 remaining, ETA is 30 minutes. |
| 3 | Route solver and saved session | Replay identical inputs against 3.4.1 and a small exhaustive reference solver. Include overlapping camps, deadline, travel uncertainty and pin conflicts. No broken order, over-budget plan, duplicate reward or estimate credited early. Report XP by deadline, travel, missed hand-ins, reroutes and compute time. |
| 4 | Dungeon errands and visit handoff | Test #1109 to #1113, #1048, #1221, ambiguous wing, full log, queue wait, key in bank, group departure and partial clear. Each wing visit is costed once, each hand-in credited once. Solo prep never schedules a run. |
| 5 | Tracker, compass and map polish | Replay facing wraparound, arrival jitter, waypoint updates with overlays off, manual overrides, different maps, zoning, combat and old button clicks. Check 8 palettes, 5 locales, compact mode, large text and other trackers. Verify the new texture is in the clean ZIP. |
| 6 | Live beta and release decision | Test a fresh character and a returning player, both factions, a real level-up and a real linked dungeon trip. Inspect giver offers before and after a turn-in. Compare actual XP, log space and pins with the UI. Record unsupported calls, screenshots with private details hidden, frame timings and remaining gaps. |

Extend the current guide, chain, circuit, session, activity, journey, coach, dungeon, tracker and map tests. Add deterministic event replays and previous-save migration tests. Register new Lua modules in the manifest, allowlist required textures and files in [packaging](../tools/package.py), and add clean-install cases to [release tests](../tools/release.py). Run the complete suite, level matrix, package extraction and in-game diagnostics. Update view-count assertions for any genuinely new views. Keep the [release checklist](Release.md) and [publishing workflow](Publishing.md).

### Follow-up features once the route is reliable

* **Leave town checklist** groups relevant trainer visits, repairs, bag space, quest items and hand-ins. Show useful class spells only with verified trainer information.
* **Recover a stalled route** offers another known area, a different active objective or a temporary skip when progress stalls. Ask before changing a valid destination and remember explicit “not offered” feedback.
* **Quest with friends** adds opt-in matching of shared quest IDs and current stages through the existing group protocol. Each client checks its own requirements. Unsupported or silent players remain unknown.
* **Learn from my trips** compares equivalent, completed routes and shows where measured minutes differed from the plan. Keep different game builds and solo/group histories separate. Let the player discard a distorted run.



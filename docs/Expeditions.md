# Dungeon prep and Run review

## Prepare for a visit

Open **Dungeon prep → Choose**. Select an instance to see its checklist, or right-click to open the loot atlas. Choose lists all 34 dungeon wings and three raids in the [local atlas](Atlas.md). It favors a matching instance, suggested level range, nearby zone, linked quests in your log and gear picks. Entrances in an opposing capital are marked. A suggested level range cannot establish entry eligibility.

**Before going** brings together the recorded access checks, lockouts, bag space, lowest durability and equipment plan. Click a row to inspect the underlying records. When a quest has a known earlier step, the checklist links to one such lead. The **Approach** row can set a direction on the current character. Map points identify an approach or one possible entrance. Several Blackrock Mountain routes share a point.

The **Party check** shows observed size against the atlas group size and counts assigned tanks, healers and damage dealers. Offline members and unconfirmed assignments are listed separately. In a small group, confirm roles and levels before travel. Your planned role can differ from your current group assignment. This screen reads the active character's party only, stores no roster and sends no group messages.

### Bring the right quests

**Quests** combines atlas associations with access steps and observed quest records whose instance zone matches the chosen dungeon. The **Zone match** label identifies these additional leads. A quest can cover several wings or include a follow-up outside the instance. The [quest guide](Guide.md) supplies class, race, faction, prerequisite and branch checks. A missing quest log or completion scan limits what can be confirmed.

- Click to inspect the quest and its current objectives.
- Right-click to review known earlier and later stages.
- Shift-click a linked prerequisite row to inspect the earliest unresolved step the guide can identify. Branches and other conditions can still apply.

For example, a Horde character planning Gnomeregan can inspect **Rig Wars**, **Chief Engineer Scooty** and **Gnomer-gooooone!** as linked stages. The Alliance checklist uses its own quest records. If identical titles have different IDs, the quest rows show the IDs.

### Choose bosses and gear

**Boss loot** groups your selected gear plan, current specialization targets, tracked items, favorites and [scored comparisons](Upgrades.md) by drop source. Choose and Before going count unique picks absent from recorded bags, bank and equipment. This count may include unscored targets or items for a later level. Boss loot also shows owned matches where relevant. One item can have more than one atlas source. Click a boss for all its listed drops. Click a scored item to compare it with current gear, or right-click an item to track it.

## Review a run

**Recent** selects an observed visit for this character, including an active one when present. The [journey recorder](../ForeverAccountBook/Journey.lua) keeps up to 60 saved visits. Entries can be fragments due to leaving, returning, logging out or reloading. The list cannot establish lockout status or prove a full clear.

| View | How to read it |
| --- | --- |
| Summary | Encounter times run from entry. Adjacent splits include travel, trash and breaks. Only successful encounter reports are available. Click a matched encounter for its drops. |
| Loot | Repeated personal encounter events are grouped by item ID. Ordinary bag pickups, quantities and party drops can be missing. The recorder caps the event list at 60 per visit. Atlas sources are possibilities. |
| Compare | The selected value minus the median from earlier timed visits. Exact recorded boss-name sets are preferred. A mixed-coverage baseline is labeled. Each metric shows how many observations actually contributed. |

The summary links to current turn-ins and preparation for a return trip. Quest status, ownership, gear comparisons and target lists reflect the latest character scans. Historical equipment and quest snapshots are unavailable.

A shared instance name such as Scarlet Monastery needs an encounter match to identify a particular wing. Ambiguous visits show the recorded events and allow manual route selection. They stay out of wing comparisons. For a matching visit, a negative elapsed-time difference means the observed milestone happened sooner. It can also mean a different route or fewer stops. Rates require at least 60 seconds. Wallet and Real changes include unrelated transactions and spending. Missing observations stay unknown when the stored visit lacks that metric.

## Data and verification

The feature runs locally using the [atlas](Atlas.md), [quest records](QuestData.md), gear planner, access checks and existing journey events. Opening a view does not request a new scan. Waypoints and item goals require a player click. Instance and encounter names use the English atlas, so other client languages may have fewer automatic matches.

The Lua 5.1 fixtures in `tests/test_expeditions.py` cover every atlas entry, a simulated level 30 party, unavailable role data, quest chains, character isolation, directions, plan and specialization handling, grouped loot, active visits, missing events and historical comparison math. Live event coverage and approach coordinates still require in-game verification.

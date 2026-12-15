# Release checklist

## Before each release

- [ ] Follow the [publishing guide](Publishing.md) to prepare a new version. Leave the existing 3.0.0 submission (file 10292598) in place. Do not tag or upload it again.
- [ ] Check the [distribution review](DistributionReview.md), notes and CI results for the exact candidate. Test a clean install and an upgrade in the Forever client. Record the client build, results and any skipped checks.
- [ ] After merge, tag the reviewed commit. Verify the tag run's ZIP, SHA-256 and notes before approving publication.
- [ ] Match the receipt to the approved ZIP and CurseForge file ID. Verify GitHub release assets and check CurseForge moderation separately. For an uncertain upload, follow the recovery steps in the publishing guide.

## 3.4 appearance and group checks

- [ ] Check the login card on a fresh character and a returning alt. Verify Sunspire on fresh settings, preservation of a saved theme, no replay on zoning or UI reload, immediate dismissal in combat and a working opt-out.
- [ ] Compare pixel and live portraits. Verify dashboard, equipment and group windows under all theme options, small screens and high contrast. Confirm saved characters use their own images.

- [ ] Type `/fabook party` in town and try the journal with sync off. In a party, start with the current group, enter a dungeon and link the visit deliberately. Repeat with a raid. Verify `/fabook members` opens the former group roster.
- [ ] Use two or more real clients to exercise discovery, observing, hosted rolls, guest trivia, private ballots, custom Bingo, reconnects and transfer. Confirm behavior with disabled discovery, a different version, a non-English game client and unsupported chat channels.
- [ ] Review the pull recap in a dungeon and a raid. Check encounter timestamps, changes after combat, font metrics, privacy defaults and interactions with other addons.

## Build 71427 checks

- [ ] Launch on Forever 1.60.1. Verify the build shown by Settings → Checks against the client and inspect FrameXML.log for duplicate binding headers on a fresh login.
- [ ] Compare a raid reward and an uncached caster weapon against the game tooltip. Reopen after item data loads. Check Draconic Infused Emblem with one copy equipped.
- [ ] Verify the Silithus chain and the Cenarion Circle quest list. Check the three active text quests and the absence of quest 8319.

## 3.1 client checks

See the [live test record](LiveCheck.md) for the checks run during the beta. Keep untested scenarios open for follow-up.

- [ ] Verify **3.1.1** in the client and run `/fabook check` outside combat. Test an upgrade from 3.0 and a fresh character. Both map surfaces should remain at the player's previous settings and the new quest layer should start off.
- [ ] With an existing Blizzard user pin and AccountBook destination, Ctrl-click an active quest. Confirm the zone, objective, scale and marker while zooming, panning, maximizing and restoring the map. Check that the marker passes clicks through. Compare the position with the quest log and a known landmark.
- [ ] Test an earlier prerequisite, a live waypoint, an objective changing, completion, abandonment, a turn-in and a zone-only hint. Check that closing or changing maps clears the gold marker and later events do not reopen the map.
- [ ] Exercise Quest details, tracker, Activity map, Zone map, Quest circuit and Trails. Try multiple UI scales, overlapping points, phased art and unavailable tiles.
- [ ] Enable quest pins, change World/Mini/Both/Off, rotate the minimap, enter combat, zone into an instance, leave, reload and switch characters. Confirm no protected-action warnings, stale markers or changed manual pins.
- [ ] Run the [Coach smoke test](Coach.md#in-game-checks) with a leveling character and a level 60 alt. Check map filters, the mini display and solo/group behavior.
- [ ] Confirm 473 diagnostic views across 126 pages. Test **Quest session** in each goal, change the time budget and undo a stop edit. Test the tracker with a zone folded and inspect a clustered native pin.
- [ ] Inspect a **Gather routes** skill-up and level 300 loop. Save it as a trail, undo and confirm other trails are intact. Measure a full trial with travel and idle time, compare Wallet and Materials, then check an expired quote. Inspect craft and alternate character filters.
- [ ] Test a dungeon entrance, known quest-to-boss floor, indoor transition and all four additional personal location kinds. Verify spell names, prices and destinations against the actual Forever client.
- [ ] Record observed results and any missing Forever APIs in [LiveCheck](LiveCheck.md) for each candidate. See the [map guide](QuestMap.md).

## 3.0.0

This release adds **Hub** and an unread count at the top of the sidebar. There are 116 pages with 433 page and filter combinations. The saved variable remains ForeverAccountBookDB. New fields on individual characters are optional. The ZIP contains one ForeverAccountBook folder with 84 Lua modules, the manifest, bindings and icon.

| In game | Shortcut | Try this |
| --- | --- | --- |
| [Activity map](ActivityMap.md) | `/fabook hub` | Filter to Gear rewards. Click for directions, right-click for details or Shift-click to add a trail stop. |
| [Upgrade details](GearReasons.md) | `/fabook why` | Select an item and see which stats raise or lower its score. Check the profile and the item it replaces. |
| [Shopping list](Shopping.md) | `/fabook shop` | Review missing supplies and recent prices. Enter `2447 10` for ten extra units or `2447 0` to remove the extra request. |
| [Run companion](RunCompanion.md) | `/fabook companion` | Review recorded kills, linked quests and personal drops. Select a wing on Dungeon board to preview it. |
| [Inbox](Inbox.md) | `/fabook notices` | Click a notice to visit a related page. Choose **More** for a short pause or **Options** for quiet hours. |
| [My home](HomeLayouts.md) | `/fabook home` | Use **Layout** for Personal, Leveling, Dungeons or Economy. Try Wide for longer card text. |

### Client checks before publication

- [ ] Load a previous save. Verify the Personal layout, edit another layout, select Wide, then confirm the changes after a relog. Check a second character separately.
- [ ] Run `/fabook check` out of combat. Inspect `/faberrors` and check the new pages at the intended scale and font size.
- [ ] On Activity map, confirm pin placement with real map art and compare coordinates outdoors. Test an earlier quest step, two overlapping locations, a trail addition and a second zone.
- [ ] Check equipped and owned items with the native tooltip, then switch talent groups. Confirm the displayed profile, weights, hand or ring slot and score changes.
- [ ] Compare a shopping shortage before and after a fresh bank scan. Confirm quantity, missing prices, manual extras and the budget against recorded stock.
- [ ] Preview a wing, then enter an instance with the optional display enabled. Verify combat hiding and recovery, encounter timestamps, observed loot and exit behavior.
- [ ] Check one inbox category, temporary silence, overnight quiet hours, unread counts, account mutes and persistence after a reload.

## 2.9.0

The dashboard has 111 pages with 413 page and filter combinations. The new tools are in **Track**. Use **Related tools** under the navigation list to jump to earlier views.

- [Next up](NextUp.md) ranks activities by goal, time and character state. Players can pin or snooze activity types. Quick plan shares the time and group settings.
- [Dungeon board](DungeonPrep.md) compares atlas locations, connects a shortlist to leveling goals and provides a pre-run checklist. Each wing is evaluated once per board render.
- [Leveling path](LevelRoad.md) shows level ranges, logged quests, estimated improvements and recent goal evidence. Level 60 has its own endgame view.
- [Farm analysis](FarmReview.md) compares eligible trials within a selected period. Fresh trials can supply XP when both endpoint samples support it.
- [Bag atlas](BagAtlas.md) displays container slots and character-specific watch lists. Layouts are recorded with successful scans. Earlier saves retain their recorded positions.

### In-game checks for 2.9

- [ ] Check the addon version and run `/fabook check` outside combat. Review `/faberrors`, then repeat after a UI reload.
- [ ] Try the Journal shortcut, change the goal and budget, snooze and restore a card. Confirm gear comparisons change after an equipment or talent change.
- [ ] Compare two matching-level dungeons, shortlist one, inspect the checklist, and confirm the appropriate entry appears in the leveling goals. Verify lockouts, access and the specific wing in game.
- [ ] Check the current range after a level change and inspect the endgame view on a level 60 character.
- [ ] Time a fresh farming trial of at least five minutes. Compare the wallet, material and XP changes. Check an old trial without XP.
- [ ] Inspect full and sparse bags, open the personal bank and compare slot positions. Check an alt with a missing or stale bank scan. Confirm watched items after relogging.

## 2.8.0

Open **Track** in the dashboard. The five new pages bring the total to 106 pages with 393 page and filter combinations.

- [Quest paths](QuestPaths.md) links quest and attunement steps with potential gear gains, the saved log and up to 24 saved targets. The selected step opens on its own page.
- [Trails](Trails.md) lets players record and edit named routes within a zone. Each character can opt into trail markers and add a progress tile to the field bar.
- [Run splits](Splits.md) compares the elapsed time to observed boss kills in matching order. The optional timer opens on click and hides in combat.
- [Enhancements](Enhancements.md) reviews all 17 equipment positions and builds a shopping list for worn gear or a draft.
- [Gold ledger](Cashflow.md) charts observed changes to one character’s wallet. Players can pause recording, set a reserve or clear their history.

### Client checks for Track

- [ ] Run `/fabook check` outside combat and review `/faberrors`. Inspect all five pages with standard and large text, then verify Quick jump and Back.
- [ ] Compare a live quest with its path, turn it in and verify that the log state changes. Recheck a saved quest after switching characters.
- [ ] Add seven stops, advance across the page boundary and check both native marker surfaces. Set an unrelated destination and verify Next preserves it.
- [ ] Compare two dungeon visits with the same early bosses, change the reference and verify timer behavior during combat, exit and reload.
- [ ] Check an enchanted piece and a missing item link, swap talent groups and verify the planned shopping list.
- [ ] Make an ordinary vendor purchase and compare the wallet difference, day bar and context label. Verify recording pause and relog behavior.

## 2.7.0

- [Quick jump and Slot board](Field.md) add keyboard navigation, character shortcuts, equipment watches and per-position recommendations. The dashboard has 101 pages and 373 page and filter combinations.
- [Reward choices](RewardChoices.md) compares observed quest offers and keeps guaranteed rewards separate. The optional turn-in panel starts hidden.
- [Calendar](Deadlines.md) brings together observed profession cooldowns, manual timers and time-sensitive account records. Manual timers support optional reminders and a Field bar readout.
- [Bag review](BagReview.md) checks for stack consolidation, eligible vendor estimates and protected items. Use the item menu to mark something to keep.
- The release includes Bindings.xml with three optional actions. Existing controls and SavedVariables stay in place. [Client checks](Field.md#client-checks) remain necessary before publishing.

## 2.6.0

- [Kit](Kit.md) adds seven pages and 28 views for a total of 97 pages and 357 page and filter combinations. The field bar and native map overlays start hidden for each character.
- [Map layers](MapPins.md) provides six optional marker sources. [Loadout lab](Loadouts.md) simulates a full set and supports saved presets. [Skill route](SkillRoute.md) calculates a profession shopping list from learned recipes.
- The Upgrade inbox uses observed items and supports build-specific dismissals. Owned gear recommendations check exposed unique-equipped category limits and reconsider the other ring or trinket slot.
- Wealth separates recorded gold and Reals from trade goods estimates. Milestones records local personal bests. No account conversion is required.
- Run the [in-client checklist](Kit.md#client-checks) before publishing. Offline tests use synthetic characters and frame stubs.

## 2.5.0

- [Focus](Focus.md) adds seven pages and 28 views. The book now has 90 pages and 329 page and filter combinations.
- Plan around available time, use a pausable timer and compare two gear choices by slot. Review farming trials, costs and observed materials.
- [Quest circuit](Circuits.md) connects numbered stops on the in-game map. [Dungeon hunts](Hunts.md) links target items and personal encounter history. [Alt supplies](Transfers.md) accounts for competing reservations, binding evidence and scan age.
- The local data collector now records an exposed bound flag. Unknown values remain unknown. Existing saves stay in place. **Check** is now beside **Scan current**.
- Verify the [in-client checklist](Focus.md#client-verification) before publishing.

## 2.4.0

- [Home and Explore](Explore.md) add ten pages, bringing the dashboard to 83 pages and 301 filter combinations. Existing start preferences remain in effect until you choose a personal start page.
- Compare two characters, project gear by slot and level, inspect quest counts and link private notes to items, quests, dungeons and positions.
- [Dungeon maps](DungeonMaps.md) cover 37 approaches. The client supplies the artwork. Classic floor and boss references are labeled separately from native positions and personal markers.
- [Boss journal and loot history](Encounters.md) record available visit events. Older loot receipts retain their uncertainty.
- [Training costs and recipe study](Training.md) account for other material reservations, observed supply and individual budgets.
- Update with WoW closed. Keep the existing SavedVariables. Complete the [in-game checks](Explore.md#client-verification) before publishing.

## 2.3.0

- Added **Play** with 12 pages. The [walkthrough](Play.md) covers the Game plan cards, agenda, reusable packing lists, visual inventory browser, session comparisons and dungeon rankings.
- Added [Upgrade trips](Itinerary.md), [Supply plan and Craft routes](Supplies.md), and [Faction goals and guides](Reputation.md). The planners use the selected character's observations and explain uncertain inputs.
- Added group size ranges and entry levels to newly recorded dungeon visits. Older visits stay available. Current-session gold and Reals changes begin at their first observed balances.
- The add-on still uses the existing account SavedVariables. Close the game before extracting the updated folder to load all six new Lua modules.
- The offline checks cover 261 page and filter combinations. Complete the [in-client verification](Play.md#client-verification) before publication.

## 2.2.0

- Added [Tools](Tools.md) with 12 pages, global search, a guided introduction, four themes and an optional quest display. The dashboard check now covers 213 page and filter combinations.
- Added an account overview with character-specific turn-ins, daily and weekly evidence, XP charts and session history. Fixed an XP counting error when the game resets XP before publishing the new level.
- Added [dungeon preparation and visit comparisons](Expeditions.md), [price observations and crafting estimates](Market.md) and [manual gathering locations and profession paths](Fieldwork.md).
- Six new Lua modules load from the TOC. Close the game before extracting. Keep the existing account SavedVariables. New histories start from observations made with this version.
- Test locally or share the single-folder archive. Complete the [live checks](Tools.md#client-checks-before-public-release) before publication.

## 2.1.0

- Added **Guide** with 12 pages, including a quest library, gear reward comparisons, access chains, a route builder, an interactive zone map and a movable compass.
- The [quest snapshot](QuestData.md) contains 6,864 records. Availability, access checks and marker coverage vary by quest. Live quest data takes precedence for active objectives and waypoints.
- Choose from 32 [farming activities](Farming.md). Compare measured net wallet changes, inspect bag changes separately and exclude distorted trials.
- [Social tools](Social.md) include friends, groups, local favorites, opt-in recent teammates and native Group Finder access. Search, messaging and group actions stay in the game controls.
- Added seven Lua modules to the TOC. Existing data uses the same account SavedVariables. Close the client for the update and only extract the add-on folder.
- The offline suite exercises 165 interface combinations. See the [live smoke test](Guide.md) before publishing. The archive is for local testing and friend distribution.

## 2.0.0

- Find upgrades now opens a slot finder with source filters, ranking, equipped comparisons and a shortlist. Use **Gear** to see every matching candidate. **Enchants** reviews the current piece in the selected slot.
- The [equipment catalog](Catalog.md) has 9,931 item IDs and 116 enhancement options. The [source guide](Sources.md) covers local observations. Check the live tooltip and verify each unlock before spending.
- Added character-specific scoring preferences, an optional equipment plan that follows active talents, and custom stat weights. The equipment view links directly to slot comparisons.
- The **More** menu includes next steps, recorded storage, favorites, reminders, Reals shopping, a dungeon guide and a run journal. The companion uses game events. A reload can split a visit. Unobserved kills and loot can be absent.
- The local interface check covers 117 page and filter combinations. The test suite also exercises a fresh first login, returning with an alt, and an independent account.
- Extract the new folder with the game closed. Six new Lua modules are listed in the TOC. Existing account records remain in the game's SavedVariables. Share just the ZIP.

### In-game checks for this build

1. From a fresh account, open the journal. Record a bank visit, log in to an alt and verify the original record under Characters.
2. Outside combat run `/fabook check`, inspect the result and use `/faberrors` to review any failures. Confirm the version is 2.0.0.
3. Compare known gear and an equipped enchant with the in-game tooltip. Check the selected build after committing talents and after changing groups.
4. Open the auction house, inspect a search result and verify its age and buyout. Check a quest reward, one vendor and a known recipe independently.
5. Visit a dungeon, inspect the tracker during and after combat and compare a completed visit with Run history. Confirm the settings persist through a normal logout.

## 1.1.1

- Active talent group, three committed point totals and automatic upgrade profile selection. Saved gear plans remain available independently.
- Centered tooltips on wide rows. Off-hand suggestions account for an equipped two-handed item.
- New regression coverage for active group switching, leveling, pending points, resets, ties and a saved plan differing from the active tree.

## 1.1.0

- Added level-aware comparisons for stored gear, dungeon drops, upcoming levels and the selected endgame plan. See [comparison rules](Upgrades.md).
- Farm routes opens Nearby for leveling characters. Boss lists and drop rows indicate items worth comparing. Keyring space is excluded from general bag capacity.
- **Check** renders 69 screen and filter combinations outside combat. It does not perform row actions, buy items or equip anything. **Settings → Checks** shows recorded exceptions, data timestamps, the upgrade module and model status. Error records are bounded and cleared on reload. The game still handles unhandled errors.
- This version adds a Lua file. If the upgrade module shows as missing after a UI reload, restart the game. Existing SavedVariables and plans are retained.
- Offline checks cover all 72 profile stages, error isolation, combat, class and level filters, paired slots, tracking and routing. Live bank, mail, auctions, other characters, other locales and long sessions need separate verification.

## 1.0.0

This local build adds Planner to the 12-page account journal. It uses the existing schema-1 SavedVariables file with optional additions per character. There is no database reset. With the game closed, update the runtime folder in place. The beta ZIP remains available for rollback.

- Equipment paper doll, native live model and offline character gear, cached item comparisons and editable plans.
- 36 builds across nine classes and 27 talent trees. Both pre-raid and Phase 1 stages include per-slot targets and alternate equipment where available.
- A searchable atlas of 34 dungeon wings and three raids, with 1,997 item-source pairs. The final three Barrow Deeps encounters have unknown loot.
- Farm routes, client-supplied quest lines and key chains, selected faction rewards and a raid checklist.
- Craft planning, reagent totals, mail, auctions, available storage and economic observations.
- Five interface languages, automatic locale selection and timing instrumentation. Some details are in English.
- Target client WoW Forever 1.60.1, interface 16001.

The [consumable overview](https://www.wowhead.com/forever/guide/consumables-elixirs-stacking-overview-guide) informs the supplies page. Starting quantities are adjustable suggestions. Check group assignments, trade restrictions and current item effects before spending currency.

### Offline coverage

The Lua 5.1 tests exercise the collector, both factions' access logic, history retention, goal counts, and navigation across all tabs with a simulated client. These checks cover unknown data, repeated updates, combat, an unavailable bank, distinct alts and achievement of targets. They also verify both equipment phases, paired slots, the atlas, character isolation, alternate selection, economy events, profession plans and locale switching. They cannot verify live textures, client event order, or every API's availability.

### In-game acceptance before publication

- [ ] On a fresh install, enable the add-on on the Forever character screen. Check the minimap icon and `/accountbook` on the first login. Inspect for Lua errors.
- [ ] Inspect the Journal on standard and high-DPI displays. Check text, tooltip placement, scaling, dragging, reset, mouse wheel, Escape and the minimap launcher.
- [ ] Compare bag counts with the game. Open the bank, move an item, close the bank and confirm the cached entry remains. Check gear tooltips and item counts with an empty and a full bag.
- [ ] Verify gold, Reals and related spending against the currency display. Test unknown data on a new character.
- [ ] Log in on a second character. Search across bags and banks and check isolation of goals and history after `/reload`. Test both factions and two characters with similar names.
- [ ] Review active objectives, turn-ins, the Onyxia steps, banked keys, completed quest IDs, profession ranks, faction bars, stats and active raid lockouts.
- [ ] Check history after leveling, swapping gear, logging out in combat and returning the next calendar day. Test coexistence with other bag or minimap add-ons.
- [ ] Inspect the player model in different forms and races, switch to an offline alt and back, and compare equipped tooltips and cached stat changes against actual values.
- [ ] Validate several class plans, faction-specific sources, pair matching, custom-set alternates and both phases against current tooltips.
- [ ] Check the bank, mail, auction, guild tabs and profession windows. Compare a known recipe and shopping list to actual quantities. Confirm that unavailable tabs preserve previous readings.
- [ ] Verify client language selection, longer translated controls, the profiler and scrolling through the full atlas with a populated account.
- [ ] Capture actual game screenshots for the listing, omitting sensitive chat and account information.

### Submission

Use the [publishing guide](Publishing.md) for new versions of [CurseForge project 1873703](https://authors.curseforge.com/#/projects/1873703/files). Keep the [listing copy](CurseForge.md) and screenshots current. Avoid duplicate manual uploads.

Check [CurseForge's submission guide](https://support.curseforge.com/support/solutions/articles/9000199552), [file processor requirements](https://support.curseforge.com/support/solutions/articles/9000210425-curseforge-file-processor-errors-per-game), and [Blizzard's UI Add-On Development Policy](https://us.forums.blizzard.com/en/wow/t/ui-add-on-development-policy/24534) before publication.

### Data references

- [Blizzard's Forever raid and attunement overview](https://news.blizzard.com/en-us/article/24303009/world-of-warcraft-forever-raid-overviewlocations-raid-sizes-and-attunement) and [Kovarel's access guide](https://kovarel.com/wow-forever/guides/attunements). Additional quest and key references live in `Access.lua`.
- [Forever bank API](https://wowaddons.gg/forever-api/C_Bank) and [quest API](https://wowaddons.gg/forever-api/C_QuestLog).
- [Tarnished Undermine Real currency](https://www.wowhead.com/forever/currency=3469/tarnished-undermine-real) and [token item](https://www.wowhead.com/forever/item=226404/tarnished-undermine-real).

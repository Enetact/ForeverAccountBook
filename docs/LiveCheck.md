# In-game test record

## 3.5.0 UI verification

WoW Forever 1.60.1.71427, interface 16001, loaded the 3.5.0 package by UI reload. Settings showed 473 of 473 page views and zero caught errors. A beta check exposed a missing level separator and a hidden trail when the indoor minimap and zone disagreed. On the corrected build, Analyze quests and To 60 showed readable level ranges. The minimap showed a gold trail and edge arrow indoors while the compass showed the saved quest title and distance.

Resuming the paused trip changed the trail to the first objective. The tracker and compass agreed on the item and remaining count. Pausing restored the previous quest, and disabling the floating compass left the map trail visible. The walkthrough and world map preview were also checked on the preceding beta.

The character stayed at an inn. Walking the route, accepting or handing in quests, entering combat and live group play were outside this interactive check. Automated tests cover movement, arrival, zoom, restrictions, changing objectives and simulated groups.

## 3.4.1 UI verification

The 3.4.1-beta.5 upgrade ran on WoW Forever 1.60.1.71427, interface 16001. After a UI reload, the addon rendered 473 of 473 page views and recorded zero caught errors. Manual checks covered the two bag layouts, Tools, Quick jump, shopping comparisons, the gallery above shopping cards, switching icon styles, the login card preview and the equipment score breakdown for an active Discipline priest. The client retained the saved palette and landscape.

Clean installs and multiplayer scenarios used simulated clients. A fresh client launch, bank and auction visits, live groups and combat were outside this pass.

## 3.3.0 verification scope

No live Forever client or raid was available for this release. The maintainer requested an automated release. The [Raid Night guide](RaidNight.md) records the remaining client checks. In particular, no real subgroup, saved-instance response, map artwork, combat transition, performance or UI placement has been verified for 3.3.0.

The offline tests use the actual addon manifest with Lua 5.1 and simulated frames. They exercise 17 raid pages, 10-, 20- and 40-player rosters, restricted data, encounter receipts, reconnects, lockout changes, shopping, archived nights, bingo, character separation and private notes. The pre-existing dashboard matrix covers 473 views across 72 profiles. Each clean-install rehearsal reads the extracted files, including the four raid test modules.

## 3.2.0 verification scope

The 3.2 beta passed the simulated 473-view interface check and the level, faction and profile matrix. The beta was installed locally and its files were verified against its archive. A fresh launch, a live upgrade and the [Coach in-game checks](Coach.md#in-game-checks) remain unverified for 3.2. Earlier client results below apply only to the versions named.

## December 15, 2026 compatibility review

The active US Forever build and local ARM64 executable both report 1.60.1.71427. The [extracted UI comparison](https://github.com/Gethe/wow-ui-source/compare/733304ddcbc8d5253be566457fd2e95f59985d76...28a0b3411eda620d36866662e04400b8d27cdd2f) changed only version.txt. Two earlier FrameXML warnings referred to repeated AccountBook binding headers. The 3.1.1 manifest retains interface 16001. Tests exercise the binding XML, build display and item cache in simulation. An interface reload confirmed 3.1.1 in the active game session. A fresh client launch remains untested.

## 3.1.1 and 3.1.2 local betas on December 15, 2026

The level 31 Priest remained stationary outside combat. The game reported build 1.60.1.71427 and interface 16001. The interface check rendered 441 of 441 views with zero caught errors on 3.1.1 and both betas.

- **3.1.1 baseline** — Blizzard's talent screen showed Discipline 22/0/0. A separate Shadow plan appeared as the enchant specialization. Some occupied slots read “Missing”, a small gain appeared as +0.0 and the head comparison repeated Nature Resistance. Quest details had two Steps controls. The Felwood gathering preview placed six numbered stops on the World Map.
- **3.1.2-beta.1 equipment** — Journal and Enchants showed Discipline. Equipment kept the Shadow plan separate. The 3D model, rings, trinkets and ranged label rendered correctly. The head comparison showed +10 Nature Resistance once. Truefaith Gloves showed +0.04 in Worn, Slot finder and Comparison, with 14.36 equipped and 14.40 proposed.
- **3.1.2-beta.1 quests and gathering** — Washte Pawne opened on Overview and Steps opened its walkthrough. The tracker showed 32 quests over eight pages. Its Map button hid the tracker and displayed a gold marker at 44.9, 59.1 in The Barrens. Closing the map restored page one. Page two showed live objective counts. The tracker cleared chat and the player frame and was turned off again. Zygor's guide and arrow remained visible. Herbalism 174/225 showed Arathi as a level 34 preview and Hillsbrad as an earlier option with uncertain skill gains. All five Arathi stops matched the preview on the Blizzard map. Gold farms showed Skinning 150+ and separate fishing routes.
- **3.1.2-beta.2** — Slot finder showed “Check access” for Everglowing Robe and “Min 15” for Grayson's Torch. The off-hand comparison identified the equipped two-handed staff and prompted a paired comparison. Open quest guide led to The Coastal Menace and its three reward choices. Diagnostics showed 17 equipment records, 32 active quests, 13 reputations and five professions. Both betas reported zero distinct issues via `/faberrors` after manual checks.

The tests used interface reloads. The two earlier FrameXML binding warnings did not recur during the checks. Bank data came from an earlier visit. Combat, talent changes, switching characters, vendor and auction transactions, quest completion, actual gathering yields and gold per hour were outside the live pass.

## 3.1 beta on December 14, 2026

WoW Forever 1.60.1.71346 on Windows ARM64. The live checks used a stationary character outside combat with 34 quests in the log. No screenshots, account identifiers or saved data are included.

- **Beta 2 baseline** — Check rendered 441 of 441 views. After visiting Hub, opening a gathering map, paging the tracker and switching to zone groups, `/faberrors` reported zero distinct issues. The tracker covered the player frame and some chat. The turn-in highlight was hidden under a native quest icon. Opening Arathi from a gathering circuit showed the zone without the five markers.
- **Beta 3** — After an interface reload, the tracker cleared the player portrait and chat. The quest log showed separate badges for turn-ins and unfinished objectives. Map opened The Barrens with a visible gold marker at 65.8, 43.9 for Mahren Skyseer and at 55.4, 14.6 for Chen's Empty Keg. The second preview replaced the first.
- **Gathering** — At level 30 and Herbalism 172, Arathi showed a level 34 preview. Gather now opened Hillsbrad meadows with a caution about uncertain skill gains. The native Hillsbrad map displayed all five numbered stops in the same positions as the preview. Changing between List and Zones still moved the tracker horizontally and opening the map left part of it visible.
- **Beta 4** — List and Zones kept the same position. The tracker and tooltip hid for the World Map. The selected marker survived maximizing and restoring the map. The zone group returned when the map closed. Guide opened the main window without a partial tracker behind it. Scrolling page one to two with the pointer over A Fine Mess correctly updated the tooltip to WANTED: Bruuz. Max gold showed three skill 300 Herbalism previews. Check returned 441 of 441 and zero caught errors. Nearby still showed seven entries for two pickup locations in Orgrimmar.
- **Beta 5** — Nearby showed two distinct pickups. The Alliance Relations tooltip listed all five follow-up quests with their IDs. Opening Arathi fields from Gather routes displayed all five stops on the Blizzard World Map. The first marker was gold and the other four were mint. Closing the map kept the optional tracker off as selected. The final Check reported 441 of 441 page views and zero caught errors.

These checks cover rendering and the interactions described above. They do not measure gathering yields, skill gains or gold per hour. Combat, timed farming runs, quest completion and switching characters still need live testing.

### Stable package comparison

Compared all 93 files in the 3.1.0 ZIP with the installed beta 5 archive. The only changes inside the addon are the TOC and runtime version strings and the gathering credits. The extracted stable ZIP passed simulated first-login, Hub and interface tests. Live observations above are from the beta builds.

## 1.1.1 on December 13, 2026

WoW Forever on Windows ARM64, level 30 Priest in Gnomeregan. No character identifiers or SavedVariables are part of this record.

- **Check** returned 69 of 69 views rendered and zero caught errors on two passes, including a repeat after manual navigation. The test renders each top-level mode with current data and exercises no row actions.
- The talent scan returned 21 Discipline, 0 Holy, 0 Shadow in group 1. The paper doll identified Holy as the saved plan. Find upgrades and At 60 used Discipline. Reviewed Now, Dungeons, Soon and At 60.
- Now showed no owned suggestions in the observed inventory. The bank was unscanned. The bag card excluded the keyring.
- Dungeons put four Gnomeregan items first. The boss list showed two comparisons for Electrocutioner 6000 and one each for Viscous Fallout and Dark Iron Ambassador. Right-clicking a suggestion opened the dungeon loot list. Soon showed a level 31 Gnomeregan helm and cautions for paired equipment.
- The character model and an equipped right-column item comparison rendered on screen. The full multi-tooltip path on a wide row still needs a separate visual check at other UI scales.
- Equipment, bags, quests, reputation, profession and lockout sections returned records or an observed zero. The live session did not exercise bank, mail, auctions, guild storage, other characters, client locales, or a real respec or level gain. No character changes were needed.
- The error count covers AccountBook's instrumented operations during this session. It cannot establish that other add-ons or future events are error-free.

## Repeat

Use `/fabook check` out of combat. Confirm the group and split with the talent window and verify the active profile under Find upgrades. Use `/faberrors` for the session's captured error messages. After a natural level gain or group change, compare the committed totals with the game again.

The regular offline test suite is `python tools/check.py`. The optional `python tools/check_levels.py` checks 8,640 level, faction and plan combinations with a simulated client and renders 4,968 views. It checks filtering and navigation, without evaluating the accuracy of individual item scores.


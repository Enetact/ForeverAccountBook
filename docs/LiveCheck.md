# In-game test record

## December 15, 2026 compatibility review

The active US Forever build and local ARM64 executable both report 1.60.1.71427. The [extracted UI comparison](https://github.com/Gethe/wow-ui-source/compare/733304ddcbc8d5253be566457fd2e95f59985d76...28a0b3411eda620d36866662e04400b8d27cdd2f) changed only version.txt. Two earlier FrameXML warnings referred to repeated AccountBook binding headers. The 3.1.1 manifest retains interface 16001. Tests exercise the binding XML, build display and item cache in simulation. A live 3.1.1 login remains unverified.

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


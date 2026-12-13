# In-game test record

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


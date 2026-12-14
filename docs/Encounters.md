# Boss journal and loot history

The journal follows the selected character. Open **Boss journal → Encounters** after a dungeon or raid. Select a report to inspect that boss, or right-click to open the original run review.

## Read a fight

- **Encounters** shows the newest reports first. A start without a recorded conclusion is unresolved. A failure requires a reported failure.
- **By boss** groups reports by instance and encounter name. The best time uses successful fights with both a start and a finish. Times use server seconds and can include different difficulties or group sizes. Hover over a fight to see available details.
- **Targets** matches tracked items, favorites and primary pieces from the selected gear plan against the loot atlas. Select a source to inspect the boss even before your first visit. The same item may have several possible sources.
- **Details** opens the atlas, lists matching targets, and shows any personal loot linked to that boss. Each attempt opens its visit. A successful fight records the encounter result. It says nothing about who participated in the kill or won a roll.

## Follow an item

- **Loot history → Recent** lists recorded item events. **By item** groups those records and shows known quantities. When some quantities are missing, the displayed minimum includes only the known quantities.
- **Goals** includes items with no history yet. Ownership comes from the last equipment, bag and bank snapshots. Check the bank in game to refresh an old snapshot. Right-click an item to toggle tracking for this character.
- Select an item to see **Sources**. The first row toggles tracking. Atlas entries open possible sources. Individual receipts open the visit where they were recorded. A receipt can remain after the item is sold or traded.
- An empty record or a kill without a receipt leaves the drop outcome unknown. These pages cannot establish drop rates, missed drops, group loot or a dry streak.

## What the client can tell us

Journey listens during an active dungeon or raid visit. The [Forever encounter event reference](https://wowaddons.gg/forever-api/C_EncounterInfo) documents start, end and boss-kill reports. The journal combines a successful end and a boss-kill signal for the same encounter in either order. A fresh start can establish another attempt. Repeated successes without a new start may collapse into one. The original run review keeps the first successful split per boss name.

The [Forever loot reference](https://wowaddons.gg/forever-api/C_Loot) labels the fifth encounter-loot field `itemName`. [Blizzard UI handler notes](https://wowlua.dev/api/events/ENCOUNTER_LOOT_RECEIVED) describe how the client reads this field as the recipient and the next field as their class. The journal requires the exact collected character name, including any surname, optionally followed by the local realm. A conflicting class, an unreadable identity or an unavailable item ID prevents recording. If the client supplies only the first name of a character with a surname, that receipt will be missing.

Only a matching positive encounter ID and a uniquely identified successful boss in the same visit allow the journal to label a receipt with a boss. The atlas uses different IDs. Nearby timestamps, item names and inventory changes cannot establish a boss source. Identical item, quantity and encounter reports in the same server second collapse into one receipt, so simultaneous identical awards can be undercounted. A client that omits events leaves gaps.

## Retention and privacy

Each character keeps up to 60 completed visits, plus the current visit in memory. Each visit retains the first 80 encounter records and 60 personal loot records. The footer flags visits that exceeded those limits. Leaving the instance or logging out finalizes the visit. Older 2.3 visits display their original first-kill splits and legacy item IDs. Legacy loot has unverified attribution and unknown quantity. Its timestamp is the visit start. Reviewing older visits does not rewrite them.

Journal entries store boss names, event IDs, times, encounter outcomes, available difficulty and party size, and received item IDs and quantities. They exclude player and group member names, roster details, item links, chat and player identifiers. All processing stays inside the addon. Selecting entries and toggling goals only changes local views or tracking.

## Verification

Run `python tests/test_encounters.py` with Lupa's Lua 5.1 runtime for simulated event dispatch, navigation, privacy, deduplication, legacy visits, alt isolation and history bounds. The fixtures use the bundled atlas. In the live client, compare a known fight and a personal award with the journal after leaving a dungeon. Check the original run review and switch characters to verify isolation. Live event availability varies by encounter and client build.

# Calendar

Open **Kit → Calendar** or type `/fabook calendar`. The timeline gathers recorded deadlines from the characters in this account's SavedVariables. It never opens messages, crafts recipes or sends alerts to other players.

## Read the timeline

- **Ready** covers finished manual timers and recipes where a follow-up scan found no remaining cooldown. A recipe's clear observation moves to **Check** after 24 hours. Verify charges, materials and training before planning a craft.
- **Soon** covers upcoming deadlines within your chosen window. The default is 24 hours. Choose 1, 6, 12, 24, 48 or 168 hours in **Options**.
- **Later** covers deadlines beyond that window.
- **Check** covers elapsed calendar estimates, auction sales observed at the last scan and older cooldown clears. The game may have changed since the observation.

Hover an entry to see its owner, the observation time and the due time when available. Click it to open the relevant AccountBook page on that character. Review the saved details, then log into the owner and refresh the source in game to verify current status.

| Source | What appears | How to update it |
| --- | --- | --- |
| Professions | Learned recipes with a previously observed positive cooldown | Open your own profession and allow the recipe list to load. |
| Mail | Message deadlines with money, COD or attachments | Open the mailbox and wait for its contents to load. |
| Auctions | Timed owned listings and sales observed by AccountBook | Visit your auctions at the auction house. |
| Lockouts | Saved instance resets with known dates | Refresh saved instance information in game. |
| Timers | Personal reminders with a start and due time | Choose **Timers** for the selected character. |

Mail, auction, and instance rows reuse the existing observations. Listings without usable expiry times are omitted unless marked sold. The calendar does not save mail subjects, senders or message bodies. Dates use the game client's local date display.

**Characters** switches between all recorded characters and the selected one. This scope applies to **Timeline** and **Cooldowns**. The five visibility switches under **Options** affect only the timeline. Selecting an alt in the book changes whose options and manual timers you can edit. It does not scan that alt's professions.

## Profession cooldowns

**Cooldowns** lists known recipe waits independently of the timeline filters. Click one to open recipe study when there is a matching recipe in the saved book. Otherwise the link opens skill paths. Turn off **Observe cooldowns** in Options to stop new observations on the selected character. Existing records remain.

The addon checks available APIs during personal trade skill window events. It ignores linked, guild, NPC, transitioning and combat-blocked views when the client identifies them. It uses learned recipe IDs with [C_TradeSkillUI.GetRecipeCooldown](https://wowlua.dev/api/C_TradeSkillUI/GetRecipeCooldown) or visible recipe indices with [GetTradeSkillCooldown](https://addonstudio.org/wiki/World_of_Warcraft_API). The [Classic API reference](https://warcraft.wiki.gg/wiki/World_of_Warcraft_API/Classic) describes differences between clients. API availability and the exact data returned can vary on Forever.

An observed positive number of seconds creates a deadline. A nil response before the deadline preserves the prior estimate. Once due, a follow-up scan showing no remaining wait can mark a recipe clear. An API error or a hidden value never confirms a clear. Shared cooldowns can appear on several recipes. The display does not infer a separate charge or a guaranteed daily reset for each row.

Each character keeps up to 64 observations. Entries older than seven days past their deadline or observed clear stop appearing and are pruned on a subsequent successful scan.

## Manual timers

1. Choose a reminder activity. Click to advance or right-click to go back.
2. Cycle through preset durations from 15 minutes to seven days. Use **Adjust minutes** to add or subtract five minutes. Hold Shift to adjust 30 minutes at a time. The minimum duration is five minutes.
3. Click **Start**. The timer uses an absolute due date, so it continues through logout. AccountBook displays it the next time you open the calendar.
4. Click a finished timer to start a new one of the same duration. Right-click a timer to remove it. Each character can store up to 12 timers, including completed ones.

Use these for cooldowns the client does not expose, return trips and group meetups. Manual timers do not repeat automatically, interrupt gameplay or contact anyone.

## Optional timer reminders

In **Timers**, choose **Notify** to enable local notices on this character. **Mute** turns them off. The same toggle is on the second page of **Options**. AccountBook groups simultaneous timers into one reminder. Each due timer generates at most one reminder until you restart it. Notices wait for the current character to return and for combat to end. Global notice preferences still apply. This feature starts off.

Choose **Calendar** under **Kit → Field bar → Modules** to show the next manual timer or the number already due for the character you are playing. Remove a module first if the bar is full. The Field bar's separate **Timer** readout belongs to the session time budget.

## Verification

Run `python tests/test_deadlines.py` with Lupa's Lua 5.1 runtime. The fixture uses the production Gear and Journey modules with synthetic profession windows, multiple characters and a simulated clock. In game, test with an actual profession cooldown, a mailbox, an owned auction, an instance reset and a five-minute timer. Confirm that a linked recipe view leaves your own cooldowns untouched. Recheck an elapsed estimate on its owner after a normal logout and login.

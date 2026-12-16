# Forever AccountBook 3.5.0-beta.5 in game

On the Journal, click **Start** or type `/fabook start`. **First steps** opens the relevant screens and marks checks that already have a record. If a bank is missing, visit it on the character who owns it. To see an alt, log in on that character once with the add-on enabled.

## Tools and search

Use **Tools** for all 12 new pages. Click **Search** in the left sidebar from any page. Type at least two letters to include quest and item names. Enter a numeric ID to look up a specific result. The **Pages**, **Quests** and **Items** filters keep your search text. Press Enter to open the first result. Click a recorded possession to find it on the account. Right-click an item to compare, track, or inspect its price history.

| Command | What to try |
| --- | --- |
| `/fabook start` | Visit setup, gear, adventures or economy. |
| `/fabook search shadow` | Filter by category. Change the wording if the local reference uses another language. |
| `/fabook today` | Review characters, resets, lockouts, expiring mail and recorded turn-ins. |
| `/fabook xp` | Hover a bar to see recorded XP. Compare longer sessions or individual zones. |
| `/fabook track` | Review active objectives, pins and the route. |
| `/fabook hud` | Toggle the optional floating quest tracker. |
| `/fabook prep` | Select a dungeon and check access, quests, bosses and drops. |
| `/fabook review` | Review a particular visit and compare earlier runs. |
| `/fabook market` | Check observed prices after inspecting listings at the auction house. |
| `/fabook watch 2447` | Toggle an item ID on your watchlist. This sends no auction query. |
| `/fabook margins` | Compare observed input and output costs, yield and fee assumptions. |
| `/fabook gather` | Review spots and plan a circuit on one map. |
| `/fabook mark herb Peacebloom` | Record a place at your current coordinates. Also try ore, fish, skin, chest or landmark. |
| `/fabook paths` | Find training goals, useful materials and known recipes. |
| `/fabook theme` | Choose Harbor, Moonwell, Canopy, Hearth, Sunspire, Feywild, Astral or Cinder. Use `/fabook gallery` for landscape previews and portrait options. |

## Take a quest out into the world

1. Use **Quest tracker → Smart list**. A followed quest appears first. Pins, ready turn-ins, queued stops and the client's distance data help order the remaining entries. The progress bar counts completed objectives. Read the objective text for progress on an individual step.
2. Click for quest details. Shift-click to pin or unpin. Right-click for directions. Right-click the **Track quest completion** row in quest details to change the pin without changing the character's goals.
3. Click **Show** or use `/fabook hud`. Drag the panel by its heading. On this display, right-clicking the followed quest stops directions. Click the minus button to fold the panel. The overlay always follows the logged-in character, even when viewing an alt on the dashboard.
4. Open **Options** to show only pinned quests, set two to six rows, reduce the scale, hide the XP bar or reset the position. The overlay starts off, hides in combat and defaults to hiding in instances. `/fabook tracker` controls the separate dungeon companion. Blizzard's tracker is unchanged.

Each character has up to 20 pins. Completed pins remain available for removal under **Pinned** and drop off the floating display after leaving the log. Directions depend on the client's reported position and the quest guide's reference data.

## Read your progress

- **Today** uses the client's calendar for the overview. Daily and weekly pages use observed turn-ins and the reported reset interval. A lifetime completion alone cannot establish completion this cycle. Missing reset data leaves current completion uncertain. The local journal retains up to 180 observed turn-ins. It cannot reconstruct earlier dates.
- **Leveling** groups gains into five-minute intervals, up to 30 bars. It records 30 session summaries and shows zones for the current session. Rates use elapsed time including travel, rests and breaks. The estimate requires at least one minute with positive gains and a known XP requirement. Missing level transitions can make a session partial. Reloading the UI begins another session.
- **Account** flags recorded lockouts and valuables in mail expiring within 48 hours. Reopen the inbox or raid information to confirm a record, especially for an offline character.

## Plan a run or a craft

- [Dungeon prep and Run review](Expeditions.md) explain group checks, quest prerequisites, partial visits and comparison samples.
- [Market history and Craft margins](Market.md) explain observation limits, fee assumptions and when quotes expire. Each bar represents an observation. The time between observations varies.
- [Gathering and Skill paths](Fieldwork.md) explain the manual spot journal, the map filter, skill bands and crafting links. No automated gathering, movement, trading or group actions are included.

## Client checks before public release

1. With the game closed, extract the single add-on folder under `_forever_/Interface/AddOns`. Leave the WTF folder untouched. Launch the game and verify the version in Settings. Run `/fabook check` outside combat. Expect 473 successful render checks and inspect `/faberrors`.
2. Try the [guide checks](Guide.md). Verify quest pins and nearby distances, the tracker's visibility during combat and in a group instance, drag and fold, large fonts, contrast and each theme. Compare your current XP, level-up and rested amount with the native UI.
3. Check a real repeatable quest before and after turn-in and across its reset. Verify one recorded visit and the approach to its entrance. Compare a manually saved spot with the map and a different character's journal.
4. Inspect a stack listing, a commodity and a known craft. Confirm quote age, quantity, minimum yield and fees before using any estimate. A missing price should stay unknown. Confirm no auction, movement or group action occurs from a view.
5. Reload, log into an alt and check that each character's history, pins, marks and price watchlist remain separate. Recheck the error list. These checks require the game client.

The tracker and planner use the [Forever quest log](https://wowaddons.gg/forever-api/C_QuestLog) and [reset timer](https://wowaddons.gg/forever-api/C_DateAndTime) interfaces when available. Review [Blizzard's UI add-on policy](https://us.forums.blizzard.com/en/wow/t/ui-add-on-development-policy/24534) before distributing a public build.

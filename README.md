# Forever AccountBook

A self-contained WoW Forever add-on for equipment planning, dungeon loot, quest and reputation progress, crafting, shopping lists and account history. Version 1.1.1 targets the Forever 1.60.1 client. Use **Account** for recorded information and **Planner** to choose the next upgrade.

![Forever AccountBook emblem](art/Forever-AccountBook.png)

## Start in game

Install the `ForeverAccountBook` folder directly under the Forever client's `Interface/AddOns` directory. Start the client and enable **Forever AccountBook** on the character selection screen. The only required files are inside that folder.

1. Click the round minimap icon or type `/accountbook`. The upper-right **?** opens Help.
2. Visit your character's personal bank and let the contents load. The Bank card displays the scan time. Scan again if you just bought a tab.
3. Log in once on each character. Open **Characters** to select any saved alt. **Current** returns to the character you are playing.
4. Choose **Inventory**, select **Bags**, **Bank** or **Worn**, and enable **All alts** to search across the account. Hover an item for counts by owner and location. Right-click the minimap icon to open all bags.
5. Alt-click an item to make it a goal on the selected character. In **My goals**, enter an item ID, quest ID or currency goal and press Enter. Right-click an existing goal to remove it.
6. Open **History** for charts and a journal of changes. Drag the window's background or minimap button to reposition it. Use + and − to adjust scale. The mouse wheel changes pages.

## Find upgrades

The green **Find upgrades** button follows the largest committed talent tree in your active group. See **Statistics** for the three tree totals. The manual choice under **Planner → BiS plans** stays available for a different role. A tied split, no points or unavailable data produces a clearly labeled plan-only estimate. It starts with eligible items in your bags and last recorded personal bank. If there are no suggestions there, it opens dungeon candidates, then the next five levels or your level-60 plan.

- **Now** shows owned items to compare. Your personal bank contributes after you open it.
- **Dungeons** prioritizes the current instance, then the local area. The atlas also marks bosses with candidates and the relevant loot.
- **Soon** looks up to five levels ahead. **At 60** shows missing targets for the selected plan.
- Hover for the equipped comparison and source. Click to add a goal. Right-click a dungeon suggestion to view its drops.

These are [estimates](docs/Upgrades.md). Verify procs, individual requirements, stats and bonuses with the game's tooltip. The add-on never changes gear.

## Planner

| Page | How to use it |
| --- | --- |
| Equipment | Select a slot to compare the worn piece and target. The arrows rotate your current character's live model. Offline characters use a class portrait. Right-click a slot to track the goal. |
| BiS plans | Pick a build and stage. Choose Progress, Missing or a slot to review alternatives. Right-click a target in Progress to track it. The last entry in Plans opens other classes for preview. |
| Loot atlas | Choose an instance, then a source and a drop. Search by name or ID. Use Instances to clear the selection. Quests can cover a whole dungeon complex. |
| Farm routes | Group unowned targets, alternatives or pins by source. Nearby suggests destinations around your character level. Select a dungeon to open its loot. |
| Gear sets | Choose Save gear or Copy plan, type a unique name and press Enter. Select a slot, enter its number and an item ID or link, then press Enter. Enter zero as the ID to clear a slot. In a custom plan, right-click an alternative under BiS plans → Choices to make it the new target. Select a class plan to leave the custom set. Right-click a saved set twice to remove it. |
| Quest chains | Follow the faction-specific route for keys, inspect discovered lines from the client, pin a step or find the next unfinished quest. Ordered steps show the preceding ID. Other prerequisites can apply. |
| Faction rewards | Browse selected examples by rank. Farm plan highlights the next recorded reward for each faction. Click an item to pin it. |
| Crafting | Open your learned profession first. Click a recipe to add a planned craft. Right-click to subtract. Hold Shift to change five at a time. Materials and Shopping share the same plan. |
| Economy | Visit the relevant service to refresh mail, owned auctions and accessible storage. Economy shows account-wide balances and daily changes. |
| Raid prep | Review entry conditions, lockouts, supplies, enchant IDs and current resistances. Right-click a supply to raise its desired count, Shift-right-click to lower it, then click to save a goal. |
| Settings | Choose automatic language or a manual override. Profiler shows recent and peak times for character capture and visible redraws. |

The [equipment plan guide](docs/BiS.md), [atlas notes](docs/Atlas.md), [faction examples](docs/Rewards.md) and [crafting and economy guide](docs/Trade.md) explain data coverage, sources and limitations. The game reads all catalogues locally.

## Commands

Both `/accountbook` and `/fabook` support these commands.

| Example | Result |
| --- | --- |
| `/fabook` | Open or close the window |
| `/fabook help` | Read the quick start |
| `/fabook alts` | Browse saved characters and their total known gold |
| `/fabook find silk` | Search all characters' bags. Select Bank or Worn to search that area |
| `/fabook goal 4306 20` | Track 20 of item 4306 for the selected character |
| `/fabook goal currency:3469 75` | Track a balance of 75 Tarnished Undermine Reals |
| `/fabook goal quest:4903` | Track a quest turn-in by ID |
| `/fabook scan` | Refresh the active character outside combat |
| `/fabook minimap` | Hide or restore the launcher |
| `/fabook reset` | Restore the window position, scale and minimap button. Character records remain intact |
| `/fabook doll` | Open the graphical equipment view |
| `/fabook bis` | Select this character's pre-raid or Phase 1 plan |
| `/fabook bis priest` | Browse Priest plans. Other classes may preview them |
| `/fabook atlas` | Browse the dungeon and raid catalogue |
| `/fabook loot 22403` | Find a drop by ID or searchable text |
| `/fabook upgrades` | Open the first available upgrade category |
| `/fabook check` | Outside combat, render the pages and filters and open **Settings → Checks** |
| `/faberrors` | Print add-on errors caught since login or reload in the local chat frame |
| `/fabook farm` | See which sources offer upgrades |

Planner shortcuts also include `sets`, `chains`, `rewards`, `craft`, `materials`, `shopping`, `mail`, `auctions`, `storage`, `economy`, `raid` and `settings`.

Direct page shortcuts include `bags`, `bank`, `gear`, `money`, `quests`, `keys`, `rep`, `skills`, `stats`, `locks`, `goals` and `history`.

## What the journal records

- **Characters** shows the last observed name, realm, faction, level, experience, zone, money and Reals for characters that have logged in with the add-on enabled.
- **Inventory** has rarity borders, item counts, tooltips, location details, ownership across characters and text or ID search. Personal banks update only when available at a banker. The Economy page holds separate records for mail, auctions and available shared or guild storage.
- **Currencies** uses currency 3469 for Reals. A positive physical token count for item 226404 is a fallback. The same balance is never added twice.
- **Quests** keeps visible active objectives and completed IDs where exposed. Uncached titles can appear as IDs. **Access & keys** has 17 personal checks for quests, keys, shortcuts and optional gates. A bank record is a reminder to retrieve an item. Party access can differ.
- **Reputation**, **Professions**, **Statistics** and **Lockouts** show the information available through the game APIs. Expand collapsed in-game lists and scan again if entries are missing. Buffs may affect the displayed stats.
- **My goals** tracks up to 150 targets per character. Counts use observed equipment, bags and personal bank contents. The ≥ marker means that storage coverage is partial. An alt's items appear in the hint and do not count toward this character's target.
- **History** retains 30 recorded days and up to 60 recent events per character. Bars show last recorded balances or totals. The journal combines repeated same-day changes. A new day compares against the previous recorded close.

## Data and compatibility

Version 1.1.1 targets Forever 1.60.1, interface 16001. Navigation and common controls support English, German, Spanish, French and Brazilian Portuguese. Some instructions, plan names and data descriptions remain in English. The add-on uses game-localized names when the APIs provide them. The game persists `ForeverAccountBookDB` as account-wide SavedVariables on logout or UI reload. Each character is keyed by its game GUID. Different WoW accounts and installations maintain independent records. No external service or helper is needed. No data is transmitted. Avoid sharing SavedVariables files publicly.

The add-on favors last observed values when data is unavailable. It waits until combat ends to collect again. Unavailable values, unvisited banks and characters that have never logged in cannot be reconstructed. Some fields vary by client build and unlocks. If the window is off-screen, run `/fabook reset`.

## Development

The complete runtime is the `ForeverAccountBook/` directory. Developer tests use Python 3.10+ with `lupa==2.8` and its Lua 5.1 runtime. Run `python tools/check.py` for the simulated client checks. Run `python tools/package.py` to create a versioned CurseForge ZIP and SHA-256 in `dist`. Packaging uses only the Python standard library. The ZIP contains one folder with the matching TOC, Lua source and original icon.

See the [release notes and manual checks](docs/Release.md) and [proposed CurseForge listing](docs/CurseForge.md). All release checks run against simulated interfaces and the current static catalogue. In-client acceptance is pending.


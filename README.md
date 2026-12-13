# Forever AccountBook

A self-contained account journal for World of Warcraft Forever. Browse recorded alts, find a stack across characters, check the next step for a key, and track daily progress without leaving the game.

![Forever AccountBook emblem](art/Forever-AccountBook.png)

## Start in game

Install the `ForeverAccountBook` folder directly under the Forever client's `Interface/AddOns` directory. Start the client and enable **Forever AccountBook** on the character selection screen. The only required files are inside that folder.

1. Click the round minimap icon or type `/accountbook`. The upper-right **?** opens Help.
2. Visit your character's personal bank and let the contents load. The Bank card displays the scan time. Scan again if you just bought a tab.
3. Log in once on each character. Open **Characters** to select any saved alt. **Current** returns to the character you are playing.
4. Choose **Inventory**, select **Bags**, **Bank** or **Worn**, and enable **All alts** to search across the account. Hover an item for counts by owner and location. Right-click the minimap icon to open all bags.
5. Alt-click an item to make it a goal on the selected character. In **My goals**, enter an item ID, quest ID or currency goal and press Enter. Right-click an existing goal to remove it.
6. Open **History** for charts and a journal of changes. Drag the window's background or minimap button to reposition it. Use + and − to adjust scale. The mouse wheel changes pages.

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

Direct page shortcuts include `bags`, `bank`, `gear`, `money`, `quests`, `keys`, `rep`, `skills`, `stats`, `locks`, `goals` and `history`.

## What the journal records

- **Characters** shows the last observed name, realm, faction, level, experience, zone, money and Reals for characters that have logged in with the add-on enabled.
- **Inventory** has rarity borders, item counts, tooltips, location details, ownership across characters and text or ID search. Personal banks update only when available at a banker. Guild banks, shared vaults, mail and auctions are outside this release.
- **Currencies** uses currency 3469 for Reals. A positive physical token count for item 226404 is a fallback. The same balance is never added twice.
- **Quests** keeps visible active objectives and completed IDs where exposed. Uncached titles can appear as IDs. **Access & keys** has 17 personal checks for quests, keys, shortcuts and optional gates. A bank record is a reminder to retrieve an item. Party access can differ.
- **Reputation**, **Professions**, **Statistics** and **Lockouts** show the information available through the game APIs. Expand collapsed in-game lists and scan again if entries are missing. Buffs may affect the displayed stats.
- **My goals** tracks up to 150 targets per character. Counts use observed equipment, bags and personal bank contents. The ≥ marker means that storage coverage is partial. An alt's items appear in the hint and do not count toward this character's target.
- **History** retains 30 recorded days and up to 60 recent events per character. Bars show last recorded balances or totals. The journal combines repeated same-day changes. A new day compares against the previous recorded close.

## Data and compatibility

Version 0.1.0-beta.1 targets Forever 1.60.1, interface 16001. English navigation uses game-provided names where available. The game persists `ForeverAccountBookDB` as account-wide SavedVariables on logout or UI reload. Each character is keyed by its game GUID. Different WoW accounts and installations maintain independent records. No external service or helper is needed. No data is transmitted. Avoid sharing SavedVariables files publicly.

The add-on favors last observed values when data is unavailable. It waits until combat ends to collect again. Unavailable values, unvisited banks and characters that have never logged in cannot be reconstructed. Some fields vary by client build and unlocks. If the window is off-screen, run `/fabook reset`.

## Development

The complete runtime is the `ForeverAccountBook/` directory. Developer tests use Python 3.10+ with `lupa==2.8` and its Lua 5.1 runtime. Run `python tools/check.py` for the simulated client checks. Run `python tools/package.py` to create a versioned CurseForge ZIP and SHA-256 in `dist`. Packaging uses only the Python standard library. The ZIP contains one folder with the matching TOC, Lua source and original icon.

See the [release notes and manual checks](docs/Release.md) and [proposed CurseForge listing](docs/CurseForge.md). The initial build has been tested offline. In-client acceptance is pending.


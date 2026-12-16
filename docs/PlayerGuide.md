# Forever AccountBook player guide

A self-contained WoW Forever add-on for equipment planning, dungeon loot, quest and reputation progress, crafting, shopping lists and account history. Version 3.6.0-beta.1 targets the Forever 1.60.1 client. Open **Account** for your journal, **Planner** for equipment, **Guide** for quest routes, gold and groups, and **More** for the slot finder, runs and reminders.

[Back to the project](../README.md) · [Illustrated how-to guide](Gallery.md) · [Commands](#commands) · [Gear](#find-upgrades) · [Quest routes](#pick-a-quest-and-get-directions) · [Keep leveling](QuestCoachBeta.md) · [Account records](#what-the-journal-records)

**First visit?** [Start with the Journal](Gallery.md#account-overview), [compare two items](Gallery.md#compare-gear) or [run your first group game](Gallery.md#host-a-game). Each walkthrough pairs a screenshot with the commands and clicks to try.

## Hero gallery and groups in 3.4

Select the portrait by the AccountBook title to open the [Hero gallery](HeroGallery.md). Open the journal with `/fabook party` or `/fabook raidnight` anywhere. Start with the current group and link the visit on arrival. Try [Raid Social](RaidSocial.md) for optional multiplayer games. Death Roll is points-only.

## Raid Night in 3.3

Open [Raid Night](RaidNight.md) with `/fabook raidnight`. Choose Tonight to start a private night. The original `/fabook raid` opens raid preparation.

## What's new in 3.1

With 3.6.0-beta.1, **Settings → Checks** and **About** show the actual client build when WoW supplies it. Build 71427 keeps interface 16001. See [equipment corrections](Catalog.md) and [quest availability](QuestData.md) for what changed. For caster gear marked **Spell bonus unverified**, inspect the item, then open the comparison again.

- Plan your next 15 to 120 minutes from **Hub → [Quest session](SessionPlan.md)**. Change goals, inspect the time and travel estimate or edit the order.
- Choose **Hub → [Gather routes](GatherRoutes.md)** to scout skill-up circuits and compare skill 300 farms with timed results.
- Use [tracker options](Tracker.md) to group quests by zone or adjust readability. [Map layers](MapPins.md) supports optional interactive quest pins, grouped locations and reward filters.
- Save personal [service and rare locations](Sightings.md) or [open a boss floor from a dungeon quest](DungeonMaps.md).

Open **Quests → Active** on **Current**. Ctrl-click a quest for a temporary preview on the game's World Map, or open **Quest details → Show next step on World Map**. The four cards open your zone, manage the optional quest layer, browse mapped steps or preview a suggested next step. Where the client provides scale, distance is straight-line yardage. See [World Map quest previews](QuestMap.md) for symbols, eligibility, controls and fallbacks.

## What's new in 3.0

Open **Hub** at the top left of the window. Select the character whose equipment, inventory and plans you want to see. Click **Current** to return to the character you are playing.

| In game | Shortcut | Try this |
| --- | --- | --- |
| [Activity map](ActivityMap.md) | `/fabook hub` | Filter to Gear rewards. Click for directions, right-click for details or Shift-click to add a trail stop. |
| [Upgrade details](GearReasons.md) | `/fabook why` | Select an item and see which stats raise or lower its score. Check the profile and the item it replaces. |
| [Shopping list](Shopping.md) | `/fabook shop` | Review missing supplies and recent prices. Enter `2447 10` for ten extra units or `2447 0` to remove the extra request. |
| [Run companion](RunCompanion.md) | `/fabook companion` | Review recorded kills, linked quests and personal drops. Select a wing on Dungeon board to preview it. |
| [Inbox](Inbox.md) | `/fabook notices` | Click a notice to visit a related page. Choose **More** for a short pause or **Options** for quiet hours. |
| [My home](HomeLayouts.md) | `/fabook home` | Use **Layout** for Personal, Leveling, Dungeons or Economy. Try Wide for longer card text. |

Your existing Home cards stay in Personal. The other three layouts have independent shortcuts. The existing `/fabook inbox` command still opens **Upgrade inbox**.

## Start in game

Extract the ZIP directly into `_forever_/Interface/AddOns/` with the game closed. Check for exactly one folder level between `AddOns` and `ForeverAccountBook.toc`. The file should be `AddOns/ForeverAccountBook/ForeverAccountBook.toc`. For an update, merge the add-on folder and replace its game files. Leave `WTF` alone. Start the client and enable **Forever AccountBook** on the character selection screen. The only required files are inside that folder.

1. Click the round minimap icon or type `/accountbook`. The upper-right **?** opens Help.
2. Visit your character's personal bank and let the contents load. The Bank card displays the scan time. Scan again if you just bought a tab.
3. Log in once on each character. Open **Characters** to select any saved alt. **Current** returns to the character you are playing.
4. Choose **Inventory**, select **Bags**, **Bank** or **Worn**, and enable **All alts** to search across the account. Hover an item for counts by owner and location. Right-click the minimap icon to open all bags.
5. Alt-click an item to make it a goal on the selected character. In **My goals**, enter an item ID, quest ID or currency goal and press Enter. Right-click an existing goal to remove it.
6. Open **History** for charts and a journal of changes. Drag the window's background or minimap button to reposition it. Use + and − to adjust scale. The mouse wheel changes pages.

## Use Coach

Choose **Coach** or type `/fabook coach` for a timed itinerary. Use the [Coach guide](Coach.md) for the upgrade advisor, quest map, personal gathering spots, route earnings, dungeon checks, spec previews and optional mini dashboard. Right-click **Coach** to edit the compact display.

## Decide what to do next

Click **What should I do next?** in the Journal or right-click **Home**. Open **Track** to see all five planning pages. Right-click the Journal entry to open Game plan.

| Page | Command | Try this |
| --- | --- | --- |
| [Next up](NextUp.md) | `/fabook nextup` | Set a goal and time budget. Shift-click an activity to prioritize it or right-click to snooze it. |
| [Dungeon board](DungeonPrep.md) | `/fabook dungeons` | Compare quest counts and potential drops. Right-click a wing to shortlist it. Click for its checklist. |
| [Leveling path](LevelRoad.md) | `/fabook levelingpath` | Click a range for quest leads or right-click for dungeons. Check saved milestones in Goals. |
| [Farm analysis](FarmReview.md) | `/fabook farmstats` | Compare recorded farm trials by wallet change, XP, share of positive runs or the net change of an item. |
| [Bag atlas](BagAtlas.md) | `/fabook bagatlas` | Select a stack, then choose Owners to inspect copies across characters. Right-click stacks to watch them. |

An older scan may have item positions without container sizes. Log in to refresh bags and open the personal bank on that character to refresh bank positions. Empty cells appear only when a complete layout is available.

## Track your next goal

Click **Track** at the top of the window. Right-click it to open your trails. These pages also support Quick jump, search, Home and the normal Back button.

| Goal | Where to start | What to look for |
| --- | --- | --- |
| Find a gear reward | [Quest paths](QuestPaths.md) · `/fabook questpaths` | Select **Target list → Gear gains** or **Access**. Pick a target to see the path and rewards. Right-click a target to save it. Check branches against the live quest log. |
| Plan a route | [Trails](Trails.md) · `/fabook trails River run` | Use `/fabook trailadd here Bridge` or add a saved location. Click a stop to set the compass and advance manually with `/fabook nextstop`. |
| Time dungeon runs | [Run splits](Splits.md) · `/fabook splits` | Compare boss times with an earlier visit. Right-click a split to set a goal. The timer starts disabled. |
| Prepare gear | [Enhancements](Enhancements.md) · `/fabook enhance` | Review worn or draft equipment. Click a slot for options. Shopping combines supplies and marks unknown costs. |
| Budget for a purchase | [Gold ledger](Cashflow.md) · `/fabook ledger` | Change the period, hover a bar to check incoming and outgoing gold, then set a reserve in Options. The ledger tracks wallet differences and cannot establish exact sale profit. |

## Jump to a tool

Right-click **Search**, choose **Quick jump** in Kit, or type `/fabgo`. Try `/fabgo calendar timers`, `/fabgo bank` or `/fabgo @` followed by part of a character name. Right-click a destination to pin it for that character. WoW's key bindings menu has three optional AccountBook actions with no keys assigned by default.

- [Slot board](Field.md) compares every equipment position. Watch any slot, choose your level range and filter out unwanted sources or expensive auction listings.
- [Reward choices](RewardChoices.md) records observed quest offers. Enable the small comparison panel during turn-ins if you like.
- [Calendar](Deadlines.md) combines manual timers, observed recipe cooldowns, instance resets and important mail and auction deadlines across characters.
- [Bag review](BagReview.md) estimates stack savings and helps you verify low-value items. Mark items to keep through the item menu.

## Use the field kit

Open **Kit** or type `/fabook kit`. Click **Modules** to choose up to six readouts. Right-click **Kit** or type `/fabook bar` to show or hide the strip for the current player. Both map overlays and the field bar start hidden. See the [field kit guide](Kit.md) for the controls and first-run checks.

- **Upgrade inbox** groups scored gear from bags, the bank and later levels. Open a comparison and right-click its first row to simulate wearing the item in [Loadout lab](Loadouts.md).
- [Map layers](MapPins.md) can show markers on the native world map and minimap. [Skill route](SkillRoute.md) budgets a profession target from your learned recipes.
- **Wealth** compares saved balances and trade goods on your characters. **Milestones** tracks the first observation of 47 personal thresholds.

## Pick something to do

Click **Focus** at the top of the book or type `/fabook focus 30`. Choose a planning window and open a suggestion. Right-click to save the page to your agenda. Starting a timer is optional. The adjustment buttons on the left change the next budget. The **Check** and **Scan current** buttons are together at the bottom of the sidebar.

- [Quick plan and Time budget](Focus.md) suggest activities and measure XP, turn-ins, wallet and Reals changes during active timer segments.
- [Quest circuit](Circuits.md) places numbered stops on the zone map. [Dungeon hunts](Hunts.md) groups unmet gear targets, past attempts and access checks.
- [Compare gear](Focus.md#compare-gear) puts candidates side by side. Inspect individual stats, change slots and save pairs.
- [Alt supplies](Transfers.md) locates spare stacks after allowing for packing lists and crafting plans. [Farm results](Focus.md#farm-results) separates recorded wallet changes from unsold items.

## Home and Explore

Open **Home** or type `/fabook home`. Right-click cards to arrange them. Shift-click the **+** beside a page title to pin or remove it. The [Explore walkthrough](Explore.md) covers all ten pages, shortcuts and client checks.

- Use **Gear timeline** to see level gates and estimated gains by slot. **Compare alts** puts two saved characters side by side.
- Choose **Quest steps** to follow the selected quest, see individual objectives and inspect its chain. Leave yourself a location, quest, item or dungeon reminder in **Field notes**.
- Explore [dungeon maps](DungeonMaps.md) and follow your gear goals to boss loot. Open the [boss journal and loot history](Encounters.md) to review observed fights and receipts.
- Compare [training costs](Training.md) with spare reagents, the current budget and observed market prices. **Recipe study** breaks down a single craft or a batch.

## Choose your next activity

Click **Play** or use `/fabook play`. **Game plan** shows six clickable cards for the selected character. See the [Play walkthrough](Play.md) for all 12 pages and shortcuts.

- [Upgrade trips](Itinerary.md) groups estimated improvements by where to get them. Inspect alternatives, prerequisites and next steps before traveling.
- Compare stacks in **Bag browser**, prepare a personal **Packing list**, and inspect your characters' [supply needs and craft routes](Supplies.md).
- Set a [faction goal](Reputation.md), check observed dungeon efficiency in **Run rankings** and compare changes under **Session report**.
- Right-click a card to save its page to **My agenda** or type `/fabook todo Check my bank` to add a reminder.

## Explore Tools

Click **Start** in the Journal or use `/fabook start` for a walkthrough. Search for a feature, quest or item from the sidebar. Choose a color theme under **Tools → Appearance**. See the [Tools guide](Tools.md) for shortcuts and data limits.

- Review your characters under **Today** and check session XP and time to level under **Leveling**.
- Open **Quest tracker** and Shift-click a quest to pin it. Toggle the optional floating display with `/fabook hud`.
- Open [Dungeon prep](Expeditions.md) before a run and **Run review** afterward.
- Use [Gathering and Skill paths](Fieldwork.md) for personal spots, local circuits and profession planning.
- Inspect listings in game, then open [Market history and Craft margins](Market.md) to compare observed prices.

## Pick a quest and get directions

**For a recommendation**, click **Analyze quests** at the top of the window or **Analyze** on the tracker. **My plan** shows the next action and location. Click **To 60** for future quest hubs, **Dungeon** for a run comparison or **XP & loot** to inspect rewards and workload. Choose **Start route** when ready. Use **Arrow** to show or hide the direction indicator and **Opacity** to change its background. [See the full walkthrough](LevelingBeta.md).

**Follow the gold trail.** You are in the center of the minimap. Head toward the edge arrow or gold **1**. The teal numbers come later. Turn until the floating arrow points up. At **HERE**, do the task shown. The trail points straight toward the goal, so choose a safe way around obstacles. Right-click a step in **My plan** to see your remaining tasks, hand-in and rewards. Click **Resume** if your trip is paused. **Map trail** and **Arrow** work independently.

**To choose a quest yourself**, use the guide.

1. Open **Guide → Quest guide**. Try **Gear quests** for rewards that improve your active build, **Near me** for your zone or **Access** for entry chains. The complete [reference](QuestData.md) is under **Quest library**. Search by name, giver, zone or quest ID.
2. Click a quest. Read **Steps**, open **Chain** to check earlier stages, and inspect **Rewards** before traveling. Click **Follow** for the next mapped step. **Directions** also lets you choose a fixed location. Classic hints are labeled. If the client supplies no valid position, check the live objectives.
3. Open **Route builder** to preview up to six nearby stops. Select **Add route** to append them to this character's queue. Right-click any quest in the guide to toggle it manually. Choose **My route → Next stop**, then **Follow**. Shift-click a queued step to move it to the front.
4. Use **Zone map** to inspect the area. Left-click a numbered marker for quest details or right-click for directions. Right-click the background for a custom destination. A number with a plus sign groups close stops. Select the individual stop in the right-hand list.
5. Drag the floating compass to move it and click it to reopen the guide. **Navigation → Options** controls size, visibility and a persistent coordinate readout. If the game cannot report map or facing data, follow the zone and coordinate text manually. Combat hides the compass.

### Gold and groups

- **Gold farms** shows suggested activities based on level, faction, known skills, area and measured history. Open a route, hover for details, then run a timed trial. See [how trial earnings are calculated](Farming.md).
- **People** shows WoW friends, party and raid members, recent teammates and local favorites. Recent history starts disabled. See [privacy and retention](Social.md).
- **Group finder** opens the game's group browser on a click when available. Search there and return to **Listings** to inspect exposed results. You choose whom to contact and whether to apply in the game.

See the [navigation and quest guide](Guide.md) for how suggestions are chosen, how data gaps are handled and how to test the interface.

## Find upgrades

1. Click **Find upgrades** or type `/fabook finder`. **Best by slot** gives a short list. **Gear** explores individual results. The four cards control slot, source, visibility and sorting. Use **Reset** to clear this character's filters.
2. Click an item to compare it with your equipment. Right-click it for actions including favorites and goals. Click **Go back** to return to the list. Shift-click an equipment slot on the paper doll to jump to its alternatives.
3. Choose **Enchants** to review recommendations for the equipped item in that slot. The choices depend on level, build and item type. Check formula and item requirements in the game.
4. Visit merchants and open your professions. At the auction house, search for equipment and inspect results. **Sources** shows what the add-on has seen. Auction observations expire within 30 minutes. It never initiates an auction search or purchase.

Recommendations follow the largest committed tree in the active talent group. See **Statistics** for tree totals. A tie, no invested points or unavailable data falls back to a labeled plan estimate. **More → Scoring → Profile** lets the equipment plan follow the active build too. Selecting a manual BiS plan or custom set suspends automatic equipment planning. Customize stat weights separately for each character.

The [equipment and enchant guide](Catalog.md) explains the reference data. Read [gear sources](Sources.md) for how to refresh observations and [comparison rules](Upgrades.md) for scoring. A positive score estimates a gain in weighted stats. Inspect the tooltip for actual effects and restrictions.

## Quick picks

`/fabook upgrades` first looks for eligible items in your bags and last recorded personal bank. If there are no suggestions there, it opens dungeon candidates, then the next five levels or the level-60 plan.

- **Now** shows owned items to compare. Your personal bank contributes after you open it.
- **Dungeons** prioritizes the current instance, then the local area. The atlas also marks bosses with candidates and the relevant loot.
- **Soon** looks up to five levels ahead. **At 60** shows missing targets for the selected plan.
- Hover for the equipped comparison and source. Click to add a goal. Right-click a dungeon suggestion to view its drops.

These are [estimates](Upgrades.md). Verify procs, individual requirements, stats and bonuses with the game's tooltip. The add-on never changes gear.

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

The [equipment plan guide](BiS.md), [atlas notes](Atlas.md), [faction examples](Rewards.md) and [crafting and economy guide](Trade.md) explain data coverage, sources and limitations. The game reads all catalogues locally.

## Commands

Both `/accountbook` and `/fabook` support these commands.

| Example | Result |
| --- | --- |
| `/fabook` | Open or close the window |
| `/fabook analyze` | [Find quests and compare routes to 60](LevelingBeta.md) |
| `/fabook level` | [Plan a leveling trip, dungeon errands and XP pace](LevelingBeta.md) |
| `/fabook coach` | Plan a session by activity and available minutes |
| `/fabook advisor` | Rank upgrades by gain and effort |
| `/fabook lens` | Explore quest pins, rewards and linked steps |
| `/fabook harvest` | Record personal gathering visits and review circuits |
| `/fabook profits` | Compare wallet and material rates for timed trials |
| `/fabook ready` | Review wing checks, quests and loot |
| `/fabook builds` | Compare current and alternate gear plans |
| `/fabook mini` | Configure the compact gameplay display |
| `/fabook mini toggle` | Toggle the current player’s mini dashboard |
| `/fabook help` | Read the quick start |
| `/fabook hour` or `/fabook questsession` | Plan an editable session. The older `/fabook session` command keeps its original purpose |
| `/fabook gatherroute mining` | Browse skill-up loops. Also accepts herbalism, skinning or fishing |
| `/fabook maxgold herbalism` | Compare max-skill gold routes. Choose any gathering profession |
| `/fabook mark flight Town` | Save a personal location. Also accepts vendor, repair or rare and a label |
| `/fabook worldmap` | Open the player’s zone on WoW’s World Map |
| `/fabook questmap 7` | Preview a quest by ID. Omit the ID for the followed quest, selection or suggested step |
| `/fabook questpins on` or `/fabook questpins off` | Enable quest log pins on the World Map or hide the quest layer on both maps |
| `/fabook questpins` | Open Map layers to configure individual surfaces |
| `/fabook guide` | Open personalized quest suggestions |
| `/fabook nearby` and `/fabook questgear` | Review local leads and estimated equipment improvements |
| `/fabook quest 5944` or `/fabook quest Fordring` | View a quest by ID or search by text |
| `/fabook attune` | Inspect known key and access chains |
| `/fabook zones` | See level bands, upcoming zones and progress |
| `/fabook loop` | Preview a short local route |
| `/fabook itinerary` and `/fabook nextstop` | Review the queue and open the next step |
| `/fabook map` and `/fabook nav` | Open the zone map and compass controls |
| `/fabook way 42.5 61.8 Fishing spot` | Follow coordinates on the current map. Optionally put a map ID first |
| `/fabook here Camp`, `/fabook places` and `/fabook clear` | Save a spot, view places or stop the local arrow |
| `/fabook gold`, `/fabook farmlog`, `/fabook goldrank` | Choose a farm, time it and compare results |
| `/fabook gallery`, `/fabook art` | Preview your portrait, choose account colors, pin scenery and control the login card |
| `/fabook party`, `/fabook raidnight` | Open your journal anywhere, including before entering an instance |
| `/fabook party games`, `/fabook raidnight games`, `/fabook social` | Open [group games](RaidSocial.md), join a table or play locally |
| `/fabook pulls` | Review personal encounter history |
| `/fabook friends`, `/fabook members`, `/fabook recent` | Inspect WoW friends, current group or opt-in group history |
| `/fabook lfg`, `/fabook listings`, `/fabook groupplan` | Open group tools, listings or role planning |
| `/fabook privacy` | Enable, disable or erase local social history |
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
| `/fabook slot feet` | Compare replacements for a slot by name or number |
| `/fabook enchants chest` | Review enhancements for your current chest piece |
| `/fabook next` | Review top comparisons, nearby dungeons and ready quests |
| `/fabook weights` | Change stat weights or scoring style |
| `/fabook favorites` | Revisit items, characters and saved pages |
| `/fabook everywhere silk` | Search all recorded bags, personal banks and worn gear |
| `/fabook sources` | Inspect recent observations from quests, recipes and auctions |
| `/fabook run` and `/fabook runs` | See dungeon targets, visit history, experience and recorded loot |
| `/fabook tracker` | Toggle the floating dungeon companion |
| `/fabook reals` | Check the wishlist and recorded Reals prices |
| `/fabook alerts` and `/fabook prefs` | Review reminders or adjust display, filters and notifications |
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

Version 3.6.0-beta.1 targets Forever 1.60.1, interface 16001. Navigation and common controls support English, German, Spanish, French and Brazilian Portuguese. Some instructions, plan names and data descriptions remain in English. The add-on uses game-localized names when the APIs provide them. The game persists `ForeverAccountBookDB` as account-wide SavedVariables on logout or UI reload. Each character is keyed by its game GUID. Different WoW accounts and installations maintain independent records. No external service or helper is needed. Optional Raid Social sync shares version and game messages within the current group. Individual votes go to the host. The journal, inventory and portraits remain local. Avoid sharing SavedVariables files publicly.

The add-on favors last observed values when data is unavailable. It waits until combat ends to collect again. Unavailable values, unvisited banks and characters that have never logged in cannot be reconstructed. Some fields vary by client build and unlocks. If the window is off-screen, run `/fabook reset`.

## Development

The complete runtime is the `ForeverAccountBook/` directory. CI uses Python 3.12 with `lupa==2.8` and its Lua 5.1 runtime. Run `python tools/check.py` for the simulated client checks. Run `python tools/check_levels.py` for the full level and faction matrix. Run `python tools/package.py` to create a versioned CurseForge ZIP and SHA-256 in `dist`. Packaging uses only the Python standard library. The ZIP contains one folder with the matching TOC, Lua source, bindings and icon. For licensing and references, see the [project license](../LICENSE) and [third-party notices](../THIRD_PARTY_NOTICES.md). See [Contributing](../CONTRIBUTING.md) for local test commands and [Publishing](Publishing.md) for the release process.

See the [release notes and manual checks](Release.md) and [proposed CurseForge listing](CurseForge.md). All release checks run against simulated interfaces and the current static catalogue. In-client acceptance is pending.

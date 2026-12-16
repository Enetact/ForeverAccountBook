# Play in Forever AccountBook 3.6.0-beta.1

Type `/fabook play` or click **Play** in the sidebar. Use **Priorities**, **Gear**, **Adventure** and **Account** to change the six cards. Click a card for the current recommendation. Right-click to save its page to this character's agenda. For example, a click on an upgrade trip takes you to today's selected trip. The saved shortcut opens the trip list so it stays useful after your gear changes.

## Find an upgrade and prepare to leave

1. In **Game plan → Gear**, check **Scoring** to confirm the active build. A manually selected profile can affect recommendations.
2. Open **Upgrade trips**. Choose a destination to review the strongest individual comparison, alternative rewards and entry checks. When several items replace the same slot or come from competing quest choices, review the alternatives. The [trip guide](Itinerary.md) explains how source readiness and individual gains affect the ranking.
3. Use **Trip details → Before going** and **Route** for known prerequisites, quest steps and sources. For a dungeon, review access, the party and the entrance in [Dungeon prep](Expeditions.md).
4. Open **Packing lists → Options** and choose Dungeon, Raid, Gathering or Custom. All four lists start empty and belong to the selected character.
5. Open **Bag browser**. Choose Bags, Bank or Both. Click a stack and choose **Pack +1**. You can also choose **Add to packing list** from an item's context menu. Each click adds one to the requirement. To set the total directly, enter an item link or ID and a quantity under **Edit list**. For example, `/fabook pack 2447 20` sets the active list's Peacebloom requirement to 20.
6. Review **Restock**. A character with 18 in bags and 22 in the bank still needs to pack two. Recorded bank items and other characters' supplies are leads. Confirm availability, binding and transfer restrictions in the game.

Each list holds up to 40 distinct items. In **Edit list**, left-click to add one, right-click to subtract one, hold Shift for five or Alt-click to remove. **Options** can undo the last removal during the session. The minimum listed quantity is one. The interface never moves items.

## Inspect storage

- **Bag browser** groups by item ID. Select a stack to compare the character's bag, bank and worn counts. Hover for individual locations and the first recorded item tooltip. Different enchants, random properties or other variants can share an ID.
- Filter by **Wearable**, **Materials** or **Review**. Sort by name, quantity, quality or original order. Numeric searches select an exact item ID. Use **Find on alts** for owner details.
- **Review** identifies poor-quality items and multiple stacks, including stacks in separate locations. It skips known favorites, tracked items, gear plan items, saved sets, packing requirements and recorded recipe reagents. Check quest and profession needs independently. The add-on never decides whether an item is safe to sell.
- Choose **Tools** beside **Review** to open the Bag review overview. Check free space, possible stack merges and protected items. Choose **Bags** to return to the browser.
- Right-click a stack in **Account → Inventory** to inspect it. An item on another character switches to that character first. Right-click worn equipment for its item actions.
- [Supply plan and Craft routes](Supplies.md) use recorded recipes and quantities to trace direct needs and intermediate crafts. Personal stocks are separated by default. Pooling is an optional planning assumption. A suggested transfer can be impossible in the game.

## Track goals and progress

**Faction goals** lets you set a target standing. Click a faction for a guide or open an observed standing from Account → Reputation. Look for both gains and competing losses, then check gear requirements. The [reputation guide](Reputation.md) documents the reference data, limits and sources.

**My agenda** keeps up to 60 short tasks or page shortcuts per character, including finished entries. Type `/fabook todo Check the workshop key` to add one. A left-click opens a shortcut or checks off a plain task. Right-click a shortcut to finish it. Click a finished entry to reopen it. In **Manage**, click to move an entry to the top or right-click to remove it. The last removal can be undone in the same session. Right-click the header's **+** to save a page. Left-click still controls Favorites.

**Run rankings** groups visits by their recorded instance name. Each rate uses the sum of observed gains divided by the sum of elapsed time for visits with a valid reading. A negative net wallet change can include purchases or transfers. **Time** is mean observed visit length. All rankings require at least 60 seconds per included visit. Partial runs count. Shared instance names can combine wings. A short partial visit can look fast, so check the individual visit before drawing conclusions.

Choose **Filter** to include all recorded visits, visits started within three levels of your current level, solo runs, groups of two to five, groups of six or more, or visits with at least one boss recorded. Size filters require the entire observed group size range to fit. Earlier records without level or size data remain available under All visits. The setting lasts for this session. Click a result for the latest included visit or right-click for dungeon preparation.

**Session report** compares the logged-in character with the first observed readings after login or UI reload. Net bag changes include trades, storage and equipment movements. They cannot distinguish a drop from a withdrawal. The first valid gold and Reals readings establish separate baselines. Equipment and profession comparisons depend on successful scans. The session baseline stays in memory.

## Commands

| Command | Destination |
| --- | --- |
| `/fabook play` | Game plan |
| `/fabook trips` or `/fabook trip` | Upgrade trips or the selected trip |
| `/fabook browse` or `/fabook browse 2447` | Bag browser or a matching item |
| `/fabook pack` | Current packing checklist |
| `/fabook supplies` or `/fabook production` | Supply plan or craft routes |
| `/fabook factions` or `/fabook faction` | Faction goals or the selected guide |
| `/fabook rankings` | Compare recorded visits |
| `/fabook session` | Current session changes |
| `/fabook agenda` or `/fabook todo` | My agenda |

## Client verification

1. Start with the [existing client checks](Tools.md#client-checks-before-public-release). Check the interface version and run `/fabook check` outside combat. Expect 473 successful renders. Inspect `/faberrors`.
2. Compare a known upgrade and a mutually exclusive quest reward with your gear. Switch talents or learn a new point. Reopen Play and compare the active profile.
3. Verify one stack split across bags and bank, a wearable item with a suffix and a missing bank scan. Try a list edit, removal and undo. Check two characters have independent lists.
4. Compare a multi-stage craft and a faction reward with the native profession and vendor windows. Check a real reputation gain and loss.
5. Complete a visit and compare its elapsed time, observed group size and currency changes. Test a partial visit. Verify the agenda, standings and lists survive a reload, while Session report starts fresh. Check the error list again.

The bag scanner uses the public [Forever item interface](https://wowaddons.gg/forever-api/C_Item) when available. Searches, manual checks and local plans require no external service.

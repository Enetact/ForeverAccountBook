# How to use Forever AccountBook

**Start in town.** Type `/fabook start` in WoW Forever chat, visit your bank and try one of the tasks below. Already in a group? [Start a night](#start-a-party-or-raid-night) or [host a game](#host-a-game) before the first pull.

| I want to… | Jump to a walkthrough |
| --- | --- |
| Get set up | [Journal](#account-overview) · [Alts](#switch-characters) · [Pixel art and colors](#change-your-look) · [Home](#choose-a-layout) |
| Decide what to do | [Next up](#plan-an-hour) · [Notices](#catch-up) · [Troubleshooting](#when-something-looks-wrong) |
| Find supplies | [Bags and bank](#find-an-item) · [Shopping](#plan-supplies) · [Gold](#follow-your-gold) |
| Upgrade a character | [Slot board](#spot-upgrades) · [Stat breakdown](#compare-gear) · [Equipment](#plan-a-set) · [Dungeon loot](#look-up-a-drop) |
| Get directions | [Activity map](#find-a-quest) · [Quest rewards](#read-quest-pins) · [Prerequisites](#trace-a-quest-chain) · [Skill-ups](#level-a-gathering-skill) · [Gold routes](#test-a-farming-route) |
| Run a dungeon or raid | [Run companion](#review-a-run) · [Private journal](#start-a-party-or-raid-night) · [Pull recap](#review-a-pull) |
| Play with friends | [Lobby](#host-a-game) · [Bingo](#play-bingo-together) · [Death Roll](#play-death-roll) · [Yearbook](#save-a-group-postcard) |

These **3.4.0 screenshots** show the released interface running offline. Each example uses fictional records and substitute fonts and icons. WoW supplies live tooltips, models and map art when available. The examples show different sessions, levels and builds.

In builds with the **Pixel icons** control, open `/fabook gallery` to switch the artwork on or off. Bag atlas and Shopping list use the example icons for the pictured items. Other items can share category artwork or show their WoW icon. The examples use sample inventory and prices.

## Account overview

1. [Install the addon](../README.md#get-started) and enable it on the character screen. Enter the world and type `/fabook start` for the tour. Use `/fabook` to toggle the book afterward.
2. Select **Account → Journal**. Check the name at the top, your active build, free bag slots and quest progress.
3. Select **Quest log** to find a hand-in before leaving town. In the example, Rowan has four ready. If the character name is wrong, select **Current**.

![Rowan’s Journal shows a level 46 Shadow Priest in Feralas with four quests ready to turn in.](../art/previews/journal.png)

## Switch characters

1. Log in once on each alt you want to track. Visit the personal bank on each one and allow the scan to finish.
2. Open `/fabook alts` and compare levels, locations, rested XP, gold and Reals. Pick a name to inspect that character's saved records.
3. Check the bank timestamp before planning a transfer. A character you have never scanned can have items the book cannot see. Choose **Current** to return to your live character.

![Eight characters in the Sunspire palette with balances, rested XP and bank visit times.](../art/previews/characters.png)

## Change your look

1. Click the portrait beside the title or type `/fabook gallery`. Pick one of eight colors. This choice applies across your account.
2. Select a landscape to pin it. Click it again to restore automatic matching. Astral pairs with Starfall in this example.
3. Use the portrait control to switch between pixel art and your current character's game portrait. Choose **Preview login** to try the six-second welcome card. The book closes during the preview.

![Hero gallery with Astral selected, the Starfall sky, an illustrated priest and four landscape choices.](../art/previews/hero-gallery.png)

## Choose a layout

1. Open `/fabook home` and choose **Layout**. Try **Dungeons** for group nights or **Economy** for shopping and crafting.
2. Choose **Personal** for your own shortcuts. On a page you want to keep, Shift-click **+** to pin it. Return home and right-click a card to arrange it.
3. Use **Wide** if you prefer one shortcut per row. Your [Home layout](HomeLayouts.md) belongs to the selected character.

![Six personal Home cards with quick access to the shopping list, gold ledger, alts and session planning.](../art/previews/home-dungeons.png)

## Plan an hour

1. Open `/fabook nextup`. Choose **Leveling** as your primary goal, select **60 minutes** and set your preferred play style.
2. Click a suggestion to inspect it. Rowan can hand in a quest or investigate a pair of boots in Tanaris. The cards are alternatives. For an ordered itinerary, open `/fabook coach`.
3. Shift-click a card to prioritize that kind of activity. Right-click to snooze it. Click it under **Snoozed** to put it back.

![A 60-minute leveling session with a pinned savings goal, a hand-in and a possible gear reward.](../art/previews/next-up.png)

## Catch up

1. Open `/fabook notices` and select **Unread**. Click a reminder to mark it read and open the related tool.
2. Right-click a reminder to change its read status. Use **More** to pause notices during a run.
3. For gear recommendations specifically, use `/fabook inbox`. That opens the separate **Upgrade inbox**.

![The notification inbox links unread entries to the calendar, quest pages, upgrades and Run companion.](../art/previews/inbox.png)

## Find an item

1. Try `/fabook find silk` for a quick search across recorded bags. Select **Bank** or **Worn** to check another location.
2. For exact positions, type `/fabook bagatlas` and select a stack. Choose **Owners** to find the other characters holding that item. Here the book counts 31 Sungrass across four characters.
3. Click an owner to inspect their stacks. Right-click a stack to watch the item. Check the scan date and binding before counting on a transfer.

![Bag atlas with Sungrass selected, numbered storage positions, watch markers and account stock.](../art/previews/bag-atlas.png)

## Plan supplies

1. Open `/fabook shop` and choose **Needs**. Click the **List** card to cycle from **All** to **Missing**. Select an item to see which plans requested it. **Check** flags gaps in stock or pricing.
2. To practice with Peacebloom, enter `/fabook shop 2447 10` for ten extra units. Use `/fabook shop 2447 0` to remove that manual request. Requirements from other plans remain.
3. Review what is already in your bags and whether bank stock counts. Here eight Mithril Ore cover part of a target of twenty, leaving twelve to find. Prices are estimates. You make purchases yourself.

![Shopping list showing quantities covered, units still needed and estimated prices across six shortages.](../art/previews/shopping-list.png)

## Follow your gold

1. Open `/fabook ledger` and select **Summary**. Read the money in, money out and net change for this character. For balances across characters, use `/fabook wealth`.
2. Open **Changes** to inspect a large jump. A transfer from an alt can look like income. Compare both wallets before counting it as profit.
3. Check the reserve before spending. Here the wallet gained 31g 99s 22c over seven days and still falls short of the 150g goal.

![Seven days of gains and spending with 21 observed wallet changes and a reserve target.](../art/previews/gold-ledger.png)

## Spot upgrades

1. Open `/fabook board` and check the active build. If you just spent talent points or changed specs, check the split under **Options** in `/fabook why`. Tied or unavailable talents can leave a saved profile in use.
2. Click a slot to compare its candidates. For something you can use immediately, open `/fabook advisor` and choose **Source → Owned**. Check where the item is stored.
3. Right-click a slot on the board to watch it. Two rings may show the same upgrade. Check how many copies you own before planning both slots.

![Slot board showing a Shadow Priest’s watched slots, sources and estimated improvements.](../art/previews/slot-board.png)

## Compare gear

1. Open `/fabook why`, choose **Slot → Chest** and select a result under **Candidates**. Look at the item it would replace.
2. Read **Breakdown**. In this example, Robe of Withered Boughs adds 30 points from spell power and 18 from hit. Other stats cost 18.25 points, leaving **+29.75** over Devout Robe.
3. Treat the score as a comparison for the selected profile. Check set bonuses, special effects and requirements in the game tooltip. Click **Profile** until it reads **Saved plan** to preview the build you previously chose.

![Chest comparison with positive hit and spell power bars and four offsetting losses.](../art/previews/upgrade-details.png)

## Plan a set

1. Type `/fabook doll`. Under **Worn**, click a slot to see your current item and the target from your [gear plan](BiS.md).
2. Shift-click the slot for replacements or right-click to track its target. Look at the source before committing to a run.
3. Compare equipped and owned counts. Rowan owns nine of seventeen targets and wears four. The center portrait appears when the live model is unavailable.

![Equipment with Chest selected and separate counts for owned and equipped targets.](../art/previews/equipment.png)

## Look up a drop

1. Type `/fabook atlas`. Under **Instances**, search for Stratholme and select it.
2. Find **Maleki the Pallid** and open **Drops**. Check which pieces are equipped, banked or missing.
3. Click a drop such as **Maleki's Footwraps** to track it. Open `/fabook ready` and pick the wing to review access, quests and preparation.

![Maleki the Pallid’s loot in Stratholme with item status, dungeon maps and preparation shortcuts.](../art/previews/loot-atlas.png)

## Find a quest

1. Select **Current**, go outdoors and open `/fabook hub`. On **Map**, match a numbered marker to its row. The Feralas example puts a turn-in, a saved stop and herbs on the same map.
2. Click a destination for directions. Shift-click to add it to a trail. Ctrl-click previews the location on the World Map while keeping your compass destination.
3. Use `/fabook hud` to toggle the floating quest tracker. Open `/fabook track` for options and `/fabook clear` to clear the AccountBook compass.

![Feralas Activity map showing six numbered locations, distances and their matching list entries.](../art/previews/activity-map.png)

## Read quest pins

1. Open `/fabook lens` and check **Zone**. Match the pin colors to the legend for **Ready**, **Log**, **Gear**, **Earlier** and **Pickup**. Colors vary by theme. Use **Filters → Upgrades only** to narrow the list.
2. Choose **Rewards** to compare gear across zones. Click a reward to compare it, or Shift-click to see the choices. Verify the offered reward with the quest giver.
3. For a temporary preview, Ctrl-click a mapped quest outdoors and out of combat. For pins from your log, use `/fabook questpins on`. Open `/fabook questpins` for [map settings](MapPins.md) or `/fabook questpins off` to hide the layer.

![Quest lens in Tanaris showing two hand-ins, three potential gear upgrades and a logged objective.](../art/previews/quest-lens.png)

## Trace a quest chain

1. In **Quest lens → Map**, click a numbered row to open **Branches**. If the quest has no map position, select it from **Log** instead.
2. Follow **Prior** to find a missing step. Inspect the next quests to see which path leads to your reward. An entry can have several links. Check the quest giver and live log before traveling.
3. For attunements, open `/fabook questpaths` and choose **Target list → Access**. Right-click a row in **Targets** to save the path. Left-click to inspect it.

![Branches for Galvan’s Finest Pupil with three prior and three subsequent quest links.](../art/previews/quest-branches.png)

## Level a gathering skill

1. Type `/fabook gatherroute mining` and select **Skill-ups**. Under **Profession**, you can also choose Herbalism, Skinning or Fishing.
2. Compare the rank band with your profession skill and the suggested zone level with your character level. Here a miner at 148 fits the 125–174 Arathi iron route.
3. Click the route to inspect the loop. If your level is low, try **Gather now** for a suitable earlier band when available. Check your trainer if your skill has reached its current cap.

![The suggested Arathi iron route for a miner at skill 148, with earlier bands for copper and tin.](../art/previews/skill-ups.png)

## Test a farming route

1. Type `/fabook maxgold mining` to browse rank 300 routes. Select **Crater rich veins** for the six-stop Un'Goro example. Choose **World map** for the whole circuit or click a stop for compass directions.
2. Start at the highlighted **1**. The markers identify scouting areas. Actual spawns vary. **Save trail** creates an editable copy.
3. On location, choose **My results → Start timed trial**. Use `/fabook farmlog` to track time and choose **Stop and save trial** out of combat. Repeat on another circuit.
4. Compare [eligible trials](GatherRoutes.md) in the last 30 days. Each route needs at least two qualifying runs totaling 20 minutes or more. Keep wallet gains separate from the estimated value of unsold ore.

![Six scouting stops around Un’Goro Crater with World map, Save trail and My results controls.](../art/previews/gather-routes.png)

## Review a run

1. Open `/fabook companion` during or after a dungeon. Select **Bosses**. The example shows three recorded kills in Gnomeregan. An unmarked boss may have died before you joined.
2. Click a boss to inspect loot or right-click for encounter history. **Objectives** checks your current quest records. **My drops** shows items you personally received.
3. To plan another dungeon, select a wing on **Dungeon board** and choose **Options → Preview a wing** in Run companion. Choose **Follow visits** to resume the live or latest visit.

![Gnomeregan visit with three recorded kills, a failed attempt, two unmarked bosses and item goals.](../art/previews/run-companion.png)

## Start a party or raid night

1. Open `/fabook party` or `/fabook raidnight` anywhere. On **Tonight**, choose **Start with current group** before zoning in. Once inside, confirm **Link current visit**. If you are already there, select the live visit.
2. Under **Wishlist → Browse by source**, right-click an item to pin it. Use **Catch up → Step away** before a break to review changes when you return.
3. Open `/fabook party postcard` to add a quote or choose a stamp. **Pin memory** keeps a personal copy in the Museum. In **Leaving**, check errands and right-click the archive row when the night is done.

![A private Onyxia’s Lair postcard with milestones, recorded wins and remaining errands.](../art/previews/raid-postcard.png)

## Review a pull

1. After combat, enter `/fabook pulls`. This private history works independently of the journal and shared games.
2. Choose **This boss** and click an attempt in the chart. Use **Older**, **Newer** or **Latest** to compare attempts. Here the seventh pull ends in a kill after 2 minutes 51 seconds.
3. Check the gap, durability and supply changes. Type one reminder for next time and choose **Save note**.

![Onyxia attempt seven with a 2 minute 51 second kill, earlier attempts and a private note field.](../art/previews/pull-recap.png)

## Host a game

1. In a party or raid, type `/fabook social` or `/fabook party games`. If you tried **Local**, return to **Lobby** and click **Leave** twice to exit that private room. For shared games, use the same addon version and have each participant choose **Enable sync** in **Lobby** out of combat.
2. One person clicks **Host**. Others click that host's **Join** row to play or right-click to watch. Choose **Watch next** to sit out or **Play** to sign up. Late arrivals watch until the next round.
3. The host checks the lineup, opens **Games**, chooses a game and selects **Start round**. Everyone plays from **Table** or `/fabook social table`.

> Sync exchanges player names, version and game events through WoW group addon messages. Votes go to the host. Review **Privacy** before saving results or letting other players remember yours. [Read about group sharing](RaidSocial.md).

![Games picker with roll rules, card games, themes, a range selector and the Start round button.](../art/previews/group-games.png)

## Play Bingo together

1. In a [shared room](#host-a-game), remove guests without the addon. The host chooses **Games → Bingo**. Pick **Cooperative** for one shared card or **Classic** for the same layout with separate marks, as shown here. **Individual** gives everyone a different layout.
2. Pick a board size. To change the theme, select **Themes**, pick one and choose **Back to Games**. If you added custom squares, reselect your rule. Click **Start round**. Open **Table** and click a square when its event happens. The center is free. Marks are final.
3. Complete a row, column or diagonal. In Cooperative, one line wins for everyone. Use the journal's separate **Bingo** page for a private card.

![Five players on a Darkmoon Carnival Classic Bingo table with nine of 24 squares marked.](../art/previews/party-bingo.png)

## Play Death Roll

1. Wait for loot rolls to finish. With two or more players, the host chooses **Games → Roll games → Death Roll**. Enter `1 100` in the range field, choose **Set range**, select **No timer** and click **Start round**.
2. Wait for your turn and click the displayed roll button. If the previous roll was 36, the next player rolls from 1 to 36. Wait for WoW to report the result.
3. Rolling 1 eliminates that player and restores the starting maximum. The last player wins. **This game uses points only. There are no gold stakes or payouts.**

![A Death Roll in progress with a shrinking range, previous rolls and the next Roll 1 to 36 button.](../art/previews/death-roll.png)

## Save a group postcard

1. While still in the room, type `/fabook social yearbook`. Review the awards and favorite quote. A Local room works too.
2. Choose **Save postcard** before leaving the instance to retain its name. Each player saves their own copy. Check with the group before sharing a quote or totals.
3. Open **Saved cards → View** to revisit a card. Choose **Tonight** to return to the current one. Your [personal journal](#start-a-party-or-raid-night) keeps its own memories separately.

![A Blackrock Depths Yearbook card with five players, seven kills, awards and a shared quote.](../art/previews/yearbook.png)

## When something looks wrong

**I cannot find a page.** Try `/fabgo slot board` or right-click **Search**, type part of a page name and press Enter. For setup issues, check the [installation path](../README.md#get-started).

**Bank items are missing or counted twice.** Visit the banker on the sending and receiving characters. Last-seen records update separately. A question mark means the book lacks a scan.

**The arrow or map is missing.** Select **Current**, leave combat and try a known outdoor quest. Check **Zone** and **Filters**. When map art is unavailable the same pins and list work on a coordinate grid. Some quests have no known coordinates.

**My friend cannot see the game.** Check the party or raid, addon versions and sync on both clients. Use **Refresh** to find a host, **Resync** for missed events or rejoin after a reload. WoW can restrict messages during encounters.

[All commands](PlayerGuide.md#commands) · [Player reference](PlayerGuide.md) · [Back to the project](../README.md)

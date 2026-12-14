# Gold farms and Farm log

**Gold farms → For you** suggests level-appropriate activities for the character you are viewing. **All farms** includes 74 options across levels 1–60, including a quest circuit you can time in your own area. Pick one to open **Route**, read the full instructions by hovering a step and click a landmark to set a direction on the logged-in character. Follow the terrain yourself. A marker can be an area center or a turn point. It does not guarantee a spawn, an accessible path or a safe pull.

For profession leveling or skill 300 comparisons, open **[Gather routes](GatherRoutes.md)**. The 42 new loops have zone maps, trail copies, manual travel and idle timing, and separate cash and material rankings.

## A first trial at level 29 or 30

1. In Hillsbrad, try **Mudsnout textiles** near Nethander Stead. Check enemy levels, pull a single gnoll away from the camp and keep space for runners. If another player is working the same spot, compare **Durnholde cloth**. Alliance players can also compare the Wetlands Mosshide camp. Horde players have a Hillsbrad Fields option.
2. Clear bag space and choose a start point. Click **Start timed trial** before the first pull. Stay out of combat for the start and end scans. Spend 15–30 minutes on the route and return to the same point. Include a vendor visit consistently or skip it consistently.
3. Open **Farm log → Session**. Click **Stop and save trial** to see net changes in **Loot**. Try the same route twice. Then test a different route with the same rules.
4. Open **Gold farms → Markets**. Check retained wool and silk separately against current listings. Compare the expected return after fees and failed deposits with a merchant's immediate payout. Sell a small lot before committing more material.

## Reading your results

| View | What it measures |
| --- | --- |
| Session | Elapsed wall time, including travel and recovery, plus net change in the character's wallet. Live values use the latest collector observations. |
| Loot | Ending bag quantity minus starting bag quantity for each item ID. Stack splits cancel out. Variants sharing an item ID are combined. |
| History | The most recent 40 saved trials on this character. Click a run for its bag changes. Right-click a trial of at least five minutes to exclude it from rankings or restore it. |
| Rankings | For each activity, total wallet change divided by total elapsed hours across included trials lasting at least five minutes. Longer runs carry proportionally more weight. A single run or fewer than 20 combined minutes is marked Early. |

A gain of 30 silver over 15 minutes projects to 1 gold 20 silver per hour for that sample. If the same route loses 15 silver over the next 45 minutes, the combined rate is 15 silver per hour. This is an arithmetic example. Future prices and drops can change.

Mail, quest rewards, repairs, trades, purchases and sales all affect the wallet. Any items moved into bags count as increases. Items sold, consumed, equipped or put in the bank count as decreases. Loot acquired and sold within the same trial can leave no bag change. Unsold drops never increase the wallet rate. **Markets** shows available merchant prices per unit and quantities from the last observation of your own auctions. Recheck the auction house for current pricing and sales.

## Recommendations and limits

- The suggestions use level, current map or saved zone, faction and observed skill rank. A familiar lower-level option may appear in your current zone. After two counted trials totaling at least 20 minutes, positive results improve a route's placement and negative results lower it. Personal records belong to one character.
- Faction labels guide the approach and guard risk. Skill numbers are planning thresholds. Check the actual node, corpse or fishing conditions before relying on them. English profession names are used for matching. Other locales may need **All farms** to review profession routes.
- The timer and map controls operate only for the logged-in character. A stale or unavailable endpoint leaves an active trial running. Retry the stop once outside combat. Stop before logging out or reloading. An unfinished trial can be saved as excluded if a fresh final scan is available at logout. Without that scan it is lost. The timer never includes time spent logged out.
- Selecting a route only changes the displayed plan. The player controls movement, combat, loot, crafts and sales. The add-on makes no external price requests.

## References and checks

Map IDs and outdoor landmarks use [Wowhead's Forever exploration reference](https://www.wowhead.com/forever/guide/explore-azeroth-legacy-challenge-coordinates-and-tomtom-commands-wow-forever-35397). The specific moss creeper and Mosshide areas follow [Icy Veins' low-level observations](https://www.icy-veins.com/wow-forever/news/broke-before-level-30-try-these-easy-gold-farms-in-wow-forever/). The cloth and skinning candidates draw on [Games.gg's Forever camp and level data](https://games.gg/world-of-warcraft/guides/where-to-farm-wool-silk-and-leather-in-wow-forever-level-by-level/). All level windows, timing choices, route instructions and scoring rules are AccountBook recommendations.

Gathering references include [WowCalc material and skill tables](https://wowcalc.net/en/forever/guides/materials), [Forever Goldcraft's mining regions](https://forevergoldcraft.com/guides/mining/routes) and [Forever fishing locations](https://wowforever.gg/en/professions/fishing/). Late-game targets use [Fire Plume Ridge elemental observations](https://foreverstacks.com/farm/fire-elementals-on-fire-plume-ridge/) and [Winterfall Firewater sources](https://senseos.gg/wiki/wow-forever/items/12820/winterfall-firewater/). Prices and advertised rates from other sites are omitted.

The [Forever item API](https://wowaddons.gg/forever-api/C_Item) supplies available merchant quotes. The [map API](https://wowaddons.gg/forever-api/C_Map) supports local position checks. The Lua 5.1 fixtures in `tests/test_farming.py` cover both factions at every level, the eight views, manual trials, player isolation, stale scans, expense handling, stack changes, ranking math, history limits and the production collector and waypoint modules with simulated game APIs. In-game travel, spawn behavior and actual sale prices need live verification.

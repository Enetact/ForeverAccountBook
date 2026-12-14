# Gathering routes and max-skill farms

Open **Hub → Gather routes**. Click **Profession** and choose Mining, Herbalism, Skinning or Fishing. The selector displays the last recorded rank for the selected character. You can browse untrained professions. The route list uses character level, faction and the recorded skill. Check the trainer if the skill bar is capped below 300.

| Command | Action |
| --- | --- |
| `/fabook gatherroute mining` | Find the suggested mining band |
| `/fabook gatherroute herbalism` | Open the herb progression |
| `/fabook gatherroute skinning` | See suggested beast areas |
| `/fabook gatherroute fishing` | Find fishing banks and training reminders |
| `/fabook maxgold mining` | Compare Mining at 300. Substitute another profession as needed |
| `/fabook hour` | Enable optional gathering detours in a quest session |
| `/fabook farmlog` | Manage the trial clock and review saved runs |

## Choose a route for today

**Skill-ups** keeps the route for your recorded profession rank visible even if the area is above your level. **Preview map** shows the level recommendation and your character level. When a lower band fits, **Gather now** opens the highest earlier route that matches your level, faction and minimum rank. You can collect materials there, though skill increases are uncertain.

**Max gold** previews rank 300 routes while you are still training. Check the rank and level warnings before traveling. Preview routes can be inspected on the map. The trial controls offer a suitable alternative or show the requirements until the selected character and route qualify.

After browsing, choose **Tools → Recommended route** to return to the current profession’s suggested band. Choose **Profession → Auto profession** to clear the manual profession selection and use the first recorded gathering skill. Neither action changes your saved trails.

## Run a circuit

1. Select **Skill-ups** for progression or **Max gold** for rank 300 ideas. Left-click a route to see its map. Right-click for details and trial availability.
2. Read the route notes and risks. Each number marks a scouting area. Follow terrain and choose your own path. The dotted lines show order only. Expect variation in skill requirements, spawns, competition, weather and seasonal catches.
3. Choose **World map** to preview the whole numbered loop, even when a search hides some stops in AccountBook. Start at the gold **1**. Close the World Map to clear the markers. Click a numbered stop in AccountBook for compass directions. Ctrl-click previews that stop on the World Map without setting your compass. On a saved alt you can browse the circuit and plan a future run.
4. Choose **Save trail** for an editable loop. It creates a new entry with all stops. An existing trail with that name is protected. Use **Trail tools → Undo** to undo the last edit. You can keep eight trails.
5. Under **My results**, select **Start timed trial** on location. In **Farm log**, click **Timing** to cycle Gather, Travel and Idle. Right-click to return to Gather. All three count toward the hourly rate. Finish outside combat with a fresh bag and wallet scan.
6. Check the second page of **My results** for target items. Click to view an observed price or right-click to toggle a watch. Look up a representative quantity at the auction house. The addon never searches or posts auctions automatically.

## Skill-up progression

The planner includes 31 scouting circuits for skill-ups and 11 for capped professions. These original circuits use approximate outdoor positions. The bands are suggested times to switch, subject to your actual tooltip. Region and training references are the WoW Forever guides for [Mining](https://www.wow-professions.com/forever/mining-leveling-guide), [Herbalism](https://www.wow-professions.com/forever/herbalism-leveling-guide), [Skinning](https://www.wow-professions.com/forever/skinning-leveling-guide) and [Fishing](https://www.wow-professions.com/forever/fishing-leveling-guide).

| Profession | Suggested progression by skill |
| --- | --- |
| Mining | 1 copper → 65 tin → 125 Arathi iron → 175 Tanaris mithril → 245 small thorium → 275 rich thorium |
| Herbalism | 1 starter flowers → 70 Loch Modan or Silverpine → 115 Hillsbrad → 170 Arathi → 205 Tanaris → 230 Hinterlands → 270 Felwood |
| Skinning | 1 starter beasts → 75 Loch Modan or Barrens → 130 Wetlands for Alliance → 150 Hillsbrad → 225 Feralas → 250 Un’Goro |
| Fishing | 1 local freshwater → 75 Loch Modan or Barrens → 150 Dustwallow → 225 Tanaris. Check Expert and Artisan requirements and bring lures. |

## What to compare at 300

| Profession | First trials | What could change the result |
| --- | --- | --- |
| Mining | Un’Goro and Winterspring thorium, Tanaris mithril and solid stone | Competition and rare crystals. Repeat a lucky run before relying on it. |
| Herbalism | Eastern Plaguelands flask herbs, Winterspring Icecap, mixed Felwood herbs | Consumable demand, spawn competition and rare herbs |
| Skinning | Winterspring yetis and an Un’Goro [Devilsaur patrol](https://www.almostgaming.com/forever/devilsaur-leather-skinning-guide/) | Elite fights, waiting time, group sharing and access to corpses |
| Fishing | Tanaris eel coast, [Azshara bay](https://foreverfishing.co/fish/stonescale-eel/?at=azshara) and inland Feralas | Effective skill, lures, time of day, season and catch mix |

### How rankings work

- **Max gold** toggles between **Wallet / h** and **Materials / h** on the third card. Rankings are local to one character and use the selected profession. Routes without sufficient evidence remain available for trials. The top measured route is the best among the qualifying samples for that metric.
- The underlying [Farm log](Farming.md) keeps up to 40 trials. This comparison uses the last 30 days, skips trials shorter than five minutes and ignores excluded, future and logout samples. A comparable route needs two or more trials and at least 20 minutes combined.
- **Wallet / h** divides the total change in carried copper by total elapsed hours. Expenses, unrelated trades and mail can distort results. Exclude affected runs in History.
- **Materials / h** reprices positive bag changes for the listed targets using fresh observed auction asks with sufficient observed quantity. Missing prices, incomplete bag readings and negative target changes suppress the estimate. The estimate is gross, before deposits and fees. It is neither a sale nor a guarantee of demand. Wallet and materials are never summed.
- Sell or bank items after stopping the trial for a clean materials comparison. Capture prices for the full target mix. Use the same route, travel boundaries and character for each comparison. Only compare groups with similar access and conditions.

No external database, workbook, account token or desktop helper is required. The addon does not move, gather, fight, loot or sell for you.

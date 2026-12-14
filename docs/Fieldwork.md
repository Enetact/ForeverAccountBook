# Gathering and skill paths

## Mark a gathering spot

Open **Gathering → Mark spot**. The first row chooses the source. Click to cycle through the current position, active compass destination and saved places. Right-click to go back. Check the map and coordinates, then click **Herb**, **Ore**, **Fishing**, **Skinning**, **Treasure** or **Landmark**. A current-position mark reads the player's location at click time. The current character must be selected and out of combat.

A slash command can add a short name at the current position.

```text
/fabook mark herb Peacebloom
/fabook mark ore Copper
/fabook mark fish Quiet inlet
/fabook mark skin Ridge camp
/fabook mark chest Ruined tower
/fabook mark landmark Ferry
```

The journal stores only marks you enter. It does not inspect entities, detect spawns, record your movements, send data to other accounts or perform gathering actions. If the map API has no reliable position, wait until the map is available or choose a saved point.

**My spots** groups the summary by zone. The first row changes the category used by the journal, map layer and circuit. Click a zone to plan a circuit. Click a spot to set the compass. The busiest square contains the most saved spots in a 10 × 10 percentage-point square on that map. Repeated marks increase the mark count. They do not increase density. Density describes your records and makes no prediction about respawn times or resource yield.

**Circuit** orders up to 18 distinct positions on one map. It starts near your character when the selected zone is current. Otherwise it starts with the latest matching mark. Each subsequent stop is the closest remaining point in a straight line. Distances in yards appear only when the client supplies a map scale. Terrain, water, elevation, hostile areas and travel connections can make a different order safer or shorter. Choose each destination manually. The final row can point back to the first spot.

**Manage** shows the selected character's own marks. Click a specific mark twice within 15 seconds to remove it. Right-click cancels a pending removal. A character can keep 250 spots. Repeating the same category and custom name within 0.15 percentage points of an existing spot updates the original count and timestamp. The journal refuses a new spot at capacity and preserves older marks.

**Include other characters** is off by default. Turning it on adds other characters' marks from this add-on's local SavedVariables to the selected character's journal, map layer and circuits. Entries identify their owner. Browsing another character's marks leaves them in the original journal. Turn the option off to return to a personal view. The setting is separate from the existing account material totals used by the crafting planner.

## Follow a skill path

1. In **Skill paths → Skills**, choose a recorded profession or a reference path. The twelve references cover Alchemy, Blacksmithing, Cooking, Enchanting, Engineering, First Aid, Fishing, Herbalism, Leatherworking, Mining, Skinning and Tailoring.
2. **Next ranks** shows four planning bands through skill 300. Check the current cap and trainer before buying materials. A band can span several recipes and training steps. Gathering paths link to the corresponding journal category. Cooking, Fishing and First Aid include training book references and direct links to the Artisan quests when the character's faction is known.
3. **Materials** shows one example per band with bag counts for this character. Click another band to see its guidance. Below these examples, the existing crafting planner combines the actual reagent requirements of planned crafts across professions. This section uses recorded account stock, including bank snapshots where available. Check binding and transfer limits.
4. Open your character's own crafting window in the game to record learned recipes. **Recipes** can show the chosen path or every recorded profession. Click a recipe to add one craft to the existing plan. Right-click subtracts one. Hold Shift to change five at once. These actions only edit quantities in the plan.

Recipes are grouped by estimated difficulty and whether bag reagents cover a batch. **Orange**, **Yellow**, **Green** and **Gray** are reference skill colors. **Check** means the skill rank or a reliable recipe match is missing. The client profession window has the final say. Bank materials, tools, cooldowns, existing reservations and profession requirements can change how many times you can actually craft. Recipes with partial or alternative reagent data prompt a manual check. The live character's rank, inventory and current recipes can change after a snapshot.

The paths use English profession names. Other localized names and skills without a path can still open their learned recipe records when collected. The recipe index matches spell ID first. Older clients can fall back to a unique output item ID when no spell ID is recorded. Ambiguous output IDs do not determine difficulty.

## Sources and validation

The 2,508 recipe difficulty records are selected from [EverlookDB's public client spell table](https://everlookdb.com/downloads/spells.json) for WoW Forever 1.60.1.71346. See its [download notes](https://everlookdb.com/data.html) and [credits](https://everlookdb.com/credits.html). The compact record stores spell ID, output item ID and the yellow, green and gray thresholds. The selection uses entries with named profession or secondary skills, reagents and ordered positive thresholds. These are reference facts. The add-on displays a recipe only after it has been recorded for that character. Game content belongs to Blizzard Entertainment.

The activity suggestions are original planning notes. The [Forever profession index](https://www.wow-professions.com/forever), [Herbalism progression](https://www.wow-professions.com/forever/herbalism-leveling-guide) and [Mining progression](https://www.wow-professions.com/forever/mining-leveling-guide) inform the gathering examples. The [Fishing](https://www.wow-professions.com/forever/fishing-leveling-guide), [Cooking](https://www.wow-professions.com/forever/cooking-leveling-guide) and [First Aid](https://www.wow-professions.com/forever/first-aid-leveling-guide) references cover training books and quests. The [quest reference](QuestData.md) provides the underlying links. No predefined gathering coordinates or external route instructions are stored in this module.

Run `python tests/test_fieldwork.py` with Lupa's Lua 5.1 runtime installed. The offline tests use the add-on's navigation and crafting code with simulated map, inventory and input events. Verify the live client's coordinates, training requirements, language, map art and button behavior in game.

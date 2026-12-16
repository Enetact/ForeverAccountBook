# Home and Explore

Open **Home** on the left for six personal shortcuts. **Explore** opens Dungeon maps and the ten pages below. The search box filters the current view. The magnifying glass or **Search** in the sidebar searches the whole book.

| Command | Page | First action |
| --- | --- | --- |
| `/fabook home` | My home | Right-click a card to move or replace it. |
| `/fabook compare` | Compare alts | Click the number between the arrows to choose a second character. |
| `/fabook timeline` | Gear timeline | Set a horizon and choose a slot. |
| `/fabook maps` | [Dungeon maps](DungeonMaps.md) | Select an instance, then a boss or floor. |
| `/fabook bosses` | [Boss journal](Encounters.md) | Open Targets to find bosses for your gear goals. |
| `/fabook drops` | [Loot history](Encounters.md) | Check receipts by item, run or goal. |
| `/fabook steps` | Quest steps | Click an active quest to see its objectives. |
| `/fabook training` | [Training costs](Training.md) | Open a profession window, then compare learned recipes. |
| `/fabook study` | [Recipe study](Training.md) | Inspect saved inputs and costs by batch. |
| `/fabook notes` | Field notes | Choose Write for a note or associated location. |

## Make the book yours

Shift-click the **+** or **On** beside the page title to toggle a shortcut. With all six cards filled, choose which one to replace. Right-click a card to move it, remove it, set it as your start page or choose a replacement. **Arrange** searches the available pages and **Recent** shows up to ten recently opened pages on this character. Cards reopen pages without the old search or item selection. A particular item belongs in Field notes or My goals.

**Start page** overrides the account preference for the first normal opening after login or a UI reload. Choose **Use account preference** to clear that override. A direct slash command still opens the requested page. **Arrange → Reset** asks before restoring the six suggested cards. The assignment is per character.

## Compare alts

Log into each character once with the addon enabled. Compare equipment, skills, factions or money and currencies. The current selection is on the left. Use **Swap** to put the other character there. Hover gear for native tooltips where available. Click an item on the left for item actions, the slot name for today's upgrade finder, or a value on the right for that character's page. A missing observation is unknown. An empty slot requires a recorded equipment scan. Dates reflect saved observations, so log in to refresh an older alt.

## Gear timeline

The default horizon covers the next ten levels. Use **Horizon** to choose five, ten, fifteen or through level 60. **Slot** lets you test a particular ring, trinket or hand. **By level** orders items by projected level and then gain. **By slot** groups results by equipment position. **Dungeons** narrows to atlas dungeon drops. **Tracked** includes goals, favorites and plan targets with a positive score. At level 60 the timeline shows current positive gains.

The level tag includes known training and dungeon thresholds. Raid sources use the level 60 planning boundary. The bar compares the estimated point gain to the largest gain in the view before search. Click to inspect an item and right-click to toggle its goal. The model holds currently equipped gear, talent profile and scoring weights fixed. A new talent snapshot, different equipment or a level change updates the projection. Projected rows do not guarantee access, proficiency, quest availability, a drop or an auction price. Use **Find upgrades** for items usable now and unscored comparisons.

## Quest steps and private notes

Choose **Steps** from Quest details, click an active quest or use `/fabook walk 7` with a quest ID. **Walkthrough** displays the pickup, objectives and hand-in. Live objective counts come from the quest log when exposed. Without counts the UI keeps the observed completion flags. The [quest API structure](https://github.com/Gethe/wow-ui-source/blob/classic/Interface/AddOns/Blizzard_APIDocumentationGenerated/QuestLogDocumentation.lua) documents the optional input used by the collector. Reference positions remain approximate. **Chain** and **Map points** open the same records as the guide.

Use **Follow next step** on the current character outside combat for the guide's next available waypoint. It can point to a prerequisite first. Choosing a mapped row sets a fixed marker. **Route** toggles the quest in My route. When no point is known, use the quest text and map list. The addon does not move your character, accept a quest or select a reward.

Use `/fabook note Check the west entrance` for a private reminder. The **Note** button on Quest steps or Dungeon maps, and **Write item note** in item actions, attach a link. **Write → Remember this place** captures coordinates when selected. Type the note and press Enter. Opening a position sets the compass. Right-click removes a note. **Undo** restores the latest removal in this session if there is room. Keep up to 80 notes per character, each up to 240 UTF-8 bytes. A plain note up to 160 bytes can be added to My agenda. Control characters and chat markup separators are stripped.

All new features run inside the addon and use the same account SavedVariables. No external client, workbook, purchase service or network integration is required. The interface is player-operated. Review [Blizzard's UI Add-On Development Policy](https://us.forums.blizzard.com/en/wow/t/ui-add-on-development-policy/24534) before distribution.

## Client verification

1. With WoW closed, extract the ZIP into the Forever AddOns directory. Keep your existing WTF folder. Confirm version 3.5.0-beta.5, use `/fabook check` out of combat and look for 473 successful render checks. Use `/faberrors` for recorded errors.
2. Rearrange cards, set the start page, reload and compare an alt. Check another character's notes and card order for isolation.
3. Compare one projected item against the game tooltip. Revisit after changing talents, gear or level. Check a second ring slot.
4. Pick a quest with a numerical objective. Verify the count, completion, compass and hand-in against the game. Try leaving combat without switching pages.
5. Check a known dungeon floor against the client artwork, switch floors and compare a personal pin with the atlas. Verify a completed visit and any loot receipts against the actual outcome. Missing events leave gaps.
6. Open a profession and manually inspect reagent prices. Compare the displayed material requirement, budget and shopping estimate. Test both a fully stocked recipe and a recipe with an unpriced input.
7. Check large text and another theme. Repeat the render check and review [earlier client checks](Play.md#client-verification) before public release.

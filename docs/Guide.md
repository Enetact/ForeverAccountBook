# Quest guide, route builder and navigation

These tools run inside Forever AccountBook. The reference works without an external program, account login or subscription. The game controls movement, quest decisions, combat, purchases and group actions.

## Choosing a quest

- **For you** prioritizes observed turn-ins and active quests, then local opportunities, access steps and estimated gear gains. It considers faction, class, known race restrictions and level. For new leads it normally searches five levels below through three above. There is no XP-per-hour guarantee.
- **Near me** uses the map when available and zone names as a fallback. A quest's zone can differ from the place you pick it up.
- **Gear quests** checks the active comparison profile and recorded equipment. It shows positive estimated stat gains and filters new quests to records observed in Forever at a known suggested level up to three above the character. Older quests can still have useful rewards. A quest can be too difficult to solo even at its minimum level.
- **Access** links to the recorded steps for keys and attunements. Check **Account → Access & keys** separately before leaving town. Finishing a chain does not establish that you are carrying the key.
- **Quest library** includes other factions, classes, events, legacy records and entries without a known level. Search by ID to disambiguate quests with the same title. The [coverage table](QuestData.md) describes which records have objectives and coordinates.

Choose a quest to open **Steps**. **Chain** shows the current stage and linked earlier and later stages. The client may reveal a different order or extra requirements. When several possible earlier branches exist, review them manually. The add-on avoids sending you to an arbitrary unmet version. **Rewards** distinguishes choices, includes known currency and reputation, and opens an equipment comparison where the leveling engine has a candidate.

A recorded quest log entry is stronger evidence than a database match. The live waypoint is preferable to any reference location. A recorded objective can be the place where someone obtained credit and may differ from the location of a specific spawn. Some quests start from items. An empty spot on the map does not establish whether a quest is available.

## Following a route

**Route builder** offers Balanced, Gear quests, In log and Turn-ins. It starts at the current character's position and proposes up to six local stops. It favors short legs, ready turn-ins, existing work and useful gear. It looks for the earliest known unfinished stage, skips existing stops and excludes unconfirmed Classic coordinates. Each leg is a straight-line estimate. Roads, obstacles, elevation, hostile areas and travel time can change the best order.

**Add route** appends the preview without changing the order of existing stops. My route stores up to 60 quests per character. No quest is accepted or turned in for you. Review **Next stop** and choose **Follow**. A followed quest can change from pickup to an objective or a turn-in as the game reports progress. When no point is available the arrow clears instead of continuing to point to an old step. After completing a quest, choose the next one yourself.

## Maps and pins

Open **Zone map** for nearby starts, gear leads, your queued quests or personal places. Six markers fit per page. Overlapping points share a number with a plus sign. Use the list to choose an individual quest. The green square marks the player and a plus marks a set destination.

**WoW map art** below the panel identifies tiles from the installed game. AccountBook checks for changes to phased map art and tries another available resolution if a layer is incomplete. **Coordinate grid** keeps the pins and list usable when the client cannot supply the artwork. See the Forever client’s [map API definitions](https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_APIDocumentationGenerated/MapDocumentation.lua) and [map tile renderer](https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_MapCanvas/Blizzard_MapCanvasDetailLayer.lua).

On the logged-in character, outdoors and out of combat, choose which view you need.

| Goal | Action |
| --- | --- |
| Open the displayed zone in WoW | Select **World map** on the Zone map, [Activity map](ActivityMap.md), [Quest circuit](Circuits.md) or [Trails](Trails.md). Use `/fabook worldmap` for your current zone. |
| Check one quest before changing course | Ctrl-left-click a supported quest entry or use `/fabook questmap <id>` with its numeric ID. The [quest preview](QuestMap.md) marks the next known step with one gold **!** when coordinates are available. Check the quest name in case an earlier step is needed. |
| See logged quests while traveling | Use `/fabook questpins on` for World Map quest markers and `/fabook questpins off` to turn them off. Configure each map in [Map layers](MapPins.md). |

Opening a map or previewing a quest preserves both your manual Blizzard pin and AccountBook compass destination. Choose **Follow** when you want directions.

Use `/fabook way 48.2 63.5 Fishing spot` on your current map. Use `/fabook way 1429 48.86 41.66 Northshire` to include a UI map ID. Settings and saved places are local. **Place a Blizzard pin** explicitly replaces the game's existing map pin on supported maps. `/fabook clear` clears only AccountBook's compass. Drag the compass to move it, then click it to return to the quest or navigation controls.

The compass uses player facing. It can show cardinal text when facing is missing. The arrival radius is 12 yards when scale is known. The arrow pauses during combat. Different continents, restricted coordinates, instance floors and missing map dimensions can prevent a distance or arrow from appearing. No map route predicts safe travel.

The implementation uses the [Forever map API](https://wowaddons.gg/forever-api/C_Map), [quest log API](https://wowaddons.gg/forever-api/C_QuestLog) and [player facing convention](https://warcraft.wiki.gg/wiki/API%3AGetPlayerFacing). Feature availability depends on the client. See Blizzard's [UI Add-On Development Policy](https://us.forums.blizzard.com/en/wow/t/ui-add-on-development-policy/24534). This independent free add-on has no paid modules or background service.

## Live smoke test

1. Confirm the installed release version under Settings and run `/fabook check` out of combat. Expect 441 page and filter checks. Use `/faberrors` for caught exceptions.
2. Confirm a character's recorded level and active talent tree. Inspect a known quest reward, a class restriction, a turn-in and the next attunement step.
3. Stand outdoors. Compare your map ID and coordinates to the game map. Save a position, move away, turn, verify arrow direction and return. Check the arrow hides in combat and recovers afterward. Verify a missing marker clears stale directions.
4. Review nearby pins, click two stops in the same cluster and check a turn-in. Confirm the chosen stop after closing and reopening the window.
   - In **Activity map → Zones**, choose another zone and select **World map**. Compare the embedded pins to landmarks in the same zone. Return with `/fabook worldmap`.
   - Preview a known quest while following a different destination. Check the gold **!**, the earlier quest name if applicable, and preservation of the existing compass and manual pin.
   - Turn quest pins on, pan and zoom the World Map, then turn them off. Check that visibility matches the selected layers and restore your earlier settings.
5. Start and stop a [farm trial](Farming.md) outside combat. Compare the wallet, bag changes and recorded elapsed time with the character.
6. Confirm [group history](Social.md) starts off. Test opt-in and deletion with a party. Open the native group browser, manually search, return and compare the visible listings.
7. Log in to a second character. Check that routes, social preferences and places stay separate. Review the local error list once more.

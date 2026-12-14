# Activity map

Click **Hub** at the top left of AccountBook, or type `/fabook hub` or `/fabook activitymap`. The map gathers outdoor destinations from this character’s snapshots, local guides and saved locations.

## See the zone in WoW

Look below the numbered pins. **WoW map art** means the panel is drawing the zone with the installed game’s own map tiles. **Coordinate grid** means the client could not supply a complete layer. The same numbers, coordinates and list entries work in either view.

On **Current**, outdoors and out of combat, select **World map** to open the zone shown in the panel. For example, if you chose a neighboring zone under **Zones**, the button opens that zone. Use `/fabook worldmap` to open the zone you are standing in.

- **Preview one quest.** Ctrl-left-click a supported quest entry or type `/fabook questmap <id>`, replacing `<id>` with the quest number. A gold **!** marks the next known step. It can be a prerequisite. The preview leaves your compass destination and manual Blizzard pin alone.
- **Show logged quests.** Use `/fabook questpins on` to show mapped quests on the World Map. Use `/fabook questpins off` to switch off quest pins. Adjust World Map and minimap visibility in [Map layers](MapPins.md). The markers let clicks pass through to WoW.

See [Quest map](QuestMap.md) for the preview controls and [Quest guide](Guide.md#maps-and-pins) for compass directions.

## Find a destination

1. Start on **Map** to see nearby objectives and numbered markers. A matching entry in the list lets you select a marker when several share a location. Use **Locations** to read quest steps and reward hints.
2. Choose a specific activity with the toolbar filter or use **Layers** to hide categories from **All visible**. The nine categories cover logged quests, gear rewards, dungeon entrances, farm landmarks, trail stops, quest circuit stops, saved places, gathering notes and the compass. The dashboard works even when both native map overlays are off. Its layer controls leave the World Map and minimap settings unchanged.
3. Use **Zones** to preview other maps with matching locations. **My map** returns to the current location when available. If a filter leaves the current zone empty, check Zones before changing layers.
4. The default order favors turn-ins and potential equipment gains. Use the distance option for nearby stops first. A yard estimate requires a known position and reliable map scale in the same zone. Distances are straight lines and cannot account for terrain or transport.
5. The level toggle expands the farm and dungeon reference ranges. A farm landmark is a scouting suggestion. An entrance is an outdoor approach. Check availability and requirements in game.

## Use a pin or list entry

- **Click** to set the local compass on the current character outdoors after combat. Quest directions can point to the earlier step needed for a reward. A positive item score is an estimate against the character's gear.
- **Right-click** to inspect a quest path, dungeon board, farm route, trail or other source. You can review a saved character’s locations without setting a destination for the player.
- **Shift-click** to copy a position to the selected character’s trail. Each trail stays on one map. The saved stop is a snapshot, even if the quest later changes.

Quest steps require known coordinates. A linked marker can represent a prerequisite, and its hover text identifies the earlier quest when available. The reward filter includes qualifying logged quests. A quest circuit marker may be combined with its matching quest entry in the mixed view. Choose the circuit filter to examine circuit stops separately.

A trail can change while the map is open. If its stop has moved, select the refreshed entry. The old pin cannot redirect the compass to an unrelated stop. The addon never moves the character or accepts quests.

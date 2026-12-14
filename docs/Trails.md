# Trails

Build a route for one WoW map in **Track → Trails**. Each character can save eight named trails of up to 36 stops apiece. For a journey across zone boundaries, give each map its own trail.

## Try a gathering loop

1. Open **My trails** and type a name such as `Copper loop`. Press Enter. An existing name selects the saved trail. Names are limited to 48 bytes. The first stop you add also creates a default trail if needed.
2. In **Add stops**, choose **Add my position** or type `here Gate`. You can also enter `48.2 63.5 River bend` on the current map or `1429 48.2 63.5 River bend` with an explicit UI map ID. Use percentages from 0 to 100. The first stop sets the map. A position of 0,0 is treated as unavailable.
3. Use **Stop sources** to filter the list. Click a location from the compass, saved places, this character’s gathering notes, quest circuit or farm landmarks to copy it. Quest locations are snapshots and farm landmarks are approximate. A copied stop stays put when a quest advances or a source is removed.
4. Open **Map**. Click a numbered stop or its list entry to set the local compass. There are six stops per page. If pins overlap, use the list. Distances are straight lines between stops, excluding the trip to the first stop. The yard estimate is omitted when the client does not provide scale.
5. Choose **Next** or **Previous** when ready. **Tools → Loop at ends** wraps in both directions and includes the return leg in the length. Reaching a stop never changes the selection automatically.

The active character can record a live position or follow a stop in the open world outside combat. Manual coordinates and saved places also support planning on another character. If your compass already points elsewhere, stepping preserves that destination. Click a specific stop or the Compass card to switch deliberately. Editing, switching or deleting a trail leaves the current compass destination in place.

## Display while traveling

Choose **Tools → Map layers → Trail stops** and enable the desired surface under **Display**. Markers start off. Choose **Kit → Field bar → Modules → Trail** to display the selected stop number during travel. Opening **Map** returns to the selected stop's page.

## Change plans

- Right-click a stop on the map or click it in **Edit list** to move it, edit its coordinates or label, copy it to Places or remove it.
- Keep the `#` and stop number when editing the prefilled text. Enter saves the change. Escape clears the box. If the trail has changed, reopen the edit menu.
- Right-click a trail in **My trails** to rename or delete it. Deletion asks for confirmation. **Tools → Undo last edit** restores the last change for this character during the current session. Reloading clears undo history.
- Use **Tools → Map layers** to opt into numbered trail markers on the supported world map or minimap. These are independent of the Trails page.

## Chat commands

| Command | Effect |
| --- | --- |
| `/fabook trails` | Open the selected trail or add the first stop. |
| `/fabook trail Copper loop` | Create or select a trail by name. Both `trail` and `trails` accept a name. |
| `/fabook trailadd here Gate` | Mark the current position with an optional label. |
| `/fabook trailadd 48.2 63.5 River bend` | Append coordinates on the current map. |
| `/fabook trailadd 1429 48.2 63.5 River bend` | Append coordinates using an explicit UI map ID. |
| `/fabook nextstop` or `/fabook prevstop` | Step forward or backward by one stop. |

All trail state stays in this addon's character data. Directions do not account for terrain, floors or hazards. Travel and interactions remain manual.

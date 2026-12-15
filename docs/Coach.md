# Coach · Forever AccountBook 3.2 beta

Open **Coach** beside **Hub** at the top left, or type `/fabook coach`. Right-click **Coach** to edit the mini dashboard. Check the selected character above the page list. **Current** returns to the character you are playing. Saved characters use their own snapshots.

| If you want to… | Open | First action |
| --- | --- | --- |
| Find an upgrade you can get now | [Upgrade advisor](CoachGear.md) · `/fabook advisor` | Start with **Owned** or choose a slot. Right-click a result to see why it ranks there. |
| Spend your next 30 minutes well | Level coach · `/fabook coach` | Set **Time budget** to 30 minutes, then choose a priority. |
| Find a quest reward or a missing step | [Quest lens](CoachMap.md) · `/fabook lens` | Use **Log** or select a numbered map pin. Follow **Prior** to inspect an earlier link. |
| Remember a productive spot | [Gathering journal](CoachField.md) · `/fabook harvest` | Choose the profession, then record a **Hit** or **Miss**. |
| Compare two farming routes | [Farm profits](CoachField.md) · `/fabook profits` | Finish timed trials, then compare wallet changes separately from estimated material values. |
| Prepare for a dungeon | Run readiness · `/fabook ready` | Choose a wing. Resolve alerts before checking quests and loot. |
| Compare another specialization | [Build outlook](CoachGear.md) · `/fabook builds` | Choose a preview and inspect **Side by side**. Your character's active talents and saved plan stay in place. |
| Keep a few readouts on screen | Mini dashboard · `/fabook mini` | Choose **Panels**, arrange **Preview**, enable the first tile, then close AccountBook. |

## Build an itinerary

1. Choose **Leveling**, **Balanced**, **Gear**, **Gathering** or **Dungeons**. At level 60, new plans default to Gear and a previous Leveling selection becomes Balanced. Choose between 15 and 120 minutes.
2. Open **Settings** for group activities, nearby-only travel, gear review and gathering breaks. Solo is the default. Enable group activities to include group quests or reserve time for a dungeon. Select a profession under **Gather routes**.
3. Read the numbered steps in order. Each bar shows how much of the total budget you will have used by that step. Click a quest for details, right-click for linked steps, or Ctrl-click for the next known point on the World Map. The route uses the current quest log, saved paths, session exclusions and quest lead preference. It leaves the original Quest session budget, goal and manual order intact.
4. Check **Options** for alternatives and reasons a step was deferred. **Outlook** shows level ranges, quest leads and dungeon goals. Click a level range for quests or right-click for dungeons.

Quest time includes estimated work and a travel allowance. Direct distance cannot account for terrain. A gear review reserves two minutes for comparison. A local gathering break reserves ten minutes, with up to 30 for Gathering priority. The dungeon block reserves 45 minutes. Allow extra time for travel to the route, assembling a group and longer runs. The plan recalculates when refreshed. It does not automatically play, buy, queue, accept quests or equip items.

## Prepare a run

**Wings** suggests an in-range, unsaved dungeon when possible. It considers current location, the shortlist, active quests, gear leads and recorded access concerns. Browse the full directory for other choices. Right-click a wing to toggle the existing dungeon shortlist, or search for `shortlist`. The first tile names the selected wing. Click a wing to change that selection.

**Checks** puts alerts first, followed by unknowns and items to verify. The review count includes those three groups. Hover a row for evidence and click for details. A banked key, a missing shortcut key, a saved instance and a missing bag scan have different implications. Confirm the intended route, role coverage and reset with the group. A suggested level range cannot establish entry.

**Quests** includes linked quests, earlier steps and reward leads. Click for branches, right-click for rewards and Shift-click an earlier-step row to inspect its prerequisite. **Loot** puts the largest scored gains first. Open the full boss list for other items. Use **Run** to open the existing companion.

## Set up the mini dashboard

The display starts off. Choose one to six of the 14 readouts. Click a row in **Preview** to move it up, or right-click to move it down. Order wraps at the ends. The preview uses the same widgets as the live display at native size. Choose a live scale from 75% to 125% and one of six anchors, or drag the header. The addon's global position lock also applies.

Use `/fabook mini toggle` to switch the current player's display on or off. The display hides during combat, while the World Map is open and while the full AccountBook window is open. **Visibility** can also hide it in groups or instances. Use the minus or plus button to fold or expand it, and **…** to return to the editor. Click a live readout to open its tool. Right-click a readout to change panels. The existing quest tracker and field bar keep their own settings.

## In-game checks

1. Start WoW Forever with the beta enabled. Out of combat, run `/fabook check` and look for **473 / 473**. Inspect `/faberrors` for caught errors.
2. Open each Coach page. Check normal and large text, narrow UI scales, empty searches, hover text and page changes. Compare **Current** with a saved alt.
3. Compare one owned item, preview another spec and return to the original. Change talents when convenient and confirm the active label and gain estimates update.
4. Find a logged quest with a waypoint. Preview the numbered page on the World Map, move, close the map and check the compass. Confirm the filter and branch buttons still work when a quest has no coordinates.
5. Record a gathering check and undo it. Check a timed trial in Farm profits with and without fresh market quotes. Verify the wallet total remains independent of estimates.
6. Try a short solo itinerary, then a group itinerary. Inspect a dungeon's checks, quest links and item tooltips.
7. Enable, drag and fold the mini display. Open the World Map, return, then reload the UI. Confirm placement and choices persist and the other character's layout is unchanged.

The game's map art, secure actions, real event timing and coexistence with your other addons need a live client check. All tools run inside the addon. No account export, external service or workbook is required.

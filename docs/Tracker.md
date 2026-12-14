# Floating quest tracker

Type `/fabook hud` to show or hide your current character’s tracker. Open `/fabook track` for the full list and **Options**. The panel starts off and leaves Blizzard’s quest tracking settings alone.

## Pick your next stop

The **Smart list** puts the quest you’re following first, then pins, turn-ins, route stops and quests with a known distance. **My route** keeps your chosen order. To focus on a few quests, Shift-click them and turn on **Pinned quests only**. Each character can keep up to 20 pins. Completed pins stay in the **Pinned** list for review and disappear from the floating panel.

| On the panel | What happens |
| --- | --- |
| Click a quest | Open its guide. Hover for the full title, objectives, chain details and reward hints. |
| **Map** or Ctrl-left-click a quest | Preview its next known step on the [World Map](QuestMap.md). This keeps your current compass target. |
| Right-click a quest | Follow it on the compass or stop following it. If the step lacks a location, review the guide. |
| Shift-click a quest | Pin or unpin it. |
| **Zones** or **List** | Switch between zone groups and a single priority list. Click a zone heading to fold or expand it. |
| **<** or **>** | Change pages. A folded zone takes one place on a page. |
| **Guide** | Click for the full list or right-click for display options. |
| **−** or **+** | Fold or expand the panel. Drag its heading to move it when unlocked. |

A zone heading shows the number of quests and how many are ready to turn in. Groups follow each zone’s highest-priority quest. A zone may span several pages. The tracker uses guide zones and can fill missing zones from the current quest log. Quests without a known zone stay under **Unassigned**. Folded zones reset when you switch characters or reload the UI.

## Read the clues

- **Distance** is shown in yards when the client supplies it. A nearby quest within 100 yards gets a colored highlight. On clients without a quest distance API, `~50 yd` means an estimated straight-line distance to a live waypoint on the same map. Missing coordinates or map scale leave that estimate blank. Archived characters have no live distances.
- **Objective progress** gives every objective the same share of the bar. Finishing one objective and collecting three of five items for a second fills 80%. The item counter belongs to the first unfinished objective. The **Ready** label appears only when the quest log confirms completion.
- **Step 2/4** means the second quest in a recorded sequence. Hover for known turn-ins. A count marked **linked** covers earlier related quests, which can include alternatives.
- **Reward hints** can show a potential upgrade for the current character’s gear and build, a reward choice count, or a reference reward such as XP. Check the live turn-in panel before choosing an item.

## Adjust the panel

Under **Options**, choose two to six entries per page, toggle XP pace, increase text by one or two points, or set the background to 60%, 80% or 100% opacity. **Compact tracker** scales the panel to 85% and moves the hint line to the tooltip. **Restore tracker position** returns the panel to the left edge.

**Dungeon mode** cycles through **Hide** (default), **Compact** and **Show** during a detected party or raid run. **Show** uses your normal display preferences. The panel hides in combat in every mode. Display options apply across the account. Your quest pins and routes belong to each character.

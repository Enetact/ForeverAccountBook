# Reward choices

Open **Kit → Reward choices** or use `/fabook choices`. Complete a quest and open the reward dialog at the quest giver. AccountBook reads the offered items when the client makes them available. Use the game's own controls to choose a reward.

1. **Choices** follows the order of the game dialog. Look at the offered stack's estimated vendor value, inventory counts, likely equipment slot and weighted change from worn gear. Click a choice for details. Right-click a wearable candidate to preview it in Loadout lab.
2. **Details** shows the selected item's comparison, copies on this character, scoring profile, cash, XP and guaranteed item rewards when available. The quest link opens the guide. Guaranteed rewards stay separate from the alternatives.
3. **Recent** keeps the latest observed offer for up to 24 quests on each character. A saved offer means you saw a dialog. It does not tell the addon which item you took or whether you finished that quest. Close the live quest window to inspect earlier offers. Estimates use your latest gear and scoring weights.
4. **Options** enables the optional panel, resets its position or turns off future history recording. Right-click **Forget saved offers** to clear this character's history. The open dialog stays available until it closes.

## Floating comparison

The panel starts hidden. Enable **Reward panel** on the character you play. It appears only while the game offers item choices. A strip shows up to four choices in order. Open the full list to see additional choices. Drag the panel header unless your interface is locked. The close button hides this offer. Combat or leaving the dialog dismisses the strip.

## Reading results

- A positive score estimates a gain from one item with the current profile. Check your detected talent group, proficiency, set bonuses, effects and other requirements before deciding. An item flagged unusable by the dialog needs a manual check.
- A level tag indicates a projection. Future and unresolved items do not count as immediate upgrades. A two-handed candidate includes the off-hand cost. When a one-handed alternative would need a companion piece, compare both in [Loadout lab](Loadouts.md).
- For rings and trinkets, the simulation tries each replacement slot, checks known unique-equipped limits and reports the best valid scored result. It keeps the saved lab draft unchanged until you explicitly request a preview.
- **Top vendor** requires a known stack value for every choice and at least one positive price. Ties can share the label. It uses the merchant price per item multiplied by count. Binding, auction demand and potential use on other characters may affect your preference. A missing price displays as unknown.
- Delayed information gets up to three short retries while the same offer remains open. A later quest cannot inherit an earlier timer's results. Missing or restricted fields stay unavailable. A sold or moved item can remain in recorded inventory until its next scan.

## API references and client verification

Observation starts at [QUEST_COMPLETE](https://warcraft.wiki.gg/wiki/Event%3AQUEST_COMPLETE) and stops on [QUEST_FINISHED](https://warcraft.wiki.gg/wiki/Event%3AQUEST_FINISHED) and related transitions. The module checks [GetQuestID](https://warcraft.wiki.gg/wiki/API%3AGetQuestID), [GetQuestItemInfo](https://warcraft.wiki.gg/wiki/API_GetQuestItemInfo), [GetQuestItemLink](https://warcraft.wiki.gg/wiki/API%3AGetQuestItemLink) and [C_Item.GetItemInfo](https://warcraft.wiki.gg/wiki/API%3AC_Item.GetItemInfo) for the data exposed by the installed client. It never picks a reward, interacts with protected quest controls, equips items or sends messages.

Run `tests/test_rewardchoices.py` with Lupa's Lua 5.1 runtime for synthetic event and scoring checks. Before public release, verify a live turn-in with a wearable and a non-equipment choice, a quest with guaranteed items only, a delayed item link, panel positioning and visibility after closing the dialog. Cross-check the vendor totals and the game's actual restrictions.

# Loadout lab

Open **Loadout lab** with `/fabook loadout` to preview several equipment changes together. The lab never equips an item. Each character has one saved draft, separate from their active gear plan.

## Build an outfit

1. **Outfit** shows the 17 equipment slots in the paper doll. Select a slot to replace it. Right-click a slot to follow the item currently worn there. Unedited slots follow the most recent equipment scan.
2. **Pick item** lists candidates from the same equipment finder used by the comparison tool. The points beside an item are its individual score. Select one to recompute the entire draft. Right-click for item actions. The two current comparison choices appear first when they match the slot and level range.
3. **Stats** shows the weighted change from worn gear, inventory coverage, missing information and recognized stat changes. Select a flagged slot to replace its item. Open the scoring weights to change the priorities used by the lab.
4. **Presets** lists saved sets and class plans. Click to replace the entire draft, clearing omitted slots. Right-click to overlay only listed items. A plan uses its primary pieces. Choose alternatives individually. A draft based on a class plan keeps the character's current scoring profile.
5. **Save as new set** copies the proposed items into a numbered Lab set in the existing gear-set library. This keeps the selected plan in place. The usual limit of 20 saved sets applies. **Reset draft** goes back to following current equipment. **Undo last edit** restores one previous draft during the current login.

Turning on **Future levels** includes candidate items through level 60. Choosing a future item from another page or loading a preset that needs a later level enables the preview automatically. Turn it off to see which changes exceed your current level. Planning levels can include training gates or the source's acquisition level. The lab keeps current weights and does not predict future talents or skills.

## Read the comparison

- A two-handed main weapon suppresses the off hand. The draft charges the main replacement in slot 16 and subtracts the old off hand in slot 17, exactly once. Replacing the two-handed weapon restores the previous off-hand choice. Switch to a one-handed weapon before adding a second weapon.
- Either ring or trinket position can be edited separately. The lab checks class, slot, known faction and profession restrictions, training thresholds and known unique-item limits. The [Forever item API](https://wowaddons.gg/forever-api/C_Item) also supplies uniqueness category IDs and limits when available. Known conflicts block saving. Verify individual tooltips for missing restrictions and actual training.
- Each recorded copy in equipment, bags or bank can cover only one proposed slot. Coverage uses item IDs, so variants and enchants can differ. The simulation allows missing pieces and hypothetical extra copies of non-unique items. It cannot establish that mutually exclusive quest rewards or other sources are obtainable together.
- The same role weights and stat interpretation used by the upgrade finder apply to both sides. For example, a weapon worth 21 points replacing a main hand worth 10 and an off hand worth 6 gives a **5-point** increase. Off-hand weapon DPS contributes half of its applicable weight. A weighted point is a comparison score, never a predicted healing or damage increase.
- Missing item stats, unresolved equipment types, unknown random variants or incomplete weapon data can prevent a reliable gain. An unchanged item cancels in the difference even if its absolute score is unknown. **Partial scores** include only the scorable pieces on each side. **Comparable changes** totals only changes with both sides available. The remaining changes could reverse that subtotal.
- Recognized item stats exclude character base stats, buffs and talents. Inspect set bonuses, procs, enchant effects and caps separately. Hover over items and reopen the view to refresh client data. Bank and alt records reflect their last scans.

## Data and checks

Only compact item references, explicit empty slots, the selected slot and the level-range setting are saved in the draft. Equipment and custom sets remain independent. Stat weights, item scores and callbacks stay out of the saved draft. The lab recalculates when opened with the latest available item data.

Run `python tests/test_loadouts.py` with Lupa's Lua 5.1 runtime. The test loads every class plan, exercises both hands, paired and unique items, category restrictions, future levels, unknown scores, weights, the comparison picker, saves, resets and character isolation. Client-side icon rendering, tooltip availability and the behavior of newly released items still require in-game confirmation.

# Shopping list

Open `/fabook shop` to plan supplies for the selected character. The list recalculates from recorded inventory and the plans you choose. It cannot buy, sell, craft, equip, mail or move anything.

## Build a list

**Needs** starts with the active packing list, tracked item goals and planned crafts. Cycle the filter to see **All**, **Missing**, **Check** or **Ready**. Missing shows known shortages. Check includes unknown stock and shortages without a reliable quote. The two filters can overlap.

- Type `/fabook shop 2447 10` from chat, or use **Add** in the dashboard. Enter `2447 10` or paste an item link followed by `10` to set ten extra units. An ID or link alone sets one. Enter `2447 0` to remove the manual request and keep any underlying plans. Up to 80 manual item IDs are saved per character, with a limit of 99,999 extra units each.
- Click an item to review **Sources**. **Extra units** adds one with a click or subtracts one with a right-click. Hold Shift to change ten at a time. Use the item menu to add another unit from elsewhere in the addon.
- In **Options**, click to include or exclude a plan. Right-click to open the original plan. Raid supplies include suggestions for the selected role and individually adjusted targets. Enhancements use the active worn or draft plan. The skill route adds its projected casts to existing craft plans.

## How the list counts stock

A tracked goal of eight potions, an active kit requesting five and a raid target of ten produce a single target of ten. A separate request for two extras raises it to twelve. With four potions in bags, the shortage is eight. Including three recently scanned bank potions reduces the estimate to five.

Stock targets share the highest requested quantity. Equipped copies can satisfy the part of an item goal above the packing and raid targets. Reagents for saved crafts, skill attempts, enhancement items and extras are additional units. A cached recipe output never counts as finished stock. Turning off craft or packing demand leaves its existing stock protected. Change the original plan to release a reservation.

Bags are the default stock source. **Personal bank** optionally includes the selected character's bank. A scan must be less than seven days old. If a missing or outdated scan can change a shortage, the list shows a check instead of a precise purchase quantity. Incomplete recipe or packing reservations can also block an estimate.

**Other characters** shows recently seen quantities on the same realm and faction, omitting known bound stacks. It does not reduce a shortage. Inspect owners in **Bag atlas**, then use **Check reservations** to inspect packing and crafting claims. Check binding and access in game before relying on any transfer.

## Review spending

**Budget** prices the remaining quantity once per item using the character's observed market data. An expired quote, insufficient observed units at that price, an unavailable listing or an unseen item leaves the line unpriced. Check whole stacks and current listing prices in game. Observed unit prices cannot guarantee a purchase at that cost.

A **Priced subtotal** leaves out unknown costs. Enchanter services and incomplete plans appear separately for review. A complete estimate can be compared to the active character's fresh wallet after the **Gold ledger** reserve. Funds are unavailable for offline alts, during combat or when the wallet cannot be read. The reserve is a planning preference.

## Client checks

1. Track an item on the packing list and in goals. Verify that the higher target wins. Add three extra units, then remove them with zero.
2. Enable the personal bank and compare the remaining shortage with a recently scanned stack. Inspect an alt and confirm that its stock never reduces the estimate.
3. Review a saved recipe with overlapping materials. Toggle the craft source off and check that its reserved units remain protected.
4. Compare an observed unit price with the remaining quantity. Confirm that a shortage exceeding observed supply leads to a subtotal and no affordability claim.

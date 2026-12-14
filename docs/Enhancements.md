# Enhancement planner

Open **Track → Enhancements** or type `/fabook enhance`. Start with the talent label and the level of your selected character. A missing or tied talent tree can leave comparisons on the saved profile. See the [equipment catalog](Catalog.md) for the reference build and its coverage.

## Pick a piece

**Equipment** checks all 17 positions against the same level, item type, item level and role rules as the Slot finder. Click a position to inspect its options. Right-click a supported piece to skip or restore it. Skipped pieces stay outside totals and Shopping. Worn and [Loadout lab](Loadouts.md) draft selections are independent. Editing the plan never applies an enchant or changes equipment.

| Status | Meaning |
| --- | --- |
| Applied | The item link has the selected effect. Automatic selection keeps a matching earlier tier when available. |
| Missing | The item link shows no permanent effect. Shopping includes the selected suggestion. |
| Compare | Another effect is present. Select a swap explicitly in Options before it appears in Shopping. |
| Check link | No readable effect field. Verify in game. Missing information cannot create a purchase. |
| No match | The current level, profile and available equipment metadata yielded no supported choice. |
| Skipped | You temporarily excluded the piece. Right-click to restore its prior preference. |
| Blocked or Future | The simulated piece has an eligibility problem or needs a later level. Review it in Loadout lab. |
| Empty or Unscanned | The position is empty, covered by a two-handed weapon or awaiting an equipment scan. |

## Choose an effect

**Options** lists the suggestion, supported earlier tiers and eligible alternatives. A lower tier can make sense on an item you expect to replace soon. Hover for the effect, provider, recipe hint and known restrictions. Some enhancements require a service, a reputation reward or a turn-in.

For example, if your chest has no enchant, you can choose the recommended service or an eligible armor kit. Choosing one replaces the other in the plan. Click **Follow suggestions** to remove a manual override. Preferences follow a character's specific piece, item link, slot and specialization. A changed item or build uses the applicable suggestions again.

A draft uses your current level. Future pieces, blocked equipment and draft items without a readable effect field remain outside shopping estimates. Inspect the actual item before buying materials.

## Estimate supplies

**Shopping** groups identical consumables across all selected slots. If two pieces need the same kit and one spare kit is in your bags, the estimated purchase is one kit. Reservations for existing crafts and your active packing list are deducted before calculating available stock. Bank quantities are shown separately. Check those records before buying.

- Click an item for its recorded price history. Right-click to open the item menu, including craft planning and market watches.
- Click a service for the first matching position. Hover for the required enchanter and formula when known. Ask the provider about materials and fees.
- A missing, future-dated or week-old bag scan, uncertain reservations, incomplete price coverage or insufficient observed listing quantity can withhold the estimate. Missing observations never count as free supplies.
- **Review** separates the known item subtotal from the full shopping estimate. Service fees are unknown. A wallet comparison appears only when a complete positive estimate and a live balance are available for the logged-in player outside combat. Listings and actual prices can change.

## Client checks

1. Compare a worn item with a known enchant against its tooltip. Inspect a second item with no permanent effect and one without a readable link.
2. Select an alternative, skip and restore the slot, then switch between worn and draft equipment. Verify that no equipment, enchants or currency change.
3. Check a shared kit against actual bag quantities and an active packing reservation. Verify that a service prevents a complete price estimate.
4. Change specialization or level normally, refresh the scan and compare the offered tiers again. Run `/faberrors` after reviewing the pages.

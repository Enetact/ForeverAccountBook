# Training costs and recipe study

Compare the cost of **one crafting attempt** on a character. A color indicates a reference difficulty band. It cannot tell you how many skill points you will earn.

## Compare learned recipes

1. Log in on the crafter. Scan the character, open their profession window and let the learned recipe list load. Check the skill rank and cap against the profession window. Reopen it after learning new recipes.
2. Visit the auction house and open item or commodity details for reagents you need to price. The planner reads the character’s [Market history](Market.md) observations. It never sends a search or a purchase request.
3. Under **Training costs → Skills**, choose a profession. **Recipes** includes recorded recipes even if their threshold, material list or current rank needs a check. **Affordable** limits the list to potential training recipes with a known cash estimate within your selected spending limit. **Missing** explains incomplete coverage.
4. Click **Compare by** to cycle between cash to buy missing materials, full reagent replacement value and reference difficulty. Cost order uses the lowest known amount first. Difficulty order considers orange, yellow, then green. Equal cash estimates favor the earlier difficulty band, then lower full reagent value. No probability or future skill-gain multiplier is applied.
5. Click **Spending limit** to cycle through 100%, 50%, 25% or 10% of the recorded character balance, then bags only. This is a private comparison setting for the current session. It reserves no gold.

The optimizer reads learned recipes from the existing Trade book. It uses [Fieldwork](Fieldwork.md) thresholds matched to the spell ID or to an unambiguous legacy output ID. An unknown skill rank or cap, missing thresholds, gray difficulty, rank at cap, an unscanned bag, incomplete required inputs or interchangeable reagent slots excludes a recipe from Affordable. Check trainers, tools, specializations and the current difficulty in game before crafting.

## Inspect the numbers

**Recipe study → Overview** shows observed difficulty and the minimum known output per attempt. Missing yield remains unknown. It does not change the ingredient cost of an attempt. Recipes that produce an enchant or no inventory item may still consume materials. The calculation gives no credit for selling an output.

**Materials** combines repeated requirements for the same item. It deducts materials reserved for *other* planned recipes on this character from recorded bags. This recipe's own planned quantity is excluded from the reservation so you can compare different total batch sizes. Unmatched or partial plans show a warning. Bank quantities are visible for checking possible withdrawals and are excluded from spendable stock. Other characters' inventories and shared storage are available separately under [Supply plan](Supplies.md).

- **Cash to buy** prices each shortfall after available bags. Zero cash can still consume valuable materials.
- **Full reagent value** prices all required inputs, including ones already owned.
- A quote must cover the requested quantity at the observed low and still be fresh. For example, one available unit at 25 copper can price a one-unit shortage but cannot establish the full replacement cost of four units. Buying a whole stack can cost more than the estimate.
- Left-click a material for price history. Right-click to toggle the character's watchlist.

**Batches** shows individual scenarios, minimum known output and the largest known affordable total, capped at 999 attempts. Select a size for its combined Materials view. Check the skill color after each skill increase. These scenarios assume unchanged requirements and observed price depth. They do not predict how many attempts will be needed to reach a target rank. Every recipe is an independent alternative, so do not add together its spending allowance and that of another recipe.

**Compare** lists alternatives from the same profession. Use **Current craft plan** in Overview or Batches to explicitly adjust the existing plan. Left-click adds one cast, right-click subtracts one and Shift changes five. Selecting a scenario does not edit the plan. Review Shopping or Supply plan for the combined materials. These controls never craft, buy, sell or move an item.

## Verification

Run `python tests/test_training.py` with `lupa.lua51`. The test uses the addon's actual threshold table, trade planner and market quote rules with synthetic books and bags. In the client, verify one recipe against the current profession color, duplicate reagent totals, a stale price, bag and bank quantities, and a planned batch before relying on a comparison.

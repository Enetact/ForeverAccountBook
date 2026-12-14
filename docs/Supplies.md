# Supply plan and craft routes

Supply plan combines the account’s recorded crafting plans. Craft routes estimates how those materials could be produced. Both read the same per-character plans used by Crafting and Craft margins.

## Make a plan

1. Log in on each crafter. Open their professions, bags and personal bank. Open shared storage if the game supports it. **Supply plan → Crafters** lists recorded books and scan times. Search by profession, recipe name or product ID. Select a crafter to review that character's recipes.
2. Open **Craft routes → Products**. Left-click a recipe to inspect the output. Right-click to add a cast to the named character's existing plan. In **Ingredients**, click **Planned casts** to add one, right-click to remove one and hold Shift for five. The limit is 999 casts per recipe. A recipe with zero planned casts previews one craft.
3. **Ingredients** shows the selected recipe's inputs, known alternative makers, storage locations and other recipes using the item. Select an alternative to prefer it for eligible intermediate batches during this session. This leaves existing planned casts on their original crafter. Click the item heading to inspect its price history.
4. **Supply plan → Materials** totals direct ingredients for every planned cast. Hover for the recipes using them and each holder's recorded stock. **On alts** shows materials recorded outside the selected character, including quantities already allocated elsewhere. **Shortages** lists remaining direct needs before making any intermediate products.
5. **Craft routes → Steps** orders prerequisite crafts before their dependent products. Each step identifies the crafter, number of casts and minimum expected output. Hover for its input quantities. Extra intermediate batches are projections. They do not change any saved plan.
6. **Shopping** lists remaining inputs after expansion. Click an item for ownership and recipes or right-click to toggle it on the selected character's Market watchlist. The subtotal covers only gaps with a fresh, usable auction quote and enough quantity at that observed price. Review every unpriced line before spending gold.

### Worked example

Two planned blades each need three plates. A plate recipe produces at least two plates from four ore. One plate cast is already planned. With zero plates and eight ore in stock, the direct shortage is six plates. The expanded route uses the scheduled plate cast, adds two projected casts and requires 12 ore altogether. The shopping gap is **four ore**. A later craft can use any surplus from a batch. Each recorded unit is allocated once.

## Stock and transfer limits

**Separate** is the default. Each crafter draws from that character’s recorded bags and personal bank, then the one recorded shared vault. Check vault availability and withdrawal permissions. Mail, guild storage, auctions, worn items and key counts outside the recorded inventory never increase supply.

Switch **Use other characters’ stock** to **Pooled** for a session-only comparison. It permits other characters’ recorded materials and recipes in the calculation. The transfer rows show proposed movements, including shared withdrawals. Confirm binding, realm, faction, physical access, recipe restrictions and any transfer costs in game. AccountBook never sends, trades, crafts, buys or moves anything. A recorded stack can already be gone. Refresh both sides of a transfer before relying on totals.

## Interpreting uncertain results

- Planned outputs can feed another planned recipe. Reserve items for a separate purpose outside this calculation. The planner consumes explicit batches before adding extras. It prefers a maker chosen this session when eligible, then a local recipe. It does not optimize price or travel time.
- Minimum known yield determines the number of batches. Missing yield, partial recipe records, interchangeable required slots and missing outputs prevent automatic production credit. For an explicit plan, the calculator still shows recorded inputs and uses the first listed reagent option. Confirm extra requirements in game.
- A plan whose recipe is absent remains saved. **Crafters** identifies it as uncounted. Reopen that profession to recover the recipe. Missing storage scans, incomplete books, optional reagents, tools, cooldowns and special costs can all change the result.
- Circular recipes, more than 12 levels of dependency and more than 300 projected batches are handled as manual acquisition gaps. One batch here means a step containing one or more casts. Check those entries before acting on downstream steps.
- The per-character market quote must still be valid, including its listing time limit. The planner does not obtain new quotes. See [Market history and craft margins](Market.md).

Run `python tests/test_supplies.py` using Python with `lupa.lua51` to verify the account ledger, routing, partial scans, plans, market checks and transfer scenarios against synthetic character data.

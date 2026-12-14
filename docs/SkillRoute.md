# Skill route

Plan a profession milestone using one character's learned recipes, current rank, training cap, materials and observed prices. Each route is a scenario. A recipe's difficulty color does not establish a chance of gaining a point, and the addon cannot guarantee a number of attempts or an upper bound on spending.

## Plan a milestone

1. Log in on the crafter and open the learned profession. Check the recorded rank, cap and recipe scan in **Review**. Refresh the profession after training or learning a new recipe.
2. Open **Skill route → Goal**. Choose the profession by name. The default preview extends ten ranks or to the recorded cap, whichever comes first.
3. Click **Target rank** to increase the target by one, or right-click to decrease it. Hold Shift to change five ranks. **Milestones** cycles through the next five, ten or twenty-five ranks and the cap. Right-click **Milestones** to save the displayed target. Each profession keeps its own explicit goal. A saved target stays fixed when the actual rank rises.
4. Choose one, two or three attempts per point. The route budgets that number of attempts at each simulated rank, then advances one rank. These scenarios apply the same assumption to all colors. Real results may need fewer or more attempts.
5. Set **Recipe preference** and **Difficulty limit**. The default accepts orange, yellow and green. Orange only and orange plus yellow are available. Gray recipes never count.

The last chosen profession, ranking preference, difficulty limit and attempts per point are local to this character. No target or scenario changes crafting orders, the active packing list, inventory or gold.

## Read the route

**Steps** groups adjacent ranks using the same recipe, color and payment status. For example, a row labeled 38 → 40 models attempts at ranks 38 and 39. The next group checks difficulty again at 40. Hover for material totals and any known minimum item yield. Click for [Recipe study](Training.md) or right-click for that profession's current alternatives. A route ending early identifies a missing recipe, exhausted bag stock, color restriction or skill cap. The remaining ranks have no estimate.

**Shopping** totals repeated reagents across the full modeled segment. It separates input quantities, bag stock left after reservations and amounts still to find. Click for [Market history](Market.md) or right-click for [Alt supplies](Transfers.md). The latter can inspect an item without adding a request. Buy or transfer supplies manually and refresh bags to update the estimate.

**Review** explains ignored recipes, the separate Training budget, known purchase subtotals, pricing gaps and the furthest projected rank whose cumulative purchases fit that budget. The route can extend beyond the budget. Hover over **Attempts and cost** for a one-cast comparison using the same recipe sequence. Changing the scenario itself can change recipe choices, so totals can differ from this comparison.

## How the numbers work

- The route uses learned recipes whose complete, fixed reagent lists have matching [Fieldwork thresholds](Fieldwork.md). Missing inputs, interchangeable slots, unrecognized thresholds and future unlocks are excluded. Difficulty changes at the recorded yellow, green and gray thresholds.
- The planner reserves direct inputs of all existing craft plans, including planned casts of the same recipe, plus the active packing list. Route attempts are additional to those plans. A missing or incomplete reservation makes usable stock unknown. Only bags scanned less than seven days ago count. Bank quantities are shown for context. Reopen the bank before relying on them. The seven-day cutoff is a planning rule and cannot prove current possession.
- One running balance per material prevents counting the same bag units or observed low-price listings twice. Output from a planned cast receives no resale or material credit. Shortfalls require a fresh character-specific observation covering the cumulative quantity. An expired, unavailable or shallow quote leaves that line unknown. A known subtotal includes only fully covered lines. A complete route total requires every projected rank and every purchase cost.
- At each rank the planner favors fewer unknown purchase lines. **Difficulty** then favors orange over yellow over green, with lower cash cost breaking ties. **Lowest cash** reverses those two priorities. **Bags only** requires enough unreserved materials for the entire rank's batch. Remaining ties prefer the earlier gray threshold, then recipe key. The planner chooses one recipe per rank. It can miss cheaper combinations several ranks ahead.
- A zero-copper estimate still consumes materials. Verify actual auction lots, recipe availability, tools, trainers, cooldowns and skill colors in game. Prices exclude travel, training and other fees. No purchase, craft, auction search, order, mail or inventory transfer occurs.

For example, with ten units in bags, two reserved for a kit and two for planned casts, six remain. A modeled route using twenty units needs fourteen more. At four copper each, fourteen available units produce an estimate of 56 copper. A quote covering only six leaves the total unknown, even when no individual step needs more than six.

## Integration and verification

- `ns.SkillRoute.open(c, profession)` opens Goal. The optional profession is a name or recorded skill object.
- `ns.SkillRoute.rows(c, mode)` supplies the four views in order, with hints and an empty state where applicable.
- `ns.SkillRoute.summary(c)` includes the profession, recorded rank, goal, modeled endpoint, step and attempt counts, distinct missing material types and estimated copper cost. An unknown cost is nil. Check `unpriced` for missing stock or price evidence. The `partial` flag describes whether modeled ranks reach the target.
- Run `python tests/test_skillroute.py` with Lupa's Lua 5.1 runtime. The offline fixture uses the production Training, Fieldwork, Pack, Transfers and Market modules with synthetic observations.

# Alt supplies

Open **Alt supplies** on a character to find spare physical items on the same account. Set a target count on the active packing list or add casts in **Crafting**. Log into each character and open each personal bank to refresh the observations.

## Reading the four views

- **Needs** shows the quantity located against the shortage in bags. Click an item for providers or right-click for crafting. Hover to see the packing target, direct recipe reagents, scans and outstanding quantities.
- **Providers** shows each alt's own reserves, allocations to other characters, remaining spare stock and the quantity assigned to this character. Choose an assigned provider for the pick list. Right-click an alt to inspect their saved bags and bank. **Show all items** clears the item filter.
- **Pick list** includes pulls from your own bank and incoming and outgoing handoffs. Each row names the source and recipient, bag or bank number, slot and quantity to take from that stack. Click to check or uncheck the line on both characters. Right-click to inspect the recorded source. Check the item tooltip and actual stack before moving anything yourself.
- **Review** shows scan age, incomplete plans, incompatible routes and excluded stock. Open a character's saved inventory or crafting plan to investigate.

For example, a kit requires six cloth and two planned casts each require three. The character needs twelve in total. Two in bags leave ten short. Two more in a recently scanned bank and six unbound on an alt locate eight of those ten. A further two with unknown binding appear as manual checks. The item remains short until the evidence supports it.

## How assignments work

1. Add the active packing list and direct inputs of planned, learned recipes. Other packing lists and predicted crafting outputs are excluded. Use **Craft routes** to plan intermediate crafts. Add any desired intermediate casts explicitly.
2. Reserve each character's own bags first, then their bank. Keep restricted stacks first within each location. Items used locally can be bound. If a planned recipe is missing, partial or offers a choice of reagents, leave it out of the calculated target and withhold that character's outgoing stock until the plan is resolved.
3. Allocate remaining units in character name order. The selected character receives the same assignment from every view. Prefer recorded unbound stacks, then bags over bank, then larger stacks. Split a stack across requests only up to the observed count. This ordering is a planning convention. It can leave an earlier character fully supplied while another still has a shortage.
4. Require matching recorded realms and factions for handoffs. Exclude known bound items, equipment, quest items, keys and Reals. Items whose binding was unavailable can appear as **Check binding** after unbound supplies run out. They never count toward located quantities. Even an unbound observation cannot prove another character can receive the item.

Only bag and personal bank scans younger than seven days count. A missing, future-dated or older bag scan prevents allocations for that character. A bank outside this window contributes nothing. The cutoff is a planning preference. Scans can still be out of date or describe different moments. Reopen the relevant bank and refresh bags to reconcile changes. This view does not pool guild or shared storage, equipped gear, mail or auctions.

## Local checks

A checkmark records a manual review of one assignment. It does not change recorded stock, packing targets, craft plans or coverage. A changed source or recipient snapshot, reservation, binding state or assigned quantity can invalidate the mark. Marks expire after seven days. At most 120 marks per recipient are retained. These local marks use numeric source aliases and stack references, with no extra character names or account identifiers.

All calculations use the addon's local records. The addon never moves items, opens trade, sends mail, whispers anyone or contacts a service. The first manual check creates a local source alias when needed. Merely opening this view leaves inventories and marks unchanged.

## Integration

- `ns.Transfers.rows(c,m)` returns rows, a hint and an optional empty message for modes 1 through 4.
- `ns.Transfers.open(c)` opens Needs. Passing an item ID as the second argument opens filtered Providers, including inspection of items outside the current plan.
- `ns.Transfers.summary(c)` reports distinct bag shortages in `needed`, fully located shortage types in `covered`, assigned alts in `providers` and the alt assigned the most incoming units in `best`. The `steps`, `checked`, `verify` and `outgoing` counters reflect the full unfiltered checklist. Steps include personal bank pulls.
- Run `python tests/test_transfers.py` with Lupa's Lua 5.1 runtime available for offline regression checks.

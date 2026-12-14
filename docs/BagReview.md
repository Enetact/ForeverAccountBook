# Bag review

Open **Bag review** with `/fabook cleanup` after scanning your character outside combat. Use **Scan current** for the logged-in character. Log in on an alt to refresh that character. The advisor reads the selected character’s personal bags and never sells, deletes, picks up or moves an item.

## Recover space

- **Overview** shows observed free slots, the largest potential stack saving and the highest priced eligible item. The keyring is excluded. Specialty bags may restrict which items fit. A missing or week-old scan, or a timestamp in the future, suppresses price and merge estimates.
- **Combine** groups only entries from bags 0 through 4 with identical full item strings, a known matching bound state, the same confirmed stack limit, valid counts, and clear lock, readable and loot flags. Hover a row for a possible sequence in bag/slot order. The first ten moves are shown. For example, three compatible stacks of 5, 6 and 9 can occupy one slot at a limit of 20. No step is performed by the addon. Inspect stacks before acting. Changes in inventory or additional game restrictions can make a proposed merge unavailable.
- **Review** lists unprotected poor-quality items. A vendor estimate requires positive observed stack counts, full safety information, an unbound nonwearable miscellaneous junk classification, explicit non-reagent status and a known positive unit price. The total sums only eligible copies. If one stack has insufficient data, its whole item ID is withheld from the estimate. Entries marked **Verify** need a tooltip and bag check. Unknown values can reflect a missing client API, an old bag snapshot or incomplete item data. Vendor estimates are separate from the account wallet and market history.
- **Keep** lists manual and automatic safeguards, including manual entries for copies that have since left the bags. Click a manual entry to release that preference. The other safeguards stay active. Right-click an item in **Combine** or **Review** to keep all copies on this character. You can also choose **Keep in bag review** from an item menu. Manual entries are limited to 200 item IDs per character and only affect AccountBook suggestions. They cannot prevent normal game or other addon actions.

## Safeguards

The advisor checks gear, saved sets, the current plan and draft, learned recipe materials, packing lists, favorites, item goals, known access items, Reals, exposed quest flags and special storage. Same-realm, same-faction alts’ packing lists and tracked items are considered as well. Ordinary materials can still be combined when they have no separate reservation and meet the merge checks. Unknown future quests, hidden flags and unrecorded plans can still matter. Confirm the item’s purpose in game before any manual sale.

## Verification

The collector records only public stack and safety flags. The [generated container API reference](https://github.com/Gethe/wow-ui-source/blob/live/Interface/AddOns/Blizzard_APIDocumentationGenerated/ContainerDocumentation.lua) describes item and quest status fields. The [item API reference](https://github.com/Gethe/wow-ui-source/blob/live/Interface/AddOns/Blizzard_APIDocumentationGenerated/ItemDocumentation.lua) describes the stack limit, vendor price, type and reagent fields. The [item constants](https://github.com/Gethe/wow-ui-source/blob/live/Interface/AddOns/Blizzard_APIDocumentationGenerated/ItemConstantsDocumentation.lua) define the junk subclass. These are reference layouts. Field availability on the Forever client requires live verification.

Run `python tests/test_bagreview.py` with the Lua 5.1 bindings for Lupa. Before publishing, compare a partial stack, an intentional split and a poor item against the live bag tooltips, confirm that keeping a copy removes the suggestion, and compare the character’s bank and keyring against its available-slot count.

# Bag atlas

Open **Track → Bag atlas** or type `/fabook bagatlas`. Select the character you want to inspect. To answer “Who has this item?”, click a stack in **Bags** or **Bank**, then choose **Account stock**. You can inspect recorded positions on another character without logging out.

## Find a stack

- **Bags** shows the backpack, equipped bags and keyring when the game exposes them. The free bag count excludes empty keyring positions.
- **Bank** shows recorded personal bank tabs. Visit a banker on the selected character to refresh them. Check the scan date before leaving town.
- Click the **Bags** or **Personal bank** card to choose a container. Each view remembers its own filter for the session. Choose **All containers** to widen the search.
- Search by part of an item name or an exact item ID such as `#7146`. A search hides empty positions and keeps the recorded slot numbers. Clear the search to see the layout again.

Complete scans include empty slots. Older snapshots or inconsistent layouts show occupied records only. If no bank scan is available, the character's bank contents remain unknown. The atlas never guesses how many empty slots a legacy bag contained.

## Compare owners

Click a stack to see the selected character's bag, bank and worn totals in the side panel. Selection follows the item ID, so identical items in several positions count together. The account total adds quantities across all recorded characters. It includes equipped and bound items.

**Owners** sorts characters with recorded copies by quantity. The realm helps distinguish characters with the same name. A question mark marks a storage type with no recorded inventory.

- Click an owner to inspect matching stacks in that character's bags. The atlas opens bank records if there are no carried copies.
- Right-click an owner to prefer their bank when it contains a copy.
- An owner with only an equipped copy opens the **Worn** inventory view.

An incomplete record or a bag or bank scan at least seven days old deserves a fresh check. Totals may include stale copies. An item moved between characters can appear twice until both have been scanned. Check binding, realm and transfer restrictions in game before planning around a total.

## Watch supplies

Right-click a stack to add or remove the item from the selected character's **Watch** list. Each character can watch up to 36 item IDs. A watch stays on the list even when the recorded total reaches zero.

Click a watched item to open its owners. Right-click it to remove the watch. These controls only change the addon's local selections and watch list. They never move, sell, trade or destroy items.

## In-game checks

1. Compare a partly filled backpack, a second bag and the keyring with the game's inventory. Check the displayed free space.
2. At a banker, verify an occupied position and an empty position. Close the bank and check the saved tab again.
3. Search for an item present in multiple stacks, select it, then compare owner totals with the quantities in each location.
4. Watch the item, switch to an alt and confirm the watch lists remain independent. Check both owner-click actions and run `/faberrors`.

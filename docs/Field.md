# Quick jump and Slot board

## Find a destination

Type `/fabgo`, right-click the **Search** button or click **Quick jump** near the bottom of the Kit sidebar. Try a few examples.

| Input | Destination |
| --- | --- |
| `/fabgo calendar timers` | Personal timer controls |
| `/fabgo bank` | The last recorded bank inventory |
| `/fabgo slot board` | Gear suggestions for all equipment positions |
| `/fabgo loadout stats` | Stat differences for the current draft |
| `/fabgo @` | Saved characters. Add part of a name or realm to narrow the list. |
| `/fabook go` | Your pins, recent pages and suggested destinations |

Use the arrow keys, Tab, Shift-Tab or mouse wheel to browse. Enter opens a result and Escape closes the window. Right-click a page or filter to pin or unpin it. Each character has ten pins. Pin a particular page or filter instead of a temporary item comparison. For a specific item, use **Favorites**. Left-click the original **Search** button to search items and quests by name or ID.

When the book is open, Quick jump uses its selected character. With the book closed it starts from the character you are playing. A character result opens that character's journal. Quick jump closes when combat begins.

Three optional actions are available through the game's key binding interface. They open Quick jump, open the Slot board and toggle the book. The addon never changes your assigned keys. The packaging check verifies the three XML entries. Key registration and keyboard navigation follow the [WoW bindings format](https://warcraft.wiki.gg/wiki/HOWTO%3A_Use_Bindings.xml_to_create_key_bindings_for_your_AddOn) and [EditBox handlers](https://warcraft.wiki.gg/wiki/UIOBJECT_EditBox). Client behavior still needs an in-game check.

## Decide what to upgrade

1. Open **Kit → Slot board** or `/fabook board`. Check the talent label. An unavailable or tied tree can leave the book using a saved plan.
2. Each of the 17 positions shows its highest ranked qualifying improvement, or its current item when there is no positive scored suggestion. **Inspect** means some candidates need manual checks. **Either slot** means the same item is an alternative for both positions. You may own just one copy. Check the entire draft in [Loadout lab](Loadouts.md) before making decisions.
3. Click a slot for the comparisons that apply to that specific position. Click a candidate for details. Right-click it for item actions. Use **Pick slot** to compare another position. **Lab** opens your character's existing draft.
4. Click **Level range** to cycle through the current level, five levels ahead, ten ahead and through level 60. Projections compare against today's equipment, skills and scoring weights. Training, access and quest availability can change.
5. Under **Filters**, cycle the minimum positive score gain, set a per-item auction limit or use your recorded wallet. The cap applies to auction prices only. With a cap enabled, offers without a price are excluded. Vendor costs, Reals and material costs remain independent. A listing can change before you reach it.
6. Choose **Prefer current level** to prioritize present options. **Prefer owned** favors your bags and bank inside that range. Otherwise the largest positive point gain leads. For equally scored auctions the lower observed price wins. Toggle individual source types on the following pages.

Each gain compares one slot independently. The lab calculates the combined change. Score estimates depend on item data, talents and local weights. Unknown effects, training and server changes can affect usability. A quest can be a long chain and an auction item can sell. Open **Sources** or verify the item in game. The board shares item observations with the existing finder. Auction observations expire, and changes to profession scans refresh eligibility.

## Watch a position

Right-click a slot on the board or use **Watch** from its candidate list. The saved comparison belongs to this character. It includes the suggested item and source, score and observed price. A star indicates a watch. An exclamation point indicates a change. **Watch** compares those saved observations with the current results when you open the book. It does not poll the auction house or contact other players.

Open **Watch** to inspect changed slots. Click a row to accept its new baseline. Right-click to stop watching. **Seen** offers to update all watched positions. Changes to the talent distribution, scoring rules, source selection or range are labeled **New criteria**. A lost match suggests a recheck. The item may have expired, moved, stopped qualifying or been equipped.

## Client checks

1. Confirm version 3.1.0-beta.5 at login. Run `/fabook check` outside combat and inspect `/faberrors`. Expect 441 dashboard combinations.
2. Try searching for a filter and an alt, then pin a result and reopen the book. Test an optional key binding, combat suspension and a UI reload.
3. Verify a ring, trinket and weapon against the game tooltip and inventory. Test a newly spent talent point and a future level. Compare a watched position after changing your filters.
4. Use a real quest turn-in to verify [Reward choices](RewardChoices.md) and the optional panel. Choose the reward yourself in WoW. Confirm the panel closes with the dialog.
5. Start a five-minute [calendar timer](Deadlines.md), enable notices and verify the reminder. Visit your profession, mailbox and auctions. Check the next due event against the actual client.
6. Inspect [Bag review](BagReview.md) on a partial stack. Protect it from the item menu and verify the suggestion changes. Nothing is sold or moved automatically.

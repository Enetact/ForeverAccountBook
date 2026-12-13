# Crafting, storage and account economics

## Build a shopping list

1. Log in on a crafter, open their learned profession window, and wait for its recipes to appear. Repeat for each profession and character. Linked, guild and NPC views are skipped when the client identifies them.
2. On **Recipes**, left-click to add one craft. Right-click to subtract one. Hold Shift for five at a time. The limit is 999 casts per recipe. Changes affect only the selected character’s plan. To clear an entry, reduce the quantity to zero.
3. Open **Materials** for the combined requirements. Hover a row for a breakdown of the characters, storage locations and recipes involved. Two recipes using the same reagent share one stock count.
4. **Shopping** shows shortages after counting each recorded bag, personal bank and available shared vault once. For example, two planned crafts using three Silk Cloth each require six cloth. If the crafter has two and an alt holds three, the list shows one missing. Items shown as **Transfer** are on hand elsewhere.
5. Recheck quantities after transfers and crafting. The plan tracks casts. Crafting in the game does not consume the planned quantities automatically.

Calculations assume the first listed choice for interchangeable reagents. Optional materials and non-item requirements such as currency or tools need an in-game check. Each selected character's plan uses account stock independently. Two characters’ plans can claim the same supplies. Check binding, faction and realm transfer restrictions before buying. Closed banks and offline characters show their last observations. This feature does not queue or execute crafts.

## Inspect the economy

- **Mail** records visible inbox rows, attachment names and quantities, attached money, COD charges and approximate expiry after the inbox updates. Only the game’s loaded page is observable. Sender, subject and message text are omitted from saved data.
- **Auctions** captures owned listings when the game's owned-results event arrives. Open the auction house's own listings view and wait for it to load. A buyout or bid is a snapshot of the listing. Mail and listing amounts are excluded from cash totals.
- **Storage** displays account bank tabs when the client exposes them and confirms access. Visit individual guild tabs to refresh them. The active guild tab must be viewable and loaded. Guild contents are excluded from crafting supplies. Availability varies by realm and feature unlock.
- **Economy** combines last observed character balances and the 30 most recent recorded dates. Each daily change is the sum of the observed characters' last balance less their opening balance, using the prior recorded close when available. The first recorded day starts with the first reading. An unobserved character or a pending transfer can affect the result.

The add-on listens for game events and waits until combat ends to read available data. The user opens service windows and requests results through the game's UI. No automatic mailbox checks, auction searches, purchases, posting, withdrawals or chat messages occur.

## Development checks

The Lua 5.1 fixture in `tests/test_trade.py` exercises modern and legacy recipe signatures, linked and incomplete views, aggregated material costs, independent plans, partial scans, mailbox privacy, denied shared access, guild stock exclusion, delayed updates during combat and economic deltas. Verify the corresponding native windows on the target realm before public release.

API references include [Forever trade skills](https://wowaddons.gg/forever-api/C_TradeSkillUI), [recipe structures](https://wowaddons.gg/forever-api/TradeSkillUITypes), [mail events](https://wowaddons.gg/forever-api/C_Mail), [mail attachment fields](https://warcraft.wiki.gg/wiki/API_GetInboxItem), [auction records](https://warcraft.wiki.gg/wiki/API_C_AuctionHouse.GetOwnedAuctionInfo), [bank access](https://wowaddons.gg/forever-api/C_Bank) and [guild events](https://wowaddons.gg/forever-api/C_GuildBank).


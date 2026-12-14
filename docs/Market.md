# Market history and craft margins

## Record a price

1. On the character whose prices you want to use, open the auction house. Run a normal search and open the item or commodity results. Repeat for each reagent and crafted output you want to compare.
2. Open **Market history → Latest**. Click an item for dated unit prices and the observed range. Right-click to add it to **Watchlist** or remove it. A watch only marks the item for later review. Search the auction house again to update its price.
3. **Trends** compares the oldest and newest retained samples and sorts by the largest percentage change in either direction. The observations can be minutes or days apart. **Details** shows the dates, quantities at the observed low and each price source.

AccountBook reads loaded search results while the auction window is open. The game can also deliver events caused by another addon. AccountBook sends no search, post, buy or bid requests. It records asking prices. Completed sales, guarantees of availability and market-wide price averages are outside this view.

Each sample uses the lowest eligible unit ask among up to 300 loaded results. Commodity prices come from the unit price field. Item stack buyouts are divided by quantity and rounded up to the next copper. Equal-price quantities are combined. The collector excludes identified account listings, unknown ownership, bids without buyouts, pet variants, socketed variants and nonzero item suffixes. General browse summaries lack enough detail and stay outside price history. Compare the exact in-game tooltip before relying on a gear price, since a base item ID may cover several variations.

A newer empty or unusable detail result marks a previous quote **Unavailable**. Otherwise quotes become **Stale** after 30 minutes or earlier when the listing gives a shorter remaining time. An item can disappear sooner. A historical price stays visible with its status but cannot produce a current margin.

## Estimate one craft

Open the learned profession window again after updating the addon. Earlier snapshots may lack output quantities. Open **Craft margins → Recipes** and select a recipe to see **Costs**. Each row shows the observed price or the reason a price is unusable. Click an input or output to inspect its history. Right-click to watch it. **Missing** groups price gaps across learned recipes and puts the most common gaps first.

The estimate assumes one craft. Required quantities for the same item are combined. Owned materials count at their observed replacement value. Interchangeable reagents use the first listed option. Check alternatives in game.

- **Material cost** adds required units multiplied by the observed low for each input.
- **Gross proceeds** use the recorded minimum number produced multiplied by the output's unit ask.
- **Estimated margin** subtracts the selling fee, rounded up to a whole copper, and material cost from gross proceeds.
- **Break-even** gives the minimum per-unit sale price, rounded up, needed to cover those inputs at that yield and fee.

The fee starts at 5% as an editable scenario. On **Assumptions**, click the fee to cycle through 0%, 5%, 10% and 15%. Confirm the applicable charge in game. For example, four inputs at 50 copper cost 200 copper. Two outputs at 200 copper have a gross asking value of 400 copper. With a 5% fee, the estimated margin is 180 copper. The break-even unit ask is 106 copper.

Missing output identity or yield, partial recipes, unpriced inputs and too few observed units at the lowest price prevent a full margin. A subtotal covers only priced inputs. Optional reagents, minimum stack purchases, binding, tools, labor, deposits, failed sales and relisting are excluded. Confirm that the output can be sold and that there are still enough listings at the expected price.

Use **Shopping plan** in Costs to change the number of planned casts. Left-click adds one, right-click subtracts one and Shift adjusts five. **Shopping list** opens the existing account-wide stock comparison. Each character's craft plan and prices are separate. The displayed margin stays per craft.

## Storage and testing

Each character retains up to 180 item histories with up to 24 samples each. Updates within the same five-minute window replace a sample. Samples older than 30 days are removed on the next view or recording. Up to 40 watched items are protected from capacity eviction. Watches remain after their samples expire. Right-click **Clear price history** in Assumptions to erase this character's observations and keep watches and the shopping plan. The market history stores no seller names, owner IDs, auction IDs or raw listings.

The implementation uses the [Forever auction API](https://wowaddons.gg/forever-api/C_AuctionHouse), [recipe API](https://wowaddons.gg/forever-api/C_TradeSkillUI), [recipe output and reagent fields](https://wowaddons.gg/forever-api/TradeSkillUITypes) and the [legacy quantity function](https://warcraft.wiki.gg/wiki/API_GetTradeSkillNumMade) when available. Run `python tests/test_market.py` with `lupa.lua51` to exercise synthetic result events, pricing, expiration, per-character limits, margins and shopping changes. In-game verification should compare one stack buyout, one commodity tier and a known multi-output craft against the native windows.

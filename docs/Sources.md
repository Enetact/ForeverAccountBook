# Gear sources

Choose the character, level and slot, then check the source and its age before travelling or spending gold. The source status page counts observed equipment before class and level filters. Each count reflects a snapshot. An empty list can mean missing game data.

| Source | How to refresh | How to interpret it |
| --- | --- | --- |
| Quest | Open the log or view a reward dialog. | Choices are alternatives. Window previews disappear on close. A turn-in hides that quest's equipment. The bundled catalog may include quests outside your log. |
| Craft | Open that character’s professions. | Recipes reflect the last visible book. Verify materials and binding before planning a craft. |
| Auction | Open the auction house and browse gear, then open a result. | A browse minimum can differ from a buyout. Detail results use the lowest observed positive buyout among sampled listings after excluding owner and account listings. Check the seller and current price. |
| Vendor | Visit a merchant. | Revisit to refresh stock. A copper amount may cover only part of the price. Check token, currency and reputation costs. |
| Reputation | Refresh your standing in game. | The guide checks known faction ranks. Confirm unlocks and vendor availability in the game. |
| Raid | Open the guide and select a suitable level. | Bundled boss and raid data describe possible drops. Inspect the game tooltip before committing to a run. |

Auction observations expire after at most 30 minutes, or earlier if a listing supplies less remaining time. Per character, the addon retains up to 160 auction offers and 120 merchant offers. Vendor observations expire after seven days. The collector reads up to 300 rows per auction result set and 250 per merchant refresh. It never initiates a search, bid, purchase, sale or quest action. The game broadcasts auction result changes to addons, so other addons can affect observations while the auction window is open. Browse summaries identify the owner's listings but do not identify all account listings.

Only equipment with a recognized slot, name and minimum level is shown. A missing item cache entry can prevent a result from appearing until a later observation. Prices, guide entries and quest choices do not establish ownership. The upgrade planner handles equipped gear, bags and bank separately. Hidden quests, unobserved or filtered recipes and unknown server-side requirements may limit coverage.

## Implementation and verification

`ns.SourceItems(c, ceiling, slot, source, floor)` returns a filtered list. The last three arguments are optional. Treat returned records as read-only because the catalog shares immutable entries. `ns.SourceStatus(c)` returns status rows and a footer. Character observations are local to SavedVariables. The active reward dialog is temporary.

The collector uses the [Forever auction API](https://wowaddons.gg/forever-api/C_AuctionHouse), [item API](https://wowaddons.gg/forever-api/C_Item), [merchant API](https://wowaddons.gg/forever-api/C_MerchantFrame), [quest reward info](https://warcraft.wiki.gg/wiki/API%3AGetQuestLogRewardInfo), [quest item links](https://warcraft.wiki.gg/wiki/API_GetQuestLogItemLink) and [dialog reward info](https://warcraft.wiki.gg/wiki/API%3AGetQuestItemInfo). Unsupported events or absent API functions leave observations unavailable.

`tests/test_sources.py` exercises mocked Lua 5.1 events, item filtering, stale data, trade and reputation sources, raid slot mapping and catalog integration. In the game, independently compare a browse minimum and detail buyout, close the auction window, inspect a quest offer, and switch to an alt. Check price timestamps, choice labels, clear-on-close behavior and separation between characters.

# Faction goals and faction guide

The planner uses the selected character's standard reputation standings. Pins are local to that character. The add-on never changes the watched faction in Blizzard's interface or takes game actions.

## Set a target

1. Open **Faction goals → Overview**. Click a faction to open its guide. Right-click to pin its next rank or remove the existing pin. A faction without a recorded rank defaults to a Friendly goal. You can choose another target in the guide.
2. In **Faction guide → Standing**, choose a specific rank from Hostile through Exalted. The number beside it estimates the additional reputation needed from the last usable reading. The bar measures progress within the current standing.
3. Use **Pinned** for up to 24 individual goals per character. Reached goals remain pinned until removed so you can review their rewards. **Next rank** sorts factions with known, non-maximal progress by the points left on each bar.
4. Open **Rewards** to compare recorded rank requirements across factions. Right-click a reward with a known rank to set that rank as your goal. Click a scored piece of gear to open its comparison. Click an unscored item to track it through the normal item planner.

For example, if the character has 4,790 of 6,000 points at Friendly, the next rank is 1,210 points away. Under the standard ladder, reaching Revered would take 13,210 points. The calculation uses the observed current bar and the existing faction reward planner for intervening ranks. Special rules, incomplete bars and changing thresholds can affect estimates. An unavailable bar leaves the remaining points unknown. Reaching a standing alone does not establish that a particular item can be purchased.

## Plan the next activity

**Quests** lists the selected faction's matching quests with recorded base changes. Ready turn-ins and active quests appear first. Hover to see all listed changes, including losses to other factions. For example, *Bloodscalp Ears* lists +100 Booty Bay and −500 Bloodsail Buccaneers. When viewing Bloodsail Buccaneers, the same quest appears in the loss section. Open a quest for its steps or right-click to edit My route.

The guide filters known class, faction and race restrictions through the [quest guide](Guide.md). Completed one-time quests are hidden. Completed repeatable quests remain as leads marked for a reset check. In-game prerequisites, rank ceilings, event windows, bonuses and other restrictions can change the actual gain or availability. The guide does not assume a repeatable quest is ready.

**Gear** includes equipment, profession patterns, books and other rank-gated items. It combines the [existing faction reward routes](Rewards.md), client item requirements and [catalog](Catalog.md) merchant leads. Items with an estimated upgrade for the selected character are prioritized when the scoring engine can evaluate them. Other visible entries are references and may not suit the selected class, level, profession or specialization. A vendor lead without a reliable standing is marked **Check rank**. The first listed merchant or quest is one possible source. Check actual requirements and stock before spending currency.

**History** starts with the first valid scan. Subsequent checkpoints record changes to standing, rank or bar size. Gains and losses reflect the difference between scans. They cannot identify which specific activity caused a change. A signed total from the client supports comparisons across rank boundaries. Older records with only relative progress can be compared within a rank when the bar size is unchanged.

## Coverage and limitations

The December 13, 2026 snapshot targets WoW Forever 1.60.1.71346.

The [December 14 hotfix](https://worldofwarcraft.blizzard.com/en-us/news/24315281) confirms that **Encrypted Twilight Texts** (8319) is unavailable. The Cenarion Circle list keeps **Secret Communication** (8318) as a one-time gain. Repeat **Still Believing** (8324) for a chance at a mailed recipe. The planner does not count it toward Cenarion Circle reputation.

| Reference | Count |
| --- | ---: |
| Indexed factions | 53 |
| Factions with signed quest changes | 50 |
| Signed faction and quest pairs | 4,448 |
| Quests contributing at least one change | 3,714 |
| Items with an explicit client rank requirement | 518 |

A single quest can affect multiple factions. The additional existing catalog leads and selected reward guide entries are merged by faction and item ID. Recorded standings outside these references can still receive pins and progress history. The client may omit undiscovered or collapsed factions. Expand the faction in game and rescan the current character. A previously observed faction omitted from a later scan retains a **Last known** reading. A missing reputation record is never interpreted as Neutral.

Saved data is limited to 32 change checkpoints for each of the first 128 observed factions per character. Additional factions remain browsable even when history storage is full. Repeated scans without a change update the observation time without adding more history. Pins, targets, recorded standings and history stay within the individual character's SavedVariables. A localized client can match the reference by faction ID even when the displayed name changes. Without an ID, the planner uses an exact English reference name or keeps a separate name-based record.

## Data sources and maintenance

The collector uses [C_Reputation.GetFactionDataByIndex](https://warcraft.wiki.gg/wiki/API%3AC_Reputation.GetFactionDataByIndex) when available. The guide uses the [bundled quest records](QuestData.md) and [EverlookDB's public client item table](https://everlookdb.com/downloads/items.json) with explicit standing requirements. See [EverlookDB credits](https://everlookdb.com/credits.html). Game content belongs to Blizzard Entertainment.

Data from [Efficient Games](https://efficient.games), licensed under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). The numeric faction index uses [EG Link's WoW Forever client observations](https://github.com/JIVESCORP/eg-link-output-wowf/tree/43c4fad7a951768df74451aa78a1afc411db26d8/data/wowf). Matching quest IDs and English titles establish faction IDs for the signed reputation entries. The original records were filtered, joined to the bundled quest data and grouped by faction. The existing reward list supplies the remaining IDs. The [Warsong Gulch faction reference](https://www.icy-veins.com/wow-forever/warsong-gulch-pvp-reputations) distinguishes Silverwing Sentinels and Warsong Outriders.

The packed quest links in `Renown.lua` avoid loading details for every quest when opening the overview. Each link pairs a numeric quest ID with a signed amount. Update these links whenever the quest snapshot changes. The item table stores faction ID, required standing, item ID, name, source hint, profession and minimum level. Preserve attribution when refreshing reference data.

Run `python tests/test_renown.py` with Lupa's Lua 5.1 runtime installed. It cross-checks every signed link against `QuestData.lua` and exercises all eight views, incomplete snapshots, filters, losses, cross-rank history, character isolation, goal limits and real catalog comparisons with synthetic characters. The tests cannot validate live faction availability, recent hotfixes or current merchant stock.

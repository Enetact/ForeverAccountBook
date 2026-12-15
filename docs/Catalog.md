# Equipment and enhancements

Forever AccountBook includes a WoW Forever 1.60.1.71346 snapshot dated December 13, 2026. It works entirely inside the add-on. The equipment catalog supplements the [dungeon and raid atlas](Atlas.md) and the [specialization plans](BiS.md). The upgrade view combines these references with what the character has seen.

## December 15 corrections for build 71427

[Blizzard’s hotfixes](https://worldofwarcraft.blizzard.com/en-us/news/24315281) changed most first-phase raid rewards. This update revises **212 existing IDs** across 203 raid, five crafted, three quest and one dungeon item. It changes 145 item levels and 35 weapon DPS values. All acquisition rows and planning levels are retained. Draconic Infused Emblem is unique-equipped and the two Conviction quest headpieces are restricted to priests.

The [wow.gg changes](https://wow.gg/guides/wow-forever-item-buffs-december-2026) and [MaxDPS build report](https://maxdps.com/forever/patch-notes/1-60-1-71427) share 211 IDs in the catalog. The only reported change to Gharalis’ Nightmare affects undead targets and does not enter the general stat score. Wildstalker’s Spaulders and the Emblem were checked separately. Use exact item IDs to distinguish crafted ranks. The [Frozen Shoulderpads](https://maxdps.com/forever/items/frozen-shoulderpads) and [Gorget of Remorse](https://maxdps.com/forever/items/gorget-of-remorse) tooltip values resolve different reported intellect and spirit values.

For these level 60 rows, the catalog stores hit and crit percentages using 10 and 14 rating points per percent respectively. Expertise and haste stay in rating points. Healing totals include the shared spell component only once. School-specific effects remain separate. Encounter-only effects, target-type bonuses and temporary procs do not contribute to general scores. DPS is rounded to one decimal.

Spell bonuses on seven caster weapons could not be reconciled across the change reports and tooltips. These are item IDs 228166, 278209, 278221, 278229, 278551, 278664 and 278668. Caster and healer comparisons use cached game stats where available and withhold the score when the bonus is unknown. Inspect the tooltip and reopen the list. The comparison does not request uncached items in bulk.

## Coverage

The catalog contains **9,931 distinct equipment IDs** and **10,226 item and source associations**. At least one record exists at each suggested character level from 1 through 60. A single item can have multiple quest routes. Numbers describe this reference snapshot and do not predict how many upgrades a given character will see.

| Acquisition route | Associations | Details |
| --- | ---: | --- |
| World | 3,406 | Drops, chests and fishing. Variable suffixes need a live item roll. |
| Quest | 2,312 | Quest ID and name, often zone, faction, class and a previous quest. |
| Dungeon | 1,297 | Item metadata for comparisons. The atlas supplies the actual dungeon source rows. |
| Craft | 1,262 | Profession and known skill rank. Bind-on-pickup crafts require the character to make the item. |
| PvP | 814 | Rank and faction merchants. Check changing rank and currency rules in the game. |
| Vendor | 486 | Merchants, set exchanges, Reals and other special purchases. |
| Reputation | 405 | Faction quartermasters, battleground rewards and explicit standing requirements. |
| Raid | 244 | Phase 1 atlas matches with equipment metadata. Raid suggestions start at level 60. |

Most items have one selected route. The reference gives priority to atlas matches, verified quest links, professions, merchants and then world loot. For example, an item that drops and is also sold may have only a merchant entry. Multiple quest routes and both factions are retained when the data supplies them. More than one vendor can carry an item and some alternatives are missing. Access can depend on race, profession specialty, reputation, battleground rank, quest chains, turn-ins, vendor stock or server progress. Verify these before traveling or spending.

* A priest looking for a chest at 52 can find **Robe of Winter Night** through Tailoring. Its Shadow and Frost bonuses stay separate from general spell damage.
* **Mark of Fordring** has no item minimum in this snapshot. Its quest route starts at 52. Completing quest 5944 hides this route while retaining the item metadata for comparisons.
* **Channeler's Ring** is listed at 75 Tarnished Undermine Reals. Reals and the optional base copper price use distinct fields. Vendor discounts and live auction prices can differ.
* A random item such as **Durable Shoulders** has a variable suffix. Inspect the actual link in a bag, bank or listing before assigning value to its rolled stats.

## Enhancement advice

The Enchants view uses the selected character's equipment snapshot, specialization and level. The reference provides **116 choices** across head, neck, shoulders, chest, legs, feet, wrists, hands, back, main hand, off hand and ranged equipment. Some slots, weapon types and levels have no compatible choice. It covers a selection of permanent effects. Temporary oils, stones and poisons are outside this list.

The level bands for enchanter services are spending suggestions. **Enchanting 210** means the provider's profession skill. It does not imply that the wearer needs Enchanting. For services, inspect the row for the spell ID and the trainer or a formula hint. Recipe sources can change between phases, and one named source may only be available to the opposite faction. Ask another enchanter if necessary.

The list treats profession kits, scopes, arcanums and shoulder enhancements as physical items. Click **Track** to add one as a goal. Services use a separate display because the apparent scroll items in this client snapshot are flagged for PTR use. No item is purchased, applied or replaced by the add-on.

* A level 30 caster with a chest at item level 15 qualifies for **Mystic Heavy Armor Kit**. A chest at item level 14 still gets **Mystic Medium Armor Kit**. Where item level is unknown the add-on skips kits with a minimum target level.
* A level 60 caster using a staff can compare **Mighty Spell Power**. A healer using that staff sees **Mighty Healing Power**. Shields, off-hand focuses and a second melee weapon use separate rules.
* A hunter's bow can take **Sniper Scope** at level 40. Wands, thrown weapons and relics are excluded. Crossbows only show a scope when its item text specifically allows crossbows.
* The same piece can have several recommendations. Choose one permanent enhancement. **Applied** requires the exact effect ID on the recorded item link. **Compare** indicates an existing different effect. **Check link** means the snapshot could not establish the effect. A recommendation alone never establishes a benefit over an existing effect.

Recommendations use role and level heuristics. They do not simulate encounter duration, stat caps, proc uptime, consumable budgets or every build variant. Re-check in-game tooltips for final eligibility and pricing.

## Data and attribution

Equipment, quests, crafting spells and enchantment facts come from the public [EverlookDB WoW Forever client downloads](https://everlookdb.com/data.html) for this build, specifically the [items](https://everlookdb.com/downloads/items.json), [quests](https://everlookdb.com/downloads/quests.json), [spells](https://everlookdb.com/downloads/spells.json) and [enchants](https://everlookdb.com/downloads/enchants.json) tables. See [EverlookDB credits and licenses](https://everlookdb.com/credits.html). Game content belongs to Blizzard Entertainment. This independent add-on is unaffiliated with Blizzard or EverlookDB. The shipped files contain selected, normalized game facts and original filtering and recommendation rules. No collector, remote service, API key or external client is required.

The [Forever atlas references](Atlas.md) supplement boss and location data. Useful cross-checks include [Mystic Heavy Armor Kit](https://www.wowhead.com/forever/item=252452/mystic-heavy-armor-kit), [Mighty Spell Power](https://www.wowhead.com/forever/spell=1248607/enchant-2h-weapon-mighty-spell-power) and the [Forever PvP rewards overview](https://www.wowhead.com/forever/guide/pvp-overview-ranking-rewards). Availability flags in a client table can include legacy, seasonal or unreleased records. The catalog removes internal, unobtainable, unnamed and unsupported equipment and excludes selected legacy raid quests and recipes. The remaining list has not been independently verified on every realm.

## Maintaining the data

`Catalog.lua` keeps compact rows grouped by equipment slot and ordered by acquisition level. Each line contains the fields below in order, separated by a vertical bar. Keep strings free of line breaks and vertical bars.

```text
itemID | level | classMask | sideInitial | source | name | ilvl | quality | icon
classID | subClassID | inventorySuffix | where | extra | side | classList
questID | copper | Reals | flags | profession | stats | requiredLevel
```

The class mask represents supported equipment types and explicit class restrictions. Its tokens appear beside the reader in the Lua file. Flags identify unique items, bind-on-pickup, bind-on-equip and variable rolls. Stats are comma-separated key/value pairs. Percentage hit and crit use the Pct suffix. Healing and spell damage have independent keys when they differ. School-specific damage is recorded where an explicit school and amount are available. Missing stats, set effects and proc values can affect comparisons.

`ns.CatalogItems(character, ceiling, slot, source, floor)` queries the indexed rows. Supply nil for optional filters. The class, faction, completed quest list and level limit filter known restrictions. Both ring and trinket slots share their respective indices. An eligible dual wielder can also find compatible one-hand weapons for the off-hand slot. `ns.CatalogByID(itemID)` returns shared metadata from the first route, including atlas matches. Callers should leave these shared rows unchanged.

`requiredLevel` is the item requirement and can be zero. `level` is the planning threshold. Quest routes use the greater of the item requirement and quest minimum, falling back to the listed quest level. Where no requirement or usable level is supplied for other items, the catalog can estimate the threshold as item level minus five, limited to 1–60. `ilvl` is the item level itself. These values have different meanings.

`Enchants.lua` keys effects by target type and enchant ID. Armor kits use item IDs as the table keys and store their effect IDs separately. An item ID, spell ID and enchant ID cannot be substituted for one another. Keep spending suggestions separate from actual item and player gates.

After changing the reference data, run `python tests/test_catalog.py` with the Lua 5.1 Lupa dependency installed. Update the coverage assertions and spot checks with any validated changes. The offline test reads every distinct ID and exercises every specialization profile at several levels. It cannot verify live merchant stock, recipe availability or client rendering.


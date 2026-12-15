# Upgrade suggestions

Choose a character. The header shows the active or saved point split in talent panel order. The gear suggestions follow the largest committed tree, including the At 60 view. A manual BiS plan stays separate. Compatible variants, such as Feral Tank, can be selected in BiS plans. When a tree supports multiple roles the split alone cannot determine which role you play. A tie, zero points or unavailable data displays **Plan only** with the fallback profile.

The scanner reads the active combat group via [C_SpecializationInfo](https://wowaddons.gg/forever-api/C_SpecializationInfo), maps each node to its display group and sums committed ranks via [C_Traits](https://wowaddons.gg/forever-api/C_Traits). The tree order follows the [Forever 1.60.1.71346 class panels](https://zephras.com/data/forever/enUS/talents/1.60.1.71346.json). It refreshes after login, group changes, level gains, talent updates, combat and opening Find upgrades. Changes within a tree update the totals. Gear scores use the build's role and stats, without a simulation of individual talent effects.

In **Find upgrades**, click an item to pin it. Right-click a dungeon drop to open that instance in the atlas. In **Slot finder**, click to open the comparison and right-click for actions. The add-on leaves equipment, purchases and quest decisions to the player.

## Getting a comparison

Open **Slot finder → Gear** and choose the exact slot. Choose **Everything** to include sidegrades and downgrades. A ring can be stronger than Ring 2 and weaker than Ring 1. The comparison always uses the slot you picked. Without an explicit slot the finder favors an empty ring or trinket slot, then whichever has the lower recorded score. A second copy of a non-unique ring or trinket can appear when viewing its other slot. Known unique items and copies already in storage are excluded from shopping suggestions.

**Best by slot** summarizes the highest estimated gain for each suggested replacement slot. The broad search favors items with a relevant stat or a plan match. Inspect an exact slot for alternatives with fewer recorded stats, situational effects or a negative score. Try a specific source to narrow the list.

| Source | What to check |
| --- | --- |
| Owned | Bag number and slot, or the last personal bank scan |
| Dungeon and Raid | Instance, encounter and level, then current lockouts |
| Quest | Reward choices, minimum level and whether the quest is still available |
| Craft | Profession, required skill, binding and whether a crafter knows the recipe |
| Auction | Latest observed listing or browse minimum, stack size and actual buyout |
| Vendor, Reputation and PvP | Vendor location, stock, faction standing, prices and required currencies |
| World | Recorded area or creature and any random item suffix |

Collected offers supplement the bundled catalog. Visit a merchant, inspect quest rewards, open professions and browse the auction house to refresh observations. Check **Sources → Activity** for coverage. An observed price can expire or change. The [trade notes](Trade.md) describe the live data used by the add-on.

## Find upgrades

**Now** checks recorded bags and personal bank contents against equipped slots. It favors a known plan target, alternatives, empty slots and increases in the build's estimated stat score. The row shows where to find the item. Hover for the comparison. Visit your banker to update storage. An item that is worn already is generally omitted. A character without a gear snapshot needs a scan first.

**Dungeons** considers unowned items in the level range of each dungeon. It puts a matching instance first, then dungeons in the character's recorded zone. Within those groups it favors selected targets, empty slots and apparent gains. A suggested item's displayed stat is an attribute of that item. For instance, the [Royal Diplomatic Scepter](https://www.wowhead.com/forever/item=9457/royal-diplomatic-scepter) from Dark Iron Ambassador in Gnomeregan offers up to 75 healing and 25 spell damage at level 30. The actual gain depends on both the existing weapon and any companion off-hand.

**Soon** looks ahead five character levels. The displayed level uses the later of the item requirement and the dungeon's suggested starting level. Newly available loot in a dungeon the character can already visit can appear here. Level windows are planning estimates. The route excludes raids and some opposing-faction city locations. Names for zone matching come from the English atlas. Other client languages still receive the level-based route.

**At 60** shows unequipped targets from the active set or specialization plan, including recorded ownership, known costs and enchants where available. Check the [plan notes](BiS.md) for assumptions. Custom sets use the selected class profile for role weighting.

## Scoring

Choose **Scoring → Style** for the selected character. **Auto** starts with the role of the active specialization or fallback profile. **Healing**, **Damage** and **Tank** change role priorities. **Solo** gives extra credit for survivability and sustained damage. **Mana** emphasizes Intellect, Spirit, mana and regeneration. **Survival** prioritizes health and mitigation. **PvP** gives greater weight to Stamina and player combat stats.

Open **Scoring → Weights** to override individual multipliers. A left-click adds 0.1, a right-click subtracts 0.1 and Shift changes the step to 1. Alt-click to restore the preset for a stat. Zero disables its contribution. Overrides persist across style changes on that character. The preset numbers are AccountBook estimates. Adjust them for your own build and rotation.

Each known stat contributes its amount times its weight. The difference between new and old points determines the estimated gain. For instance, a Holy Priest with Intellect weighted at 1 replacing a +4 Intellect ring with a +7 Intellect ring gains 3 points if everything else is equal. The displayed +75% compares those two item scores only. It does not predict a 75% increase to healing. Empty slots and zero scores have no percentage baseline.

**Upgrade**, **Sidegrade** and **Downgrade** indicate a positive, unchanged or negative score change. **Compare** calls for an item check, including when information is missing or another piece would need to change. **Target** can identify an unscored item from a plan. **Future** identifies a later level. Hover to see the item being replaced, recorded stat differences, the source of the stats and known limitations.

Healing prioritizes healing bonuses, Intellect, Spirit and mana restoration. Caster builds use spell damage and relevant schools. Physical builds favor Strength, Agility, attack power and weapon DPS where appropriate. Tank comparisons include Stamina, armor, defense and avoidance. General spell power counts once. Percentage bonuses and ratings use separate weights. Off-hand weapon DPS receives half the main-hand weight. Druid weapons contribute their stats without a default weapon DPS bonus. A two-handed candidate is compared with the combined hand slots. When replacing a two-handed weapon with a one-handed setup, inspect both pieces together. The finder leaves the combined gain unknown until the pairing is established.

The scores are estimates. A role-relevant item with incomplete comparison data can appear in the route as an inspection candidate. The game client may omit effects from its item stats. Set bonuses, proc rates, situational modifiers, cooldowns, random affixes, hit caps and personal playstyle can outweigh the estimate. Confirm the final tooltip and any quest, class, profession, reputation, faction or equipment restrictions. Characters with different training may have different usable gear.

The add-on checks the recorded character's class, level and weapon or armor type where available. For the active character it also checks equippable status for owned items and filters candidates with red game tooltip lines when those APIs return usable data. A missing check is inconclusive. Offline characters use their recorded levels and inventory. A bank observation can go stale. When an item cannot be classified or has no reliable level, it can be absent from Now until a later scan.

## Data sources and checks

[Forever's item API](https://wowaddons.gg/forever-api/C_Item) provides item metadata and cached stats. [Tooltip information](https://wowaddons.gg/forever-api/C_TooltipInfo) supports additional checks. [Forever weapon proficiencies](https://azeroth.wiki/forever/guides/weapons-each-class-can-use) inform the class and level filters.

The 1.60.1 snapshot in `Upgrades.lua` contains partial raw stat hints for 860 dungeon item IDs. These compact numeric facts are drawn from the [TimeSaver dungeon tables](https://timesaver.gg/tools/wow-forever/dungeon-loot), including [Gnomeregan](https://timesaver.gg/tools/wow-forever/dungeon-loot/gnomeregan), and [Forever Compass](https://wowforevercompass.com/dungeon-loot/). The [Wand of Mana Concentration](https://www.wowhead.com/forever/item=273043/wand-of-mana-concentration) illustrates the additional DPS and mana information used in leveling comparisons. The [atlas source notes](Atlas.md) cover boss assignments and level bands. These snapshots can lag game hotfixes. No external requests are made in game.

For equipped and owned equipment the comparison prefers available game stats and uses catalog values to fill gaps. For external candidates the engine reads bundled numeric stats and atlas hints directly. Seven [caster weapons](Catalog.md) also use cached client stats to resolve uncertain spell bonuses. This keeps a search across thousands of entries from requesting each tooltip. The catalog and game can differ after hotfixes. The comparison may omit an item with a random suffix until the client reports its actual stats.

The Lua 5.1 fixtures in `tests/test_upgrades.py` exercise all 72 plan and phase combinations, all 17 slot filters, all eight styles, paired slot changes, two-handed comparisons, Gnomeregan at level 30, the upcoming Scarlet Monastery Library route, pinning and dungeon navigation. They also exercise a synthetic 5,000-record source list and the bundled catalog with simulated client calls. Verify availability and tooltip information in game.


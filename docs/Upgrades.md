# Upgrade suggestions

Choose a character. The header shows the active or saved point split in talent panel order. The gear suggestions follow the largest committed tree, including the At 60 view. A manual BiS plan stays separate. Compatible variants, such as Feral Tank, can be selected in BiS plans. When a tree supports multiple roles the split alone cannot determine which role you play. A tie, zero points or unavailable data displays **Plan only** with the fallback profile.

The scanner reads the active combat group via [C_SpecializationInfo](https://wowaddons.gg/forever-api/C_SpecializationInfo), maps each node to its display group and sums committed ranks via [C_Traits](https://wowaddons.gg/forever-api/C_Traits). The tree order follows the [Forever 1.60.1.71346 class panels](https://zephras.com/data/forever/enUS/talents/1.60.1.71346.json). It refreshes after login, group changes, level gains, talent updates, combat and opening Find upgrades. Changes within a tree update the totals. Gear scores use the build's role and stats, without a simulation of individual talent effects.

 Each suggested item can be pinned with a click. Right-click an item with a recorded dungeon source to see the drops for that dungeon. The add-on never changes equipment or initiates a purchase.

## The four views

**Now** checks recorded bags and personal bank contents against equipped slots. It favors a known plan target, alternatives, empty slots and increases in the build's estimated stat score. The row shows where to find the item. Hover for the comparison. Visit your banker to update storage. An item that is worn already is generally omitted. A character without a gear snapshot needs a scan first.

**Dungeons** considers unowned items in the level range of each dungeon. It puts a matching instance first, then dungeons in the character's recorded zone. Within those groups it favors selected targets, empty slots and apparent gains. A suggested item's displayed stat is an attribute of that item. For instance, the [Royal Diplomatic Scepter](https://www.wowhead.com/forever/item=9457/royal-diplomatic-scepter) from Dark Iron Ambassador in Gnomeregan offers up to 75 healing and 25 spell damage at level 30. The actual gain depends on both the existing weapon and any companion off-hand.

**Soon** looks ahead five character levels. The displayed level uses the later of the item requirement and the dungeon's suggested starting level. Newly available loot in a dungeon the character can already visit can appear here. Level windows are planning estimates. The route excludes raids and some opposing-faction city locations. Names for zone matching come from the English atlas. Other client languages still receive the level-based route.

**At 60** shows unequipped targets from the active set or specialization plan, including recorded ownership, known costs and enchants where available. Check the [plan notes](BiS.md) for assumptions. Custom sets use the selected class profile for role weighting.

## How to interpret the results

The comparison applies weights to common attributes from the item's game data. Healing prioritizes healing bonuses, Intellect, Spirit and mana restoration. Caster builds use spell damage and relevant schools. Physical builds favor appropriate Strength, Agility, attack power and weapon DPS. Tank comparisons include Stamina, armor, defense and avoidance. Damage-per-second information matters for wands and ranged weapons as well as physical melee weapons. The lower-scoring ring or trinket is the replacement candidate. A two-handed candidate is compared with the combined recorded hand slots when both values are available. Compare a new one-handed setup together with its planned off-hand.

The scores are estimates. A role-relevant item with incomplete comparison data can appear in the route as an inspection candidate. The game client may omit effects from its item stats. Set bonuses, proc rates, situational modifiers, cooldowns, random affixes, hit caps and personal playstyle can outweigh the estimate. Confirm the final tooltip and any quest, class, profession, reputation, faction or equipment restrictions. Characters with different training may have different usable gear.

The add-on checks the recorded character's class, level and weapon or armor type where available. For the active character it also checks equippable status and filters candidates with red game tooltip lines when those APIs return usable data. A missing check is inconclusive. Offline characters use their recorded levels and inventory. A bank observation can go stale. When an item cannot be classified or has no reliable level, it can be absent from Now until a later scan.

## Data sources and checks

[Forever's item API](https://wowaddons.gg/forever-api/C_Item) provides item metadata and cached stats. [Tooltip information](https://wowaddons.gg/forever-api/C_TooltipInfo) supports additional checks. [Forever weapon proficiencies](https://azeroth.wiki/forever/guides/weapons-each-class-can-use) inform the class and level filters.

The 1.60.1 snapshot in `Upgrades.lua` contains partial raw stat hints for 860 dungeon item IDs. These compact numeric facts are drawn from the [TimeSaver dungeon tables](https://timesaver.gg/tools/wow-forever/dungeon-loot), including [Gnomeregan](https://timesaver.gg/tools/wow-forever/dungeon-loot/gnomeregan), and [Forever Compass](https://wowforevercompass.com/dungeon-loot/). The [Wand of Mana Concentration](https://www.wowhead.com/forever/item=273043/wand-of-mana-concentration) illustrates the additional DPS and mana information used in leveling comparisons. The [atlas source notes](Atlas.md) cover boss assignments and level bands. These snapshots can lag game hotfixes. No external requests are made in game.

The Lua 5.1 fixtures exercise all 72 plan and phase combinations, class and level filtering, equipped and banked items, paired slots, a two-handed change, Gnomeregan prioritization for a level 30 Holy Priest, the upcoming Scarlet Monastery Library route, pinning and dungeon navigation. They exercise a simulated client. Verify live availability and tooltip information in game.


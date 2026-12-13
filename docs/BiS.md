# Forever AccountBook equipment plans

The bundled plans cover WoW Forever 1.60.1 as of December 13, 2026. Choose a class, build and stage, then use the target and its alternatives to plan an upgrade. An item the character already owns may be worth keeping for a set bonus, a hit breakpoint, a different encounter or a role swap.

## Included builds

Each row has a **Pre-raid** and **Phase 1** plan for every build. Phase 1 includes targets from Hyjal Summit, The Barrow Deeps and Onyxia's Lair alongside worthwhile earlier pieces.

| Class | In-game plan names | How to choose |
| --- | --- | --- |
| Druid | Balance, Feral DPS, Feral Tank, Restoration | Cat and bear share the Feral talent tree. |
| Hunter | Beast Mastery, Marksmanship, Survival, Survival Melee, Survival Weave | The last two plans emphasize melee and mixed range play. |
| Mage | Arcane, Fire, Frost, Arcane Fire, Frostfire | Choose the mixed-school plan if using the corresponding hybrid build. |
| Paladin | Holy, Protection, Retribution, Holy Shock | Holy is the healing plan. Holy Shock is the caster variant often called Shockadin. |
| Priest | Discipline, Holy, Shadow | Discipline and Holy are healing plans. Shadow is the damage plan. |
| Rogue | Assassination, Combat, Subtlety, Combat Daggers | Combat Daggers is the dagger-oriented variant. |
| Shaman | Elemental, Enhancement, Restoration | Enhancement combines physical and spell scaling. |
| Warlock | Affliction, Demonology, Destruction, Demonology Shadow, SM / Ruin | SM / Ruin means Shadow Mastery and Ruin. |
| Warrior | Arms, Fury, Protection | Arms uses a two-handed weapon. Fury uses two weapons. Protection uses a shield. |

The nine classes have 27 talent trees. Splitting Feral into two roles and adding eight variant builds gives 36 choices per stage. The 72 plans contain 1,169 slot targets, 1,807 alternative references and 638 suggested enchants. The catalog holds 586 distinct items across targets and alternatives. Different builds often share items. An empty off-hand in a two-handed plan is intentional.

## How to interpret the recommendations

These are curated gear targets. They are a starting point for a level 60 PvE character. There is no simulated DPS or healing engine. The chosen build, talents, race, access to tradeskills, inventory, faction, group buffs and encounter mechanics can all change an item's value. Check the game's item tooltip for final restrictions. Consider changes to both weapons together. Check sockets, enchant applicability and set interactions before spending currency.

- **Pre-raid** emphasizes dungeon, quest, crafted and vendor pieces. Where recommendations differ, the selection uses a mix of specialization guides, availability and agreement on individual slots. Popularity among observed raiders serves as a weak tie-breaker. A raid drop appearing in popular gear is excluded from pre-raid choices when its raid origin is known.
- **Phase 1** favors published first-phase gear recommendations with an identifiable acquisition route. A pre-raid piece can remain a primary option. Corrupted token entries indicate the boss supplying the token. Completing the associated quest is still required. The initial catalog avoids unconfirmed glove and leg token sources. Crafted variants may have distinct item IDs.
- **Alternatives** are parallel options. They exclude the other target ring or trinket and keep the same two-handed weapon arrangement. The lists are intentionally selective. A slot without a listed replacement may have other reasonable drops. The money and item ownership checks rely on exact item IDs. A random-affix version can require closer inspection.
- **Restrictions** include some Alterac Valley reputation rewards, professions and mutually exclusive quest choices. The source text summarizes an acquisition route. Consult a faction-specific quest guide before travel. Reals costs appear for 25 identified vendor items. Missing costs are unknown. Enchants are suggestions for the target piece only.
- **Shadow Priest** uses the level 60 caster setup with Blade of the New Moon, Tome of Shadow Force and three purchases totaling 275 Reals. Sublime Wristguards provide an alternative to personal-craft Netherpearl Cuffs.

## Sources and maintenance

All recommendations and item references ship with the add-on. They do not trigger web requests. Review the following sources when updating the catalog for a later patch.

1. [WoW Forever Progress](https://wowforeverprogress.com/en/bis) for Forever item IDs, item slots, sources, player observations and comparison with Wowhead guides. For example, [Shadow Priest](https://wowforeverprogress.com/en/bis/priest-shadow) separates observed use from recommendations.
2. [WoW Forever BiS List](https://wowforeverbislist.com/preraid/) for build coverage, gear, alternative and enchant candidates in the [pre-raid](https://wowforeverbislist.com/preraid/priest/shadow/) and [first raid](https://wowforeverbislist.com/raidp1/priest/shadow/) stages. [LootGuard](https://www.lootguard.de/en/forever/bis) provides a second perspective on Phase 1 choices.
3. [Method's raid loot tables](https://www.method.gg/wow-forever/all-wow-forever-phase-1-raid-loot-hyjal-summit-the-barrow-deeps-and-onyxias-lair) for boss-to-item links. [Forever tier sets](https://www.wowforeveraddon.com/raids/tier-sets/) and [tier token availability](https://pullplan.net/tier-tokens.html) identify the acquisition differences between token rewards and crafted gear.
4. [Kovarel Shadow Priest pre-raid plan](https://kovarel.com/wow-forever/bis/priest/shadow?phase=pre-raid) for the Shadow profile. [METAMMO's overview](https://metammo.com/wow-forever/bis) confirms the 27-tree structure and the client data revision.

The add-on's table is in `ForeverAccountBook/BisData.lua`. Slot keys follow the WoW equipment API. Run `python tools/check.py` after edits. The BiS tests check phase coverage, missing and duplicate slots, alternative collisions, two-handed consistency, selected raid source exclusions and the Shadow vendor cost. These tests cannot establish optimality for a particular raid composition.


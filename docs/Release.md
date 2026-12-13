# Release checklist

## 1.1.1

- Active talent group, three committed point totals and automatic upgrade profile selection. Saved gear plans remain available independently.
- Centered tooltips on wide rows. Off-hand suggestions account for an equipped two-handed item.
- New regression coverage for active group switching, leveling, pending points, resets, ties and a saved plan differing from the active tree.

## 1.1.0

- Added level-aware comparisons for stored gear, dungeon drops, upcoming levels and the selected endgame plan. See [comparison rules](Upgrades.md).
- Farm routes opens Nearby for leveling characters. Boss lists and drop rows indicate items worth comparing. Keyring space is excluded from general bag capacity.
- **Check** renders 69 screen and filter combinations outside combat. It does not perform row actions, buy items or equip anything. **Settings → Checks** shows recorded exceptions, data timestamps, the upgrade module and model status. Error records are bounded and cleared on reload. The game still handles unhandled errors.
- This version adds a Lua file. If the upgrade module shows as missing after a UI reload, restart the game. Existing SavedVariables and plans are retained.
- Offline checks cover all 72 profile stages, error isolation, combat, class and level filters, paired slots, tracking and routing. Live bank, mail, auctions, other characters, other locales and long sessions need separate verification.

## 1.0.0

This local build adds Planner to the 12-page account journal. It uses the existing schema-1 SavedVariables file with optional additions per character. There is no database reset. With the game closed, update the runtime folder in place. The beta ZIP remains available for rollback.

- Equipment paper doll, native live model and offline character gear, cached item comparisons and editable plans.
- 36 builds across nine classes and 27 talent trees. Both pre-raid and Phase 1 stages include per-slot targets and alternate equipment where available.
- A searchable atlas of 34 dungeon wings and three raids, with 1,997 item-source pairs. The final three Barrow Deeps encounters have unknown loot.
- Farm routes, client-supplied quest lines and key chains, selected faction rewards and a raid checklist.
- Craft planning, reagent totals, mail, auctions, available storage and economic observations.
- Five interface languages, automatic locale selection and timing instrumentation. Some details are in English.
- Target client WoW Forever 1.60.1, interface 16001.

The [consumable overview](https://www.wowhead.com/forever/guide/consumables-elixirs-stacking-overview-guide) informs the supplies page. Starting quantities are adjustable suggestions. Check group assignments, trade restrictions and current item effects before spending currency.

### Offline coverage

The eight Lua 5.1 test files exercise the collector, both factions' access logic, history retention, goal counts, and navigation across all tabs with a simulated client. These checks cover unknown data, repeated updates, combat, an unavailable bank, distinct alts and achievement of targets. They also verify both equipment phases, paired slots, the atlas, character isolation, alternate selection, economy events, profession plans and locale switching. They cannot verify live textures, client event order, or every API's availability.

### In-game acceptance before publication

- [ ] On a fresh install, enable the add-on on the Forever character screen. Check the minimap icon and `/accountbook` on the first login. Inspect for Lua errors.
- [ ] Inspect the Journal on standard and high-DPI displays. Check text, tooltip placement, scaling, dragging, reset, mouse wheel, Escape and the minimap launcher.
- [ ] Compare bag counts with the game. Open the bank, move an item, close the bank and confirm the cached entry remains. Check gear tooltips and item counts with an empty and a full bag.
- [ ] Verify gold, Reals and related spending against the currency display. Test unknown data on a new character.
- [ ] Log in on a second character. Search across bags and banks and check isolation of goals and history after `/reload`. Test both factions and two characters with similar names.
- [ ] Review active objectives, turn-ins, the Onyxia steps, banked keys, completed quest IDs, profession ranks, faction bars, stats and active raid lockouts.
- [ ] Check history after leveling, swapping gear, logging out in combat and returning the next calendar day. Test coexistence with other bag or minimap add-ons.
- [ ] Inspect the player model in different forms and races, switch to an offline alt and back, and compare equipped tooltips and cached stat changes against actual values.
- [ ] Validate several class plans, faction-specific sources, pair matching, custom-set alternates and both phases against current tooltips.
- [ ] Check the bank, mail, auction, guild tabs and profession windows. Compare a known recipe and shopping list to actual quantities. Confirm that unavailable tabs preserve previous readings.
- [ ] Verify client language selection, longer translated controls, the profiler and scrolling through the full atlas with a populated account.
- [ ] Capture actual game screenshots for the listing, omitting sensitive chat and account information.

### Submission

Choose the WoW Forever game version and a beta channel until the live acceptance checks pass. Suggested categories are Bags & Inventory and Quests & Leveling. Set the project owner and license before posting. Use the 512 × 512 PNG in `art/` and the proposed text in [CurseForge.md](CurseForge.md). Upload the archive generated by `tools/package.py`. Do not include development sources outside the runtime folder, test data, account files or standalone executables. No project ID or remote repository is preconfigured.

Check [CurseForge's submission guide](https://support.curseforge.com/support/solutions/articles/9000199552), [file processor requirements](https://support.curseforge.com/support/solutions/articles/9000210425-curseforge-file-processor-errors-per-game), and [Blizzard's UI Add-On Development Policy](https://us.forums.blizzard.com/en/wow/t/ui-add-on-development-policy/24534) before publication.

### Data references

- [Blizzard's Forever raid and attunement overview](https://news.blizzard.com/en-us/article/24303009/world-of-warcraft-forever-raid-overviewlocations-raid-sizes-and-attunement) and [Kovarel's access guide](https://kovarel.com/wow-forever/guides/attunements). Additional quest and key references live in `Access.lua`.
- [Forever bank API](https://wowaddons.gg/forever-api/C_Bank) and [quest API](https://wowaddons.gg/forever-api/C_QuestLog).
- [Tarnished Undermine Real currency](https://www.wowhead.com/forever/currency=3469/tarnished-undermine-real) and [token item](https://www.wowhead.com/forever/item=226404/tarnished-undermine-real).


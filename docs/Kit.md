# Field kit

Click **Kit** beside **Upgrades** or type `/fabook kit`. The book uses the selected character. The floating bar follows the player currently logged in. All settings and observations stay inside account SavedVariables.

| Command | Page | Start here |
| --- | --- | --- |
| `/fabook board` | [Slot board](Field.md) | Compare each slot and right-click to watch it. |
| `/fabook choices` | [Reward choices](RewardChoices.md) | Inspect a quest offer. |
| `/fabook calendar` | [Calendar](Deadlines.md) | Add a timer or review upcoming deadlines. |
| `/fabook cleanup` | [Bag review](BagReview.md) | Check stacks and protect materials. |
| `/fabook kit` | Field bar | Preview the readouts, then open Modules. |
| `/fabook pins` | [Map layers](MapPins.md) | Enable world and minimap overlays separately, then choose layers. |
| `/fabook inbox` | Upgrade inbox | Open a bag or bank upgrade to compare it with your equipment. |
| `/fabook loadout` | [Loadout lab](Loadouts.md) | Choose a slot and inspect the change across the entire draft. |
| `/fabook skillroute` | [Skill route](SkillRoute.md) | Open your profession first to record learned recipes. |
| `/fabook wealth` | Wealth | Choose a scope and inspect the age of the balances. |
| `/fabook milestones` | Milestones | Open a personal record to see the related planning page. |

## Field bar

Right-click **Kit** or type `/fabook bar` to toggle the current player's floating bar. It starts off and hides in combat. Click any readout on the bar to open the related page for the player. Right-click a readout on the bar to edit the modules.

Pick one to six readouts from bag space, XP, gold, position, timer, durability, Reals, quests, owned upgrades, profession progress and manual calendar timers. In **Modules**, remove one before adding to a full bar. Right-click a selected module or preview card to put it first. Position needs the logged-in character and a usable outdoor map. A blank meter can mean the client has no usable maximum.

Drag the striped grip on the left to move. The global lock overrides the bar's position lock. **Layout** controls scale, one or two rows, default modules and centering. **Behavior** controls instance visibility, icons, progress and locking.

## Compare owned gear

Check the talent label on **Upgrade inbox**. A tied or missing tree can leave comparisons using a selected plan. **Ready** and **In bank** require a positive estimated gain from the existing scorer. The bank uses its last scan. Open the bank again if gear has moved. **Later** checks known level and training boundaries through level 60. Training, item restrictions, procs, sets and the cost of replacing both hands can change the result. Inspect the actual tooltip. Use **Upgrades** for items without a reliable gain and gear from other sources.

Click an inbox item, then right-click the first candidate row to try it in **Loadout lab**. You can also choose **Try in Loadout lab** on an equipment menu. There is no automatic equipping. Right-click an inbox entry to dismiss it for this character and build. **Dismissed** shows the matching suggestions still in inventory. Right-click one to restore it or choose **Reset** to clear dismissals. The book retains the latest 80 keys. Level, talent split, group, plan and weight changes cause the suggestions to be reconsidered.

The optional **Tips** control adds a cached estimate for a matching owned item to supported game tooltips. Account tooltips must be enabled. The line describes the recorded copy. Another copy with the same item ID can have different stats. Ambiguous recommendations are suppressed. The tooltip hook never performs an inventory scan.

## Wealth and records

**Balances** shows each character's share of known gold and their last reported Reals. Missing observations stay unknown. **Include** scopes totals to all characters, realm, realm and faction, or the selected character. Characters from different realms or factions may be unable to trade. Totals measure saved balances, regardless of transfer rules.

The day selector on **Changes** compares the first and last recorded daily balances within 7, 14 or 30 days. At least two observations are required. Logging in at different times and moving money between alts can distort the totals. **Coverage** shows which scans to refresh.

**Stock** covers explicitly unbound trade goods in bag and bank snapshots less than seven days old. It requires a fresh same-character price with sufficient observed quantity. The listing estimate excludes fees, reservations and likely demand. It is separate from the wallet. Stale scans, unavailable binding data and unpriced goods can leave gaps. Scan the bank and check auctions yourself to update observations.

**Milestones** stores personal high points for nine categories and 47 thresholds. Dates mean first recorded by the addon. Some activities can predate the record. Distinct instances require a saved visit with a boss kill and an identifiable atlas location. Shared instance names require sufficient evidence to resolve a wing. These badges are local to the book.

## Client checks

1. With WoW closed, extract the single ForeverAccountBook folder into the Forever AddOns directory. Keep the existing WTF folder. Confirm 3.1.0-beta.2. Run `/fabook check` out of combat and expect 441 views. Inspect `/faberrors` afterward.
2. Toggle the bar and try both layouts, large text, drag, lock and reset. Switch to an alt in the book and compare the preview with the live readouts. Check that combat hides the strip and that it returns after combat.
3. Test marker toggles outdoors with a known nearby destination. Pan and zoom the world map. Check minimap rotation, instance suppression and the Status page. Confirm other map controls still receive clicks.
4. Open a bank containing an upgrade. Compare its location, right-click the candidate to simulate it and verify the equipped item is unchanged. Change talent group or spend a point normally and recheck the spec label. Compare a two-handed draft with its off-hand cost.
5. Open a profession, set a small target, inspect missing materials and try a lower difficulty limit. Check stale and missing quotes. Verify personal records and balances on two characters after a normal logout and login.

Offline frame runs cannot verify native art, game-client API availability, actual map placement, protected UI interactions or persistence through the live client.

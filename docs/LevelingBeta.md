# Smart leveling in Forever AccountBook

**Using 3.6 beta?** [Turn on continuous leveling](QuestCoachBeta.md) to keep getting suggestions after the last hand-in. Older timed trips remain timed until you choose to change them.

## Follow your first quest

1. Open **/fabook** and click **Analyze quests**. Read **First**. It tells you what to do, how many are left and where to go.
2. Click **Start route**. If you already have a paused trip, click **Resume** to keep going. **View trip** opens the trip you were following. An analysis can show a different plan until you start it.
3. Look at your minimap. You are in the middle. Follow the **gold dots** toward **1**. A gold arrow at the edge points toward a stop farther away. Teal numbers **2, 3, 4** show later stops when they fit. Stay on **1** until the guide changes it.
4. If the floating **Arrow** is on, turn until it points up and says **Straight ahead**. Walk forward where it is safe. **Pin** means where you are going. Hover to compare **You** and **Destination**. You can ignore the numbers.
5. When you see **HERE**, look around and do the task. For example, **Collect Incendrites • 3 left** means find three more. Walking to the marker alone does not finish a quest. After the log changes, check the new first step.

**Need help?** Right-click a numbered step in **My plan**, or click a stop on your active trip and choose **How to do this step**. Check your list of tasks, the turn-in, the reward and possible follow-ups. Use **Show map** to see the destination. **Quest chain** explains earlier quests. If the game supplies text for your selected quest, hover over **From your quest log** for the full clue.

**No route yet?** If you see **Check** by a giver, talk to them first. Accept a quest in game. An active trip updates after the log confirms the quest. If you have no trip yet, analyze again or use **Keep leveling → Start guidance** in the beta. Check **Find quests** for turn-ins if your log is full. If the map trail or arrow is off, click its button beside Analyze. The two switches are independent. **Floating tracker** under **Now** keeps a little instruction panel open while you play.

**Watch the terrain.** The trail shows direction in a straight line. You choose how to get around cliffs, water, walls and caves. On a north-up minimap, the edge arrow follows the map. Only the floating arrow turns relative to your character. When the scale is unknown you may see direction alone. Guidance hides during combat and in instances. For another zone, check the World Map for a crossing and follow the dots once you arrive in that zone.

## When the trail stops in 3.5.0

Open **/fabook level** and check the minutes left on **Now**. A trip can be open even when it has no stops.

- **Time is up or nothing fits.** Type `/fabook level end` to save the trip report and clear temporary skips. Then type `/fabook analyze`. Choose **Start route** if a route appears. **Resume** keeps the old timer. To keep a trip instead, select **Time budget** and choose a total longer than the time already spent.
- **Time remains but the last quest is done.** Turn in the quest in game. Check the same giver for another offer. Use `/fabook analyze` → **Find quests** → **Map giver** to preview another possibility. **View trip** takes you back to the existing trip. A preview cannot guarantee a quest is available.
- **Still no steps.** Look for ready turn-ins if the log is full. Check any missing prerequisites in **Quest chain**. Open the quest log if progress is missing. After accepting a quest yourself, check **Now** again. If the route is paused and has time left, choose **Resume**.

## Get a recommendation

Click **Analyze quests** at the top of AccountBook, click **Analyze** on the floating tracker or type **`/fabook analyze`**. It analyzes the character you are playing, even if you were browsing an alt. It leaves your current destination, trip and dungeon board in place.

1. Read **My plan** from the top. The first numbered row shows what to do and where. Later numbers are the proposed order. Right-click a quest for its steps and prerequisites. Times are cumulative estimates. Use **Trip mode** to choose the time limit or planning window in the beta.
2. Select **To 60** to compare zones from your current level through 60. Click a zone to see the quests supporting it. Scroll past the recommended ranges for alternatives, including the current zone when it has qualifying quests. **Check travel** means one or more legs could not be measured.
3. Open **Find quests** at a giver. Green offers are available in the current dialog. Blue previews show possible givers. Click to preview a giver on the map or hover for other quests there. Pick quests up yourself. Completed quests count toward unlocking the next stage only after hand-in.
4. Open **Dungeon** to see the strongest relevant wing and the reason to go or wait. A full party, access checks, a usable approach and time for the run are required for an automatic recommendation. Confirm roles and readiness with your group.
5. Open **XP & loot** to see hand-ins, remaining monsters, quest items and possible upgrades. Select **What if?** to model one item objective at 25%, 50%, 75% or 100% yield when there is no known source. Ten items at 25% implies about 40 kills under that assumption. A scenario changes estimated workload and grants no speculative kill XP. **Observed drops only** clears it. A fresh Analyze starts with personal observations.
6. Click **Start route** to use the compass. The route is checked again before it starts. If a trip is already active or paused, **View trip** opens it. To replace it, choose **Smart leveling → End and review**, then analyze again. Guidance changes as the log changes. Run Analyze again if you want to see the full comparison of zones. In the beta an active trip checks the next step after a hand-in automatically.

**Arrow** beside Analyze toggles guidance visibility without clearing the destination. **Opacity** opens a slider. You can also right-click the compass. At 0% the background disappears and the needle and outlined text remain visible. Reset restores 20%. Drag the compass to reposition it. Combat hides it. For cross-zone steps, check the route to the destination zone before following local directions.

## How Road to 60 compares routes

**The immediate trip** compares feasible orders of up to 12 confirmed actions within the budget. Analyze ignores the 1,800-yard limit below level 60 and can compare zones with a common world projection. It checks quest state, prerequisites, access, log space, explicit pins, skips, group restrictions and remaining work. It counts turn-in XP when the return trip fits and counts estimated XP from each shared mob once. A potential gear upgrade can add up to 5% and coin up to 1% to a quest's ranking score. Neither adds XP. Among comparable rewards the planner considers time to finish and reach the next hub. It continues through intermediate level-ups and targets the earliest projected finish at level 59.

**The longer comparison** groups eligible outdoor quests into four-level ranges. It works backward from 60, comparing projected XP per minute in each hub with the cost of moving to the following hub. It favors several opportunities over a single errand. Missing travel lowers confidence. A zone with only completed hand-ins stays an alternative when another zone offers work. Each quest can appear in only one range. Only level advances in this projection. Unfinished prerequisites, future access and hypothetical quest rewards cannot unlock a later chain. Planned zone XP is a separate comparison and is never added to the current trip total.

**Limits** include incomplete quest records, unverified pickup availability, random drops and unknown routes through terrain. The search compares a bounded set of orders, so there is no guarantee of the fastest possible path or enough listed XP for every level. Compare actual results in **Pace**. The manual planner below keeps its own goal and distance settings.

## Plan a trip manually

1. Type **/fabook level** or select **Coach → Level**. Choose a time budget and start with **Quests**. **Options** lets you target XP by the deadline or the fastest estimated next level. At level 60 use gear and dungeon planning.
2. Check **Now**. Select **Floating tracker** to turn on the optional display. Click a stop for the quest, its branches, **Pin first** or **Skip for now**. The numbers on the map follow the same route. Previewing it leaves your current waypoint alone.
3. Click **Start guidance**. A blue objective, gold turn-in or purple chain indicator describes the next action. Use **Smart leveling → Direction arrow** to turn the compass on or off. The card shows the current setting. The small numbers next to the distance and bearing are the destination coordinates. Hover over the arrow for the full zone name. The arrow is relative to your facing. Check the cardinal cue when facing is unavailable. Within 12 yards it changes to a search or interaction cue. Walk beyond 18 yards to see the arrow again. Getting close never completes a quest.
4. Select **Smart leveling** at the top to pause, undo, mark waiting time, compare a fresh route or end and review. Setting a manual destination pauses the trip. Following again requires a fresh check. After a reload, resume from the saved timer. Pins, skips and giver feedback are temporary.
5. Open **Pace**. Choose a 5, 15 or 30 minute sample for the tracker. Hover over a completed trip for measured time and XP splits. Mark a full clear only if you finished that wing. Choose **Exclude from estimates** on a distorted trip.

## Avoid a wasted dungeon trip

**Keeping a destination.** A route temporarily uses the AccountBook compass. Pausing or ending it restores your previous local waypoint or checks the current stage of your followed quest again. Choosing a new destination during a route takes priority. After a reload your route timer stays paused until you resume.

Open **Dungeon board** and choose a wing or shortlist several. In **Dungeon plan** select **Prepare for later** to look for short errands while solo. Select **Run now** when committed to a party. Check keys, lockouts, repairs and free space. Inspect **Run companion** inside the dungeon. A matching quest in two wings is still one quest.

A level 29 Horde character following Hearts of Zeal should see a minimum level of 30 for its predecessor. After accepting Going, Going, Guano!, complete the objectives and actually hand it in. AccountBook still needs the next NPC to offer Hearts of Zeal and room in your log. A guessed offer cannot become an automatic direction. Use **Not offered** on a lead if the giver is missing it. An ambiguous branch, an unverified quest, missing travel data or an incomplete scan can leave the route empty. Check the in-game log and **Errands**.

## Read the numbers

- Only confirmed current actions drive the arrow. Offers and possible future unlocks earn no immediate XP. Analyze uses the visible selected quest reward when a matching positive value is readable. Otherwise it applies a [Classic-style overlevel estimate](https://warcraft.wiki.gg/wiki/Exp) to atlas XP. Forever awards and bonuses may differ. The manual planner reports base rewards.
- Personal estimates stay in session memory for up to 100 matching solo kills. A qualifying XP message must match the dead target. Three matching kills give an XP average. Three usable intervals give a median work time. Drop projections require at least five readable single-source corpses, including at least two with the needed item. Loot windows can miss kills, so the observed yield can be biased. Unreadable events leave gaps. Samples are specific to level, map and rest state. The fallback starts at 12 minutes adjusted for progress, allowing at least 30 seconds per estimated kill. These are planning assumptions.
- A dungeon earns an estimated pace from at least three comparable completed runs. The comparison includes travel, wait and exit time. A run can also be suggested when your full party has a matching active quest and no outdoor stop fits. That case makes no speed claim. Dungeon quest rewards require an actual hand-in.
- The planner compares a limited number of orders for up to 12 stops. Travel starts with a straight-line estimate of 300 yards per minute. Three usable local approaches can calibrate this by movement type, map and client build. Terrain, walls, flight availability, drop luck and shared credit can change the result. Check optional detours yourself. A map marker cannot confirm a walkable path.
- A dungeon visit budgets one clear plus the chosen wait and three minutes for exit. The initial clear allowance is 45 minutes. Three comparable confirmed clears can replace it. This estimate cannot predict party availability, full clears or a trip back across zones. Check actual hand-ins after the run.
- Measured XP/hour starts after one minute. The whole session includes downtime. The route clock excludes pauses. Unreconciled gains are listed under other XP. Time splits use movement, proximity, the manual waiting flag and observed instances. Standing still more than 25 yards from the stop counts as **Other**. This also covers time when speed or position is unavailable. Interrupted trips and incomplete measurements are excluded from comparisons.

## Quick commands and privacy

| Command | Effect |
| --- | --- |
| `/fabook analyze` | Recommend an itinerary and compare hubs through level 60 |
| `/fabook level` | Open the plan and route menu |
| `/fabook level start` | Start following after checking the current log |
| `/fabook level skip`, `/fabook level undo` | Skip a stop or undo the last edit |
| `/fabook level errands`, `/fabook level options` | Review leads or settings |
| `/fabook level map`, `/fabook questmap next` | Preview this zone or cycle map pages |
| `/fabook level pause`, `/fabook level resume` | Stop guidance temporarily or validate again |
| `/fabook pace`, `/fabook level end` | Review pace or finish and save the trip |
| `/fabook level classic` | Return to the original activity planner |

**Quest matching is off by default.** Enable discovery under Party, then opt in under **Options → Match quests with group**. **Send once** shares up to 25 active quest IDs and stages over the current party or raid addon channel. Other members can receive the message. Reports expire in two minutes or earlier on departure. Group reports cannot change your character’s eligibility. No wallet, inventory or mail information is sent by this feature.

**Accounting is read only.** An “At mailbox” entry means your wallet changed while the mailbox was open. The category cannot identify who or what made that change. Mail snapshots omit sender, subject, body and recipient. Transfers are planning checklists. AccountBook never pays COD, loots attachments, posts auctions, sends mail, moves gold or buys repairs.

## If a step looks wrong

Check the quest in your log and click **Analyze quests** again. If a marker is missing, check **Map trail** and your current zone. Outside combat, run `/fabook check` and then `/faberrors`. If you report a problem, include the quest ID, step and map. Keep your SavedVariables private.

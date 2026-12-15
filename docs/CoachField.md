# Gathering journal and Farm profits

Use **Gathering journal** to answer “Which places worked for this character?” Use **Farm profits** to answer “What changed in my wallet and bags during the run?” The journal needs no running timer. Farm profits reads the same timed trials as [Farm analysis](FarmReview.md).

## Record a spot

1. Open `/fabook harvest` outdoors on your current character. Choose **Mining**, **Herbalism**, **Skinning** or **Fishing** under **Profession**. The first selection follows Gather routes or a recorded gathering skill when available.
2. Choose **Hit** after a successful gather. Choose **Miss** after checking an empty spot. Click once per visit, even if you tapped a vein several times. A new check within four seconds at nearly the same position is ignored for that profession.
3. To include a bag count, click **Sample** before gathering, stay near the spot and click **Hit** within 90 seconds. The entry shows a quantity only when two fresh bag scans show one known target increase for that profession, no other count changes and positions within 0.15 map units. A clear bag gain can also come from a purchase or transfer. Ambiguous samples still keep your explicitly logged visit. You can cancel a pending sample.
4. Use **Last visit → Undo** to reverse your most recent entry this session. Undo restores an older visit displaced by the 240-entry limit. **History** lists visits for that profession across all zones, newest first. Cycle **Visit window** through all saved visits, seven days and 30 days.

| Command | Result |
| --- | --- |
| `/fabook harvest mining` | Open Record with Mining selected |
| `/fabook harvest sample` | Take the first bag reading at this position |
| `/fabook harvest hit` | Record a success for the selected profession |
| `/fabook harvest herbs miss` | Record an empty Herbalism spot |
| `/fabook harvest cancel` | Discard the pending sample |
| `/fabook harvest undo` | Reverse the latest visit this session |
| `/fabook harvest circuit` | Inspect the current circuit |
| `/fabook harvest map` | Preview its numbered stops on the World Map |
| `/fabook profits` | Open the selected character's timed comparisons |

Short profession names include `ore`, `herbs`, `skin` and `fish`. A bag update alone never creates a visit. This prevents ordinary loot, purchases and trades from generating spurious locations. Recording requires the logged-in character selected in AccountBook, an available outdoor map position and no combat. Saved alts can be browsed. Visit summaries stay in that character's local SavedVariables. Pending bag readings, filters and undo state clear on reload.

## Build a personal circuit

1. In **Spots**, select a **Study zone**. The default follows your current zone when it has recorded visits. Otherwise it uses your most recently visited zone. The visit window and profession affect which zones are available.
2. Checks within 0.25 units of a spot on the 0–100 map scale share an entry. A spot's bar shows observed hits divided by checks. The ranking uses `(hits + 1) / (checks + 2)` so a single success carries less weight than repeated successes. These observations cannot predict live spawns or respawn times.
3. After hits at three distinct spots, choose **My circuit**. The journal connects up to six high-ranking successful spots. It starts near your current position when possible and picks the nearest remaining stop. Each stop uses a recorded hit location. Terrain, hazards and barriers can affect your path.
4. Click the top card for numbered World Map markers. Right-click that card or choose **Tools → Save as trail** for an editable copy. Existing trails with that name are protected. Click a stop for compass directions or right-click it for a single-point preview. Opening a preview leaves Blizzard's user waypoint alone.

## Compare runs and cash

1. Time a route in [Gather routes](GatherRoutes.md) or Gold farms. Save a trial after at least five minutes. Repeat under similar conditions and keep travel and vendor stops consistent.
2. Open `/fabook profits`. **Time window** cycles through 30 days, all saved trials and seven days. The view examines the last 40 Farm log records and groups generic quest circuits by starting zone. Trial finish times determine eligibility. Short, excluded, logout, invalid and future trials are skipped. Newest eligible trials take precedence when records overlap or are duplicated.
3. In **Routes**, use the fourth card to switch between wallet and material rankings. Routes with at least two trials totaling 20 minutes rank first among available rates. Click a row to focus on a route, then clear the filter using the fourth card. Right-click a route to revisit the guide.
4. **Trends** measures the latest hourly wallet rate against the combined rate of all prior eligible runs on the same route. Green bars extend right for gains and red bars left for losses. The center represents zero. A positive trend can mean a smaller loss. **Trials** displays the rate for each individual run and opens its bag changes. Use **Tools → Review exclusions** to review a distorted trial.

Wallet rates use total coin change divided by total elapsed hours, including travel and idle time. A gain of 40 silver over ten minutes and a loss of ten silver over 30 minutes give 30 silver in 40 minutes, or 45 silver per hour. Mail, repairs, sales and unrelated purchases all affect that result.

## Read material estimates

**Materials** considers only designated route targets. It uses current observed auction asks with enough listed units to cover the combined positive quantities. The item rows show the net quantity, observed unit ask and a separate vendor total when cached prices exist. Choose a row to inspect its market history. Use **Assumed auction fee** to model 0%, 5% or 15% of the auction value. These are comparison settings. No sale, deposit, actual fee or buyer demand is assumed.

A target decrease, missing bag evidence or unavailable, stale or insufficient auction data withholds the combined estimate. The corresponding cash result remains visible. Wallet changes, optional Harvest samples, vendor values and auction estimates are never added together.

## Verification

Run `python tests/test_coach_field.py` with the repository's Lua 5.1 test dependencies. It drives simulated WoW frames through both screens, world-map previews, undo, stale readings, character and combat guards, trial eligibility, pricing and signed bars. For a client check, record three real visits outdoors, inspect their World Map positions and compare two timed trials with your own starting and ending wallet totals.

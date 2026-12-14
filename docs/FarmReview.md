# Farm analysis

Use `/fabook farmstats` to compare a character's timed farm trials. The page reads the same 40 most recent trials as **Farm log**. An alt's trials stay separate. Adjusting the analysis leaves the saved trials and **Farm results** rankings intact.

## Find a route for your next session

1. Choose **Options → Time a route**. Pick a route in **Gold farms**, travel to the starting area and start a timed trial. End it in **Farm log** outside combat, ideally at the same landmark. Try to keep travel and vendor stops consistent.
2. In **Compare**, choose **Wallet/h**, **XP/h** or **Positive %**. Click a route for its sessions or right-click to revisit the route guide. A generic **Quest circuit** is grouped by the recorded starting zone when available.
3. In **Sessions**, compare the latest run with the preceding eligible run on that route. Click the run for its bag changes. Use **Options → Inspect history** to review a distorted trial in **Farm log**. Right-clicking an eligible trial there toggles its exclusion for all farm rankings.
4. Open **Materials** to see each changed item's net units per hour and the fraction of runs that gained it. Click an item to compare **Item/h** across all routes. Right-click to review market data. A selected route filters Sessions and Materials until cleared. Selecting an item releases that route filter.
5. In **Options**, cycle the minimum duration through 5, 10, 15, 20 or 30 minutes. Right-click to go back. Choose **All saved**, **7 days** or **30 days**. The day windows count backward from now using the finish time of each trial. **Reset analysis** restores the defaults for this character. View settings also reset on reload.

## Interpret the numbers

**Hourly rates** divide total observed change by total elapsed hours. For example, a 10-minute gain of 2g and a 30-minute gain of 3g give 5g over 40 minutes, or 7g 50s per hour. A run with less time contributes proportionally less. Travel and downtime count.

- **Wallet/h** includes all changes to money on hand. Mail, repairs, purchases and unrelated trades can affect the number. Unsold items add no money. This measure cannot establish profit.
- **XP/h** includes runs with two fresh, uncapped XP readings. It handles ordinary gains, measured zero and a single level gained during the run. The calculation adds the XP left in the starting level to the ending XP when the character gains one level. Older trials without XP, missing readings, level-cap endpoints and ambiguous changes such as multiple levels are omitted from this metric.
- **Positive %** counts runs with a strictly positive wallet change. Every eligible run has one vote, including a flat or negative run. Two gains out of three give 67%. Session values of 100% or 0% describe one trial each.
- **Item/h** tracks one item ID at a time. A gain of six, a loss of one and a third run with no change over one hour give five units per hour. Every eligible bag sample contributes its full duration, including runs with no change to that item. Purchases, transfers, consumption, sales and equipment changes can all affect bag balances. A balance alone cannot establish a drop rate.

**Early** means the route has fewer than two qualifying runs or less than 20 minutes of qualifying time. **Repeated** reaches both thresholds. After three runs, **close** counts hourly rates within 20% of the route's median. With a median of zero, only zero counts as close. This describes the available sample. A high rate from one short run can still lead the list, so check the sample size and range before committing to a route.

**Sessions** keeps short, excluded and incomplete trials visible for review. New trials closed by logging out start excluded. Missing XP only affects XP comparisons. The newest 40 trials can cover less than the selected time window. The view cannot reconstruct records that have rolled off.

## Client checks

1. Complete two timed runs on the same character. Review the starting and ending wallet and XP totals and confirm the duration-weighted rate.
2. Select one changed material. Compare the rate with a second run where its quantity stayed unchanged. Check that both durations count.
3. Raise the minimum duration above one trial's length. Confirm the trial shows a reason in Sessions and drops out of Compare. Restore the default and check that it returns.
4. Select a route and change characters. Verify that the other character sees their own unfiltered trials. Return to the first character and clear the filter.

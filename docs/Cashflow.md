# Gold ledger

Type `/fabook ledger` to review one character's observed wallet changes. For balances across characters use `/fabook wealth`. Only the logged-in character supplies new observations. Saved day records remain available when reviewing an alt.

## Read the totals

**Summary** shows recorded gains, spending and the difference between them. Each sample compares two successive wallet balances. A positive difference adds to income. A negative difference contributes its absolute size to spending. All arithmetic uses copper. An unchanged balance creates no detail row.

For example, the wallet moves from 5g to 6g and then to 5g 75s. The ledger shows 1g in, 25s out and 75s net. If the game supplies only the first and last balances, the same activity appears as one 75s gain. Sales, purchases, transfers and other events can share a sample. Treat these numbers as observed cash flow. They cannot establish sale profit or identify individual transactions.

- **Today**, **7 days** and **30 days** use calendar dates from the client's local clock. The current date counts as one day. Seven days is the initial range. Recorded days with no change can appear at zero. Days without observations are skipped.
- **Session** covers the current character since login or UI reload. Session bins start at the first fresh wallet reading. They use 15-minute intervals, merging older intervals as needed to keep at most 12 chart bars. The 30-day view groups dates in three-day windows. A bin displays the time span of its actual observations.
- **Changes** shows the newest saved details first. Click a change to filter to its context. Choose **Show all contexts** to clear the filter. Up to 200 dated changes are retained per character. Older details can roll off while the daily and current session totals still include them.
- **Categories** groups recorded changes by context. Select a category to open the retained details. For example, **At vendor** describes a visible merchant interaction. A loss there might represent repairs or a purchase. **With turn-in** means a quest hand-in occurred during the same update. **In instance** requires the same recorded dungeon or raid visit at both samples. Overlapping service windows or a simultaneous hand-in can yield **Mixed context**. Other changes are **Unclassified**.

## Plan a reserve

In **Options**, click **Reserve target** to cycle targets between 1g and 10,000g. Right-click to step back. Select zero to turn off the goal. **Adjust reserve** adds 1g or subtracts 1g with right-click. Hold Shift to change 10g at a time. Summary shows progress toward the target and how much of the recorded wallet exceeds it. This is a planning figure only. It never moves gold or changes spending controls.

## Recording and privacy

**Record changes** pauses and resumes the ledger for the selected character. Other AccountBook pages continue their own observations. After a pause, an unavailable wallet reading or a new login, the next valid scan establishes a fresh baseline. A transfer while offline does not become a gain on login. To resume immediately after a pause, use **Scan current** before making another purchase. The collector defers scans during combat, so a later change can cover multiple events.

The ledger stores numeric changes, resulting balances, times and context keys in account SavedVariables. It reads no sender names, chat text, mail bodies or trade partners. It has no auction, sale, payment or mailing actions. Right-click **Clear gold ledger** twice within ten seconds to clear only that character's ledger and current session measurements. The reserve target, account history and other characters remain intact.

## Client checks

1. Record the current wallet and inspect the selected range. Compare the next ordinary wallet change with the resulting **Changes** entry.
2. Choose an amount above the current wallet as a reserve. Verify the gap and then adjust it below the balance to see what remains.
3. Compare **Categories** with a normal merchant interaction. Check the net against actual wallet balances. Rapid exchanges may be combined.
4. Switch characters and verify the session view stays specific to the current login. Review the previous character's saved day totals.

# Quest Coach · 3.6.0-beta.1

## Keep leveling until you decide to stop

1. Type **`/fabook analyze`** on the character you want to play.
2. Click **Trip mode** at the top. Choose **Keep leveling**. The default compares the next 45 minutes. Open the menu again to choose 30 or 60 minutes instead.
3. Press **Start route** when there is a confirmed stop. If there are no confirmed stops yet, press **Start guidance**. An existing paused trip uses **Resume** on **Smart leveling**.
4. Read the first card. Follow a confirmed direction or check the suggested giver. Talk, accept, choose rewards and turn in quests yourself. Leave the trip running after you take a reward.
5. Type **`/fabook level`** to return to **Now**. Turn on **Floating tracker** for a small panel outside the main window. **Pause** holds your place. **End and review** saves a report.

**Already out of time on 3.5?** Open `/fabook level`. Switch **Trip mode → Keep leveling** and resume if paused. To save the old report first, choose **Plan next trip** and start the new trip from Analyze. Changing an existing trip to continuous keeps the elapsed time. Returning to a timed trip sets a deadline from the switch. Setting a specific timed budget sets the total for the trip. **Add 15 min** applies to this trip only.

## Read the next instruction

| What you see | What to do |
| --- | --- |
| Pickup, objective, or turn-in | Follow the first confirmed step. **HERE** means look around and do the task. The number left comes from your log when available. |
| **Before you leave** | Check the current giver for a possible follow-up. Your confirmed destination stays selected. |
| **Map giver** | Preview a possible quest on the map. Talk to the giver. An open quest offer can become a pickup. When you accept it, the log determines the next objective. |
| **I can't find it** | Check the clue or prerequisites. **Not offered here** hides the lead. **Skip for now** skips it for this trip. Choose **Undo last edit** to bring it back. |
| **Check quest log** | Open the log and check the named quest. Choose **Retry** once the text appears. Last-seen text is a clue. It never supplies a current count. |
| **Quest log full** | Look for a ready turn-in or finish a held quest. The addon cannot free a slot for you. |
| **More time needed** | Add 15 minutes, compare other quests, or change trip mode. |
| **Compare zones** | Check alternatives and travel. A proposed hub can include quests the game has yet to offer. |
| **Stuck here?** | Review the clue or skip that stop. Choose **Keep trying** to dismiss the reminder for this step. |

Hover **Why this suggestion?** or the trip details for recent changes. The last three changes stay in memory for this trip. A new manual waypoint takes priority. Outdoor directions wait through combat and instances. Logging back in leaves a saved trip paused so you can review the live log first.

## Plan a better session

- **Now** shows your next action. Look for a possible quest reward, a short round trip while waiting or unfinished quests after a dungeon. A waiting estimate includes the return and a minute to regroup. Confirm the actual departure with your group.
- **Errands** shows optional gathering and town stops. Party matching requires opt-in. **Send once** shares quest stages on request. No reply means unknown.
- **Pace** separates session XP from your trip and its estimates. The planning window moves forward without resetting the timer. Interrupted runs and missing data limit comparisons.
- **Options** controls group work, gathering and timing. If you find an objective elsewhere, record a personal map note from this page. Notes stay on the character and do not rewrite the atlas.
- **At 60** review attunements, reputation and upgrades under **Now**. **Track** adds a confirmed quest goal to your next plan. Right-click for details. Enable **Prefer upgrades** for manual gear comparisons. Without a confirmed step use the project link to investigate.

## A quick in-game test

Pick a character with one ready quest and no other planned stops. Select **Keep leveling**, start and leave **Now** visible. After turning in the quest, look for a follow-up, a different giver, or a specific explanation of what needs checking. Open and close an offer without accepting it. Its confirmed pickup indicator should disappear. Accept a quest and check that the active step, floating tracker and minimap agree when there is a usable local marker.

Try a personal pin, then resume manually. Pause before logging out. Reopening should offer a review without resuming on its own. To stop the test, type **`/fabook level end`**. To check the interface, run **`/fabook check`** out of combat.

The compass points in a straight line. Check crossings, caves, walls and cliffs on the actual map. Unknown conditions can prevent a confident route. A suggestion never guarantees an offer, a drop, a clear or a specific XP rate.

[Smart leveling reference](LevelingBeta.md) · [Design and test cases](QuestCoachRoadmap.md) · [Changelog](../CHANGELOG.md)

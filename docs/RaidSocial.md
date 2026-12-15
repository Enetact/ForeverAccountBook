# Raid Social

Open `/fabook social` between pulls. One person hosts, and friends choose whether to play or watch. A room can run a series of games and keep score for the night. AccountBook points have no cash or gold value. The addon never collects stakes, transfers gold or awards loot.

For the personal raid journal, use [Raid Night](RaidNight.md). Its original Bingo cards still work offline. To review a boss attempt on your own, use `/fabook pulls`.

## Play your first round

1. **Meet in a party or raid.** Update participating copies of AccountBook to the same version. Open **Lobby** and choose **Enable sync** on each participating client. Discovery shows responding players. A missing response can mean that sync is off, the version is incompatible or the game is restricting messages.
2. **Pick one host.** One person chooses **Host**. Everyone else chooses **Join** for that room. Choose **Play** to enter the next round, or watch to see how it works. The host should check the lineup before starting. Anyone who arrives during a round can watch and join the next one.
3. **Start small.** In **Games**, the host picks **Roll games → High Roll**, leaves the range at 1–100 and starts the game. A quick way to avoid confusing game rolls with loot rolls is to wait until loot distribution is over and choose a distinctive range such as 1–97.
4. **Open Table.** Click the roll button when eligible, or use the exact range shown with WoW’s `/roll` command. For a 1–97 game, type `/roll 1 97`. Watch for your result before rolling again. Only tied leaders should roll during a playoff.
5. **Go again.** The host can set up a different game after a result. If a player leaves midway and nobody can finish, the host can cancel the game, adjust the lineup and restart. Canceled games award no points.

**Playing with a guest?** The host can include someone without AccountBook as a guest when WoW delivers that player’s system rolls to the host. Explain the range and turns to your guest. Pick a simple mode like High Roll. For hosted trivia, the host can enable **Guest trivia replies** under Privacy. Read the question and choices aloud or type them yourself. Only the first standalone A, B, C or D in party or raid chat from each invited guest counts. Remove guests for Blackjack, Mystery, cards, item guessing, predictions and ballots.

## Set up a party or raid

The journal shortcuts **/fabook party** and **/fabook raidnight** work anywhere. Add **games** for the lobby, **table** for the current round or **pulls** for the private recap. Click **Party Social** or **Raid Social** at the top of the journal for the lobby. A shared game works independently of the personal journal. Opening either window never enables discovery or starts a game.

**Local** works with sync off. After obtaining permission, a host can click a guest in Lobby to include them in a game. Click again to remove them. For connected players, double-click their row to transfer hosting or right-click twice to remove them from future games. If a host disconnects, members try to choose a connected replacement after a grace period. A pending vote or an unfinished roll that requires the missing host may be canceled. After a reload, join the current host again to request the room log. Use **Resync** for missing events. Leave a closed table before joining a new one.

**Privacy** controls discovery, saved statistics, saving rivals, permission for other participants to remember your results, objective marking, guest trivia, turn sounds, weekly reset day and postcard retention. Each character starts with sharing off. Group addon messages include room activity, game versions, names, selected objectives, answers and results. Any receiver in the group can inspect those packets, including messages replayed for a late arrival. Individual votes use an addon whisper to the host. There is no public chat, external server or shared account database. Only play with trusted groups.

WoW can restrict addon messages by realm or during encounters. Check the sync indicator and use Local when restrictions prevent group play. A timer pauses while the host is in combat or cannot communicate. Expiration scores cards and votes, locks predictions and cancels unfinished rolls. Wait for a visible result before making another move. A game may need to be canceled if a required participant leaves.

## Plan a game night

Try **Tavern Night** with a 3×3 cooperative Bingo card while the group gathers. On the first break, try **Guess the item** with the Boss clue and see who knows the loot table. Finish with a **Most helpful** ballot and save a postcard before leaving the instance.

Themes add colors, a crest and themed objectives. For a guild event, choose **Guild Anniversary** and add a short custom square like “Recall our first clear”. Choose **Dragon Slayer** for boss challenges or **Pirate Night** for a scavenger hunt. You can also pick Goblin Games, Darkmoon Carnival, Frostbound, Shadow Council, Royal Tournament, Hardcore Night, Seasonal Holidays or Random Chaos.

## Roll games

The host chooses a minimum and maximum from 1 to 10,000. The minimum must be lower than the maximum. Always follow the current prompt. Some rounds use a different range, especially playoffs. The host’s client checks eligible players, turn order and bounds. A roll typed into ordinary chat cannot substitute for a system result. WoW cannot tell the host which game you meant when you roll the same range for two different reasons.

| Game | How to win |
| --- | --- |
| High Roll | Highest single roll wins. |
| Low Roll | Lowest single roll wins. |
| Death Roll | Take turns in shuffled order. Start at 1 through the host’s maximum. Each roll becomes the next maximum. Rolling 1 eliminates you and restores the starting maximum. Last survivor wins. |
| Closest Number | Roll nearest the target revealed at the start. Both sides count. |
| Without Going Over | Roll closest to the target without exceeding it. If everyone goes over, nobody wins. |
| Blackjack 21 | Roll 1–10 for each hit. After at least one hit you can stand. Reaching 21 ends your turn. Going over busts. Highest unbusted total wins. |
| Last Raider Standing | The lowest roll and everyone tied for it go out each round. If all rolls match, everyone plays again. Keep going until one player remains. |
| King of the Hill | Two players face off in shuffled order. The higher roll holds the hill and meets the next challenger. Hold the hill through the last duel to win. |
| Lucky Seven | Get as close as possible to a number ending in 7. Both 7 and 87 are perfect hits. |
| Dice Poker | Roll 1–6 three times. Triples beat pairs and pairs beat unpaired dice. Higher triples or pairs win, with the spare die breaking equal pairs. Unpaired dice compete on their sum. |
| Team Roll | Each subgroup competes on its average. The highest average wins for everyone in that subgroup. |
| Class Wars | Same as Team Roll, grouped by class. Both team games require at least two teams. |
| Progressive Elimination | Meet the cutoff to advance. It rises each round. If everyone falls short, the highest rolls stay in. Ties at the maximum go to a playoff. |
| Perfect Roll | Hit the exact target. Each player gets one try per round. Stop after a round with a hit. After three misses each, the closest roll across all three rounds wins. |
| Mystery Rules | Reveal a surprise game when play begins and follow its rules. Only games that can run with your player count are eligible. |

Tied finalists play off with a high roll from 1 to 100. In team games all members of tied teams roll again and the averages decide. Four tied playoffs produce a shared win, except that the current king defends the hill. Last Raider Standing also shares a win after four consecutive full ties. An exceptionally long game ends in a draw at 2,048 actions.

## Bingo and scavenger hunts

Choose **3×3** for a quick break or **5×5** for a longer challenge. The center is free. Hover a tile for its text. Click it when you complete the objective. Marks are final for that round. A marked square shows **DONE**. The counter excludes the free space. Custom clues take priority over the standard pool, so put your favorite clues first.

| Mode | Objective |
| --- | --- |
| Classic | Complete a row, column or diagonal. |
| Blackout | Mark the entire board. |
| Four Corners | Mark all four corner tiles. |
| Cross | Complete both the middle row and middle column. |
| Cooperative | Work on a single shared card. One completed line wins for the whole group. |
| Group | Share a card with your raid subgroup. The first subgroup to finish a line wins. |
| Individual | Each player gets a separately shuffled card. Finish a line. |
| Speed | Mark the most tiles before time runs out. With no timer selected, Speed starts at two minutes. |
| Mystery | Mark a visible square to reveal another clue. Complete a line. |
| Boss | Play a line game with encounter objectives. Mark what you observed after the pull. |

In a **Scavenger hunt**, visit locations and find objects from your card. Complete every clue or lead on marked squares when the host closes the round. Agree on what counts before you start. Most social objectives depend on the players’ judgment.

## Quizzes, predictions and awards

- **Trivia** offers Easy, Expert and Mixed questions. **Guess the item** offers Icon, Dungeon, Boss, Level, Slot, Silhouette and Profession clues from the bundled atlas. Select one of four answers. Your choice locks immediately. The reveal shows the correct answer when everyone has answered or the host closes the question. Everyone who answered correctly wins.
- **Predictions** take one whole number per player from 0 to 999,999. Try predicting the number of attempts until the next kill. Agree on when to start counting. The host locks predictions before the event and enters the actual result afterwards. They lock automatically when everyone has answered. Closest guesses win, including ties.
- **Ballots** let you nominate a player for an award such as Raid MVP, Best save or Best newcomer. The host sees individual votes and shares totals when voting closes. Tied nominees can share an award. Close the ballot before transferring the host role.

## Read the standings

A completed game with points enabled awards **10 points to each winner** and **1 to each other participant**. Turn points off to play for bragging rights. Those results still count for game statistics. Ballots and canceled games do not count toward game statistics.

The room board ranks players by points, then wins, then name. Longer-term standings are personal records from games you participated in and chose to save. They can differ between players. A season spans 91 days. Your rivals’ records count the times you won, they won or you both won in a shared game.

The roll statistics scale each result to its own range. A roll at the minimum scores 0% and a roll at the maximum scores 100%. A 20 on a 1–20 die and a 100 on a 1–100 die are both perfect. The 1–100 distribution uses only that exact range. Past rolls do not change your odds.

## Review a pull

Open `/fabook pulls` for a private recap. Turn **Auto recap** on to see the window after combat. Select **This boss** to filter the history, click a bar to revisit a pull and add a personal note. The chart shows up to five attempts on that boss in the selected visit. A missing outcome stays **Unresolved** and a missing start can leave a kill **Untimed**.

Hover the metrics to check their scope. The best kill matches the boss, instance and difficulty. The time gap compares two attempts in the same visit. Supply changes can include trade and loot. Durability compares matching equipment slots. A repair quote covers all repairs reported by a vendor before entry. Your personal notes stay on this character.

## Keep a memory

Review the winners, choose a quote with your group’s permission and save a postcard while the visit is active. Keep private details out of shared text. Saving other players’ names in the standings and awards depends on both your settings and their sharing choices. A postcard is a local snapshot. Other players can make their own copy of the evening.

For personal raid planning, field notes, loot receipts and the Museum, open [Raid Night](RaidNight.md) with `/fabook raidnight`.

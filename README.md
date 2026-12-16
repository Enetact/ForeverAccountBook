<img align="right" src="art/Forever-AccountBook.png" alt="Forever AccountBook emblem" width="104" height="104">

# Forever AccountBook

[![Build and test](https://github.com/Enetact/ForeverAccountBook/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/Enetact/ForeverAccountBook/actions/workflows/ci.yml)

A free **World of Warcraft Forever** addon for planning your next upgrade, finding supplies across characters and preparing for a dungeon. Everything runs inside the game.

[Illustrated how-to guide](docs/Gallery.md) · [Player reference](docs/PlayerGuide.md) · [Coach](docs/Coach.md) · [Continuous leveling beta](docs/QuestCoachBeta.md) · [Command list](docs/PlayerGuide.md#commands) · [Changelog](CHANGELOG.md) · [Roadmap](ROADMAP.md)

## Get started

Look for **Forever AccountBook** on [CurseForge](https://www.curseforge.com/wow/addons/forever-accountbook) or choose the versioned `ForeverAccountBook-*.zip` under [GitHub Releases](https://github.com/Enetact/ForeverAccountBook/releases). New files may take time to appear during moderation.

1. With WoW closed, extract the addon ZIP into `_forever_/Interface/AddOns/`. If you downloaded the source, copy only the inner [ForeverAccountBook](ForeverAccountBook/) folder. Check that `AddOns/ForeverAccountBook/ForeverAccountBook.toc` exists.
2. Enable **Forever AccountBook** on the character screen. Enter the world and type `/fabook start` for the walkthrough.
3. Visit your personal bank and let its scan finish. Repeat for each alt you want to track. In **Inventory**, enable **All alts** and search for an item.

WoW stores the last observed records locally in `ForeverAccountBookDB`. An unvisited bank is unknown. When updating, leave the `WTF` folder intact.

## What do you want to do first?

[Find an item on an alt](docs/Gallery.md#find-an-item) · [Check upgrades](docs/Gallery.md#spot-upgrades) · [Follow a quest chain](docs/Gallery.md#trace-a-quest-chain) · [Level a gathering skill](docs/Gallery.md#level-a-gathering-skill) · [Host Bingo](docs/Gallery.md#play-bingo-together)

## Smart leveling in 3.5

Click **Analyze quests** or type `/fabook analyze`. **My plan** shows what to do first. **To 60** compares quest hubs across level ranges. **Find quests** separates confirmed offers from possible pickups, and **XP & loot** explains the estimates. See the [leveling walkthrough](docs/LevelingBeta.md).

Choose **Start route** or **Resume**. Follow the gold dots and edge arrow on the minimap toward **1**. At **HERE**, check the task and how many you have left. Right-click a numbered plan step for instructions, the turn-in and possible rewards. The trail points straight toward the task. Pick a safe way around obstacles.

## Hero gallery in 3.4

Click the character portrait or type **`/fabook gallery`**. Pick one of eight palettes, pin a pixel landscape and preview the login card. Switch to the game portrait for your current character. [Explore the artwork and controls](docs/HeroGallery.md).

## Party Night and Raid Social in 3.4

Open **`/fabook party`** or **`/fabook raidnight`** anywhere. Start a journal before entering a dungeon or raid. The previous group roster shortcut is now **`/fabook members`**.

Try **`/fabook social`** for [group games and awards](docs/RaidSocial.md) or **`/fabook pulls`** to review your last encounter. Choose Local for a private game. Enabling discovery exchanges version and game data with your party or raid through WoW's addon messages. Ballot choices go to the host. Saving social statistics and allowing other players to remember your results are separate opt-ins.

## Raid Night in 3.3

Open **Run companion → Options → Raid Night** or type `/fabook raidnight`. Start a private raid journal, compare drops against your wishlist, pack supplies, and review errands before leaving. Preserve the story behind an item or play a themed bingo card on a break. [Read the Raid Night guide](docs/RaidNight.md).

## What’s new in 3.1

Open **Hub** and choose [Quest session](docs/SessionPlan.md) or [Gather routes](docs/GatherRoutes.md). Shortcuts include `/fabook hour`, `/fabook gatherroute mining` and `/fabook maxgold herbalism`. The gathering planner includes 42 outdoor scouting loops. A timed comparison keeps wallet changes and unsold material estimates separate.

### Preview a quest on the World Map

Open `/fabook quests` outdoors on **Current**. **Ctrl-click** an active quest to open WoW’s World Map at its next known step. A gold **!** marks that spot while you inspect it. Closing the map leaves your usual directions in place. Try `/fabook questpins on` for your whole log or [read the map guide](docs/QuestMap.md) for minimap settings, zone-only hints and limitations.

## Compare an upgrade

Type `/fabook why`, choose a slot and select a candidate. **Breakdown** shows which item it would replace and how the active profile values each stat. Check the tooltip for effects a weighted score can miss.

[![Chest upgrade for a Shadow Priest with gains from spell power and hit and four offsetting losses](art/previews/upgrade-details.png)](docs/Gallery.md#compare-gear)

*Offline example with fictional character data, placeholder icons and substitute fonts. [Follow the 25 illustrated walkthroughs](docs/Gallery.md).*

## Plan your next session

| I want to… | Command | First step |
| --- | --- | --- |
| [Find a useful quest](docs/ActivityMap.md) | `/fabook hub` | Select **Gear rewards**, then right-click a lead to inspect its prerequisites. |
| [Pick a dungeon](docs/DungeonPrep.md) | `/fabook dungeons` | Compare quest and loot opportunities. Open a wing to see its checklist. |
| [Restock supplies](docs/Shopping.md) | `/fabook shop` | Choose **Missing** and check whether recent bank stock covers a shortage. |
| [Review a run](docs/RunCompanion.md) | `/fabook companion` | Open **Bosses** for observed kills or **My drops** for personal loot. |
| [Catch up on alerts](docs/Inbox.md) | `/fabook notices` | Open **History** or set quiet hours in **Options**. |
| [Change my shortcuts](docs/HomeLayouts.md) | `/fabook home` | Try **Layout → Dungeons** and select **Wide** for longer labels. |

## Help and development

- [Report a bug, correct game data or suggest a feature](https://github.com/Enetact/ForeverAccountBook/issues/new/choose). Run `/fabook check` outside combat and use `/faberrors` for relevant errors. Omit names, account files and chat from reports.
- [Report a security concern](SECURITY.md) · [Contribute and run tests](CONTRIBUTING.md) · [Publish a build](docs/Publishing.md) · [Client checks](docs/Release.md)
- [MIT license](LICENSE) for original code · [Third-party credits and terms](THIRD_PARTY_NOTICES.md) · [Distribution review](docs/DistributionReview.md)

Forever AccountBook is an independent community project. World of Warcraft belongs to Blizzard Entertainment.

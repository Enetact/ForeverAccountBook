# People and Group finder

## Find your group

1. On the logged-in character, open **People → Friends** for the WoW character list or **Party** for party and raid members. If the friend list is unavailable, open the game’s Social panel and check again.
2. Left-click another character to add or remove a local favorite. Right-click a favorite to cycle tags for dungeons, raids, quests, crafting, PvP or mentoring. Each character has a separate list. These actions leave the game's friends list unchanged.
3. **Group finder → Finder** opens the game’s Browse tab on a left-click outside combat, if available. Use the game’s controls to search, apply or form a group. Reopen AccountBook to review **Listings**. When a client or character cannot use the native browser, try the game’s own Group Finder key.
4. **Listings** reads up to 60 filtered search results exposed by the game. Rows show the first known activity, group size, age and extra activities where available. Clicking a listing returns to the browser. Results can change there before you act. Censored, unavailable and delisted entries may be absent. A failed search clears the view until the next successful result event.
5. **Group plan** shows known assigned roles and a personal role you can cycle. A game assignment takes priority over your planned role. The five-player checklist suggests one tank, one healer and three damage dealers. It skips offline players and unknown roles when counting coverage. Raid rosters show current counts instead. Check assignments with the group. Links open the dungeon guide and key checks.

## What stays on this device

**Group finder → Privacy** controls the selected character. Recent group history starts off. Enable it to retain up to 60 distinct recent teammates from that character's party and raid rosters with observation time, group type and reported role where known. Entries older than 30 days are removed on the next observation or recent-list view. Switching off erases recent names. Saved favorites are independent and limited to 50 WoW character names with local tags. Name changes can leave unmatched entries. Remove them with a click.

Right-click **Clear recent groups**, **Clear favorites** or **Clear social data** in Privacy. Clearing all social data also resets the planned role. The settings use the addon's existing local SavedVariables. Anyone with access to those files may read them.

Social data excludes Battle.net contacts, real names, BattleTags, player GUIDs, friend notes, chats, listing text and owners. Friend and listing rows are read from the current client. AccountBook never scans nearby players, sends a search, applies, posts, invites, whispers or changes game roles. Other characters’ live views require logging in on them.

## Client references and verification

The [Forever friend API](https://wowaddons.gg/forever-api/C_FriendList) provides character friends. [Party events](https://wowaddons.gg/forever-api/C_PartyInfo) trigger roster updates. [Finder availability](https://wowaddons.gg/forever-api/C_LFGInfo) and [finder results](https://wowaddons.gg/forever-api/C_LFGList) are optional. The Forever UI source defines the [native toggle and tab indices](https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_GroupFinder_VanillaStyle/Blizzard_LFGVanilla_ParentFrame.lua) and [filtered result handling](https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_GroupFinder_VanillaStyle/Blizzard_LFGVanilla_Browse.lua).

Run `python tests/test_social.py` with Python and `lupa.lua51` for offline verification. In the target client, test a friend with a surname, a small group, an unavailable role, a raid, a failed finder search and a successful native search. Confirm that clicking Browse during combat leaves the game window unchanged. Check that Privacy clears the selected character’s entries on reload.

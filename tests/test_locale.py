"""Verify automatic locale, saved preferences, labels and narrow filter widths."""
from pathlib import Path
import re
from lupa.lua51 import LuaRuntime

source=(Path(__file__).resolve().parent.parent/"ForeverAccountBook"/"Locale.lua").read_text(encoding="utf8")
keys=re.findall(r'^\s*\["([^"]+)"\]\s*=',source,re.M)
assert len(set(keys))==len(keys), "Duplicate translation key"
pages="""Journal|Characters|Inventory|Currencies|Quests|Access & keys|Reputation|Professions|Statistics|Lockouts|My goals|History|Equipment|BiS plans|Loot atlas|Farm routes|Gear sets|Quest chains|Faction rewards|Crafting|Economy|Raid prep|Settings|Account|Planner""".split("|")
filters="""Worn|Target|Compare|Profiles|Plans|Progress|Missing|Choices|Instances|Bosses|Drops|Quests|Targets|Alternates|Nearby|Pinned|Saved sets|Save gear|Copy plan|Edit slot|Chains|Steps|Next|Rewards|Available|Locked|Farm plan|Recipes|Materials|Shopping|Mail|Auctions|Storage|Economy|Checklist|Supplies|Enchants|Resists|Language|Profiler|About""".split("|")
insights=(Path(__file__).resolve().parent.parent/"ForeverAccountBook"/"Insights.lua").read_text(encoding="utf8")
sections=re.search(r"I\.sections\s*=\s*\{(.*?)\n\}",insights,re.S).group(1)
groups=re.findall(r'\{"([^"]+)",\s*\d+,\s*\{([^}]+)\}',sections)
assert len(groups)==12
for title,group in groups:
    pages.append(title)
    filters.extend(re.findall(r'"([^"]+)"',group))
guide=(Path(__file__).resolve().parent.parent/"ForeverAccountBook"/"GuidePages.lua").read_text(encoding="utf8")
sections=re.search(r"Q\.sections\s*=\s*\{(.*?)\n\}",guide,re.S).group(1)
guide_groups=re.findall(r'\{"([^"]+)",\s*\d+,\s*\{([^}]+)\}',sections)
assert len(guide_groups)==12
for title,group in guide_groups:
    tabs=re.findall(r'"([^"]+)"',group)
    assert len(tabs)==4,title
    pages.append(title)
    filters.extend(tabs)
filters.append("Guide")
toolkit={
    "Today": "Account|Daily|Weekly|Turn-ins",
    "Leveling": "Pace|Sessions|Zones|Plan",
    "Quest tracker": "Smart list|Pinned|My route|Options",
    "Market history": "Latest|Watchlist|Trends|Details",
    "Craft margins": "Recipes|Costs|Missing|Assumptions",
    "Dungeon prep": "Choose|Before going|Quests|Boss loot",
    "Run review": "Recent|Summary|Loot|Compare",
    "Gathering": "Mark spot|My spots|Circuit|Manage",
    "Skill paths": "Skills|Next ranks|Materials|Recipes",
    "Appearance": "Themes|Display|Overlays|Shortcuts",
    "Search": "All|Pages|Quests|Items",
    "First steps": "Welcome|Gear|Adventures|Economy",
}
actual=(Path(__file__).resolve().parent.parent/"ForeverAccountBook"/"Toolkit.lua").read_text(encoding="utf8")
section=re.search(r"B\.sections\s*=\s*\{(.*?)\n\}",actual,re.S).group(1)
groups=re.findall(r'\{"([^"]+)",\s*\d+,\s*\{([^}]+)\}',section)
assert list(toolkit.items())==[(title,"|".join(re.findall(r'"([^"]+)"',tabs))) for title,tabs in groups]
pages.extend(toolkit)
for group in toolkit.values():
    filters.extend(group.split("|"))
filters.extend(["Tools","Start"])
play={
    "Upgrade trips": "Best trips|Quests|Dungeons|Other",
    "Trip details": "Overview|Upgrades|Before going|Route",
    "Supply plan": "Materials|On alts|Shortages|Crafters",
    "Craft routes": "Products|Ingredients|Steps|Shopping",
    "Faction goals": "Overview|Pinned|Next rank|Rewards",
    "Faction guide": "Standing|Quests|Gear|History",
    "Game plan": "Priorities|Gear|Adventure|Account",
    "Bag browser": "All|Wearable|Materials|Review",
    "Packing lists": "Checklist|Restock|Edit list|Options",
    "Run rankings": "XP|Gold|Reals|Time",
    "Session report": "Summary|Bag changes|Gear swaps|Progress",
    "My agenda": "Open|Done|Add task|Manage",
}
actual=(Path(__file__).resolve().parent.parent/"ForeverAccountBook"/"Play.lua").read_text(encoding="utf8")
section=re.search(r"A\.sections\s*=\s*\{(.*?)\n\s*\}",actual,re.S).group(1)
groups=re.findall(r'\{\s*"([^"]+)"\s*,\s*\d+\s*,\s*\{([^}]+)\}',section)
actual_groups=[(title,re.findall(r'"([^"]+)"',tabs)) for title,tabs in groups]
assert [(title,group.split("|")) for title,group in play.items()]==actual_groups
for title,tabs in actual_groups:
    pages.append(title)
    filters.extend(tabs)
filters.append("Play")
explore={
    "Boss journal": "Encounters|By boss|Targets|Details",
    "Loot history": "Recent|By item|Goals|Sources",
    "Training costs": "Skills|Recipes|Affordable|Missing",
    "Recipe study": "Overview|Materials|Batches|Compare",
    "Dungeon maps": "Instances|Map|Bosses|Quests",
    "Compare alts": "Equipment|Skills|Factions|Currencies",
    "Gear timeline": "By level|By slot|Dungeons|Tracked",
    "My home": "My cards|Arrange|Recent|Start page",
    "Quest steps": "My quests|Walkthrough|Chain|Map points",
    "Field notes": "All notes|Places|Linked|Write",
}
actual=(Path(__file__).resolve().parent.parent/"ForeverAccountBook"/"Explore.lua").read_text(encoding="utf8")
section=re.search(r"\.sections\s*=\s*\{(.*?)\n\s*\}",actual,re.S).group(1)
groups=re.findall(r'\{\s*"([^"]+)"\s*,\s*\d+\s*,\s*\{([^}]+)\}',section)
explore_groups=[(title,re.findall(r'"([^"]+)"',tabs)) for title,tabs in groups]
assert [(title,group.split("|")) for title,group in explore.items()]==explore_groups
for title,tabs in explore_groups:
    pages.append(title)
    filters.extend(tabs)
filters.extend(["Home","Explore"])
focus={
    "Quick plan": "Best fit|Gear|Adventure|Errands",
    "Dungeon hunts": "Targets|Instances|Attempts|Plan",
    "Alt supplies": "Needs|Providers|Pick list|Review",
    "Quest circuit": "Nearby|Stops|Deferred|Options",
    "Farm results": "By route|Runs|Materials|Data quality",
    "Compare gear": "Compare|Pick left|Pick right|Saved pairs",
    "Time budget": "Timer|Checklist|History|Options",
}
actual=(Path(__file__).resolve().parent.parent/"ForeverAccountBook"/"Focus.lua").read_text(encoding="utf8")
section=re.search(r"\.sections\s*=\s*\{(.*?)\n\s*\}",actual,re.S).group(1)
groups=re.findall(r'\{\s*"([^"]+)"\s*,\s*\d+\s*,\s*\{([^}]+)\}',section)
focus_groups=[(title,re.findall(r'"([^"]+)"',tabs)) for title,tabs in groups]
assert [(title,group.split("|")) for title,group in focus.items()]==focus_groups
for title,tabs in focus_groups:
    pages.append(title)
    filters.extend(tabs)
filters.extend("Focus|Paused|Scan current|Start timer|Finish|Pause|Resume|Choose left|Choose right|Quick plan".split("|"))
filters.extend(["Running","Over time"])
stock_status="Check binding|Assigned|Incoming|Outgoing|Own bank|Check realm / side|Check plans|Scan bags|Located|Still short|Unknown age|Stale|Held|Other claims|Scanned|Bags only".split("|")
pages.extend(stock_status+["Show all items"])
kit={
    "Map layers": "Display|Layers|Points|Status",
    "Loadout lab": "Outfit|Pick item|Stats|Presets",
    "Skill route": "Goal|Steps|Shopping|Review",
    "Wealth": "Balances|Changes|Stock|Coverage",
    "Field bar": "Preview|Modules|Layout|Behavior",
    "Upgrade inbox": "Ready|In bank|Later|Dismissed",
    "Milestones": "Overview|Progress|Earned|Records",
    "Reward choices": "Choices|Details|Recent|Options",
    "Calendar": "Timeline|Cooldowns|Timers|Options",
    "Bag review": "Overview|Combine|Review|Keep",
    "Slot board": "Board|Candidates|Watch|Filters",
}
actual=(Path(__file__).resolve().parent.parent/"ForeverAccountBook"/"Kit.lua").read_text(encoding="utf8")
section=re.search(r"\.sections\s*=\s*\{(.*?)\n\s*\}",actual,re.S).group(1)
groups=re.findall(r'\{\s*"([^"]+)"\s*,\s*\d+\s*,\s*\{([^}]+)\}',section)
kit_groups=[(title,re.findall(r'"([^"]+)"',tabs)) for title,tabs in groups]
assert [(title,group.split("|")) for title,group in kit.items()]==kit_groups
for title,tabs in kit_groups:
    pages.append(title)
    filters.extend(tabs)
filters.append("Kit")
track={
    "Run splits":"Pace|Visits|Records|Options",
    "Enhancements":"Equipment|Options|Shopping|Review",
    "Gold ledger":"Summary|Changes|Categories|Options",
    "Quest paths":"Targets|Path|Rewards|Saved",
    "Trails":"Map|Add stops|Edit list|My trails",
    "Next up":"Now|Pinned|Snoozed|Options",
    "Dungeon board":"Dungeons|Checklist|Quests|Loot",
    "Leveling path":"Plan|Quests|Dungeons|Goals",
    "Farm analysis":"Compare|Sessions|Materials|Options",
    "Bag atlas":"Bags|Bank|Owners|Watch",
}
actual=(Path(__file__).resolve().parent.parent/"ForeverAccountBook"/"Toolkit.lua").read_text(encoding="utf8")
section=re.search(r"B\.sections\s*=\s*\{(.*?)\n\}",actual,re.S).group(1)
groups=re.findall(r'\{"([^"]+)",\s*\d+,\s*\{([^}]+)\}',section)
assert list(toolkit.items())==[(title,"|".join(re.findall(r'"([^"]+)"',tabs))) for title,tabs in groups]
pages.extend(toolkit)
for group in toolkit.values():
    filters.extend(group.split("|"))
filters.extend(["Tools","Start"])
play={
    "Upgrade trips": "Best trips|Quests|Dungeons|Other",
    "Trip details": "Overview|Upgrades|Before going|Route",
    "Supply plan": "Materials|On alts|Shortages|Crafters",
    "Craft routes": "Products|Ingredients|Steps|Shopping",
    "Faction goals": "Overview|Pinned|Next rank|Rewards",
    "Faction guide": "Standing|Quests|Gear|History",
    "Game plan": "Priorities|Gear|Adventure|Account",
    "Bag browser": "All|Wearable|Materials|Review",
    "Packing lists": "Checklist|Restock|Edit list|Options",
    "Run rankings": "XP|Gold|Reals|Time",
    "Session report": "Summary|Bag changes|Gear swaps|Progress",
    "My agenda": "Open|Done|Add task|Manage",
}
actual=(Path(__file__).resolve().parent.parent/"ForeverAccountBook"/"Play.lua").read_text(encoding="utf8")
section=re.search(r"A\.sections\s*=\s*\{(.*?)\n\s*\}",actual,re.S).group(1)
groups=re.findall(r'\{\s*"([^"]+)"\s*,\s*\d+\s*,\s*\{([^}]+)\}',section)
actual_groups=[(title,re.findall(r'"([^"]+)"',tabs)) for title,tabs in groups]
assert [(title,group.split("|")) for title,group in play.items()]==actual_groups
for title,tabs in actual_groups:
    pages.append(title)
    filters.extend(tabs)
filters.append("Play")
explore={
    "Boss journal": "Encounters|By boss|Targets|Details",
    "Loot history": "Recent|By item|Goals|Sources",
    "Training costs": "Skills|Recipes|Affordable|Missing",
    "Recipe study": "Overview|Materials|Batches|Compare",
    "Dungeon maps": "Instances|Map|Bosses|Quests",
    "Compare alts": "Equipment|Skills|Factions|Currencies",
    "Gear timeline": "By level|By slot|Dungeons|Tracked",
    "My home": "My cards|Arrange|Recent|Start page",
    "Quest steps": "My quests|Walkthrough|Chain|Map points",
    "Field notes": "All notes|Places|Linked|Write",
}
actual=(Path(__file__).resolve().parent.parent/"ForeverAccountBook"/"Explore.lua").read_text(encoding="utf8")
section=re.search(r"\.sections\s*=\s*\{(.*?)\n\s*\}",actual,re.S).group(1)
groups=re.findall(r'\{\s*"([^"]+)"\s*,\s*\d+\s*,\s*\{([^}]+)\}',section)
explore_groups=[(title,re.findall(r'"([^"]+)"',tabs)) for title,tabs in groups]
assert [(title,group.split("|")) for title,group in explore.items()]==explore_groups
for title,tabs in explore_groups:
    pages.append(title)
    filters.extend(tabs)
filters.extend(["Home","Explore"])
focus={
    "Quick plan": "Best fit|Gear|Adventure|Errands",
    "Dungeon hunts": "Targets|Instances|Attempts|Plan",
    "Alt supplies": "Needs|Providers|Pick list|Review",
    "Quest circuit": "Nearby|Stops|Deferred|Options",
    "Farm results": "By route|Runs|Materials|Data quality",
    "Compare gear": "Compare|Pick left|Pick right|Saved pairs",
    "Time budget": "Timer|Checklist|History|Options",
}
actual=(Path(__file__).resolve().parent.parent/"ForeverAccountBook"/"Focus.lua").read_text(encoding="utf8")
section=re.search(r"\.sections\s*=\s*\{(.*?)\n\s*\}",actual,re.S).group(1)
groups=re.findall(r'\{\s*"([^"]+)"\s*,\s*\d+\s*,\s*\{([^}]+)\}',section)
focus_groups=[(title,re.findall(r'"([^"]+)"',tabs)) for title,tabs in groups]
assert [(title,group.split("|")) for title,group in focus.items()]==focus_groups
for title,tabs in focus_groups:
    pages.append(title)
    filters.extend(tabs)
filters.extend("Focus|Paused|Scan current|Start timer|Finish|Pause|Resume|Choose left|Choose right|Quick plan".split("|"))
filters.extend(["Running","Over time"])
stock_status="Check binding|Assigned|Incoming|Outgoing|Own bank|Check realm / side|Check plans|Scan bags|Located|Still short|Unknown age|Stale|Held|Other claims|Scanned|Bags only".split("|")
pages.extend(stock_status+["Show all items"])
kit={
    "Map layers": "Display|Layers|Points|Status",
    "Loadout lab": "Outfit|Pick item|Stats|Presets",
    "Skill route": "Goal|Steps|Shopping|Review",
    "Wealth": "Balances|Changes|Stock|Coverage",
    "Field bar": "Preview|Modules|Layout|Behavior",
    "Upgrade inbox": "Ready|In bank|Later|Dismissed",
    "Milestones": "Overview|Progress|Earned|Records",
    "Reward choices": "Choices|Details|Recent|Options",
    "Calendar": "Timeline|Cooldowns|Timers|Options",
    "Bag review": "Overview|Combine|Review|Keep",
    "Slot board": "Board|Candidates|Watch|Filters",
}
actual=(Path(__file__).resolve().parent.parent/"ForeverAccountBook"/"Track.lua").read_text(encoding="utf8")
section=re.search(r"\.sections\s*=\s*\{(.*?)\n\s*\}",actual,re.S).group(1)
groups=re.findall(r'\{\s*"([^"]+)"\s*,\s*\d+\s*,\s*\{([^}]+)\}',section)
track_groups=[(title,re.findall(r'"([^"]+)"',tabs)) for title,tabs in groups]
assert [(title,group.split("|")) for title,group in track.items()]==track_groups
for title,tabs in track_groups:
    pages.append(title)
    filters.extend(tabs)
filters.append("Track")
actual=(Path(__file__).resolve().parent.parent/"ForeverAccountBook"/"Hub.lua").read_text(encoding="utf8")
section=re.search(r"\.sections\s*=\s*\{(.*?)\n\s*\}",actual,re.S).group(1)
groups=re.findall(r'\{\s*"([^"]+)"\s*,\s*\d+\s*,\s*\{([^}]+)\}',section)
hub_groups=[(title,re.findall(r'"([^"]+)"',tabs)) for title,tabs in groups]
assert len(hub_groups)==5
for title,tabs in hub_groups:
    pages.append(title)
    filters.extend(tabs)
filters.append("Hub")
map_hint="Map ID and X Y or just X Y"
pages.append(map_hint)
for table in ("sources","styles","orders","show"):
    choices=re.search(r"I\."+table+r"\s*=\s*\{([^}]+)\}",insights).group(1)
    filters.extend(re.findall(r'"([^"]+)"',choices))
filters.extend("More|Name|Recent|Undo|Slot|Spec|Ready|Prefs|Reset|Slots|Float|Back|Go back|Jump|Show all|Hide done".split("|"))
expected={"enUS":"Journal","deDE":"Übersicht","esES":"Diario","frFR":"Journal","ptBR":"Diário"}
back={"enUS":"Go back","deDE":"Zurück","esES":"Volver","frFR":"Retour","ptBR":"Voltar"}
more={"enUS":"More","deDE":"Mehr","esES":"Más","frFR":"Plus","ptBR":"Mais"}
for client,resolved in (("enGB","enUS"),("deDE","deDE"),("esES","esES"),("esMX","esES"),
                        ("frFR","frFR"),("ptPT","ptBR"),("ptBR","ptBR"),("koKR","enUS")):
    lua=LuaRuntime(unpack_returned_tuples=True)
    lua.globals().locale=client
    lua.execute("function GetLocale() return locale end; ns={}")
    lua.compile(source)("ForeverAccountBook",lua.globals().ns)
    ns=lua.globals().ns
    assert ns.CurrentLanguage()==resolved and ns.T("Journal")==expected[resolved]
    assert ns.T(None) is None and ns.T(99)==99 and ns.T("item:123")=="item:123"
    assert not ns.SetLanguage("frFR")
    lua.execute("ForeverAccountBookDB={ui={scale=.8},characters={a={name='Test'}}}")
    assert [row.code for _,row in ns.LocaleChoices.items()]==["auto","enUS","deDE","esES","frFR","ptBR"]
    for code,title in expected.items():
        assert ns.SetLanguage(code) and ns.CurrentLanguage()==code
        assert ns.T("Journal")==title
        assert ns.T("Go back")==back[code] and ns.T("Go back")!=ns.T("Back")
        assert ns.T("More")==more[code]
        assert len(ns.T("Tools"))<=6 and len(ns.T("Start"))<=6
        assert ns.T("Play")=={"enUS":"Play","deDE":"Spiel","esES":"Jugar","frFR":"Jouer","ptBR":"Jogar"}[code]
        assert len({ns.T(title) for title,_ in actual_groups})==12
        assert len(ns.T("Home"))<=8 and len(ns.T("Explore"))<=10
        assert len({ns.T(title) for title,_ in explore_groups})==10
        assert len(ns.T("Focus"))<=10 and len({ns.T(title) for title,_ in focus_groups})==7
        assert ns.T("Choose left")!=ns.T("Choose right")
        assert len({ns.T(k) for k in ("Start timer","Finish","Pause","Resume")})==4
        assert len({ns.T(k) for k in ("Ready","Paused","Running","Over time")})==4
        assert all(len(ns.T(k))<=18 for k in stock_status)
        assert len(ns.T("Kit"))<=6 and len({ns.T(title) for title,_ in kit_groups})==11
        assert len(ns.T("Track"))<=6 and len({ns.T(title) for title,_ in track_groups})==10
        assert len(ns.T("Hub"))<=8 and len(ns.T("Inbox"))<=8
        for key,tabs in kit_groups+track_groups+hub_groups:
            assert len(ns.T(key))<=20,(code,key,ns.T(key))
            assert len({ns.T(f) for f in tabs})==4,(code,key,tabs)
        for key,tabs in focus_groups:
            assert len(ns.T(key))<=20,(code,key,ns.T(key))
            assert len({ns.T(f) for f in tabs})==4,(code,key,tabs)
        for key,tabs in explore_groups:
            assert len(ns.T(key))<=20,(code,key,ns.T(key))
            assert len({ns.T(f) for f in tabs})==4,(code,key,tabs)
        for key,tabs in actual_groups:
            assert len(ns.T(key))<=20,(code,key,ns.T(key))
            assert len({ns.T(f) for f in tabs})==4,(code,key,tabs)
        assert len({ns.T(k) for k in toolkit})==12
        for key,group in toolkit.items():
            assert len(ns.T(key))<=20,(code,key,ns.T(key))
            assert len({ns.T(f) for f in group.split("|")})==4,(code,key)
        assert ns.T("Guide")=={"enUS":"Guide","deDE":"Guide","esES":"Guía","frFR":"Guide","ptBR":"Guia"}[code]
        assert ns.T(map_hint).count("X Y")==2
        if code!="enUS": assert ns.T(map_hint)!=map_hint
        for key in pages+filters:
            assert ('["'+key+'"]') in source
            label=ns.T(key)
            if code=="enUS": assert label==key
            assert label and (key not in filters or len(label)<=12),(key,label)
        assert not ns.SetLanguage("xx") and ns.CurrentLanguage()==code
    assert ns.SetLanguage("auto") and ns.CurrentLanguage()==resolved
    lua.execute('assert(ForeverAccountBookDB.ui.scale==.8 and ForeverAccountBookDB.characters.a.name=="Test")')
print("PASS - localized navigation and filters, locale detection, saved choices and fallback")

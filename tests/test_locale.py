"""Verify automatic locale, saved preferences, labels and narrow filter widths."""
from pathlib import Path
from lupa.lua51 import LuaRuntime

source=(Path(__file__).resolve().parent.parent/"ForeverAccountBook"/"Locale.lua").read_text(encoding="utf8")
pages="""Journal|Characters|Inventory|Currencies|Quests|Access & keys|Reputation|Professions|Statistics|Lockouts|My goals|History|Equipment|BiS plans|Loot atlas|Farm routes|Gear sets|Quest chains|Faction rewards|Crafting|Economy|Raid prep|Settings|Account|Planner""".split("|")
filters="""Worn|Target|Compare|Profiles|Plans|Progress|Missing|Choices|Instances|Bosses|Drops|Quests|Targets|Alternates|Nearby|Pinned|Saved sets|Save gear|Copy plan|Edit slot|Chains|Steps|Next|Rewards|Available|Locked|Farm plan|Recipes|Materials|Shopping|Mail|Auctions|Storage|Economy|Checklist|Supplies|Enchants|Resists|Language|Profiler|About""".split("|")
expected={"enUS":"Journal","deDE":"Übersicht","esES":"Diario","frFR":"Journal","ptBR":"Diário"}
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
        for key in pages+filters:
            assert ('["'+key+'"]') in source
            label=ns.T(key)
            assert label and (key not in filters or len(label)<=12),(key,label)
        assert not ns.SetLanguage("xx") and ns.CurrentLanguage()==code
    assert ns.SetLanguage("auto") and ns.CurrentLanguage()==resolved
    lua.execute('assert(ForeverAccountBookDB.ui.scale==.8 and ForeverAccountBookDB.characters.a.name=="Test")')
print("PASS - localized navigation and filters, locale detection, saved choices and fallback")


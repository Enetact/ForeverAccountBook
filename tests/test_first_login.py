"""First login, a second character and another account each in a clean Lua 5.1 VM."""
import ast
from pathlib import Path
from lupa.lua51 import LuaRuntime, lua_type

here = Path(__file__).parent
src = here.parent / "ForeverAccountBook"
# Reuse the WoW stubs only. Skip the legacy-account fixture and its UI actions.
ui = ast.parse((here / "test_ui.py").read_text(encoding="utf8"))
mock = next(n.value for n in ast.walk(ui) if isinstance(n, ast.Constant)
            and isinstance(n.value, str) and "function emit(event," in n.value)
toc = (src / "ForeverAccountBook.toc").read_text(encoding="utf8").splitlines()

def snapshot(v):
    return {k: snapshot(x) for k, x in v.items()} if lua_type(v) == "table" else v

def login(key, saved=None):
    lua = LuaRuntime(unpack_returned_tuples=True)
    lua.execute(mock)
    lua.globals().alt = key == "a"
    if key == "new":
        lua.execute("""
        function UnitGUID() return "new" end
        function UnitNameUnmodified() return "Fern" end
        function UnitClass() return "Priest","PRIEST" end
        function UnitLevel() return 1 end
        function UnitXP() return 0 end
        function GetMoney() return 0 end
        GetInventoryItemID=nil; GetInventoryItemLink=nil
        C_Container.GetContainerItemInfo=function() end
        C_QuestLog.GetAllCompletedQuestIDs=function() return {} end
        C_QuestLog.GetNumQuestLogEntries=function() return 0 end
        C_CurrencyInfo={}
        """)
    for mod in toc:
        if mod.endswith(".lua"):
            lua.execute((src / mod).read_text(encoding="utf8"),"ForeverAccountBook",lua.globals().ns)
    if saved is not None:
        lua.globals().ForeverAccountBookDB = lua.table_from(saved,recursive=True)
    lua.execute("""
    emit("ADDON_LOADED","ForeverAccountBook")
    emit("PLAYER_LOGIN");emit("PLAYER_ENTERING_WORLD")
    local c=ForeverAccountBookDB.characters[ns.key]
    local cmd=SlashCmdList.FOREVERACCOUNTBOOK
    cmd("")
    assert(ForeverAccountBookLauncher and ForeverAccountBookWindow.player.txt==c.name)
    if ns.key=="b" then
        emit("BANKFRAME_OPENED");emit("BANKFRAME_CLOSED")
        cmd("goal 5001 15")
    end
    cmd("check")
    assert(ns.check and ns.check.total>100 and ns.check.passed==ns.check.total)
    emit("PLAYER_LOGOUT")
    for _,v in ipairs(ns.issues) do error(v.section.." "..v.message) end
    """)
    assert lua.globals().ns.key == key
    print("PASS",key,lua.globals().ns.check.total,"views")
    return snapshot(lua.globals().ForeverAccountBookDB)

first = login("b")
assert set(first["characters"]) == {"b"}
second = login("a", first)["characters"]
assert set(second) == {"a", "b"} and second["b"] == first["characters"]["b"]
assert second["b"]["goals"][1]["id"] == 5001 and second["b"]["bankTotal"] == 80
assert not second["a"].get("bank") and not second["a"].get("goals")
other = login("new")["characters"]
assert set(other) == {"new"} and other["new"]["money"] == 0
assert not other["new"].get("bank") and not other["new"].get("goals")

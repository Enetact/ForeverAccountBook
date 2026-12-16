"""Exercise the floating tracker against real quest and trip state in Lua 5.1."""
import ast
from pathlib import Path

from lupa.lua51 import LuaRuntime


base = Path(__file__).parent
src = base.parent / "ForeverAccountBook"
mock = next(x.value for x in ast.walk(ast.parse((base / "test_ui.py").read_text(encoding="utf8")))
            if isinstance(x, ast.Constant) and isinstance(x.value, str) and "function emit(event," in x.value)
lua = LuaRuntime(unpack_returned_tuples=True)
lua.execute(mock + r"""
function m:IsVisible() return self:visible() end
function m:GetUnboundedStringWidth() return #self.txt*6 end
function InCombatLockdown() return combat or false end
function IsInInstance() return false,"none" end
function GetPlayerFacing() return 0 end
function GetNumGroupMembers() return 0 end
function IsControlKeyDown() return false end
function IsShiftKeyDown() return false end
C_Map={GetBestMapForUnit=function() return 1444 end,
    GetPlayerMapPosition=function() return {x=.5,y=.5} end,
    GetMapWorldSize=function() return 1000,1000 end,
    GetMapInfo=function(id) return {mapID=id,name="Feralas"} end}
C_QuestLog.GetNumQuestLogEntries=function() return 2,2 end
C_QuestLog.GetMaxNumQuestsCanAccept=function() return 20 end
C_QuestLog.IsComplete=function() return ready or false end
WorldMapFrame=CreateFrame("Frame");WorldMapFrame:Hide()
""")
for file in (src / "ForeverAccountBook.toc").read_text(encoding="utf8").splitlines():
    if file.endswith(".lua"):
        lua.execute((src / file).read_text(encoding="utf8"), "ForeverAccountBook", lua.globals().ns)
lua.execute(r"""
ForeverAccountBookDB={schema=1,ui={},characters={}}
emit("ADDON_LOADED","ForeverAccountBook");emit("PLAYER_LOGIN");emit("PLAYER_ENTERING_WORLD")
local J,H,R,T=ns.Journey,ns.QuestTracker,ns.LevelRoute,ns.MinimapRoute
local c,o=J.player(),J.opts()
c.completed={};c.active={};c.zone="Feralas";c.level=46;c.coachMinutes=60
for i=1,2 do
    local q={id=901010+i,name="Camp "..i,min=40,level=46,zone=c.zone,xp=1250,
        objectives={{map=1444,x=52+5*i,y=50,name="Feathers"}},finish={map=1444,x=55,y=55},
        finisher="Ranger"}
    ns.QuestIndex[q.id]=q
    c.active[i]={id=q.id,title=q.name,level=q.level,objectives={"[-] Feathers 4/7"},counts={{have=4,need=7}}}
end
R.command(c,"start")
assert(R.owns(c) and not o.questOverlay)
assert(not ForeverAccountBookQuests or not ForeverAccountBookQuests:IsShown())
o.questOverlay=true;H.refresh()
local f=ForeverAccountBookQuests
local b=f.strip
local function tick(status)
    T.status=status;f.monitor:run("OnUpdate",.2)
end
assert(f:visible() and b:visible() and b.map:visible() and not b.resume:visible())
assert(b.title.txt==R.current(c).steps[1].title and b.second.txt:find(R.current(c).steps[2].title,1,true))
assert(b.action.txt==ns.QuestAnalysis.instruction(c,R.current(c).steps[1]))
assert(b.detail:find("Destination") and b.action.txt:find("Feathers"))
assert(b.action.y+b.action.h<=b.hint.y and b.hint.y+b.hint.h<=b.second.y and b.map.y+b.map.h<=b.action.y)
assert(b.y+b.h<=f.rows[1].y and f.rows[1]:visible())
local count=#objects
tick("Follow gold to 1");assert(b.hint.txt:find("gold dots to 1"))
tick("Follow rim arrow");assert(b.hint.txt:find("edge"))
tick("Bearing only");assert(b.hint.txt:find("direction only"))
tick("Travel to Tanaris");assert(b.hint.txt=="Travel to Tanaris")
tick("At destination");assert(b.hint.txt:find("Search here") and R.owns(c))
c.miniGuide=false;tick("Follow gold to 1");assert(b.hint.txt:find("points up"))
o.showCompass=false;tick("Follow gold to 1");assert(b.hint.txt:find("Click Map"))
assert(#objects==count)
o.showCompass=true;c.miniGuide=true
o.questSmall=true;H.refresh()
assert(b.hint:visible() and not b.second:visible() and b.y+b.h<=f.rows[1].y)
o.qFold=true;H.refresh();assert(not b:visible() and f.h==37)
o.qFold=false;o.questSmall=false;o.questGuidance=false;H.refresh()
assert(not b:visible() and R.owns(c))
o.questGuidance=true;H.refresh()
ready=true;R.invalidate("scan");tick("At destination")
assert(b.hint.txt:find("Hand in") and b.action.txt==ns.QuestAnalysis.instruction(c,R.current(c).steps[1]))
R.command(c,"pause")
local clock=c.levelRouteClock
assert(clock.paused and b.resume:visible() and b.title.txt=="Paused")
assert(not b.hint:visible() and not b.map:visible() and b.action.x+b.action.w<=b.resume.x)
WorldMapFrame:Show();b.resume:run("OnClick","LeftButton")
assert(clock.paused and not R.current(c))
WorldMapFrame:Hide()
combat=true;b.resume:run("OnClick","LeftButton");assert(clock.paused)
combat=false;b.resume:run("OnClick","LeftButton")
assert(R.owns(c) and not clock.paused and c.levelRouteClock==clock and not b.resume:visible())
R.command(c,"pause");R.command(c,"end")
b.resume:run("OnClick","LeftButton")
assert(not R.current(c) and not b:visible() and not c.levelRouteClock)
assert(#ns.issues==0,ns.issues[1] and ns.issues[1].message)
""")
print("Quest tracker passed • Now and Next, live trail hints, compact layout and safe resume")

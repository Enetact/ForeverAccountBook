"""Exercise the Tools group through WoW-style frame events, without a real account."""
import ast
from pathlib import Path
from lupa.lua51 import LuaRuntime

here=Path(__file__).parent
src=here.parent/"ForeverAccountBook"
ui=ast.parse((here/"test_ui.py").read_text(encoding="utf8"))
mock=next(n.value for n in ast.walk(ui) if isinstance(n,ast.Constant) and isinstance(n.value,str) and "function emit(event," in n.value)
lua=LuaRuntime(unpack_returned_tuples=True)
lua.execute(mock+r"""
now,level,xp=1797183546,30,1000
function GetServerTime() return now end
function UnitLevel() return level end
function UnitXP() return xp end
function GetXPExhaustion() return 102 end
function GetRealZoneText() return "Elwynn Forest" end
function InCombatLockdown() return combat end
function IsShiftKeyDown() return shift end
function issecretvalue(t) return t=="SECRET" end
function C_QuestLog.GetInfo(i) return {questID=i+6,title="Quest "..(6+i),frequency=i==1 and 1 or 0} end
function C_QuestLog.IsComplete(id) return id==8 end
function C_QuestLog.GetQuestObjectives(id) return {{text="Part one",finished=true},{text="Part two",finished=false}} end
function C_QuestLog.GetDistanceSqToQuest(id) if id==7 then return 625,true end return "SECRET" end
function C_QuestLog.GetNextWaypoint(id) return 1429,.49,.56 end
C_Map={GetBestMapForUnit=function() return 1429 end,
 GetMapInfo=function() return {name="Elwynn Forest"} end,
 GetPlayerMapPosition=function() return {x=.455,y=.51} end,
 GetMapWorldSize=function() return 2000,1000 end}
""")
for name in (src/"ForeverAccountBook.toc").read_text(encoding="utf8").splitlines():
    if name.endswith(".lua"):
        lua.execute((src/name).read_text(encoding="utf8"),"ForeverAccountBook",lua.globals().ns)
lua.execute(r"""
emit("ADDON_LOADED","ForeverAccountBook");emit("PLAYER_LOGIN");emit("PLAYER_ENTERING_WORLD")
local cmd,c=SlashCmdList.FOREVERACCOUNTBOOK,ns.Journey.player()
local function click(b,mouse)
    assert(b and b:visible(),"missing control")
    b:run("OnEnter");b:run("OnLeave");b:run("OnClick",mouse or "LeftButton")
end
local function clean()
    assert(#ns.issues==0,ns.issues[1] and (ns.issues[1].section.." / "..ns.issues[1].message))
end
cmd("")
local f=ForeverAccountBookWindow
assert(c and f and not ForeverAccountBookQuests)
click(f.action);assert(f.head.txt=="First steps")
click(f.rows[3]);assert(f.head.txt=="Inventory")
click(f.toolsTab);assert(f.head.txt=="Today")
for _,b in ipairs(f.toolNav) do
    click(b);assert(b.title.txt==f.head.txt)
    assert(b.y+b.h<=f.quick.y)
    for _,filter in ipairs(f.filters) do click(filter);clean() end
    for _,tile in ipairs(f.tools) do assert(tile:visible() and tile.launch) end
end
cmd("xp");assert(f.graph:visible() and not f.rows[1]:visible() and f.rows[4].record and c.rested==102)
xp=xp+500;now=now+300;emit("PLAYER_XP_UPDATE")
assert(ns.Activity.pace(c)==6000 and f.graph.bars[2].note:find("500 XP",1,true))
click(f.filters[2]);assert(f.graph.bars[1]:visible())
click(f.filters[3]);assert(not f.graph:visible() and f.rows[1].record.name==c.zone)
cmd("track");assert(f.head.txt=="Quest tracker")
local H=ns.QuestTracker
local list=H.entries(c,1)
assert(list[1].id==8 and list[2].id==7 and list[2].note=="Part two" and list[2].progress==.5)
assert(list[2].tag=="25 yd")
shift=true;click(f.rows[2]);shift=false;assert(c.questStars[1]==7)
click(f.action)
local h=ForeverAccountBookQuests
local function closeBook()
    assert(f:visible() and not h:visible())
    f:Hide();h.monitor:run("OnUpdate",.2)
    assert(h:visible())
end
closeBook()
assert(h:visible() and h.rows[1].record.id==7 and h.xp:visible())
h.monitor:run("OnUpdate",4.2);clean()
click(h.fold);assert(not h.rows[1]:visible() and h.h==37)
click(h.fold);assert(h.rows[1]:visible())
click(h.rows[1],"RightButton");assert(c.guideWatch==7)
click(h.rows[1],"RightButton");assert(not c.guideWatch)
click(h.rows[1]);assert(f.head.txt=="Quest details")
closeBook()
click(h.open);assert(f.head.txt=="Quest tracker")
click(f.filters[4]);click(f.rows[2]);click(f.rows[4]);click(f.rows[5])
closeBook()
assert(not h.rows[2]:visible() and h:GetScale()==.85 and not h.xp:visible())
cmd("track");h.monitor:run("OnUpdate",.2)
WorldMapFrame=CreateFrame("Frame")
f:Hide();h.monitor:run("OnUpdate",.2);assert(not h:visible())
WorldMapFrame:Hide();h.monitor:run("OnUpdate",.2);assert(h:visible())
WorldMapFrame=nil
combat=true;emit("PLAYER_REGEN_DISABLED");assert(not h:visible())
combat=false;emit("PLAYER_REGEN_ENABLED");assert(h:visible())
local session=ns.Journey.sessions[c]
session.run={};H.refresh();assert(not h:visible());session.run=nil;H.refresh()
shift=true;click(h.rows[1]);shift=false;assert(h.empty:visible() and #c.questStars==0)
H.star(c,123);assert(h.empty:visible() and #H.entries(c,2)==1)
H.star(c,7);assert(h.rows[1].record.id==7 and not h.rows[2]:visible())
click(h.close);assert(not h:visible());cmd("hud");assert(h:visible());cmd("hud")
cmd("theme")
for i=1,4 do
    click(f.rows[i]);assert(ns.Journey.opts().theme==i and f.rows[i].record.value=="Selected")
    assert(f.rows[i].swatches[1]:visible())
    local function red(hex) return tonumber(hex:sub(1,2),16)/255 end
    assert(f.tools[1].bg.color[1]==red(ns.Toolkit.shade("153947")))
end
click(f.global);assert(f.head.txt=="Search" and not f.rows[1].swatches[1]:visible())
f.edit:SetText("Dungeon prep");f.edit:run("OnEnterPressed");assert(f.head.txt=="Dungeon prep")
cmd("search shadow");click(f.filters[4])
assert(f.edit.txt=="shadow" and f.rows[1].record.id and f.rows[1].record.name:lower():find("shadow"))
local id=f.rows[1].record.id
click(f.rows[1]);assert(f.head.txt=="Comparison")
cmd("search "..id);click(f.filters[4]);click(f.rows[1],"RightButton");assert(f.overlay:visible())
local function menu(name)
    for _,v in ipairs(f.menu.entries) do if v.choice and v.choice.name==name then click(v);return end end
    error("missing menu "..name)
end
menu("Toggle price watch");assert(c.market.watch[id])
click(f.rows[1],"RightButton");menu("Market history");assert(f.head.txt=="Market history" and ns.Planner.mode==4)
assert(not f.graph:visible())
c.market.items[id]={name="Test",samples={{at=now-300,expires=now-10,price=100,count=15,kind="Test"},{at=now,expires=now+25,price=250,count=6,kind="Test"}}}
ns.Changed();assert(f.graph:visible() and f.graph.bars[1].t.h==32 and f.graph.bars[2].t.h==80)
assert(f.graph.last.txt:find("Fresh"))
now=now+31;f:run("OnUpdate",1.5);assert(f.graph.last.txt:find("Stale"))
cmd("watch "..id);assert(not c.market.watch[id]);cmd("watch -1");assert(not c.market.watch[-1])
cmd("search 7");click(f.filters[3]);click(f.rows[1]);assert(ns.Guide.selected[c]==7)
cmd("search Moon Dust 1");click(f.filters[4]);assert(f.rows[1].record.value=="Locate")
click(f.rows[1]);assert(f.head.txt=="Everywhere" and tonumber(f.edit.txt)==5001)
cmd("search [.*");assert(not f.rows[1].record)
cmd("mark herb Peacebloom");assert(f.head.txt=="Gathering" and c.fieldSpots[1].label:find("Peacebloom"))
click(f.action);assert(f.head.txt=="Zone map" and ns.Planner.mode==4)
local marks=ns.ZoneMap.rows(c,4);assert(#marks==1 and marks[1].name:find("Peacebloom"))
local other={map=1437,x=42,y=30}
assert(ns.Field.mark(c,"ore Tin",other) and ns.Field.mark(c,"herb Wild Steelbloom",other))
cmd("gather");click(f.tools[2])
marks=ns.ZoneMap.rows(c,4);assert(ns.ZoneMap.map==1437 and #marks==2)
local archived={fieldSpots={c.fieldSpots[1]}}
assert(#ns.ZoneMap.rows(archived,4)==1 and ns.ZoneMap.map==1437)
cmd("loot");click(f.rows[1]);assert(ns.Planner.dungeon)
click(f.tools[1]);assert(f.head.txt=="Dungeon prep" and ns.Planner.mode==2)
cmd("review");assert(f.head.txt=="Run review")
cmd("margins");assert(f.head.txt=="Craft margins")
cmd("paths");assert(f.head.txt=="Skill paths")
cmd("check");assert(ns.check.passed==473 and ns.check.total==473);clean()
print("PASS - tool navigation, pace charts, combat-safe overlay, quest pins, themes, search, item actions, gathering and dungeon shortcuts")
""")

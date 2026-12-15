"""Exercise Explore and My home through WoW-style frame events, without a real account."""
import ast
from pathlib import Path
from lupa.lua51 import LuaRuntime

here=Path(__file__).parent
src=here.parent/"ForeverAccountBook"
ui=ast.parse((here/"test_ui.py").read_text(encoding="utf8"))
mock=next(n.value for n in ast.walk(ui) if isinstance(n,ast.Constant) and isinstance(n.value,str) and "function emit(event," in n.value)
lua=LuaRuntime(unpack_returned_tuples=True)
lua.execute(mock+r"""

now=1797183546
function GetServerTime() return now end
function UnitLevel() return 30 end
function InCombatLockdown() return combat end
function IsShiftKeyDown() return shift end
function issecretvalue(t) return t=="SECRET" end
function C_QuestLog.GetQuestObjectives(id)
    return {{text="Collect enchanted berries",finished=false,numFulfilled=3,numRequired=6},
        {text="Find the road",finished=true,numFulfilled="SECRET",numRequired=1}}
end
C_Map={GetBestMapForUnit=function() return 1429 end,GetPlayerMapPosition=function() return {x=.5,y=.25} end,
    GetMapInfo=function() return {name="Elwynn Forest"} end}
function C_QuestLog.GetNextWaypoint(id) if id==2 then return 1429,.22,.1 end end
""")
for name in (src/"ForeverAccountBook.toc").read_text(encoding="utf8").splitlines():
    if name.endswith(".lua"):
        lua.execute((src/name).read_text(encoding="utf8"),"ForeverAccountBook",lua.globals().ns)
lua.execute(r"""
local other={name="Ash",realm="Vale",gear={{id=930101,name="Helm",slot=1,count=1}},reals=11}
ForeverAccountBookDB={schema=1,ui={},characters={a=other,z={name="Willow"},b={name="Rowan",money=300,reals=4}}}
emit("ADDON_LOADED","ForeverAccountBook");emit("PLAYER_LOGIN");emit("PLAYER_ENTERING_WORLD")
local cmd,c=SlashCmdList.FOREVERACCOUNTBOOK,ns.Journey.player()
local function click(b,mouse)
    assert(b and b:visible(),"missing control")
    b:run("OnEnter");b:run("OnLeave");b:run("OnClick",mouse or "LeftButton")
end
local function clean()
    assert(#ns.issues==0,ns.issues[1] and ns.issues[1].section.." / "..ns.issues[1].message)
end

local E,P,Q=ns.Explore,ns.Planner,ns.Guide
assert(ns.PageCount()==126)
c.accountStart=81
cmd("");local f=ForeverAccountBookWindow
assert(f.head.txt=="My home" and f.deck:visible() and #f.discoverNav==10)
assert(not c.accountHome and not other.accountHome)
click(f.deck.cards[1],"RightButton");click(f.menu.entries[3]);assert(c.accountHome[3]==68)
click(f.deck.cards[3],"RightButton");click(f.menu.entries[8]);assert(#c.accountHome==5)
click(f.deck.cards[6]);assert(P.mode==2)
f.edit:SetText("Field notes");click(f.rows[1]);assert(c.accountHome[6]==83)
cmd("drops")
shift=true;click(f.star);shift=false;assert(f.overlay:visible());click(f.menu.entries[3]);assert(c.accountHome[3]==75)
cmd("home");click(f.deck.cards[3],"RightButton");click(f.menu.entries[7])
assert(P.mode==2);f.edit:SetText("Quest steps");click(f.rows[1]);assert(c.accountHome[3]==82)
click(f.filters[4]);click(f.rows[1]);assert(not E.start(c));click(f.rows[2]);assert(E.start(c)==81)
cmd("compare");assert(f.dual:visible() and not f.deck:visible())
local a=f.dual.rows[1]
assert(a[2].value.item.id==930101 and a[1].name.txt=="Empty")
click(f.dual.next);assert(a[2].name.txt=="Unscanned")
click(f.dual.prev);click(f.dual.picker);click(f.menu.entries[2]);assert(a[2].name.txt=="Unscanned")
click(f.dual.prev);click(f.action)
assert(ns.SelectedCharacter()==other and a[1].value.item.id==930101)
click(f.action);assert(ns.SelectedCharacter()==c)
for i=2,4 do click(f.filters[i]);clean() end
assert(f.dual.rows[2][2].name.txt=="11")
click(f.filters[1]);f.edit:SetText("930101");assert(f.pages==1 and a.left.record.name=="Head")
click(a[2]);assert(ns.SelectedCharacter()==other and f.doll:visible())
ns.VisitCharacter(ns.key,82,1)
assert(c.active[2].counts[1].have==3 and not c.active[2].counts[2])
click(f.rows[2]);assert(f.walk:visible() and Q.selected[c]==2)
assert(f.walk.rows[2].status.txt=="3 / 6" and f.walk.rows[3].status.txt=="Done")
combat=true;click(f.walk.follow);assert(not c.guideWatch);combat=false
click(f.walk.follow);assert(c.guideWatch==2 and c.fabPoint)
click(f.walk.follow);assert(not c.guideWatch and not c.fabPoint)
click(f.action);f.edit:SetText("Quest note");f.edit:run("OnEnterPressed")
assert(#c.fieldNotes==1 and c.fieldNotes[1].id==2)
click(f.filters[3]);click(f.rows[1]);assert(f.head.txt=="Quest details")
cmd("note  KEEP | my   case");assert(c.fieldNotes[1].text=="KEEP my case")
click(f.filters[4]);click(f.rows[2]);f.edit:SetText("Gather here");f.edit:run("OnEnterPressed")
assert(c.fieldNotes[1].point.map==1429)
click(f.filters[2]);click(f.rows[1]);assert(c.fabPoint.x==50)
click(f.rows[1],"RightButton");assert(#c.fieldNotes==2);click(f.action);assert(#c.fieldNotes==3)
cmd("maps");click(f.rows[1]);assert(f.dungeonMap:visible())
click(f.action);f.edit:SetText("Start at the entrance");f.edit:run("OnEnterPressed")
assert(c.fieldNotes[1].kind=="dungeon")
click(f.rows[1]);assert(f.dungeonMap:visible())
ns.ItemMenu(c,{id=2447,name="Peacebloom"})
for _,b in ipairs(f.menu.entries) do if b.choice and b.choice.name=="Write item note" then click(b);break end end
assert(P.mode==4);f.edit:SetText("Buy later");f.edit:run("OnEnterPressed")
assert(c.fieldNotes[1].id==2447);click(f.rows[1]);assert(f.overlay:visible())
cmd("notes");assert(not E.input(c,83,string.rep("x",241)))
for i=#c.fieldNotes+1,80 do assert(E.input(c,83,"Note "..i)) end
assert(not E.input(c,83,"Overflow") and #c.fieldNotes==80 and not other.fieldNotes)
cmd("walk 7");assert(f.walk:visible() and f.walk.q.id==7)
cmd("timeline")
local forecast=f.rows[1].record
assert(forecast and forecast.level>30 and f.rows[1].levelLabel.txt=="Lv "..forecast.level)
local initial=E.rows(c,80,1);c.updated=c.updated+1
assert(initial==E.rows(c,80,1))
c.gear={};assert(initial~=E.rows(c,80,1))
click(f.tools[1]);click(f.menu.entries[1]);assert(E.views[c].range==5)
click(f.action);click(f.menu.entries[2]);assert(E.views[c].slot==1)
for _,r in ipairs(E.rows(c,80,1)) do assert(r.level<=35 and r.raw.slot==1 and r.raw.gain>0) end
click(f.action);click(f.menu.entries[13]);assert(E.views[c].slot==12)
for _,r in ipairs(E.rows(c,80,1)) do assert(r.raw.slot==12) end
click(f.action);click(f.menu.entries[1]);click(f.tools[1]);click(f.menu.entries[4])
local wanted=f.rows[1].record;click(f.rows[1],"RightButton")
assert(ns.Journey.tracked(c,wanted.id));click(f.filters[4]);assert(f.rows[1].record)
click(f.rows[1]);assert(ns.Insights.detail)
assert(c.level==30)
local hunter={level=1,gear={},bags={{id=1981,name="Icemail Jerkin",count=1}},class="HUNTER",faction="Alliance"}
local seen={}
for _,r in ipairs(ns.UpgradeRows(hunter,5,nil,nil,60)) do
    assert(r.level>1 and r.level<=60 and (r.source~="Raid" or r.level==60))
    seen[r.id]=r.level
    if r.source=="Owned" then assert(not r.extra:find("Offline character")) end
end
assert(seen[1981]==40 and seen[5200]==20 and seen[278420]==60)
click(f.discover)
for _,b in ipairs(f.discoverNav) do
    click(b);clean()
    for _,control in ipairs(f.filters) do click(control);clean() end
end
cmd("home");local old=table.concat(c.accountRecent,",")
cmd("check");clean();assert(ns.check.passed==473 and old==table.concat(c.accountRecent,","))
assert(not other.accountHome and not other.fieldNotes)
print("PASS - home, alt comparisons, objective counts, quest routing, notes, map links and projected training levels")
""")

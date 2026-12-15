"""Exercise Focus and timer through WoW-style frame events, without a real account."""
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
function C_QuestLog.GetNextWaypoint(id) if id==2 then return 1429,.22,.1 elseif id==3 then return 1429,.4,.9 end end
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


local A,B,J,P=ns.Focus,ns.GearCompare,ns.Journey,ns.Planner
local j=J.sessions[c];local f
assert(ns.PageCount()==126 and not c.focusClock)
cmd("focus 15");f=ForeverAccountBookWindow
assert(f.recommend:visible() and f.windows:visible() and f.head.txt=="Quick plan")
assert(A.minutes(c)==15 and not c.focusClock)
for _,b in ipairs(f.focusNav) do
    click(b)
    for _,t in ipairs(f.filters) do click(t);clean() end
end
click(f.windows.choices[2]);assert(f.head.txt=="Quick plan" and A.minutes(c)==30)
for _,mins in ipairs({15,30,60,120}) do
    cmd("focus "..mins)
    for mode=1,4 do
        local rows=A.rows(c,84,mode)
        assert(#rows>0)
        for i,r in ipairs(rows) do
            assert(r.window<=mins and type(r.action)=="function")
            if i>1 then assert(rows[i-1].priority>=r.priority) end
        end
    end
end
cmd("focus 15");click(f.recommend.cards[1],"RightButton")
assert(#c.playAgenda==1)
click(f.tools[2]);assert(c.focusSolo)
for _,r in ipairs(A.rows(c,84,1)) do assert(r.page~=85) end
click(f.recommend.cards[1]);clean()
cmd("timer 30");assert(f.timer:visible() and not c.focusClock)
j.currentMoney=410;j.currentReals=8;j.gained=100
click(f.timer.toggle);assert(A.clock(c).running and c.focusClock.budget==1800)
now=now+131;j.currentMoney=710;j.currentReals=9;j.gained=250
ns.Activity.runs[c].quests=2
f:run("OnUpdate",1.5);assert(f.timer.time.txt=="27:49")
click(f.timer.toggle);assert(c.focusClock.seconds==131 and c.focusClock.money==300 and not A.clock(c).running)
now=now+180;j.currentMoney=100;j.currentReals=0;j.gained=600
click(f.windows.choices[3]);assert(A.minutes(c)==60 and c.focusClock.budget==1800)
click(f.focus);click(f.timer.toggle);now=now+1670;j.currentMoney=160;j.currentReals=3;j.gained=700
local s=A.clock(c);assert(s.money==360 and s.xp==250 and s.reals==4 and s.quests==2 and s.remaining==-1)
local count=#J.notices;combat=true;A.pulse(c);A.pulse(c);combat=false
assert(#J.notices==count+1);J.flush()
click(f.focus,"RightButton");assert(f.head.txt=="Quick plan")
click(f.focus);assert(f.timer:visible() and f.timer.time.txt=="+00:01")
click(f.timer.finish)
assert(not c.focusClock and #c.focusLog==1 and c.focusLog[1].xp==250 and P.mode==3)
cmd("timer");f.edit:SetText(c.playAgenda[1].name);assert(P.mode==2 and f.rows[1].record)
ns.VisitCharacter("a",90,1)
assert(not f.timer.toggle:visible() and not other.focusClock)
A.toggle(other);assert(not other.focusClock)
ns.VisitCharacter(ns.key,90,1)
cmd("timer 15");j.currentMoney=nil;click(f.timer.toggle);now=now+5;j.currentMoney=50
assert(not A.clock(c).money)
click(f.filters[4]);click(f.rows[6]);click(f.menu.entries[2])
assert(not c.focusClock and #c.focusLog==1)
assert(B.source(c,{source="Quest",level=1,questID=7702,note="Quest"}):find("Check access"))
local original=c.accountHome;c.accountHome={84,85,86,87,88,89}
cmd("home");assert(#f.deck.cards==6 and f.deck.cards[6].record.name=="Compare gear")
c.accountHome={90};cmd("home");assert(f.deck.cards[1].record.name=="Time budget");c.accountHome=original
cmd("pair chest");assert(P.mode==2 and B.view(c).slot==5)
local left=f.rows[1].record
assert(left and left.raw.slot==5)
click(f.rows[1]);assert(P.mode==3)
local chosen
for _,b in ipairs(f.rows) do if b.record and b.record.id~=left.id then chosen=b;break end end
assert(chosen);click(chosen);clean()
assert(P.mode==1 and f.compareGear:visible())
local a,b=B.pair(c)
assert(a.id==left.id and a.id~=b.id and a.slot==b.slot and a.comparisonStats and b.comparisonStats)
for _,r in ipairs(B.rows(c,1)) do assert(r.delta==r.right-r.left) end
click(f.action);click(f.action);assert(#c.savedPairs==1)
local old=c.savedPairs[1]
assert(not old[1].score and not old[1].comparisonStats)
click(f.tools[1]);click(f.menu.entries[1]);assert(B.view(c).slot==1)
click(f.filters[4]);click(f.rows[1]);assert(f.compareGear:visible() and B.view(c).slot==5)
local x,y=B.pair(c);assert(x.id==a.id and y.id==b.id)
click(f.compareGear.sides[1],"RightButton");assert(f.overlay:visible())
cmd("pair");click(f.tools[2]);assert(B.view(c).include)
local future
for _,r in ipairs(B.rows(c,2)) do if (r.raw.level or 0)>c.level then future=r;break end end
assert(future);future.action("LeftButton")
local futureLeft=B.pair(c);assert(futureLeft and futureLeft.id==future.id)
click(f.tools[2]);assert(not B.pair(c))
click(f.filters[4]);click(f.rows[1],"RightButton");click(f.menu.entries[2]);assert(#c.savedPairs==0)
assert(not other.savedPairs)
cmd("circuit");assert(f.zoneMap:visible() and f.zoneMap.circuit)
local r=f.zoneMap.buttons[1].record
assert(r and r.origin and r.loc.number==1 and #f.zoneMap.path>0)
click(f.zoneMap.buttons[1]);assert(c.fabPoint and c.fabPoint.map==1429)
click(f.zoneMap.localMap);assert(P.mode==1 and f.head.txt=="Quest circuit")
cmd("map");assert(not f.zoneMap.circuit and not f.zoneMap.path[1]:visible())
local route=ns.Farming.routes[2]
c.farmLog={
 {key=route.key,start=now-1000,net=800,elapsed=300,delta={[2447]=4}},
 {key=route.key,start=now-2000,net=-200,elapsed=900,delta={[2447]=-1}},
 {key=route.key,start=now-4000,net=600,elapsed=900,delta={[2447]=50},excluded=true},
 {key=route.key,start=now-5000,net=600,elapsed=299,delta={}}}
cmd("yields")
assert(f.rows[1].record.value==J.money(1800).."/h")
click(f.rows[1]);assert(P.mode==2)
click(f.filters[3]);assert(f.rows[1].record.kind=="+3 net")
click(f.filters[4]);assert(f.rows[2].record and not f.rows[3].record)
click(f.action);assert(not A.route)
cmd("timer");click(f.timer.toggle);now=now+77;emit("PLAYER_LOGOUT")
assert(c.focusClock and c.focusClock.seconds==77 and not A.clock(c).running)
cmd("check");clean();assert(ns.check.passed==473 and c.focusClock.seconds==77)
print("PASS - session budgets, pause/resume, notice and logout, gear pair selection, saved stats, map paths and farm rates")
""")

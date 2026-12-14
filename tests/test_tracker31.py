"""Drive the floating tracker with the existing frame mock and synthetic quests."""
import ast
from pathlib import Path
from lupa.lua51 import LuaRuntime

here=Path(__file__).parent
src=here.parent/"ForeverAccountBook"
ui=ast.parse((here/"test_ui.py").read_text(encoding="utf8"))
mock=next(n.value for n in ast.walk(ui) if isinstance(n,ast.Constant) and isinstance(n.value,str) and "function emit(event," in n.value)
lua=LuaRuntime(unpack_returned_tuples=True)
lua.execute(mock+r"""
function m:SetAlpha(n) self.alpha=n end
function IsControlKeyDown() return ctrl end
function IsShiftKeyDown() return shift end
function InCombatLockdown() return combat end
function issecretvalue(s) return s=="secret" end
reads=0
function C_QuestLog.GetDistanceSqToQuest(id)
    reads=reads+1
    if id==901001 then return 10000,true end
    if id==901002 then return 100,true end
    if id==901003 then return 1,false end
    if id==901004 then return "secret" end
    if id==901005 then error("unavailable") end
    if id==901006 then return -3,true end
    return 10201,true
end
""")
for name in (src/"ForeverAccountBook.toc").read_text(encoding="utf8").splitlines():
    if name.endswith(".lua"):
        lua.execute((src/name).read_text(encoding="utf8"),"ForeverAccountBook",lua.globals().ns)
lua.execute(r"""
emit("ADDON_LOADED","ForeverAccountBook");emit("PLAYER_LOGIN");emit("PLAYER_ENTERING_WORLD")
local J,H=ns.Journey,ns.QuestTracker
local c,o=J.player(),J.opts()
local function click(b,mouse)
    assert(b:visible(),"missing control")
    b:run("OnEnter");b:run("OnLeave");b:run("OnClick",mouse or "LeftButton")
end
local function option(i) return H.rows(c,4)[i] end
ns.Chains=function() return {{name="A long road",steps={{901000,"Before"},{901001,"Now"},{901004,"Later"}}}} end
local gear={{questID=901001,verdict="Upgrade",name="Sample Staff",id=3311,gain=3.25}}
ns.Insights.candidates=function() return gear end
c.active={};c.completed={901000};c.gear={}
for i=1,7 do
    local id=901000+i
    local q={id=id,name="Quest "..i,level=47,zone=i<4 and "Marsh" or "Glade",min=10}
    ns.QuestIndex[id]=q
    c.active[i]={id=id,title=q.name,done=i==2,objectives={"[+] Talk","[-] Gather"},counts={[2]={have=3,need=5}}}
end
ns.QuestIndex[901002].choices={900,901}
ns.QuestIndex[901003].xp=500
c.active[4].counts[2].need=0
c.active[5].counts[2].have=13
c.questStars={901001}
o.questRows=2;o.questOverlay=true;H.refresh()
local f=ForeverAccountBookQuests
local b=f.rows[1]
local v=b.record
assert(f.pages==4 and f.page==1 and b:visible() and not f.headers[1]:visible())
assert(v.id==901001 and v.progress==.8 and v.count=="3/5" and v.near and v.tag=="100 yd")
assert(b.count.txt=="3/5" and b.note.txt=="Gather")
assert(b.hint.txt:find("Step 2/3",1,true) and v.extra:find("1 turned in") and v.hint:find("Sample Staff"))
assert(f.rows[2].record.tag=="Turn in" and f.rows[2].record.hint:find("2 reward choices"))
local records={}
for _,a in ipairs(H.entries(c,1)) do records[a.id]=a end
for i=3,6 do assert(not records[901000+i].distance) end
assert(records[901003].hint=="~500 XP" and records[901004].progress==.5)
assert(records[901005].progress==1 and records[901005].tag~="Turn in")
assert(records[901007].distance==101 and not records[901007].near)
local before=reads
H.entries({active=c.active,completed=c.completed},1);assert(before==reads)
local mapped={}
ns.QuestMap.showQuest=function(player,id) assert(player==c);mapped[#mapped+1]=id end
click(b.map);ctrl=true;click(f.rows[2]);ctrl=false
assert(#mapped==2 and mapped[1]==901001 and mapped[2]==901002)
click(f.next);assert(f.page==2 and f.rows[1].record.id==901007)
click(f.prev);click(f.prev);assert(f.page==4 and not f.rows[2].record)
click(f.zones)
assert(o.questZones and f.page==1 and f.headers[1].group.name=="Marsh")
assert(f.headers[1].summary.txt=="1 ready")
click(f.next);assert(f.headers[1].group.name=="Marsh" and f.headers[2].group.name=="Glade")
click(f.prev);click(f.headers[1]);assert(f.pages==3 and b.record.zone=="Glade")
click(f.headers[2]);assert(f.pages==1 and not b.record and not f.next:visible())
click(f.headers[1]);assert(b.record.id==901001 and f.pages==2)
click(f.zones);assert(not o.questZones and f.pages==4)
option(9).action();assert(not b.hint.txt:find("Staff") and b.hint.txt:find("Step 2/3",1,true))
option(10).action();assert(b.name.size==14 and b.note.size==12)
option(11).action();assert(f.bg.alpha==.8 and b.bg.alpha==.8)
option(11).action();assert(f.bg.alpha==.6)
option(11).action();assert(f.bg.alpha==1)
local s=J.sessions[c];s.run={};H.refresh();assert(not f:visible())
option(3).action();assert(f:visible() and f.scale==.85 and not b.hint:visible())
option(3).action();assert(f.scale==1 and b.hint:visible())
option(3).action();assert(not f:visible())
s.run=nil;H.refresh();assert(f:visible() and f.scale==1)
click(f.fold);assert(f.h==37 and not f.next:visible() and not b.record)
click(f.fold)
local count=#objects
for i=1,8 do f:run("OnUpdate",4.1) end
assert(count==#objects)
before=reads
combat=true;emit("PLAYER_REGEN_DISABLED");H.refresh();assert(not f:visible())
b.map:run("OnClick","LeftButton");H.entries(c,1)
assert(before==reads and #mapped==2)
combat=false;H.refresh();assert(f:visible())
combat="secret";H.refresh();assert(not f:visible());combat=false
C_QuestLog.GetDistanceSqToQuest=nil
C_Map={GetBestMapForUnit=function() return 11 end,
    GetPlayerMapPosition=function() return {x=.3,y=.4} end,
    GetMapWorldSize=function() return 1000,1000 end,
    GetMapInfo=function(id) return {mapID=id,name="Live zone"} end}
function GetQuestUiMapID() return 11 end
function C_QuestLog.GetNextWaypoint(id) return id==901001 and 11 or 12,.35,.4 end
ns.QuestIndex[901001].zone=nil
H.refresh();assert(b.record.zone=="Live zone" and b.record.tag=="~50 yd" and b.record.near)
assert(not f.rows[2].record.distance)
C_Map.GetMapWorldSize=nil
H.refresh();assert(not b.record.distance)
c.active={};c.questStars={};H.refresh()
assert(f.empty:visible() and not b.record and not f.headers[1].group)
assert(#ns.issues==0,ns.issues[1] and ns.issues[1].message)
print("PASS - tracker progress, rewards, zones, paging, map, dungeon preferences and combat guards")
""")

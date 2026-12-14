"""Exercise Next up and the planning screens through WoW-style frame events, without a real account."""
import ast
from pathlib import Path
from xml.etree import ElementTree as ET
from lupa.lua51 import LuaRuntime

here=Path(__file__).parent
src=here.parent/"ForeverAccountBook"
assert [b.attrib['name'] for b in ET.parse(src/'Bindings.xml').getroot()]==['FABOOK_JUMP','FABOOK_BOARD','FABOOK_BOOK']
ui=ast.parse((here/"test_ui.py").read_text(encoding="utf8"))
mock=next(n.value for n in ast.walk(ui) if isinstance(n,ast.Constant) and isinstance(n.value,str) and "function emit(event," in n.value)
lua=LuaRuntime(unpack_returned_tuples=True)
lua.execute(mock+r"""

now=1797183546
function GetServerTime() return now end
function UnitLevel() return 30 end
function InCombatLockdown() return combat end
function IsShiftKeyDown() return shift end
local live={}
function C_Item.GetItemInfoInstant(id) if live[id] then return id,"","","INVTYPE_HEAD",0,4,1 end end
function C_Item.GetItemInfo(id) if live[id] then return "Hat "..id,"item:"..id,3,40,live[id].level end end
function C_Item.GetItemStats(l)
    local v=live[tonumber(l:match("item:(%d+)"))]
    if v then return {ITEM_MOD_INTELLECT_SHORT=v.int} end
end
function hat(id,amount,level)
    live[id]={int=amount,level=level or 22}
    return {name="Hat "..id,id=id,slot=1,count=1,bag=0,quality=3,link="item:"..id}
end
function IsInInstance() return false,"none" end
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


assert(ns.PageCount()==118)
c.class="PRIEST";c.faction="Alliance";c.raceToken="Human";c.level=30;c.zone="Wetlands"
c.talents={tree=3,points={0,0,21},group=1,at=now}
c.gear={hat(930100,12)};c.gearAt=now;c.completed={};c.active={}
c.bags={{id=2447,name="Peacebloom",quality=1,count=18,slot=1,bag=0,icon=133939},
    {id=2592,name="Wool Cloth",quality=1,count=13,slot=15,bag=3}}
c.bagLayout={{id=0,size=16},{id=1,size=16},{id=2,size=16},{id=3,size=16}}
c.bagFree=62;c.bagTotal=64;c.bagAt=now
c.bank={{id=2447,name="Peacebloom",count=8,bag=6,slot=5}};c.bankTotal=16;c.bankFree=15;c.bankAt=now-1200
c.bankLayout={{id=6,size=16}}
other.bank={{id=2447,name="Peacebloom",count=4,bag=7,slot=2}};other.bankAt=now-18000
c.calendarTimers={{name="Restock",start=now-900,at=now-60}}
c.cashReserve=750000;c.money=100000
ns.Insights.invalidate()
cmd("nextup");clean()
local f=ForeverAccountBookWindow
local function menu(name)
    for _,b in ipairs(f.menu.entries) do if b.choice and b.choice.name==name then click(b);clean();return end end
    error("No menu entry "..name)
end
local N=ns.NextUp
local function find(key,m)
    for _,r in ipairs(N.rows(c,m or 1)) do if r.key==key then return r end end
end
local p=f.trackPages[107];local hero=p.cards[1]
assert(p:visible() and not f.rows[1]:visible() and #p.cards==5)
click(f.tools[1]);menu("Gold")
assert(N.goal(c)=="Gold" and N.goal(other)=="Balanced" and find("reserve"))
click(f.tools[2]);menu("15 minutes")
assert(ns.Focus.minutes(c)==15)
for _,r in ipairs(N.rows(c,1)) do assert(r.minutes<=15) end
local k=hero.record.key
click(hero.pin);assert(find(k).pin and not other.nextPrefs)
click(f.filters[2]);assert(hero.record.key==k)
click(hero.later);assert(not hero:visible() and find(k,3).due==now+3600)
click(f.filters[3]);click(hero);assert(not find(k,3) and find(k))
click(f.filters[1]);click(hero,"RightButton");assert(find(k,3))
now=now+3601;f:run("OnUpdate",16);assert(find(k,2) and not find(k,3))
shift=true;click(hero);shift=false;assert(not find(k).pin)
click(f.tools[2]);menu("60 minutes");assert(find("instance"))
click(f.tools[3]);assert(c.focusSolo and not find("instance"))
click(f.tools[3]);click(f.tools[4]);click(f.rows[3]);assert(N.summary(c).delay==240)
click(f.filters[1]);f.edit:SetText("reserve");assert(hero.record.key=="reserve")
click(hero);assert(f.head.txt=="Gold ledger")
cmd("nextup");c.money=c.cashReserve;ns.Changed();assert(not find("reserve"))
click(f.account);click(f.rows[3]);assert(f.head.txt=="Next up")
click(f.account);click(f.rows[3],"RightButton");assert(f.head.txt=="Game plan")
click(f.home,"RightButton");assert(f.head.txt=="Next up")
click(f.trackNav[7]);clean()
local d=f.trackPages[108]
local prep=ns.Expeditions.prep
local inspections,quests=0,prep.quests
prep.quests=function(...) inspections=inspections+1;return quests(...) end
ns.Changed();clean();prep.quests=quests
assert(inspections==#ns.LootData,"Duplicate board inspection "..inspections)
assert(d:visible() and #d.cards==6 and f.pages>=6)
local selected=d.cards[1].record.name
click(d.cards[1],"RightButton")
assert(ns.DungeonPrep.summary(c).saved==1 and not other.dungeonChoice)
click(f.tools[1]);click(f.tools[1]);assert(ns.DungeonPrep.summary(c).filter=="Shortlist")
assert(d.cards[1].record.name==selected and not d.cards[2]:visible())
click(d.cards[1]);assert(ns.Planner.mode==2 and c.dungeonChoice==selected)
click(f.tools[3]);assert(ns.Planner.mode==3)
click(f.tools[4]);assert(ns.Planner.mode==4)
cmd("levelingpath");clean()
local road=f.trackPages[109]
assert(road:visible() and road.cards[1].record.current and road.cards[1].record.hi==30)
click(road.cards[2]);assert(ns.Planner.mode==2 and ns.LevelRoad.summary(c).lo==31)
click(f.action);menu("Next band");assert(ns.LevelRoad.summary(c).lo==36)
click(f.action);menu("Current level");assert(ns.LevelRoad.summary(c).lo==26)
click(f.filters[1]);click(road.cards[2],"RightButton");assert(ns.Planner.mode==3)
cmd("bagatlas");clean()
local b=f.trackPages[111]
assert(b:visible() and #b.cards==60 and f.pages==2 and b.cards[2].record.empty)
click(b.cards[1]);assert(ns.BagAtlas.summary(c).total==30)
click(b.cards[1],"RightButton");assert(c.atlasStars[1].id==2447 and not other.atlasStars)
f:run("OnMouseWheel",-1);assert(b.cards[3].record.id==2592 and not b.cards[5]:visible())
click(f.tools[1]);menu("Bag 3   •   1 / 16")
assert(b.cards[15].record.name=="Wool Cloth" and not b.cards[17]:visible())
click(f.tools[2]);menu("All containers")
assert(b.cards[5].record.id==2447 and ns.Planner.mode==2)
f.edit:SetText("peace");assert(b.cards[1].record.number==5 and not b.cards[2]:visible())
click(f.filters[4]);click(f.rows[1]);assert(ns.Planner.mode==3)
click(f.rows[2]);clean();assert(ns.SelectedCharacter()==other and f.edit:GetText()=="#2447")
assert(b.cards[1].record.number==2 and b.cards[1].record.value==4)
ns.VisitCharacter(ns.key,107,1)
ns.ItemMenu(c,{id=2447,name="Peacebloom"});menu("Locate in Bag atlas")
assert(ns.Planner.mode==3 and f.head.txt=="Bag atlas")
cmd("go bank");assert(ForeverAccountBookJump.list[1].page==3)
cmd("go bag atlas bank");assert(ForeverAccountBookJump.list[1].page==111 and ForeverAccountBookJump.list[1].mode==2)
ForeverAccountBookJump.edit:run("OnEnterPressed");clean()
assert(ns.Planner.mode==2 and b:visible())
local n=#c.atlasStars;local before=c.nextPrefs.goal
cmd("check");clean();assert(ns.check.passed==441 and n==#c.atlasStars and before==c.nextPrefs.goal)
print("PASS - Next up ranking, time and snooze, dungeon shortlist, level range, item positions, owners, deep links and keyboard search")
""")

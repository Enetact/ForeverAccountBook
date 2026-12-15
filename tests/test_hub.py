"""Exercise Hub navigation, clicks, filters and previews through WoW-style frame events, without a real account."""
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
    if v then return {ITEM_MOD_INTELLECT_SHORT=v.int,ITEM_MOD_SPIRIT_SHORT=25-v.int} end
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


c.class="PRIEST";c.faction="Alliance";c.raceToken="Human";c.level=30;c.zone="Elwynn Forest"
c.talents={tree=3,points={0,0,21},group=1,at=now}
c.gear={hat(930100,12)};c.gearAt=now;c.completed={};c.active={}
c.places={{map=1429,label="Safe point",x=30,y=12}}
c.bags={{id=2447,name="Peacebloom",quality=1,count=18,slot=1,bag=0,icon=133939},hat(930101,19)}
c.bags[2].slot=2;c.bagAt=now
c.bankAt=now;c.bank={}
ns.Insights.invalidate()
cmd("hub");clean()
local f=ForeverAccountBookWindow
local function menu(name)
    for _,b in ipairs(f.menu.entries) do
        if b.choice and b.choice.name==name then click(b);clean();return end
    end
    error("No menu entry "..name)
end
assert(ns.PageCount()==126 and #f.hubNav==7 and f.hubLinks:visible())
local z=f.zoneMap
assert(z:visible() and z.circuit=="activity" and not f.rows[1]:visible())
click(f.tools[2]);menu("Saved places   1")
assert(c.activityFilter=="places" and z.map==1429)
f.edit:SetText("safe point");assert(z.buttons[1].record.name=="Safe point")
click(z.buttons[1]);assert(c.fabPoint.label=="Safe point")
shift=true;click(z.buttons[1].pin);shift=false;assert(#ns.Trails.points(c)==1)
f.edit:SetText("no matches here");assert(not z.buttons[1]:visible() and z.map==1429)
click(z.destination);assert(ns.Planner.mode==3 and not z:visible())
click(f.rows[1]);assert(z:visible())
click(f.hubNav[2]);click(f.tools[2]);menu(ns.Gear.labels[1])
click(f.tools[3]);menu("Owned");clean()
assert(f.rows[1].record.id==930101 and f.tools[2].sub:GetText()=="1 candidate")
click(f.rows[1])
local why=f.trackPages[113]
assert(ns.Planner.mode==2 and why:visible() and why.cards[1].record.points>0)
assert(why.cards[1].positive:visible() and not why.cards[1].negative:visible())
local pos,neg=why.cards[1].positive,why.cards[2].negative
assert(pos.layer=="ARTWORK" and neg.layer=="ARTWORK")
assert(why.cards[1].note:GetText():find(" to ",1,true) and f.footer:GetText():find(" to ",1,true))
assert(neg:visible() and why.cards[2].record.points<0 and not why.cards[2].positive:visible())
assert(pos.x==523 and pos.w>0 and neg.x<521 and math.abs(neg.x+neg.w-521)<.001)
click(f.filters[1]);click(f.rows[1],"RightButton");menu("Why this score?")
assert(why:visible())
click(f.filters[1]);click(f.rows[1],"RightButton");menu("Add one to shopping")
assert(c.shopping.manual[930101].qty==1 and not other.shopping)
cmd("shop 2447 21");clean()
local shop=f.trackPages[114]
assert(shop:visible() and c.shopping.manual[2447].qty==21)
click(f.action);f.edit:SetText("2447 27");f.edit:run("OnEnterPressed")
assert(c.shopping.manual[2447].qty==27)
click(shop.cards[1]);assert(ns.Planner.mode==2 and not shop:visible())
cmd("shop 2447 0");assert(not c.shopping.manual[2447])
click(f.filters[3]);assert(ns.Planner.mode==3)
click(f.hubNav[4]);clean()
ns.RunCompanion.open(c,"Gnomeregan");clean()
local run=f.trackPages[115]
assert(run:visible() and run.cards[1].record.kind=="Preview")
click(run.cards[1]);assert(ns.Planner.mode==3 and not run:visible())
cmd("companion");click(f.action);assert(not ns.RunCompanion.summary(c).preview)
click(f.action);assert(c.companionHUD and not other.companionHUD)
click(f.action);assert(not c.companionHUD)
c.noticeInbox=nil
ns.Inbox.capture(c,"Dungeon","New visit",now)
ns.Inbox.capture(c,"Dungeon","New visit",now+1)
cmd("notices");clean()
assert(f.inbox.cap:GetText()=="Inbox  1")
local mail=f.trackPages[116]
assert(mail:visible() and mail.cards[1].record.note:find("×2",1,true))
click(mail.cards[1],"RightButton");assert(ns.Inbox.summary(c).unread==0 and not mail.cards[1]:visible())
click(f.inbox,"RightButton");assert(ns.Planner.mode==2 and mail.cards[1]:visible())
click(mail.cards[1],"RightButton");click(f.inbox);click(f.action);menu("Pause for 15 minutes")
assert(ns.Inbox.summary(c).paused==now+900 and not other.noticePrefs)
click(f.action);menu("End temporary pause")
assert(not ns.Inbox.summary(c).paused)
click(f.action);menu("Mark all as read");assert(ns.Inbox.summary(c).unread==0)
click(f.inbox,"RightButton");click(mail.cards[1]);assert(run:visible())
click(f.hub,"RightButton");assert(f.deck:visible() and not f.hubLinks:visible())
click(f.hub);assert(z:visible())
for _,key in ipairs({"activitymap","why","shop","companion","notices"}) do
    cmd(key);clean()
    for i=1,4 do click(f.filters[i]);clean() end
end
cmd("go upgrade details breakdown")
assert(ForeverAccountBookJump.list[1].page==113 and ForeverAccountBookJump.list[1].mode==2)
clean()
""")
print("PASS - Hub, map filtering and trails, upgrade reasons, shopping input, dungeon previews, inbox and shortcuts.")

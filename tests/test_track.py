"""Exercise the tracking pages, trail pins and navigation through WoW-style frame events, without a real account."""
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


assert(ns.PageCount()==126)
c.class="PRIEST";c.faction="Alliance";c.raceToken="Human";c.level=30
c.completed={4182,4183};c.active={{id=4184,title="The True Masters",done=true}}
c.gear={hat(930100,13)};c.gearAt=now;c.gear[1].link="item:930100:0:0"
ns.Insights.invalidate()
cmd("board");local f=ForeverAccountBookWindow
click(f.track);clean()
assert(f.head.txt=="Quest paths" and f.trackLinks:visible() and not f.kitLinks:visible())
f.edit:SetText("#4241")
assert(f.rows[1].record.questKey==4241 and not f.rows[2]:visible())
click(f.rows[1],"RightButton");assert(c.pathPins[1]==4241 and not other.pathPins)
click(f.rows[1]);clean()
local p=f.trackPages[105]
local function focused(id)
    assert(p:visible())
    for i,b in ipairs(p.cards) do
        if b.record and b.record.active then
            assert(b.record.questKey==id)
            return b
        end
    end
    error("selected step missing "..id)
end
local step=focused(4241)
assert(ns.QuestPaths.summary(c).done==2)
click(step,"RightButton");assert(c.routeQuests[1]==4241)
click(step);clean();assert(f.head.txt==ns.PageName(40))
click(f.back);focused(4241)
cmd("path 4184");focused(4184);click(f.back);focused(4241)
click(f.filters[3]);click(f.filters[2]);focused(4241)
click(f.tools[4]);assert(c.pathAhead and ns.QuestPaths.summary(c).limit==60)
click(f.tools[1])
local function option(name)
    for _,b in ipairs(f.menu.entries) do if b.choice and b.choice.name==name then click(b);return end end
    error("No menu entry "..name)
end
option("Access");assert(c.pathMode==3 and ns.Planner.mode==1)
click(f.filters[4]);click(f.rows[1],"RightButton");assert(#c.pathPins==0)
click(f.track,"RightButton");assert(f.head.txt=="Trails")
local function enter(str)
    f.edit:SetText(str);f.edit:run("OnEnterPressed");clean()
end
click(f.filters[4]);enter("Herb run");assert(ns.Trails.summary(c).name=="Herb run")
click(f.filters[2]);enter("101 44 Invalid");assert(f.edit:GetText()~="" and #ns.Trails.points(c)==0)
enter("here Start");assert(f.edit:GetText()=="" and #ns.Trails.points(c)==1)
for i=2,8 do enter("1429 "..(14+i*7).." 33 Stop "..i) end
click(f.filters[1]);clean()
local map=f.zoneMap
assert(map:visible() and map.circuit=="trail" and map.buttons[1].record.loc.number==1)
click(map.buttons[6]);assert(c.fabPoint.label=="Stop 6")
click(f.tools[4]);clean()
assert(c.fabPoint.label=="Stop 7" and map.buttons[1].record.loc.number==7)
click(map.buttons[2].pin);assert(c.fabPoint.label=="Stop 8")
cmd("prevstop");assert(c.fabPoint.label=="Stop 7")
click(f.action);option("Loop at ends");assert(ns.Trails.summary(c).loop)
click(map.destination);assert(ns.Planner.mode==3)
click(f.filters[1]);click(map.localMap);assert(ns.Planner.mode==2)
assert(ns.FieldBar.info(c,"trail").value:find("7 / 8",1,true))
assert(not other.trailBook)
cmd("enhance");clean()
local e=f.trackPages[103];assert(e:visible() and #e.cards==17 and not p:visible())
click(e.cards[1]);assert(ns.Planner.mode==2);click(f.filters[1])
click(f.tools[1]);assert(c.enhanceDraft and not other.enhanceDraft)
click(e.footer);assert(ns.Planner.mode==3)
cmd("ledger");clean()
local l=f.trackPages[104];assert(l:visible() and #l.bins==12 and #l.cards==4)
local range=ns.Cashflow.summary(c).period
click(f.tools[1]);assert(range~=ns.Cashflow.summary(c).period)
click(l.cards[1]);clean()
local function visit(start,a,b)
    return {name="Gnomeregan",start=start,finish=start+180,elapsed=180,bosses={Grubbis=a,["Viscous Fallout"]=b},kills=2,
        encounters={{name="Grubbis",result="Kill",finish=start+a},{name="Viscous Fallout",result="Kill",finish=start+b}},loot={}}
end
c.visits={visit(now-400,30,100),visit(now-1600,50,80)}
cmd("splits");clean()
local splits=f.trackPages[102]
assert(splits:visible() and splits.cards[1].record.delta==-20 and splits.cards[2].record.delta==20)
assert(splits.cards[1].lane.layer=="BORDER" and splits.cards[1].ahead.layer=="ARTWORK")
assert(splits.cards[2].behind.layer=="ARTWORK" and splits.cards[2].center.layer=="ARTWORK")
click(splits.cards[2],"RightButton");assert(c.splitGoal.seconds==100)
click(f.tools[4]);assert(c.splitHUD);click(f.tools[4]);assert(not c.splitHUD)
for i=1,5 do click(f.trackNav[i]);clean() end
cmd("splits");assert(f.trackPages[102]==splits and not map:visible())
cmd("board");assert(not f.trackLinks:visible() and not splits:visible())
print("PASS - Track dashboard, search, paging, deep links, history, trail inputs and pins, split and gear controls")
""")

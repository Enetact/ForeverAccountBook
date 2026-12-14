"""Exercise the field kit through WoW-style frame events, without a real account."""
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
function IsInInstance() return inside end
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


local R,B=ns.Progress,ns.FieldBar
assert(ns.PageCount()==118 and not c.fieldOn and not ForeverAccountBookFieldBar)
cmd("kit")
local f=ForeverAccountBookWindow
assert(f.kitLinks:visible() and f.head.txt=="Field bar" and f.kitPreview:visible())
for _,b in ipairs(f.kitNav) do
    click(b)
    for _,v in ipairs(f.filters) do click(v);clean() end
    assert(ns.Kit.describe(c,b.key))
end
click(f.kit);click(f.kit,"RightButton");clean()
local bar=ForeverAccountBookFieldBar
assert(c.fieldOn and bar:visible() and bar.cells[6]:visible() and not other.fieldOn)
bar:run("OnUpdate",1.2)
click(bar.cells[1]);assert(f.head.txt=="Inventory")
click(bar.cells[3],"RightButton");assert(f.head.txt=="Field bar" and f.rows[1].record.name=="Bag space")
click(f.rows[2]);assert(#c.fieldKeys==5 and not bar.cells[6]:visible())
click(f.rows[7],"RightButton");assert(#c.fieldKeys==6 and bar.cells[1].data.key=="reals")
click(f.filters[3]);click(f.rows[1]);assert(bar:GetHeight()==92)
click(f.rows[2]);assert(bar:GetScale()==.8)
click(f.filters[4]);click(f.rows[3]);inside=true;B.refresh();assert(not bar:visible())
assert(B.info(c,"pos").value=="Unknown")
inside=false;B.refresh()
combat=true;emit("PLAYER_REGEN_DISABLED");assert(not bar:visible())
combat=false;emit("PLAYER_REGEN_ENABLED");clean();assert(bar:visible())
bar:run("OnDragStart");bar:run("OnDragStop");assert(c.fieldX~=nil)
B.reset(c);assert(not c.fieldX and bar:GetScale()==1)
ns.VisitCharacter("a",95,1)
assert(f.kitPreview.cards[4].value.txt=="Unknown")
click(f.kitPreview.cards[3],"RightButton");assert(other.fieldKeys[1]=="wallet" and c.fieldKeys[1]=="reals")
click(bar.cells[2]);assert(ns.SelectedCharacter()==c)
cmd("bar");assert(not bar:visible())
c.fieldKeys={"gear","route","timer","wear","space","xp"};cmd("bar");clean();cmd("bar")
c.class="PRIEST";c.level=30;c.bookProfile="Holy|Pre-raid";c.talents={points={0,0,21},tree=3,group=1}
c.gear={hat(93210,10)};c.bags={hat(93211,20),hat(93212,25,33),hat(93213,5)}
c.bank={hat(93214,30)};c.bankAt=now;c.bookWeights={int=1}
cmd("inbox");clean()
local first=R.inbox(c)
assert(first.ready==1 and first.bank==1 and first.later==1)
assert(f.rows[1].record.id==93211 and f.rows[1].record.raw.storage=="bags")
assert(R.inbox(c)==first and R.inboxRows(c,3)[1].level==33)
click(f.rows[1],"RightButton");assert(R.inbox(c).dismissed==1 and R.inbox(c).ready==0)
click(f.filters[4]);click(f.rows[1],"RightButton");assert(R.inbox(c).ready==1)
click(f.filters[1]);click(f.rows[1],"RightButton")
c.bookWeights.int=2;assert(R.inbox(c).ready==1)
R.inboxRows(c,1)[1].action("RightButton")
c.talents={points={0,21,0},tree=2,group=1};assert(R.inbox(c).ready==1)
R.inboxRows(c,1)[1].action("RightButton")
c.level=33;assert(R.inbox(c).ready==2 and R.inbox(c).later==0)
cmd("inbox");click(f.action);assert(c.inboxTips)
local seen=0
local tip={AddLine=function(_,s) assert(s:find("estimated points"));seen=seen+1 end}
now=now+25
ns.Insights.invalidate()
R.tooltip(tip,c,93211);assert(seen==1)
combat=true;R.tooltip(tip,c,93211);combat=false;assert(seen==1)
c.bags={};R.tooltip(tip,c,93211);assert(seen==1 and R.inbox(c).ready==0)
click(f.filters[2]);click(f.rows[1]);assert(ns.Insights.detail.id==93214)
click(f.rows[1],"RightButton");clean()
assert(f.head.txt=="Loadout lab" and c.labDraft.items[1].id==93214 and c.gear[1].id==93210)
cmd("loadout");clean();assert(f.outfit:visible() and #f.outfit.cards==17)
click(f.outfit.cards[1]);assert(ns.Planner.mode==2)
click(f.tools[1]);click(f.menu.entries[2]);assert(c.labDraft.slot==2)
click(f.filters[1]);click(f.outfit.cards[2],"RightButton");clean()
click(f.action);assert(c.bookSets["Lab 1"])
cmd("wealth");clean();assert(f.balances:visible())
c.realm="Vale";c.faction="Horde";other.faction="Alliance"
c.money=90000;other.money=10000;other.moneyAt=now-604801;c.moneyAt=now
c.wealthScope=2
local balances=R.balances(c)
assert(balances.wallet==100000 and balances.count==2 and balances.stale==1)
assert(R.wealth(c,1)[1].share=="90.0%")
c.wealthScope=3;assert(R.balances(c).wallet==90000)
c.wealthScope=4;c.history={days={{date="2026-12-01",at=now-9*86400,last={money=5}},
    {date="2026-12-08",at=now-4*86400,last={money=20000}},{date="2026-12-12",at=now,last={money=90000}}},events={}}
assert(R.wealth(c,2)[1].value=="7g 00s 00c")
c.bagAt=now;c.bankAt=now-604801
local function goods(n,bound) return {id=2447,count=n,name="Herb",itemClass=7,isBound=bound} end
c.bags={goods(3,false),goods(4,true),goods(5,nil)}
c.bank={goods(4,false)}
local quote={at=now,expires=now+20,count=3,price=130}
c.market={items={[2447]={samples={quote}}}}
assert(R.wealth(c,3)[1].amount==390)
c.bankAt=now;assert(R.wealth(c,3)[1].value=="Unpriced")
quote.count=7;assert(R.wealth(c,3)[1].amount==910)
now=now+21;assert(R.wealth(c,3)[1].value=="Unpriced" and R.balances(c).wallet==90000)
c.bookRecords=nil;c.visits={{name="Scarlet Monastery",kills=1,bosses={["Arcanist Doan"]=1}},{name="Dire Maul",kills=1}}
c.skills={{name="Cooking",rank=180,max=225}};c.level=35
c.reps={{reaction=8}};c.money=2350000
R.capture(c,now,{}, {money=c.money,wallet=true,reals=0})
local record=c.bookRecords
assert(record.earned.level30==now and record.best.instances.n==1 and record.best.gold.n==235)
assert(record.best.exalted.n==1 and record.best.skill.n==180 and record.best.rare.n==1)
c.money=0;R.capture(c,now+100,{}, {})
assert(record.best.gold.n==235 and record.earned.level30==now and c.moneyAt==now and c.realsAt==now)
assert(not other.bookRecords)
cmd("milestones");clean()
assert(f.milestones:visible() and #f.milestones.cards==9)
click(f.milestones.cards[3]);assert(f.head.txt=="Wealth")
click(f.tools[1]);click(f.menu.entries[2]);assert(c.wealthScope==2)
click(f.action);click(f.menu.entries[3]);assert(c.wealthPeriod==3 and ns.Planner.mode==2)
cmd("kit");f:run("OnUpdate",1.2);clean()
cmd("pins");f:run("OnUpdate",1.2);clean()
print("PASS - Kit, field bar, combat, build-aware inbox, outfit controls, wealth, price depth, first observations and isolation")
""")

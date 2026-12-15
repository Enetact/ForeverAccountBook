"""Exercise Quick jump and the field pages through WoW-style frame events, without a real account."""
import ast
from pathlib import Path
from xml.etree import ElementTree as ET
from lupa.lua51 import LuaRuntime

here=Path(__file__).parent
src=here.parent/"ForeverAccountBook"
bindings = ET.parse(src/'Bindings.xml').getroot()
assert [b.attrib['name'] for b in bindings]==['FABOOK_JUMP','FABOOK_BOARD','FABOOK_BOOK']
assert [b.get('header') for b in bindings] == ['FOREVERACCOUNTBOOK', None, None]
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



local S,Q,I=ns.SlotBoard,ns.QuickJump,ns.Insights
assert(ns.PageCount()==118)
cmd("board");clean()
local f=ForeverAccountBookWindow
assert(f.fieldPages[101]:visible() and #f.fieldPages[101].cards==17)
assert(f.kitLinks.jump:visible())
click(f.kitLinks.jump)
local j=ForeverAccountBookJump
assert(j:visible() and #j.list>=7)
j.edit:run("OnArrowPressed","UP");assert(j.pick==#j.list)
j.edit:run("OnTabPressed");assert(j.pick==1)
j.edit:SetText("slot board");assert(j.list[1].page==101 and j.list[1].mode==nil)
click(j.rows[1],"RightButton");assert(c.jumpPins[1].page==101)
j.edit:SetText("calendar timers");assert(j.list[1].page==99 and j.list[1].mode==3)
j.edit:run("OnEnterPressed");assert(not j:visible() and f.head.txt=="Calendar" and ns.Planner.mode==3)
click(f.rows[4]);assert(#c.calendarTimers==1)
click(f.filters[1]);assert(f.fieldPages[99]:visible() and f.fieldPages[99].cards[1].record)
local timer=c.calendarTimers[1]
local prefs=ns.Deadlines.rows(c,4)
assert(prefs[#prefs].name=="Timer notices" and not ForeverAccountBookCalendarAlarm)
prefs[#prefs].action()
local alarm=ForeverAccountBookCalendarAlarm
assert(alarm and alarm.due==timer.at)
local before=#ns.Journey.notices
now=timer.at+2;combat=true;alarm:run("OnUpdate",2)
assert(not timer.notified and ns.FieldBar.info(c,"calendar").value=="1 ready")
combat=false;alarm:run("OnUpdate",1.1);alarm:run("OnUpdate",2)
assert(timer.notified and #ns.Journey.notices==before+1)
ns.Deadlines.sync(c);assert(not alarm.handlers.OnUpdate)
ns.Deadlines.rows(c,3)[5].action("LeftButton")
assert(not timer.notified and alarm.due==timer.at)
now=timer.at+1;alarm:run("OnUpdate",1.5)
assert(#ns.Journey.notices==before+2)
f:run("OnUpdate",6.1);clean()
assert(ns.Deadlines.summary(c).ready>=1)
click(f.tools[1]);assert(not ns.Deadlines.summary(c).all)
cmd("cleanup");assert(f.fieldPages[100]:visible() and #f.fieldPages[100].segments==40)
ns.ItemMenu(c,{id=93211,slot=1,name="Hat",questID=843})
local keep
for _,b in ipairs(f.menu.entries) do if b.choice and b.choice.name=="Keep in bag review" then keep=b end end
click(keep);assert(ns.BagReview.kept(c,93211) and not ns.BagReview.kept(other,93211))
cmd("go equipment profiles");j.edit:run("OnEnterPressed");assert(f.head.txt=="BiS plans")
SlashCmdList.FOREVERACCOUNTBOOKJUMP("bank");assert(j.list[1].page==3 and j.list[1].mode==2)
j.edit:run("OnEnterPressed");assert(f.head.txt=="Inventory")
click(f.global,"RightButton");assert(j.list[1].page==101 and j.list[1].pin)
click(j.rows[1],"RightButton");assert(#c.jumpPins==0)
j.edit:SetText("@ash");assert(#j.list==1)
click(j.rows[1]);assert(ns.SelectedCharacter()==other)
cmd("go");j.edit:SetText("calendar")
click(j.rows[1],"RightButton");assert(other.jumpPins[1].page==99 and #c.jumpPins==0)
j.edit:run("OnEscapePressed");f:Hide()
ForeverAccountBookBinding("BOARD");assert(ns.SelectedCharacter()==c and f.head.txt=="Slot board")
ForeverAccountBookBinding("JUMP");assert(j:visible())
combat=true;emit("PLAYER_REGEN_DISABLED");assert(not j:visible())
cmd("go");assert(not j:visible());combat=false;emit("PLAYER_REGEN_ENABLED")
for _,lang in ipairs({"enUS","frFR","esES","ptBR","deDE"}) do
    ns.SetLanguage(lang)
    local bank=Q.results(c,ns.T("Bank"))[1]
    assert(bank.page==3 and bank.mode==2,lang)
end
ns.SetLanguage("enUS")
c.level=30;c.class="PRIEST";c.talents={tree=3,points={0,0,21},group=1}
c.bookWeights={int=1};c.gear={hat(93210,2)};c.bags={hat(93211,6)}
c.rewardOffers={{id=334,n=1,k=0,title="Rare choice",at=now,fixed={},choices={hat(93212,11)}}}
cmd("choices");clean()
local card=f.fieldPages[98].cards[1]
assert(card:visible() and card.record.id==93212 and card.record.verdict=="Upgrade")
click(card);assert(ns.Planner.mode==2)
click(f.filters[1]);click(card,"RightButton")
assert(f.head.txt=="Loadout lab" and c.labDraft.items[1].id==93212 and c.gear[1].id==93210)
cmd("board")
local b=f.fieldPages[101].cards[1];assert(b.record.slot==1)
click(b,"RightButton");assert(S.summary(c).tracking==1 and S.summary(c).updates==0)
click(b);assert(ns.Planner.mode==2 and c.boardSlot==1)
click(f.action);assert(S.summary(c).tracking==0)
click(f.tools[2]);assert(c.boardSpan==5)
click(f.filters[4]);click(f.rows[5]);assert(c.boardSpan==nil)
for _,cls in ipairs({"ROGUE","HUNTER","PRIEST","WARRIOR","MAGE","DRUID","PALADIN","SHAMAN","WARLOCK"}) do
    local a={class=cls,level=30,faction="Alliance",gear={},bank={},bags={},talents={tree=3,points={0,0,21}}}
    for _,row in ipairs(S.rows(a,1)) do
        local n=row.slot
        a.boardSlot=n
        local first=S.rows(a,2)[1]
        if row.proposed then
            assert(first and first.raw.id==row.proposed.id and first.raw.gain==row.proposed.gain,cls.." "..n)
        else assert(not first or first.verdict~="Upgrade",cls.." missed "..n) end
    end
end
-- Recreate a filled eight-key cache, deterministic price ties, build changes and expiry.
local orig=ns.UpgradeRows
local a={class="PRIEST",gear={},bags={},skills={},level=30,money=20000,boardSpan=5,boardOwned=true,boardNear=true}
local calls=0
local function item(id,slot,source,gain,price,lvl,quest)
    return {id=id,name="Item "..id,slot=slot,source=source,gain=gain,verdict="Upgrade",level=lvl or 30,price=price,questID=quest}
end
local quest=item(99101,5,"Quest",14,nil,20,510)
local auction=item(99103,1,"Auction",12,500)
local otherAuction=item(99102,1,"Auction",12,1500)
a.offers={auction={rows={{expires=now+2}}}}
ns.UpgradeRows=function(char,mode,slot,source,ceiling)
    calls=calls+1
    if slot then return {} end
    if ceiling then return {item(99104,3,"Auction",7,100,34),item(99105,3,"Owned",6,nil,34)} end
    if now>=a.offers.auction.rows[1].expires then return {quest} end
    return {quest,otherAuction,auction}
end
I.invalidate()
for slot=1,8 do I.candidates(a,slot) end
local v=S.rows(a,1)
assert(v[1].proposed.id==99103 and v[3].proposed.id==99105)
local prior=calls
S.watch(a,1);S.watch(a,5);S.ack(a);S.rows(a,1);S.summary(a);assert(prior==calls)
quest.questID=511
a.skills={};S.rows(a,1);assert(calls>prior and S.summary(a).states[5]=="Changed")
a.bookWeights={int=3};I.invalidate();assert(S.summary(a).states[5]=="New criteria")
S.ack(a)
now=now+2
assert(S.rows(a,1)[1].proposed==nil and S.summary(a).states[1]=="Recheck")
assert(S.summary(a).tracking==2 and not other.boardWatch)
a.boardGold=-1;a.money=65;a.boardRev=1;a.boardOwned=false
assert(S.rows(a,1)[3].proposed.source=="Owned")
ns.UpgradeRows=orig;I.invalidate()
clean()
print("PASS - keyboard navigation, bindings, gear board, auction expiry, watchers, reward cards, calendar, bag protections and per-slot parity")
""")

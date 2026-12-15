"""Exercise the Play group through WoW-style frame events, without a real account."""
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
function GetMoney() return copper end
function GetNumGroupMembers() return size end
function IsInInstance() return instance,instance and "party" or "none" end
function GetInstanceInfo() return "Gnomeregan" end
function C_CurrencyInfo.GetCurrencyInfo(id)
    if tokens and id==3469 then return {currencyID=id,name="Reals",quantity=tokens} end
end
function C_Item.GetItemInfoInstant(id)
    if id==930101 then return id,"Armor","Cloth","INVTYPE_HEAD",1234,4,1 end
    if id==2447 then return id,"Material","Herb","",4321,7,0 end
end
function C_Container.GetContainerItemInfo(i,k)
    if i==6 then return k==1 and {itemID=2447,stackCount=22,itemName="Peacebloom",quality=1} or nil end
    if i~=0 or k>49 then return end
    local name,id,n="A "..k,2447000+k,1
    if k==1 then name,id,n="Peacebloom",2447,qty or 2 end
    if k==2 then name,id="Test helm",930101 end
    if k==3 then name,id="Peacebloom",2447 end
    return {itemID=id,stackCount=n,itemName=name,quality=k==4 and 0 or 1}
end
function GetInventoryItemID(_,slot) if slot==16 then return staff or 901 end end
function GetInventoryItemLink() return "|Hitem:"..(staff or 901).."|h[Staff]|h" end
C_Reputation={GetNumFactions=function() return 1 end,
 GetFactionDataByIndex=function()
    return {factionID=72,name="Stormwind",currentStanding=rep or 5300,currentReactionThreshold=3000,nextReactionThreshold=9000,reaction=5}
 end}
""")
for name in (src/"ForeverAccountBook.toc").read_text(encoding="utf8").splitlines():
    if name.endswith(".lua"):
        lua.execute((src/name).read_text(encoding="utf8"),"ForeverAccountBook",lua.globals().ns)
lua.execute(r"""
local other={name="Ash",realm="Vale",gear={{id=930101,name="Helm",slot=1,count=1}},reals=11}
ForeverAccountBookDB={schema=1,ui={},characters={a=other,b={name="Rowan",money=300,reals=4}}}
emit("ADDON_LOADED","ForeverAccountBook");emit("PLAYER_LOGIN");emit("PLAYER_ENTERING_WORLD")
local cmd,c=SlashCmdList.FOREVERACCOUNTBOOK,ns.Journey.player()
local function click(b,mouse)
    assert(b and b:visible(),"missing control")
    b:run("OnEnter");b:run("OnLeave");b:run("OnClick",mouse or "LeftButton")
end
local function clean()
    assert(#ns.issues==0,ns.issues[1] and ns.issues[1].section.." / "..ns.issues[1].message)
end
local P,K,A=ns.Planner,ns.Pack,ns.Play
cmd("session")
local f=ForeverAccountBookWindow
local j=ns.Journey.sessions[c]
assert(not j.net and not j.reals and f.rows[3].record.value=="Unknown")
copper=18000;tokens=18;now=now+5;ns.Capture()
assert(j.net==0 and j.reals==0)
copper=18915;tokens=21;qty=17;staff=902;rep=5700;now=now+60;ns.Capture()
assert(j.net==915 and j.reals==3 and c.reps[1].absolute==5700)
click(f.filters[2]);assert(f.rows[1].record.id==2447 and f.rows[1].record.value=="+15")
click(f.filters[3]);assert(f.rows[1].record.value=="Changed")
click(f.filters[4]);assert(f.rows[1].record.value=="+400")
click(f.rows[1]);assert(f.head.txt=="Faction guide")
assert(ns.PageCount()==126)
cmd("search game plan");click(f.rows[1]);assert(f.deck:visible())
for _,b in ipairs(f.playNav) do
    click(b);assert(f.head.txt==b.title.txt)
    for _,filter in ipairs(f.filters) do click(filter);clean() end
end
for m=1,4 do
    for i=1,6 do
        ns.Navigate(68,m);local b=f.deck.cards[i]
        assert(b:visible() and b.record.caption and b.record.note)
        click(b);clean()
    end
end
cmd("play");click(f.deck.cards[1],"RightButton");assert(#c.playAgenda==1)
click(f.deck.cards[1],"RightButton");assert(#c.playAgenda==1)
cmd("agenda");click(f.rows[1],"RightButton");assert(c.playAgenda[1].done)
cmd("todo Buy reagents");assert(c.playAgenda[1].name=="Buy reagents")
click(f.rows[1]);cmd("todo Buy reagents");click(f.filters[2]);click(f.rows[1]);assert(c.playAgenda[2].done)
click(f.filters[4]);click(f.rows[1],"RightButton");cmd("todo Buy reagents")
click(f.filters[4]);click(f.rows[1]);assert(#c.playAgenda==3)
click(f.filters[3]);f.edit:SetText("Scout route");f.edit:run("OnEnterPressed")
assert(c.playAgenda[1].name=="Scout route" and P.mode==1)
cmd("gear");click(f.filters[4]);click(f.tiles[1],"RightButton")
assert(f.overlay:visible() and ns.SelectedCharacter()==other and f.player.txt==other.name)
click(f.overlay);assert(not f.overlay:visible() and not other.playAgenda)
ns.VisitCharacter(ns.key,69,1);assert(f.browse:visible() and not f.tiles[1]:visible())
local b=f.browse
assert(f.pages==2)
assert(f.action.cap.txt=="Tools" and f.filters[4].cap.txt=="Review")
click(f.action);assert(f.head.txt=="Bag review" and P.mode==1 and f.action.cap.txt=="Bags")
click(f.action);assert(f.head.txt=="Bag browser" and b:visible())
K.open(c,2447,1);assert(b.selected.id==2447 and b.selected.total==18 and f.pages==1 and not b.cells[2]:visible())
click(b.buttons[5]);assert(K.item(c,2447).qty==1 and not other.packingLists)
click(b.buttons[5]);assert(K.item(c,2447).qty==2)
click(b.buttons[4]);assert(f.rows[1].record.id==2447 and not f.rows[2].record)
cmd("browse 930101");assert(b.selected.slot==1 and b.buttons[1].cap.txt=="Compare")
click(b.buttons[1]);assert(f.head.txt=="Comparison")
cmd("browse");click(f.filters[3]);assert(b.selected.id==2447)
click(f.filters[4]);assert(not b.cells[2]:visible() and b.selected.quality==0)
click(b.storage[2]);assert(not b.selected)
emit("BANKFRAME_OPENED");click(f.filters[1]);assert(b.selected.id==2447 and b.selected.total==22)
click(b.storage[3]);click(f.filters[3]);assert(b.selected.total==40)
cmd("pack 2447 20");assert(K.summary(c).missing==2 and K.summary(c).bank==2 and K.summary(c).ready==0)
assert(not K.input(c,"2447 -1") and K.item(c,2447).qty==20)
assert(K.input(c,"|cffffffff|Hitem:2447:0|h[Peacebloom]|h|r 12"))
assert(K.summary(c).ready==1 and K.item(c,2447).qty==12)
click(f.filters[3]);f.edit:SetText("2447 30");f.edit:run("OnEnterPressed");assert(K.item(c,2447).qty==30)
shift=true;click(f.rows[2],"RightButton");shift=false;assert(K.item(c,2447).qty==25)
pin=true;click(f.rows[2]);pin=false;assert(not K.item(c,2447))
click(f.filters[4]);click(f.rows[5]);assert(K.item(c,2447).qty==25)
click(f.rows[2]);assert(K.index(c)==2 and #K.list(c)==0)
cmd("pack 2447 15");assert(K.item(c,2447).qty==15 and K.item(c,2447,1).qty==25)
cmd("reP");click(f.rows[1]);assert(f.head.txt=="Faction guide")
instance=true;size=2;ns.Capture()
now=now+300;size=4;xp=1300;ns.Capture()
instance=false;now=now+60;ns.Capture()
local v=c.visits[1];assert(v.smallest==2 and v.largest==4 and v.level==30 and v.xp==300)
table.insert(c.visits,{name=v.name,start=now-2000,elapsed=120,xp=20,net=30,kills=0,loot={}})
local r=A.ranking(c,1);assert(r[1].value=="2400 XP/h")
A.scope[c]=4;r=A.ranking(c,1);assert(r[1].value=="3000 XP/h")
A.scope[c]=3;r=A.ranking(c,1);assert(#r==0)
cmd("rankings");click(f.action);assert(f.overlay:visible());click(f.menu.entries[4]);assert(f.rows[1].record.name==v.name)
click(f.rows[1]);assert(f.head.txt=="Run review")
assert(not other.playAgenda and not other.packingLists)
clean()
print("PASS - 24 plan cards, agenda lifecycle, bag matches, alt isolation, packing, currency baselines, progress and run filters")
""")

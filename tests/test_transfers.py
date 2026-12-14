"""Offline Lua 5.1 account allocation with real packing and simulated snapshots."""
import ast
from pathlib import Path
from lupa.lua51 import LuaRuntime

src = Path(__file__).resolve().parents[1] / "ForeverAccountBook"
lua = LuaRuntime(unpack_returned_tuples=True)
lua.execute(r"""
clock=3000000
date=os.date
ns={Gear={title=function(v) return "Item "..v.id end,icon=function() return 1 end},
    Guide={},Journey={clock=function() return clock end},Planner={},Supplies={}}
function ns.Navigate(t,m) tab=t;mode=m end
function ns.VisitCharacter(k,t,m) visit=k;ns.Navigate(t,m) end
function ns.FillInput(s) query=s end
function ns.Supplies.open(c,id) inspect=id end
function owner(name)
    return {name=name,realm="Realm",faction="Alliance",bags={},bank={},bagAt=clock-100,bankAt=clock-50}
end
function stack(n,slot,bound,id)
    return {id=id or 11,name=id and "Herb" or "Cloth",count=n,bag=0,slot=slot,isBound=bound,itemClass=7}
end
function plan(q)
    local r={key="cloth",name="Bolt",mats={{id=11,count=1},{id=11,count=2}}}
    return {plan={cloth=q},book={Weaving={rows={r}},Duplicate={rows={r}}}}
end
a=owner("A"); b=owner("B"); c=owner("C")
db={characters={guidA=a,guidB=b,guidC=c}}
ForeverAccountBookDB=db
function rows(x,m)
    local r,info=ns.Transfers.rows(x,m)
    assert(info and #info<=75,info)
    for _,v in ipairs(r) do
        assert(v.name and v.note and v.kind and v.value)
        local text=table.concat({v.name,v.note,v.kind,v.value,v.extra or "",v.keywords or ""}," ")
        assert(not text:find("guid"),text)
    end
    return r
end
function find(list,label)
    for _,row in ipairs(list) do if row.name==label then return row end end
end
function scanForNames(t)
    for k,v in pairs(t) do
        assert(type(k)=="string" and not k:find("%a%a%a%a%a") and type(v)=="number")
    end
end
""")
for f in ("Pack","Transfers"):
    lua.execute((src/(f+".lua")).read_text(encoding="utf8"),"ForeverAccountBook",lua.globals().ns)
lua.execute(r"""
local X=ns.Transfers
local k=ns.Pack
for m=1,4 do rows(a,m) end
assert(X.summary(a).needed==0 and X.summary(a).steps==0)
rows(a,1)[1].action()
assert(tab==70 and mode==3)
k.set(a,11,6,"Cloth");a.trade=plan(2)
a.bags={stack(2,1,true)}
a.bank={stack(2,1,true)}
k.set(b,11,1,"Cloth");b.trade=plan(1)
b.bags={stack(3,1,true),stack(7,2,false),stack(19,3,true)}
b.bank={stack(4,1,false)}
k.set(c,11,6,"Cloth")
-- Active kit + two casts = 12. A lacks 10 in bags and needs 8 from B.
-- B keeps its own 4 bound units first. C can only use the remaining 3.
local s=X.summary(a)
assert(s.needed==1 and s.covered==1 and s.providers==1 and s.best=="B" and s.steps==3)
assert(s.outgoing==0 and s.verify==0 and s.checked==0)
local n=rows(a,1)[1]
assert(n.value=="10 / 10" and n.note:find("Pack 6") and n.note:find("crafts 6"))
assert(rows(c,1)[1].value=="3 / 6" and X.summary(c).covered==0)
local sent=rows(b,3)
assert(#sent==3 and X.summary(b).outgoing==3)
assert(sent[1].value=="×7" and sent[2].value=="×1" and sent[3].value=="×3")
assert(sent[1].note:find("Bag 0 / 2") and sent[3].note:find("Bank 0 / 1"))
assert(not a.handoffChecks and not b.handoffKey and not db.nextHandoffKey)
assert(b.bags[2].count==7 and b.bank[1].count==4)
n.action("RightButton");assert(inspect==11)
n.action("LeftButton");assert(tab==86 and mode==2)
local providers=rows(a,2)
assert(providers[1].name=="Show all items")
local provider=find(providers,"Cloth")
assert(provider.value=="×8" and provider.note:find("Other claims 3"))
provider.action("RightButton");assert(visit=="guidB" and tab==69 and query=="11")
assert(k.view(b).area==3 and find(providers,"Your bank").value=="×2")
provider.action("LeftButton");assert(tab==86 and mode==3)
rows(a,3)[1].action();assert(#rows(a,3)==3)
-- Incoming and outgoing screens share a mark. Inventory never changes.
sent[1].action()
assert(X.summary(a).checked==1 and X.summary(b).checked==1 and X.summary(c).checked==0)
assert(rows(a,3)[2].done and not rows(a,3)[3].done)
scanForNames(a.handoffChecks)
assert(X.summary(a).needed==1 and b.bags[2].count==7 and a.bags[1].count==2)
rows(a,3)[2].action();assert(X.summary(a).checked==0)
sent[1].action()
b.bagAt=b.bagAt+1
assert(X.summary(a).checked==0)
-- An equipment, quest or bound item cannot be offered to another character.
b.trade=nil;b.packingLists=nil;b.bank={}
b.bags={stack(50,1,true),stack(50,2,false),stack(50,3,false),stack(1,4,nil),stack(2,5,false)}
b.bags[2].itemClass=12;b.bags[3].equipLoc="INVTYPE_HEAD"
s=X.summary(a)
assert(s.covered==0 and s.verify==1 and s.steps==3)
assert(rows(a,1)[1].value=="4 / 10" and rows(a,3)[3].kind=="Check binding")
assert(rows(a,3)[3].extra:find("Binding unknown"))
b.bags={stack(15,1,nil)}
assert(X.summary(a).covered==0 and rows(a,1)[1].kind=="Check binding")
assert(find(rows(a,2),"Cloth").kind=="Check binding")
b.bags[1].isBound=false
assert(X.summary(a).covered==1 and X.summary(c).covered==1)
for _,field in ipairs({"realm","faction"}) do
    local backup=b[field]
    b[field]=nil;assert(X.summary(a).providers==0)
    b[field]=field=="realm" and "Other" or "Horde"
    assert(X.summary(a).providers==0 and find(rows(a,4),"B").kind=="Check realm / side")
    b[field]=backup
end
-- Incomplete or optional recipes must never make unreserved supplies look free.
b.trade=plan(1)
b.trade.book.Weaving.rows[1].partial=true
assert(X.summary(a).providers==0 and find(rows(a,4),"B").kind=="Check plans")
b.trade.book.Weaving.rows[1].partial=nil;b.trade.book.Weaving.rows[1].choices=true
assert(X.summary(a).providers==0)
b.trade.plan={unlearned=1}
assert(X.summary(a).providers==0)
b.trade=nil
b.bags={};b.bank={stack(12,1,false)}
b.bankAt=clock-7*86400
assert(X.summary(a).providers==0 and find(rows(a,4),"B").note:find("Stale"))
b.bankAt=nil
assert(X.summary(a).providers==0 and find(rows(a,4),"B").note:find("Unknown age"))
b.bankAt=clock+10;assert(X.summary(a).providers==0)
b.bankAt=clock;assert(X.summary(a).providers==1)
b.bagAt=nil;assert(X.summary(a).providers==0)
b.bagAt=clock;a.bagAt=clock-7*86400
assert(X.summary(a).needed==0 and X.summary(a).steps==0)
assert(find(rows(a,1),"Cloth").value=="Unknown")
a.bagAt=clock;a.bankAt=clock-7*86400
assert(rows(a,1)[1].value=="10 / 10" and X.summary(a).steps==1)
-- Changing active packing list and opening an arbitrary item should never add demand.
a.packIndex=2
assert(rows(a,1)[1].value=="4 / 4")
b.bags={stack(40,2,false,22)}
X.open(a,22)
assert(tab==86 and mode==2 and find(rows(a,2),"Herb").kind=="Available")
assert(X.summary(a).needed==1 and #rows(b,3)==2)
X.open(a);assert(tab==86 and mode==1 and not find(rows(a,2),"Herb"))
-- A full login cycle changes the snapshots. Checked history is bounded.
for i=1,140 do
    b.bankAt=clock-i
    rows(a,3)[1].action()
end
local count=0;for k in pairs(a.handoffChecks) do count=count+1 end
assert(count==120)
clock=clock+7*86400; assert(X.summary(a).checked==0)
assert(a.trade.plan.cloth==2 and a.bags[1].count==2 and b.bank[1].count==12)
""")
# Exercise the actual collector and page dispatch in a second clean client fixture.
ui=ast.parse((Path(__file__).parent/"test_ui.py").read_text(encoding="utf8"))
mock=next(n.value for n in ast.walk(ui) if isinstance(n,ast.Constant) and isinstance(n.value,str)
          and "function emit(event," in n.value)
client=LuaRuntime(unpack_returned_tuples=True)
client.execute(mock+r"""
function issecretvalue(v) return v=="SECRET" end
function C_Item.GetItemInfoInstant(id) return id,"Material","Herb","",4321,7,0 end
function C_Container.GetContainerItemInfo(bag,slot)
    if bag~=0 or slot>4 then return end
    local binding=({false,true,"SECRET"})[slot]
    return {itemID=2447,stackCount=slot==1 and 2 or 1,itemName="Peacebloom",isBound=binding}
end
""")
for name in (src/"ForeverAccountBook.toc").read_text(encoding="utf8").splitlines():
    if name.endswith(".lua"):
        client.execute((src/name).read_text(encoding="utf8"),"ForeverAccountBook",client.globals().ns)
client.execute(r"""
ForeverAccountBookDB={schema=1,ui={},characters={}}
emit("ADDON_LOADED","ForeverAccountBook");emit("PLAYER_LOGIN");emit("PLAYER_ENTERING_WORLD")
local c=ns.Journey.player()
assert(c.bags[1].isBound==false and c.bags[2].isBound==true)
assert(c.bags[3].isBound==nil and c.bags[4].isBound==nil)
local other={name="Target",realm=c.realm,faction=c.faction,bags={},bagAt=GetServerTime()}
ForeverAccountBookDB.characters.alt=other
ns.Pack.set(other,2447,5,"Peacebloom")
local s=ns.Transfers.summary(other)
assert(s.needed==1 and s.covered==0 and s.verify==2 and s.steps==3)
local r=ns.Focus.rows(c,86,3)
assert(#r==3 and r[1].kind=="Outgoing" and r[2].kind=="Check binding" and r[3].kind=="Check binding")
assert(r[1].value=="×2" and r[2].note:find("0 / 3") and r[3].note:find("0 / 4"))
r[1].action();assert(ns.Transfers.summary(other).checked==1)
assert(#ns.issues==0,ns.issues[1] and ns.issues[1].message)
""")
print("PASS - account reserves, alt demand, collector binding privacy, age, manual picks and isolation")

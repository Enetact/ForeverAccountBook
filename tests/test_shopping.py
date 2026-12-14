"""Run shopping plans against the real Lua 5.1 modules and synthetic saves."""
from pathlib import Path
from lupa.lua51 import LuaRuntime

src = Path(__file__).resolve().parents[1] / "ForeverAccountBook"
lua = LuaRuntime(unpack_returned_tuples=True)
lua.execute(r"""
ns={key="me"}
clock=1900000
date=os.date
function GetServerTime() return clock end
function time() return clock end
function GetMoney() return wallet end
function InCombatLockdown() return combat end
function IsShiftKeyDown() return shifted end
function ns.CurrentLanguage() return "enUS" end
function ns.Navigate(t,m) tab=t;mode=m end
function ns.ItemMenu(c,v) menu={c,v} end
function CreateFrame() return {SetScript=function() end,RegisterEvent=function() end} end
""")
for name in ("LootData","BisData","Access","Goals","Gear","Catalog","Enchants","Upgrades","Planner",
             "Journey","Insights","QuestData","Navigation","Guide","GuidePages","Market","Fieldwork",
             "Pack","Training","Loadouts","Enhancements","SkillRoute","Transfers","BagAtlas","Shopping"):
    lua.execute((src / (name + ".lua")).read_text(encoding="utf8"), "ForeverAccountBook", lua.globals().ns)
lua.execute(r"""
local S=ns.Shopping
local function mat(id,n) return {id=id,count=n,name="M"..id} end
local function player()
    return {name="Main",realm="Test",class="PRIEST",faction="Horde",level=30,bookProfile="Shadow|Pre-raid",
        bags={},bagAt=clock,gear={},gearAt=clock,bank={},bankAt=clock,money=1000}
end
local c,alt=player(),player()
ForeverAccountBookDB={characters={me=c,alt=alt},ui={}}
local function rows(m,who)
    local list,info,empty=S.rows(who or c,m)
    assert(info and (#list>0 or empty))
    for _,r in ipairs(list) do assert(r.name and r.note and r.kind and r.value and r.action) end
    return list
end
local function find(m,id)
    for _,r in ipairs(rows(m)) do if r.id==id or r.name==id then return r end end
    error("Missing "..id.." in mode "..m)
end
local function toggle(name,button) find(4,name).action(button or "LeftButton") end
local function quote(id,count,price)
    ns.MarketObserve(c,{itemID=id},{{quantity=count,buyoutAmount=price*count,
        timeLeftSeconds=300,containsOwnerItem=false,containsAccountItem=false}})
end
for m=1,4 do rows(m);rows(m,alt) end
assert(#S.rows(nil,1)==0 and S.summary(nil).total==0)
assert(S.summary(c).sources==3 and not c.shopping)
for _,s in ipairs({"","-1","0","2 -1","4 100000","22 0","9 /run","|Hquest:10|h[Test]|h 4","bad 3","2147483648"}) do
    assert(not S.input(c,s),s)
end
assert(not c.shopping and not S.add(c,{id=10},0))
assert(S.input(c,"|cffffffff|Hitem:10:0:0|h[Thread]|h|r 4"))
assert(S.add(c,{id=10,name="Thread"}) and S.add(c,10,2))
assert(find(1,10).qty==7 and S.summary(c).manual==1 and S.summary(c).cost==nil)
assert(S.input(c,"#10 3") and find(1,10).manual==3)
assert(S.input(c,"item:10 0") and S.summary(c).total==0)
assert(not alt.shopping)
for n=1,80 do assert(S.add(alt,n)) end
assert(not S.add(alt,81) and S.add(alt,80) and S.input(alt,"2 0") and S.add(alt,81))
assert(S.summary(alt).manual==80 and not S.summary(alt).wallet)
alt.shopping=nil

-- One shared stock target, extra manual units and separate consumption by saved casts.
c.bags={mat(10,4),mat(10,6)}
c.bank={mat(10,2)}
ns.Pack.set(c,10,4,"Thread")
ns.AddGoal(c,"item:10 5")
ns.AddGoal(c,"currency:3469 7")
ns.AddGoal(c,"quest:10")
c.skills={{name="Leatherworking",rank=38,max=75}}
local boot={name="Boots",key="s2149",output=2302,madeMin=2,madeMax=3,mats={mat(10,2),mat(10,1)}}
local patch={name="Patch",key="s2152",output=2304,madeMin=1,mats={mat(10,1)}}
c.trade={book={Leatherworking={rows={boot,patch},at=clock-100}},plan={s2149=2}}
assert(S.input(c,"10 3"))
local r=find(1,10)
assert(r.qty==14 and r.manual==3 and r.goal==5 and r.pack==4 and r.craft==6 and r.need==4)
assert(r.worn==0 and r.bags==10 and r.bank==2 and r.held==10 and r.progress==10/14)
assert(r.status=="Need 4" and S.summary(c).total==1 and S.summary(c).unpriced==1)
alt.bags={mat(10,3),{id=10,count=7,isBound=true}}
alt.bank={mat(10,2)};alt.bankAt=clock-604800
assert(find(1,10).alt==3 and find(1,10).need==4)
alt.realm="Other";assert(find(1,10).alt==0);alt.realm="Test"
alt.faction="Alliance";assert(find(1,10).alt==0);alt.faction="Horde"
S.toggleBank(c);assert(find(1,10).need==2)
c.bankAt=clock-604800
assert(find(1,10).need==nil and S.summary(c).unknown==1 and not S.summary(c).cost)
c.bankAt=clock+1;assert(find(1,10).need==nil)
c.bankAt=clock;S.toggleBank(c)
toggle("Craft plans")
r=find(1,10)
assert(r.reserved==6 and r.craft==0 and r.qty==8 and r.need==4)
toggle("Packing list");assert(find(1,10).need==4)
toggle("Item goals")
r=find(1,10)
assert(r.reserved==10 and r.need==3 and r.qty==3)
toggle("Craft plans");toggle("Packing list");toggle("Item goals")
c.trade.plan.unknown=1
assert(not find(1,10).need and not S.summary(c).cost)
c.trade.plan.unknown=nil;boot.partial=true
assert(not find(1,10).need and S.summary(c).partial)
boot.partial=nil
c.bagAt=clock-604800;assert(not find(1,10).need)
c.bagAt=clock
print("PASS - manual quantities and limits, merged plans, stale and missing observations, reservations and alt isolation")

-- Price once for the entire remaining amount. Depth, expiry and the reserve all matter.
quote(10,3,40)
assert(find(1,10).value=="Low supply" and S.summary(c).subtotal==0)
quote(10,4,40)
wallet=200;c.cashReserve=50
local a=S.summary(c)
assert(a.units==4 and a.available==150 and a.cost==160 and a.affordable==false)
wallet=210;assert(S.summary(c).affordable)
combat=true;assert(not S.summary(c).available and not S.summary(c).affordable);combat=false
assert(S.input(c,"20 1"))
a=S.summary(c)
assert(a.subtotal==160 and a.unpriced==1 and not a.cost and a.affordable==nil)
S.cycle(c);assert(#rows(1)==2 and S.summary(c).filter=="Missing")
S.cycle(c);assert(#rows(1)==1 and find(1,20).check)
S.cycle(c);assert(#rows(1)==0 and S.summary(c).filter=="Ready")
S.cycle(c)
clock=clock+300
assert(find(1,10).value=="Stale" and not S.summary(c).cost)
quote(10,40,4)
ns.MarketObserve(c,{itemID=10},{})
assert(find(1,10).value=="Unavailable")
assert(S.input(c,"20 0"))
quote(10,60,4)
toggle("Skill route")
r=find(1,10)
assert(r.skill>0 and r.qty==14+r.skill and r.need==4+r.skill)
assert(not c.skillRoute)
toggle("Skill route")
c.gear={{slot=1,id=10,count=1}}
assert(find(1,10).worn==1 and find(1,10).need==3)
c.gearAt=clock-604800;assert(find(1,10).need==nil)
c.gear={};c.gearAt=clock
print("PASS - full-quantity prices, unknown subtotals, wallet and reserve, additional skill attempts and worn credit")

find(1,10).action("RightButton");assert(menu[1]==c and menu[2].id==10)
find(1,10).action()
assert(tab==114 and mode==2 and S.summary(c).selected and not S.summary(alt).selected)
find(2,"Market observations").action();assert(tab==53 and mode==4)
find(2,"Other characters").action();assert(tab==111 and mode==3)
find(2,"Check reservations").action();assert(tab==86 and mode==2)
find(2,"Extra units").action()
assert(find(1,10).manual==4)
shifted=true;find(2,"Extra units").action("RightButton");shifted=false
assert(find(1,10).manual==0 and find(1,10).qty==11 and S.summary(c).manual==0)
S.clear(c);assert(not S.summary(c).selected)
toggle("Raid supplies","RightButton");assert(tab==23 and mode==2)
c.bookSupplies={[13457]=7}
toggle("Raid supplies")
assert(find(1,13457).qty==7 and find(1,13446).qty==5)
ns.AddGoal(c,"item:13446 4")
assert(find(1,13446).qty==5)
toggle("Raid supplies")
c.gear={{id=990005,slot=5,invType="INVTYPE_ROBE",link="item:990005:0:0:0",ilvl=40,name="Robe"}}
toggle("Enhancements")
assert(S.summary(c).services==1 and S.summary(c).cost==nil)
ns.Enhancements.pick(c,5)
for _,x in ipairs(ns.Enhancements.rows(c,2)) do if x.enchantID==8485 then x.action("LeftButton") end end
assert(find(1,252452).enhance==1 and S.summary(c).services==0)
for m=1,4 do rows(m) end
assert(c.trade.plan.s2149==2 and c.packingLists[1][1].qty==4 and c.bank[1].count==2)
print("PASS - provider and market links, adjustments, real raid targets, enhancement services and item alternatives")
""")

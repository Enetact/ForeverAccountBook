"""Exercise shared account plans, separate stock, multi-stage crafts and unresolved inputs."""
from pathlib import Path
from lupa.lua51 import LuaRuntime

src = Path(__file__).resolve().parents[1] / "ForeverAccountBook"
lua = LuaRuntime(unpack_returned_tuples=True)
lua.execute(r"""
date=os.date
ns={key="a",Planner={}}
function CreateFrame() return {SetScript=function() end,RegisterEvent=function() end} end
function GetServerTime() return 50000 end
function IsShiftKeyDown() return shift end
function ns.Navigate(t,m) tab=t mode=m end
function ns.VisitCharacter(k,t,m) visited=k tab=t mode=m end
function mat(id,n,name) return {id=id,count=n,name=name} end
function recipe(key,id,low,mats)
    return {name=key,key=key,output=id,madeMin=low,madeMax=low and low+1,mats=mats}
end
ore=mat(10,4,"Ore")
plate=recipe("Plate",20,2,{ore})
sword=recipe("Blade",30,1,{mat(20,3,"Plate")})
chest=recipe("Chest",40,1,{ore})
local function crafter(name,rows,orecount)
    return {name=name,realm="Demo",bags={mat(10,orecount,"Ore")},bagAt=45000,bank={},bankAt=42000,
      trade={plan={},book={Smith={at=41000,rows=rows}}}}
end
a=crafter("Ava",{sword,plate},4)
a.bank={mat(10,2,"Ore")}
b=crafter("Bram",{chest},10)
a.trade.plan={Blade=2,Plate=1};b.trade.plan.Chest=1
db={characters={a=a,b=b},sharedStock={rows={mat(10,2,"Ore")},at=46000},
    guildStock={rows={mat(10,5000,"Ore")}}}
ForeverAccountBookDB=db
function rows(t,m)
    local r,info=ns.SupplyRows(a,t,m)
    assert(#info<=75,info)
    return r
end
function find(list,name)
    for _,v in ipairs(list) do if v.name==name then return v end end
end
function step(rows,title)
    local n=0
    for _,r in ipairs(rows) do if r.name:find(". "..title,1,true) then n=n+1 end end
    return n
end
""")
for f in ("Trade", "Market", "Supplies"):
    lua.execute((src/(f+".lua")).read_text(encoding="utf8"),"ForeverAccountBook",lua.globals().ns)
lua.execute(r"""
local S=ns.Supplies
for tab=64,65 do for mode=1,4 do rows(tab,mode) end end
local stats=S.summary(a)
assert(stats.plans==3 and stats.casts==4 and stats.products==3 and stats.materials==2)
assert(stats.shortages==1 and stats.crafters==2 and stats.missing==0 and stats.warnings==0)
assert(find(rows(64,1),"Ore").note:find("18 account"))
assert(find(rows(64,3),"Plate").value=="Need 6")
assert(#rows(64,2)==2)
find(rows(64,4),"Bram (Demo)").action()
assert(visited=="b" and tab==21)
local steps=rows(65,3)
assert(step(steps,"Plate")==2 and step(steps,"Blade")==1)
assert(find(steps,"1. Plate").value=="Planned" and find(steps,"2. Plate").value=="Intermediate")
assert(find(steps,"2. Plate").note:find("2 casts"))
assert(a.trade.plan.Plate==1 and a.trade.plan.Blade==2)
local buy=rows(65,4)
assert(find(buy,"Ore").note:find("4 missing"))
find(buy,"Ore").action("RightButton")
assert(a.market.watch[10])
a.market.items[10]={samples={{at=49999,expires=50100,price=25,count=4}}}
assert(find(rows(65,4),"Ore").value=="100c")
a.market.items[10].samples[1].expires=50000
assert(find(rows(65,4),"Ore").value=="Check")
buy[1].action()
assert(not find(rows(65,4),"Ore"))
rows(65,4)[1].action()
assert(find(rows(65,4),"Ore"))
S.open(a,10);assert(tab==65 and mode==2)
assert(find(rows(65,2),"Plate").kind=="Used by")
find(rows(65,1),"Chest").action("LeftButton")
local adjust=find(rows(65,2),"Planned casts  •  Bram (Demo)")
shift=true;adjust.action("LeftButton");shift=false
assert(b.trade.plan.Chest==6 and not a.trade.plan.Chest)
adjust.action("RightButton")
assert(b.trade.plan.Chest==5)
-- Two separate products share the excess from one intermediate batch.
b.trade.plan={}
sword.mats={mat(20,1,"Plate")}
local buckle=recipe("Buckle",60,1,{mat(20,1,"Plate")})
table.insert(a.trade.book.Smith.rows,buckle)
a.trade.plan={Blade=1,Buckle=1}
assert(step(rows(65,3),"Plate")==1 and not find(rows(65,4),"Plate"))
-- A plan whose output has an unknown minimum yield cannot replace purchases.
plate.madeMin=nil
assert(find(rows(65,4),"Plate").kind=="Check yield")
plate.madeMin=2;plate.partial=true
assert(find(rows(65,4),"Plate").kind=="Check inputs")
plate.partial=nil;plate.choices=true
assert(find(rows(65,4),"Plate").kind=="First option")
plate.choices=nil;plate.mats={mat(30,1,"Blade")}
a.trade.plan={Blade=1}
assert(find(rows(65,4),"Blade").kind=="Cycle")
assert(#rows(65,3)<10)
-- A different crafter is optional. Off-account holdings never count.
plate.mats={ore}
a.trade.book.Smith.rows={sword}
b.trade.book.Smith.rows={plate}
assert(find(rows(65,4),"Plate").kind=="Other crafter")
rows(65,4)[1].action()
assert(not find(rows(65,4),"Plate") and step(rows(65,3),"Plate")==1)
b.bank=nil;a.trade.plan.Gone=3
assert(S.summary(a).missing==1 and S.summary(a).warnings==1)
assert(find(rows(64,4),"Missing recipe  •  Ava (Demo)").value=="3 casts")
assert(a.trade.plan.Gone==3)
-- Explicitly bound dependency depth without inventing stock or saving extra casts.
local deep={}
for i=1,15 do
    deep[i]=recipe("Part"..i,100+i,1,{mat(101+i,1,"Material"..(i+1))})
end
a.trade.book.Smith.rows=deep;a.trade.plan={Part1=1};b.trade.plan={}
assert(find(rows(65,4),"Material14").kind=="Depth limit")
assert(not a.trade.plan.Part2)
-- Shared storage appears only once, even with different requested products.
local token=mat(80,3,"Token")
a.trade.book.Smith.rows={recipe("First",81,1,{token})}
b.trade.book.Smith.rows={recipe("Second",82,1,{token})}
a.trade.plan={First=1};b.trade.plan={Second=1}
db.sharedStock.rows={mat(80,4,"Token")}
assert(find(rows(64,3),"Token").value=="Need 2")
assert(find(rows(65,4),"Token").note:find("2 missing"))
db.characters={};db.sharedStock=nil
assert(S.summary(a).plans==0)
for t=64,65 do for m=1,4 do rows(t,m) end end
""")
print("PASS - crafters, pooled and separate stock, yields, route order, cycles, plans and quotes")

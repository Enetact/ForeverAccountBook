"""Lua 5.1 skill-cost comparisons with real Fieldwork thresholds and Market expiry."""
from pathlib import Path
from lupa.lua51 import LuaRuntime

src = Path(__file__).resolve().parents[1] / "ForeverAccountBook"
lua = LuaRuntime(unpack_returned_tuples=True)
lua.execute(r"""
clock=120000
date=os.date
function GetServerTime() return clock end
function CreateFrame() return {SetScript=function() end,RegisterEvent=function() end} end
function IsShiftKeyDown() return shift end
ns={key="a",Planner={},Journey={clock=GetServerTime,money=function(n) return n.."c" end},
    Gear={title=function(v) return "Item "..v.id end}}
function ns.Navigate(t,m) tab=t;mode=m end
function mat(id,n) return {id=id,count=n,name="M"..id} end
skill={name="Leatherworking",rank=35,max=75}
boots={key="s2149",name="Boots",output=2302,madeMin=2,madeMax=3,mats={mat(10,2),mat(10,2)}}
patch={key="s2152",name="Patch",output=2304,madeMin=1,mats={mat(10,1)}}
book={at=119500,rows={boots,patch}}
a={name="A",skills={skill},skillAt=119000,bags={mat(10,1),mat(10,2)},bank={mat(10,100)},
    bagAt=119000,money=100,trade={book={Leatherworking=book},plan={s2152=2}}}
b={name="B",skills={{name="Tailoring",rank=47,max=75}},bags={mat(10,100)}}
ForeverAccountBookDB={characters={a=a,b=b}}
function rows(t,m,c)
    local r,h=ns.TrainingRows(c or a,t,m)
    assert(h and #h<=75,h)
    return r
end
function find(rows,label)
    for _,r in ipairs(rows) do if r.name==label then return r end end
end
function quote(id,price,count,left)
    ns.MarketObserve(a,{itemID=id},{{quantity=count,buyoutAmount=price*count,
        timeLeftSeconds=left,containsOwnerItem=false,containsAccountItem=false}})
end
""")
for f in ("Fieldwork", "Trade", "Market", "Training"):
    lua.execute((src/(f+".lua")).read_text(encoding="utf8"),"ForeverAccountBook",lua.globals().ns)
lua.execute(r"""
local T=ns.Training
for t=76,77 do for m=1,4 do rows(t,m);rows(t,m,b) end end
local stats=T.summary(a)
assert(stats.skills==1 and stats.books==1 and stats.recipes==2)
assert(stats.stocked==1 and stats.affordable==1 and stats.candidates==2 and stats.missing==2)
assert(stats.best=="Patch" and stats.cost==0)
assert(T.summary(b).recipes==0)
T.open(a,skill);assert(tab==76 and mode==2)
assert(find(rows(76,2),"Boots").kind:find("Orange"))
assert(find(rows(76,2),"Patch").kind:find("Yellow"))
assert(not find(rows(76,3),"Boots") and find(rows(76,3),"Patch"))
quote(10,25,19,200)
assert(T.summary(a).missing==0 and T.summary(a).affordable==2)
-- Sorting is explicit and scoped to this character. Difficulty prioritizes orange.
local listing=rows(76,2)
assert(listing[3].name=="Patch")
find(listing,"Compare by").action()
assert(rows(76,2)[3].name=="Patch" and rows(76,2)[3].value=="25c")
find(rows(76,2),"Compare by").action()
assert(rows(76,2)[3].name=="Boots" and find(rows(76,2,b),"Compare by").value=="Cash")
find(rows(76,2),"Compare by").action()
find(rows(76,3),"Boots").action()
assert(tab==77 and mode==1)
for i=1,4 do rows(77,i) end
local over=rows(77,1)
assert(over[2].value==40)
assert(find(over,"Cash to buy").value=="75c")
assert(find(over,"Full reagent value").value=="1s 0c")
assert(find(over,"Output per attempt").value==2)
assert(#rows(77,2)==2 and rows(77,2)[2].note:find("1 free in bags"))
assert(rows(77,3)[2].value=="1")
find(rows(77,3),"5 attempts").action()
assert(tab==77 and mode==2)
assert(rows(77,2)[2].value=="4s 75c")
rows(77,2)[2].action("RightButton")
assert(a.market.watch[10] and not b.market)
rows(77,2)[2].action("LeftButton")
assert(tab==53 and mode==4)
rows(77,3)[1].action()
assert(not find(rows(76,3),"Boots"))
assert(rows(77,3)[2].value=="0")
a.money=2000
assert(rows(77,3)[2].value=="5")
assert(find(rows(77,3),"> 5 attempts").note:find("Min. 10 produced"))
assert(find(rows(77,3),"10 attempts").value=="Unknown")
-- Replacing the selected plan must avoid charging its existing reservations twice.
local adjust=find(rows(77,1),"Current craft plan")
shift=true;adjust.action("LeftButton");shift=false
assert(a.trade.plan.s2149==5 and find(rows(77,1),"Cash to buy").value=="75c")
adjust.action("RightButton");assert(a.trade.plan.s2149==4)
assert(find(rows(77,4),"Patch").value=="25c")
find(rows(77,1),"Supply plan").action();assert(tab==64 and mode==1)
find(rows(77,1),"Review shopping").action();assert(tab==21 and mode==3)
assert(rows(77,1,b)[1].name=="Choose a learned recipe")
assert(find(rows(76,3,b),"Spending limit").kind=="100% of cash")
clock=clock+200
assert(rows(77,2)[2].kind=="Stale" and T.summary(a).affordable==0)
assert(find(rows(76,4),"Boots"))
a.trade.plan={}
quote(10,25,1,120)
assert(find(rows(77,1),"Cash to buy").value=="25c")
assert(find(rows(77,1),"Full reagent value").value=="Unknown")
assert(T.summary(a).missing==1)
skill.rank=55;assert(rows(77,1)[1].kind=="Green")
skill.rank=70;assert(T.summary(a).candidates==0)
skill.rank=75;assert(rows(77,1)[1].value=="At cap")
skill.rank=35;skill.max=nil;assert(T.summary(a).candidates==0)
skill.max=75
boots.madeMin=nil;assert(find(rows(77,1),"Output per attempt").value=="Unknown")
boots.choices=true;assert(not find(rows(76,3),"Boots"))
boots.choices=nil;boots.partial=true;assert(rows(77,1)[1].value=="Check inputs")
boots.partial=nil;a.bags=nil;assert(T.summary(a).affordable==0)
a.bags={};a.money=nil;assert(T.summary(a).affordable==0)
a.trade.plan.unscanned=1
assert(find(rows(76,1),"Verify reservations"))
assert(find(rows(76,2),"Partial reservations"))
T.open(a,boots.key);assert(tab==77)
boots.key="s99999999";T.open(a,boots)
assert(rows(77,1)[1].value=="Check band")
a.skills={};assert(rows(77,1)[1].value=="Check rank")
book.rows={};assert(rows(77,1)[1].name=="Choose a learned recipe")
T.open(a);assert(tab==76 and mode==1)
""")
print("PASS - learned skill thresholds, capped ranks, bag reservations, prices, budget, output and plan edits")

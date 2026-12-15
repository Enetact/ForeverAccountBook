"""Lua 5.1 skill route regression with real learned-book, band and price rules."""
from pathlib import Path
from lupa.lua51 import LuaRuntime

src=Path(__file__).resolve().parents[1]/"ForeverAccountBook"
lua=LuaRuntime(unpack_returned_tuples=True)
lua.execute(r"""
clock=1900000
date=os.date
function GetServerTime() return clock end
function CreateFrame() return {RegisterEvent=function() end,SetScript=function() end} end
function IsShiftKeyDown() return shifted end
ns={key="a",Planner={},Guide={},Journey={clock=GetServerTime,money=function(v) return v.."c" end},
    Gear={read=function(fn) return fn() end,title=function(m) return "Item "..m.id end,icon=function() return 123 end}}
function ns.Navigate(t,m) tab=t;mode=m end
function mat(id,n) return {id=id,count=n,name="M"..id} end
function quote(id,n,price)
    ns.MarketObserve(c,{itemID=id},{{quantity=n,buyoutAmount=price*n,
        timeLeftSeconds=300,containsOwnerItem=false,containsAccountItem=false}})
end
function rows(m,alt)
    local list,info=ns.SkillRoute.rows(alt or c,m)
    assert(info and #info<=75,info)
    for _,v in ipairs(list) do assert(v.name and v.kind and v.value and v.note) end
    return list
end
function get(m,name)
    for _,r in ipairs(rows(m)) do if r.name==name then return r end end
    error(name.." missing")
end
function click(name,how) get(1,name).action(how or "LeftButton") end
s={name="Leatherworking",rank=38,max=75}
boot={name="Boots",key="s2149",output=2302,madeMin=2,madeMax=3,mats={mat(10,2),mat(10,1)}}
patch={name="Patch",key="s2152",output=2304,madeMin=1,mats={mat(10,1)}}
book={rows={boot,patch},at=clock-100}
c={name="Main",money=50,skills={s},skillAt=clock,bags={mat(10,4),mat(10,6)},bagAt=clock-30,
   bank={mat(10,200)},bankAt=clock-5,trade={book={Leatherworking=book},plan={s2152=2}}}
alt={name="Other",skills={{name="Fishing",rank=20,max=75}},bags={mat(10,200)},bagAt=clock}
db={characters={a=c,b=alt}}
ForeverAccountBookDB=db
""")
for f in ("Fieldwork","Trade","Market","Pack","Transfers","Training","SkillRoute"):
    lua.execute((src/(f+".lua")).read_text(encoding="utf8"),"ForeverAccountBook",lua.globals().ns)
lua.execute(r"""
local R=ns.SkillRoute
for m=1,4 do rows(m);rows(m,alt);rows(m,{}) end
assert(R.summary(alt).partial and not R.summary(alt).cost)
assert(not R.summary({}).name and R.summary(nil).steps==0)
assert(not c.skillRoute and not alt.skillRoute)
ns.Pack.set(c,10,2,"M10")
quote(10,60,4)
-- Of 10 units, reserve two for another craft plan and two for the active kit.
-- Six remain. Two orange boots use six. Five yellow patches use five. After
-- patch turns green, three yellow boots use nine. Price 14 of 20 units.
local out=R.summary(c)
assert(out.name==s.name and out.rank==38 and out.goal==48 and out.through==48)
assert(out.missing==1 and out.attempts==10 and out.steps==3 and out.cost==56 and not out.partial)
assert(not c.skillRoute)
local steps=rows(2)
assert(steps[2].kind=="38 to 40" and steps[2].note:find("Orange") and steps[2].value=="0c")
assert(steps[2].extra:find("casts  •  4"))
assert(steps[3].kind=="40 to 45" and steps[3].name=="Patch" and steps[3].value=="20c")
assert(steps[4].kind=="45 to 48" and steps[4].name=="Boots" and steps[4].value=="36c")
assert(get(4,"Training budget").note:find("rank 47"))
local line=get(3,"M10")
assert(line.note:find("20 required") and line.note:find("6 free") and line.note:find("14 to find"))
assert(line.extra:find("Boots × 15") and line.extra:find("Patch × 5"))
line.action("LeftButton");assert(tab==53 and mode==4)
line.action("RightButton");assert(tab==86 and mode==2)
steps[2].action("LeftButton");assert(tab==77 and mode==1)
steps[2].action("RightButton");assert(tab==76 and mode==2)
R.open(c,s);assert(tab==93 and mode==1 and c.skillRoute.name==s.name)
R.open(c,s.name);assert(R.summary(c).goal==48)
click("Recipe preference");assert(R.summary(c).cost==32)
click("Recipe preference");out=R.summary(c)
assert(out.through==40 and out.partial and not out.cost and out.stop=="Bag limit")
click("Recipe preference")
click("Difficulty limit");out=R.summary(c)
assert(out.through==40 and out.stop=="Color limit" and out.partial)
click("Difficulty limit","RightButton")
click("Attempts per point")
out=R.summary(c)
assert(out.attempts==20 and out.cost==136)
assert(get(4,"Attempts and cost").extra:find("56c"))
click("Attempts per point","RightButton")
-- A milestone saved as a fixed rank should not move with a skill increase.
click("Milestones","RightButton");assert(c.skillRoute.goals.Leatherworking==48)
s.rank=39
assert(R.summary(c).goal==48 and R.summary(c).attempts==9)
shifted=true;click("Target rank","RightButton");shifted=false
assert(R.summary(c).goal==43)
click("Target rank");assert(R.summary(c).goal==44)
s.rank=44
assert(R.summary(c).stop=="Goal reached" and R.summary(c).cost==0)
click("Milestones");assert(R.summary(c).goal==49)
-- Scarce low-priced listings must never be counted once per step.
s.rank=38;c.skillRoute.goals.Leatherworking=48
quote(10,6,4)
out=R.summary(c)
assert(not out.cost and out.unpriced==1 and not out.partial and get(3,"M10").kind=="Low supply")
assert(get(4,"Shopping subtotal").value=="Unknown")
quote(10,100,4)
assert(R.summary(c).cost==56)
clock=clock+300
assert(not R.summary(c).cost and get(3,"M10").kind=="Stale")
quote(10,100,4)
assert(R.summary(c).cost==56)
-- Explicit craft plans, even for the selected recipe, always reserve their inputs.
c.trade.plan.s2149=1
assert(R.summary(c).cost==68)
c.trade.plan.s2149=nil
c.trade.plan.unknown=1
assert(not R.summary(c).cost and get(3,"M10").kind=="Stock unknown")
c.trade.plan.unknown=nil
local bags=c.bags;c.bags=nil
assert(R.summary(c).through==48 and not R.summary(c).cost and get(3,"M10").note:find("? free",1,true))
c.bags=bags;c.bagAt=clock-7*86400
assert(not R.summary(c).cost)
c.bagAt=clock
assert(R.summary(c).cost==56)
-- Crossing both boundaries on one recipe produces three distinct segments.
book.rows={boot};c.trade.plan={};c.bags={mat(10,500)}
c.skillRoute.goals.Leatherworking=72
out=R.summary(c)
assert(out.through==70 and out.steps==3 and out.partial and not out.cost and out.stop=="All recipes gray")
assert(rows(2)[4].kind=="55 to 70")
s.max=60
out=R.summary(c)
assert(out.through==60 and out.goal==72 and out.stop=="At skill cap" and out.partial)
s.rank=60;assert(R.summary(c).attempts==0)
s.max=nil;assert(not R.summary(c).goal and not R.summary(c).cost)
s.max=75;s.rank=38
boot.partial=true;assert(R.summary(c).steps==0 and get(4,"Boots").kind=="Check inputs")
boot.partial=nil;boot.choices=true;assert(R.summary(c).steps==0)
boot.choices=nil;boot.key="s99999999";assert(R.summary(c).steps==0 and get(4,"Boots").kind=="Check band")
boot.key="s2149"
-- Missing quotes never outweigh a fully priced recipe. The route credits no outputs.
local later={name="Pouch",key="s2153",output=2303,madeMin=1,mats={mat(2302,1)}}
book.rows={boot,later}
c.skillRoute.goals.Leatherworking=75
out=R.summary(c)
assert(out.through==75 and not out.cost and out.missing==1 and get(3,"M2302").note:find("5 to find"))
assert(rows(2)[2].name=="Boots" and get(3,"M2302").kind=="Unseen")
assert(not alt.skillRoute and not next(c.trade.plan) and c.bags[1].count==500 and ns.Pack.item(c,10).qty==2)
-- The bar must never construct the route, price inputs or walk inventory.
-- Explicit selection, automatic fallback, a changed book and changed rank
-- must all agree with the full page.
local function readout(who)
    local full=R.summary(who)
    local read,price,kit=ns.Training.inputs,ns.MarketQuote,ns.Pack.list
    local function forbidden() error("heavy work on readout") end
    ns.Training.inputs=forbidden;ns.MarketQuote=forbidden;ns.Pack.list=forbidden
    local r=R.readout(who)
    ns.Training.inputs=read;ns.MarketQuote=price;ns.Pack.list=kit
    assert(r.name==full.name and r.rank==full.rank and r.goal==full.goal)
    for key in pairs(r) do assert(key=="name" or key=="rank" or key=="goal") end
    return r
end
assert(not readout({}).name and not readout(nil).rank)
assert(readout(c).goal==75 and readout(alt).goal==30)
s.rank=61;assert(readout(c).rank==61)
s.max=nil;assert(not readout(c).goal);s.max=75
local first={name="Alpha",rank=40,max=75}
local multi={skills={s,first},trade={book={Alpha={rows={}},Leatherworking=book}}}
assert(readout(multi).name==s.name)
local band=ns.Field.difficulty
ns.Field.difficulty=function() error("recipe scan repeated on tick") end
for i=1,100 do assert(R.readout(multi).name==s.name and R.readout(c).goal==75) end
ns.Field.difficulty=band
multi.trade.book.Alpha={rows={patch}}
assert(readout(multi).name=="Alpha")
first.rank=60;assert(readout(multi).name==s.name)
assert(not multi.skillRoute)
R.open(multi,"Alpha");assert(readout(multi).name=="Alpha" and readout(multi).goal==70)
""")
print("PASS - skill milestones, difficulty transitions, quote depth, protected stock, partials and cheap readouts")

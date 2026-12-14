"""Lua 5.1 checks for destination groups, exclusions, drill-down and character isolation."""
from pathlib import Path

from lupa.lua51 import LuaRuntime


src = Path(__file__).resolve().parents[1] / "ForeverAccountBook"
lua = LuaRuntime(unpack_returned_tuples=True)
lua.execute(r"""
ns={key="hero"}
clock=1700000000
time=function() return clock end
date=os.date
function ns.CurrentLanguage() return "enUS" end
function ns.Navigate(t,m,d,b) target={tab=t,mode=m,d=d,b=b} end
function ns.MarketOpen(c,id) market={owner=c,id=id} end
function CreateFrame() return {SetScript=function() end,RegisterEvent=function() end} end
""")
for name in ("LootData","BisData","Access","Goals","Gear","Catalog","Sources","Upgrades",
             "Planner","Journey","Insights","QuestData","Navigation","Guide","GuidePages",
             "Expeditions","Itinerary"):
    lua.execute((src/(name+".lua")).read_text(encoding="utf-8-sig"),"ForeverAccountBook",lua.globals().ns)
lua.execute(r"""
local T,I,Q=ns.Itinerary,ns.Insights,ns.Guide
local c={level=30,class="PRIEST",name="Hero",faction="Horde",zone="Dun Morogh",gear={},bags={},bank={},
    money=6000,reals=10,bookProfile="Shadow|Pre-raid",talents={tree=2,points={0,21,0}},completed={},active={},
    access={{name="Gnomeregan",kind="Shortcut",detail="Retrieve key",status="Bank record"}},
    lockouts={{name="Gnomeregan",reset=clock+300}}}
local alt={level=60,class="WARRIOR",name="Other",faction="Alliance",gear={},bags={},bank={}}
ForeverAccountBookDB={characters={hero=c,other=alt},schema=1,ui={}}
local function find(t,name)
    for _,r in ipairs(t) do if r.name==name or r.id==name or r.questKey==name then return r end end
end
local function click(r,key) assert(r and r.action);r.action(key or "LeftButton") end
local function list(m,who) return ns.ItineraryRows(who or c,62,m) end
local function page(m,who) return ns.ItineraryRows(who or c,63,m) end
assert(T.best({level=60,class="MAGE"})==nil)
assert(T.best({level=30,gear={}})==nil)
-- Production comparison engine, guide, catalog, atlas and expedition planner.
local best=assert(T.best(c))
assert(best.name and best.note and best.count>0)
for m=1,4 do
    local trips=list(m)
    assert(#trips>0)
    for _,r in ipairs(trips) do
        click(r)
        assert(target.tab==63 and target.mode==1)
        for detail=1,4 do
            local rows,info=page(detail)
            assert(#rows>0 and type(info)=="string",r.name)
            for _,v in ipairs(rows) do
                assert(v.name and v.note and v.kind and v.value,r.name)
                if v.action then assert(type(v.action)=="function") end
            end
        end
    end
end
click(find(list(3),"Gnomeregan"))
local scepter=assert(find(page(2),9457))
click(scepter);assert(target.tab==35 and I.detail.id==9457 and I.detail.gain>0)
click(scepter,"RightButton");assert(ns.Journey.tracked(c,9457))
assert(find(page(3),"Shortcut") and find(page(3),"Recorded lockout"))
click(find(page(4),"Instance approach"));assert(target.tab==55 and target.mode==2)
click(find(page(4),"Dark Iron Ambassador"));assert(target.tab==16 and target.b.name=="Dark Iron Ambassador")
assert(find(list(3,alt),"Hyjal Summit"))
T.open(alt,best);assert(target.tab==62 and target.mode==1)
assert(page(1)[1].name=="Gnomeregan" and not alt.goals)
print("PASS - actual gear finder, quest index, atlas, current talent profile, source pages, drill-down and alts")

-- Control every comparison to exercise conflicts independently of patch data.
local calls=0
local fixture={}
I.candidates=function(who,slot,source)
    calls=calls+1
    return fixture
end
local function reset()
    fixture={};I.invalidate()
end
local function rec(n,slot,gain,source,where,qid)
    local r={id=800000+n,slot=slot,name="Gear "..n,source=source or "Quest",note=where or "Example",
        gain=gain,score=gain+5,oldScore=5,level=29,questID=qid,verdict="Upgrade"}
    fixture[#fixture+1]=r
    return r
end
for id=700001,700012 do
    ns.QuestIndex[id]={id=id,name="Quest "..id,zone="Example Vale",min=20,level=30,observed=true}
end
local qs=ns.QuestIndex
qs[700006].faction="Alliance";qs[700007].min=31;qs[700008].class="MAGE"
qs[700009].max=29;qs[700010].prev=700011;qs[700011].zone="Earlier"
reset()
c.completed={700005}
local first=rec(1,16,25,nil,nil,700001);first.twoHand=true
rec(2,17,24,nil,nil,700002) -- displaces the other hand
rec(3,1,23,nil,nil,700001) -- same reward choice
rec(4,12,16,nil,nil,700003)
rec(5,12,14,nil,nil,700004) -- same ring slot
rec(6,9,5,nil,nil,700010)
for n=5,9 do rec(100+n,3,1000,nil,nil,700000+n) end
rec(20,7,99,nil,nil,700003).verdict="Compare"
rec(21,8,3,nil,nil,700003).level=31
rec(22,1,0,nil,nil,700003)
rec(23,2,-5,nil,nil,700003)
rec(24,3,95,nil,nil,700003).oldScore=nil
rec(25,9,95,"World","World drop / Auction House")
local t=T.best(c)
assert(t.count==3 and t.gain==25 and #t.all==6 and #list(1)==1)
assert(T.best(c)==t and calls==1 and not first.alt and not first.priority)
T.open(c,t)
local rows=page(2)
assert(rows[1].id==800001 and rows[2].id==800004 and rows[3].id==800006)
assert(find(rows,800002).note:find("Shared slot") and find(rows,800003).note:find("Quest choice"))
assert(find(rows,800005).note:find("Shared slot"))
local prior=find(page(4),700011)
click(prior);assert(Q.selected[c]==700011)
click(prior,"RightButton");assert(c.routeQuests[1]==700011)
click(prior,"RightButton");assert(#c.routeQuests==0)
local earlier=find(page(3),"Earlier  •  Quest 700011")
click(earlier,"RightButton");assert(Q.selected[c]==700010 and target.mode==2)
clock=clock+16;assert(T.best(c)~=t and calls==2)
I.set(c,"slot",12)
click(list(1)[1])
assert(T.best(c).count==1 and T.best(c).gain==16)
I.set(c,"filter","Tracked")
assert(not T.best(c))
I.track(c,fixture[4]);assert(T.best(c).count==1)
I.track(c,fixture[4]);assert(not T.best(c))
click(list(1)[1]);c.finder=nil
assert(T.best(c).count==3)
-- An active reward leads even where a less accessible one has more points.
c.active={{id=700003,title="Active reward",done=true}}
assert(T.best(c).gain==16 and T.best(c).tier==5)
c.active={}
reset()
rec(60,1,30,"Auction","AH").price=4500
rec(61,2,25,"Auction","AH").price=3000
rec(62,9,95,"Auction","AH").price=7000
rec(63,1,60,"Auction","AH")
rec(60,1,30,"Vendor","Merchant").price=5000
local marketTrip=T.best(c)
assert(marketTrip.count==1 and #marketTrip.all==2 and marketTrip.gain==30)
T.open(c,marketTrip)
assert(find(page(2),800061).note:find("Shared budget"))
click(page(4)[1]);assert(market.id==800060 and market.owner==c)
click(find(page(1),"Also at  •  Merchant"));assert(page(1)[1].name=="Merchant")
c.money=2000
assert(not T.best(c) and page(1)[1].name=="Choose an upgrade trip")
reset()
c.bags={{id=800081,count=1}}
rec(81,3,15,"Owned","Bags")
assert(T.best(c).name=="Your bags")
rec(82,9,50,"Owned","Bank")
c.bank={{id=800082,count=1}}
assert(T.best(c).name=="Your bags")
c.bags={}
assert(T.best(c).name=="Personal bank")
reset()
local main=rec(91,16,20,"Craft","Tailoring 140")
rec(92,17,10,"Craft","Tailoring 155")
assert(T.best(c).count==1)
main.twoHand=false;I.invalidate()
assert(T.best(c).count==2 and T.best(c).name=="Tailoring")
local lookup=ns.CatalogByID
ns.CatalogByID=function(id)
    if id==800093 or id==800094 then return {source="Vendor",cost=6} end
    if id==800095 then return {source="Vendor",cost=12} end
    return lookup(id)
end
reset()
rec(93,1,25,"Vendor","Reals vendor")
rec(94,2,10,"Vendor","Reals vendor")
rec(95,3,90,"Vendor","Reals vendor")
local v=T.best(c)
assert(v.count==1 and v.gain==25 and #v.all==2)
c.reals=30
assert(T.best(c).count==3 and T.best(c).gain==90)
ns.CatalogByID=lookup
assert(not alt.goals and not alt.routeQuests)
print("PASS - gain eligibility, quests, paired and shared slots, two hands, budgets, alternatives, filters, cache refresh and tracking")
""")

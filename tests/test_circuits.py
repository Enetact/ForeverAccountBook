"""Synthetic quest circuits plus the real Lua 5.1 guide, compass and gear index."""
from pathlib import Path

from lupa.lua51 import LuaRuntime

src = Path(__file__).resolve().parents[1] / "ForeverAccountBook"
lua = LuaRuntime(unpack_returned_tuples=True)
lua.execute("""
function CreateFrame() return {RegisterEvent=function() end,SetScript=function() end} end
function GetServerTime() return 1000 end
ns={key="main",CurrentLanguage=function() return "enUS" end}
ns.Navigate=function(t,m) tab=t;mode=m end
""")
for file in ("Gear","Goals","LootData","BisData","Rewards","QuestData","Catalog","Access",
             "Sources","Upgrades","Planner","Journey","Insights","Navigation","Guide","Circuits"):
    lua.execute((src / f"{file}.lua").read_text(encoding="utf8"), "ForeverAccountBook", lua.globals().ns)
lua.execute("""
local C,Q,N,P=ns.Circuits,ns.Guide,ns.Nav,ns.Planner
local c={class="PRIEST",name="Player",level=25,raceToken="Human",faction="Alliance",completed={},active={}}
local alt={class="PRIEST",name="Other",level=25,raceToken="Human",faction="Alliance",completed={}}
ForeverAccountBookDB={characters={main=c,other=alt}}
local hereX,shift,combat,ready=10,false,false,{}
function IsShiftKeyDown() return shift end
function InCombatLockdown() return combat end
C_Map={
    GetBestMapForUnit=function() return 1429 end,
    GetPlayerMapPosition=function() return {x=hereX/100,y=.1} end,
    GetMapWorldSize=function() return 1000,1000 end,
    GetMapInfo=function(m) return {name="Map "..m} end
}
C_QuestLog={IsComplete=function(k) return ready[k] end}
N.refresh=function() end
assert(C.summary(nil).stops==0 and #C.rows(nil,2)==0)
assert(C.summary({}).stops==0)
assert(C.summary(c).stops==0)
local real
for _,k in ipairs(ns.QuestIDs) do
    local q=ns.QuestIndex[k]
    if q.name=="Kobold Camp Cleanup" and q.objectives and q.objectives[1] and q.objectives[1].map==1429 then real=k;break end
end
assert(real)
c.active={{id=real,title="Kobold Camp Cleanup",done=false}}
local test=C.points(c)[1]
assert(test and test.questKey==real and test.map==1429)
local lead={class="PRIEST",name="New",level=5,raceToken="Human",faction="Alliance",
    zone="Elwynn Forest",active={},completed={},circuitOptions={leads=true}}
ForeverAccountBookDB.characters.main=lead
local sample=C.summary(lead)
assert(sample.quests>0 and sample.quests<=12 and sample.map==1429 and not lead.routeQuests)
ForeverAccountBookDB.characters.main=c
local function point(x,y,map)
    return {map=map or 1429,x=x,y=y or 10,source="Test"}
end
local function add(k,x)
    local q={id=k,name="Quest "..k,zone="Local",observed=true,level=20,min=5}
    if x then q.start=point(x) end
    ns.QuestIndex[k]=q
    return q
end
local a,b,d=add(800001),add(800002),add(800003,23)
a.finish=point(30);a.objectives={point(17)}
b.objectives={point(12),point(31)};b.finish=point(91)
local chain=add(800004,78);chain.prev=d.id
local far=add(800005);far.start=point(33,44,1436)
local missing=add(800006)
local branch=add(800007,4);branch.parents={d.id,far.id}
local tooHigh=add(800008,5);tooHigh.min=40
local rep=add(800009,54);rep.repReq="Standing"
local legacy=add(800010,82);legacy.start.legacy=true
local wrong=add(800011,34);wrong.faction="Horde"
local done=add(800012,50)
local malformed=add(800013,23);malformed.start.y=0/0
local active=add(800014);active.finish=point(62)
local stale=add(800015,45);stale.observed=false
local withItem=add(800016,7)
local give=add(800017,23)
local e=add(800018,70);e.prev=e.id
local star=add(800019,87)
-- Greedy from x=10 would visit 9, 12, 3 for 130 yards. The open-path reversal saves 20.
local detour={name="Detour",class="PRIEST",level=25,completed={},circuitOptions={radius=0},
    routeQuests={add(802001,9).id,add(802002,12).id,add(802003,3).id}}
ForeverAccountBookDB.characters.main=detour
assert(C.summary(detour).distance==110 and C.points(detour)[1].x==12)
ForeverAccountBookDB.characters.main=c
local reward={questID=chain.id,id=111,name="A reward",verdict="Upgrade",gain=9}
local gear={reward}
ns.Insights.candidates=function() return gear end
ns.CatalogByID=function(id) if id==999 then return {questID=withItem.id} end end
c.active={{id=a.id,title="Return to town",done=false},{id=b.id,done=false,objectives={"[+] Done","[-] Pending"}},{id=active.id,done=false}}
ready[a.id]=true
c.completed={done.id}
c.goals={{kind="quest",id=chain.id},{kind="quest",id=give.id},{kind="item",id=999,qty=1}}
c.routeQuests={a.id,d.id,far.id,missing.id,branch.id,tooHigh.id,rep.id,legacy.id,wrong.id,done.id,malformed.id,stale.id,e.id}
c.questStars={star.id}
local summary=C.summary(c)
assert(summary.map==1429 and summary.stops==4 and summary.quests==6 and summary.turnins==1)
assert(summary.best=="Return to town" and summary.distance and summary.deferred==11)
local path,origin=C.points(c)
assert(origin.x==10 and path[1].x==30 and path[1].distance==200 and path[1].quests==2)
assert(path[1].turnins==1 and path[1].members[2].q==b)
assert(not c.active[1].done and c.guideWatch==nil)
assert(#C.rows(c,1)==6 and #C.rows(c,2)==4 and #C.rows(c,3)==11 and #C.rows(c,4)==8)
local chart=C.rows(c,2)[1]
assert(chart.loc.quests==2 and chart.origin.x==10 and chart.extra:find("#800002"))
for i,r in ipairs(C.rows(c,2)) do
    assert(r.loc.number==i and r.origin and r.origin.map==r.loc.map)
    assert(r.questKey==r.loc.questKey and r.extra and type(r.action)=="function")
end
local function entry(rows,key)
    for _,r in ipairs(rows) do if r.questKey==key then return r end end
end
local waiting=C.rows(c,3)
assert(entry(waiting,branch.id).kind=="Check branches")
assert(entry(waiting,rep.id).kind=="Check rep")
assert(entry(waiting,wrong.id).kind=="Other character")
assert(entry(waiting,active.id).kind=="Check objectives")
assert(entry(waiting,e.id).kind=="Check chain")
assert(not entry(waiting,done.id))
assert(entry(C.rows(c,1),d.id).extra:find("Earlier step for"))
C.rows(c,4)[2].action()
assert(C.points(c)[1].questKey==d.id and C.points(c)[1].gain==9)
C.rows(c,4)[2].action()
assert(C.points(c)[1].questKey==withItem.id)
c.gear={{id=999,slot=1}}
assert(not entry(C.rows(c,1),withItem.id))
c.gear=nil
C.rows(c,4)[6].action()
assert(entry(C.rows(c,1),legacy.id))
C.rows(c,4)[6].action()
entry(waiting,far.id).action("LeftButton")
assert(tab==87 and mode==2)
assert(C.summary(c).map==1436 and C.summary(c).preview and not C.summary(c).distance)
C.open(c);assert(C.summary(c).map==1429)
shift=true;entry(C.rows(c,1),star.id).action("LeftButton");shift=false
assert(C.points(c)[1].questKey==star.id)
C.open(c)
path[1].action("RightButton");assert(tab==40 and Q.selected[c]==a.id)
path[1].action("LeftButton");assert(c.guideWatch==a.id and c.fabPoint.x==30)
ready[a.id]=false
local old=c.fabPoint
path[1].action("LeftButton")
assert(c.fabPoint==old and P.message:find("Quest changed"))
assert(entry(C.rows(c,1),a.id).loc.x==17)
C_QuestLog.GetNextWaypoint=function(key) if key==a.id then return 1429,.54,.4 end end
assert(entry(C.rows(c,1),a.id).loc.x==54)
C_QuestLog.GetNextWaypoint=nil
combat=true;C.points(c)[1].action("LeftButton");assert(c.fabPoint==old);combat=false
alt.active={{id=a.id,done=true}};ready[a.id]=false
assert(C.summary(alt).preview and not C.summary(alt).distance and C.summary(alt).turnins==1)
C.points(alt)[1].action("LeftButton")
assert(Q.selected[alt]==a.id and not alt.fabPoint and c.fabPoint==old)
alt.routeQuests={};alt.active={}
for i=1,14 do alt.routeQuests[i]=add(810000+i,3+i*5).id end
local later=C.rows(alt,3)
assert(#later==2 and later[1].kind=="Stop limit")
later[1].action();assert(C.points(alt)[1].questKey==later[1].questKey)
assert(not c.circuitOptions.leads and not alt.circuitOptions)
local n=#c.routeQuests
C.rows(c,4)[7].action();assert(#c.routeQuests>n and c.routeQuests[1]==a.id)
n=#c.routeQuests;C.rows(c,4)[7].action();assert(#c.routeQuests==n)
for i=n+1,60 do c.routeQuests[i]=820000+i end
c.questStars={add(811111,80).id}
C.rows(c,4)[7].action();assert(#c.routeQuests==60 and P.message:find("Nothing added"))
C_Map.GetMapWorldSize=nil
local unscaled=C.summary(c)
assert(not unscaled.distance and unscaled.stops==6)
local unknown=C.points(c)
for _,v in ipairs(unknown) do assert(v.distance==nil) end
C_Map=nil
assert(C.summary(c).preview and #C.rows(c,2)>0)
""")
print("Quest circuit checks passed for routing, quest gates, clustering, gear, live state, queues and alts.")

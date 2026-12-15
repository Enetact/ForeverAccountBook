"""Time budgets, edits and manual map actions against the real Lua 5.1 guide and Hub."""
from pathlib import Path

from lupa.lua51 import LuaRuntime

src = Path(__file__).resolve().parents[1] / "ForeverAccountBook"
lua = LuaRuntime(unpack_returned_tuples=True)
lua.execute("""
function CreateFrame() return {RegisterEvent=function() end,SetScript=function() end} end
function GetServerTime() return 5000 end
ns={key="main",CurrentLanguage=function() return "enUS" end}
function ns.Navigate(t,m) tab=t;mode=m end
""")
for name in ("Gear","Goals","LootData","BisData","Rewards","QuestData","Catalog","Access",
             "Sources","Upgrades","Planner","Journey","Insights","Navigation","Guide","Circuits",
             "Farming","GatherData","GatherRoutes","Fieldwork","SessionPlan","Hub"):
    lua.execute((src / f"{name}.lua").read_text(encoding="utf8"), "ForeverAccountBook", lua.globals().ns)
lua.execute("""
local S,H,N,Q=ns.SessionPlan,ns.Hub,ns.Nav,ns.Guide
local combat,indoor,shift,ready=false,false,false,{}
function IsShiftKeyDown() return shift end
function InCombatLockdown() return combat end
function IsInInstance() return indoor,indoor and "party" or "none" end
C_Map={
    GetBestMapForUnit=function() return 1429 end,
    GetPlayerMapPosition=function() return {x=.1,y=.1} end,
    GetMapWorldSize=function() return 1000,1000 end,
    GetMapInfo=function(m) return {name="Map "..m} end
}
local seenMap,fromMap
ns.QuestMap={showQuest=function(c,id) seenMap=id end,showPoint=function(c,p) fromMap=p end}
ns.MapPins={outdoors=function() return not combat and not indoor end}
C_QuestLog={IsComplete=function(id) return ready[id] end}
N.refresh=function() end
local c={class="PRIEST",name="Main",level=5,raceToken="Human",faction="Alliance",zone="Elwynn Forest",completed={},active={}}
ForeverAccountBookDB={characters={main=c}}
assert(S.summary(nil).count==0 and S.summary({}).count==0 and #S.rows(nil,1)==0)
local localPlan=S.snapshot(c)
assert(localPlan.count>0 and localPlan.count<=12 and localPlan.used<=60)
assert(not c.sessionPlan and not c.routeQuests and not c.fabPoint)
for _,v in ipairs(localPlan.steps) do assert(v.p.map==1429 and not v.p.legacy and v.q.observed) end
local function point(x,m) return {map=m or 1429,x=x,y=10,source="Test"} end
local function add(id,x)
    local q={id=id,name="Quest "..id,zone="Local",observed=true,level=20,min=5,
        start=point(x),objectives={point(x+1)},finish=point(x+2),kind="normal"}
    ns.QuestIndex[id]=q
    return q
end
local turn,log,pre,goal=add(801001,20),add(801002,13),add(801003,12),add(801004,30)
local gold,rep,group,far=add(801005,22),add(801006,14),add(801007,40),add(801008,43)
local high,other,legacy,missing,done=add(801009,22),add(801010,29),add(801011,35),add(801012,41),add(801013,50)
local access=add(801014,15)
goal.prev=pre.id;log.objectives[2]=point(16)
turn.xp=100;turn.level=6;log.xp=8000
gold.money=60000;rep.reputation="Stormwind +100, Orgrimmar -100";group.kind="dungeon"
far.start.map=1436;high.min=35;other.faction="Horde";legacy.start.legacy=true;missing.start=nil
local route={goal.id,pre.id,gold.id,rep.id,group.id,far.id,high.id,other.id,legacy.id,missing.id,done.id}
c.level=20;c.completed={done.id};c.sessionPlan={leads=false}
c.routeQuests=route;c.active={{id=turn.id,title="Return",done=true},{id=log.id,title="Gather",done=false,objectives={"[+] done","[-] next"}}}
local hat={id=21234,slot=1,questID=goal.id,name="Test Hat",gain=18.5,verdict="Upgrade"}
ns.Insights.candidates=function() return {hat} end
ns.Renown={selected=function() return 72,"Stormwind" end}
ns.Chains=function() return {{name="Test access",steps={{access.id,"Quest"}},item=997774}} end
local function find(s,id)
    for _,v in ipairs(s.steps) do if v.q and v.q.id==id then return v end end
end
local function row(list,label)
    for _,v in ipairs(list) do if v.name==label then return v end end
    error("Missing "..label)
end
local s=S.snapshot(c)
assert(s.count==6 and s.steps[1].q==turn and s.used<=s.minutes)
assert(find(s,log.id).work==10 and find(s,pre.id).future==goal and not find(s,goal.id))
assert(find(s,far.id).route=="Map change reserve")
for _,q in ipairs({high,other,legacy,missing,done,group}) do assert(not find(s,q.id)) end
local tiles,entries,more={}
local draw=H.toolbar(c,117,1,function(i,k,text,note,ico,fn) tiles[i]=fn end,
    function(label,fn) more=fn end,function(title,items) entries=items end,
    function(label,fn) return {name=label,action=fn} end)
assert(draw.tab==117 and draw.owner==c and #tiles==4 and #H.rows(c,117,1,nil,draw)==s.count)
assert(more==nil and ns.Planner.groups[117][3]=="Options")
local function shortcut(m,expected)
    local callback
    H.toolbar(c,117,m,function() end,function(name,fn) assert(name==expected);callback=fn end,
        function(_,items) entries=items end,function(label,fn) return {name=label,action=fn} end)
    assert(callback);callback()
end
tiles[1]()
for k,q in pairs({Gear=pre,Leveling=log,Completion=turn,Gold=gold,Reputation=rep,Dungeons=group,Attunements=access}) do
    row(entries,k).action()
    s=S.snapshot(c)
    assert(s.steps[1].q==q,k)
    if k=="Reputation" then assert(s.steps[1].why:find("loss")) end
end
tiles[2]();row(entries,"15 minutes").action()
assert(S.snapshot(c).minutes==15 and S.snapshot(c).used<=15)
c.sessionPlan.minutes=60;c.sessionPlan.goal="Gear"
s=S.snapshot(c)
local rows=S.rows(c,1,s)
rows[1].action();assert(tab==117 and mode==2)
local inspect=S.rows(c,2)
row(inspect,"Later • Test Hat").action();assert(ns.Insights.detail==hat and tab==35)
row(inspect,"Rewards and choices").action();assert(tab==40 and mode==3 and Q.selected[c]==pre.id)
shortcut(2,"Edit")
row(entries,"Move later").action();assert(S.snapshot(c).steps[2].q==pre)
shortcut(1,"Undo");assert(S.snapshot(c).steps[1].q==pre)
shift=true;rows[2].action();shift=false
assert(S.snapshot(c).steps[1].q==turn)
rows[2].action("RightButton");s=S.snapshot(c)
assert(not find(s,turn.id) and s.excluded==1)
row(S.rows(c,4),"Return").action();assert(find(S.snapshot(c),turn.id))
S.undo(c);assert(not find(S.snapshot(c),turn.id));S.undo(c)
row(S.rows(c,3),"Reset order and exclusions").action()
assert(S.snapshot(c).steps[1].q==pre and c.routeQuests==route and #route==11 and route[1]==goal.id)
assert(not seenMap and not c.guideWatch and not c.fabPoint)
row(inspect,"World Map").action();assert(seenMap==pre.id and not c.fabPoint)
local follow=row(inspect,"Follow this stop").action
combat=true;follow();combat=false;indoor=true;follow();indoor=false
assert(not c.fabPoint)
pre.start.x=81;follow();assert(not c.fabPoint);pre.start.x=12
follow();assert(c.fabPoint.x==12 and c.guideWatch==pre.id)
ready[turn.id]=false
assert(find(S.snapshot(c),turn.id).stage=="Objective" and c.active[1].done)
row(S.rows(c,3),"Current map only").action()
assert(not find(S.snapshot(c),far.id))
row(S.rows(c,3),"Gathering detours").action()
c.sessionPlan.goal="Gold"
for _,v in ipairs(S.snapshot(c).steps) do assert(v.q) end
c.skills={{line=186,name="Mining",rank=1,max=75}}
local patrols=0
for i,v in ipairs(S.snapshot(c).steps) do
    if not v.q then
        assert(v.why=="Mining" and v.patrol and v.p.map==1429)
        patrols=patrols+1
        S.rows(c,1)[i].action()
        row(S.rows(c,2),"World Map").action()
        assert(fromMap.map==1429)
        row(S.rows(c,2),"Gathering patrol").action()
        assert(tab==118 and mode==3 and c.gatherRoute==v.patrol and c.gatherSkill=="Mining")
    end
end
assert(patrols==2)
c.bagFree=4;c.keySlots=4;c.keysUsed=0;c.durability=.2;c.repair=1000
local paused=S.snapshot(c)
assert(paused.gatherPaused and paused.repair and paused.free==0 and c.sessionPlan.gather)
for _,v in ipairs(paused.steps) do assert(v.q) end
local settings=S.rows(c,3)
row(settings,"Bag space").action();assert(tab==100)
local supplies=row(settings,"Repairs and supplies")
assert(supplies.value=="20%" and supplies.extra:find("quote"))
supplies.action();assert(tab==114)
c.bagFree=5
assert(not S.snapshot(c).gatherPaused)
local calls=0
function issecretvalue(v) return v=="hidden" end
function GetBindLocation() calls=calls+1;return "Goldshire" end
C_TaxiMap={GetTaxiNodesForMap=function(map)
    calls=calls+1;assert(map==1429)
    return {{name="Locked",isUndiscovered=true},{name="Missing"},{name="hidden",isUndiscovered=false},
        {name="Unknown",isUndiscovered="hidden"},{name="Stormwind",isUndiscovered=false}}
end}
assert(ns.Field.mark(c,"flight My note",point(19)))
assert(ns.Field.mark(c,"flight Other",point(10,1444)))
table.insert(c.fieldSpots,1,{kind="Flight",map=1429,x=0,y=0,label="Invalid"})
local before=S.snapshot(c)
assert(calls==0)
local notes=S.rows(c,2,before)
assert(calls==2 and row(notes,"Known flight point • Stormwind"))
row(notes,"My flight note").action()
assert(fromMap.x==19 and fromMap.label:find("My note"))
row(notes,"Hearth • Goldshire").action();assert(tab==3)
assert(not c.sessionPlan.bind and not c.sessionPlan.flight and S.snapshot(c).used==before.used)
combat=true;S.rows(c,2,before);combat=false
indoor=true;S.rows(c,2,before);indoor=false
assert(calls==2)
GetBindLocation=function() return "hidden" end
C_TaxiMap.GetTaxiNodesForMap=function() error("unavailable") end
for _,v in ipairs(S.rows(c,2,before)) do assert(not v.name:find("Hearth") and not v.name:find("Known flight")) end
ForeverAccountBookDB.characters.main={}
local alt=S.rows(c,2,before)
for _,v in ipairs(alt) do assert(not v.name:find("flight") and not v.name:find("Hearth")) end
s=S.snapshot(c)
assert(not s.origin and s.count==0)
c.sessionPlan.localOnly=false;s=S.snapshot(c)
assert(s.count>0 and not s.origin and s.steps[1].route=="Unknown origin")
assert(c.guideWatch==pre.id and c.fabPoint.x==12 and c.routeQuests==route)
""")
print("Quest session planning, gear, goals, edits, map and Hub tests passed.")

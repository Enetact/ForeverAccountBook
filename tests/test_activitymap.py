"""Dashboard-only activity layers, saved-character safety and quest links under Lua 5.1."""
from pathlib import Path
from lupa.lua51 import LuaRuntime

src=Path(__file__).resolve().parents[1]/"ForeverAccountBook"
lua=LuaRuntime(unpack_returned_tuples=True)
lua.execute(r"""
function CreateFrame() return {RegisterEvent=function() end,SetScript=function() end} end
function GetServerTime() return 12345 end
ns={key="main",CurrentLanguage=function() return "enUS" end,QuestIndex={},QuestIDs={}}
ns.Navigate=function(t,m) tab=t;mode=m end
ns.Changed=function() end
local function point(x,y) return {map=1429,x=x,y=y} end
local function quest(id,name,fields)
    local q={id=id,name=name,level=10,min=5,observed=true,zone="Elwynn Forest",kind="normal"}
    for k,v in pairs(fields) do q[k]=v end
    ns.QuestIndex[id]=q
    table.insert(ns.QuestIDs,id)
end
quest(991001,"Return to the abbey",{finish=point(88,82)})
quest(991002,"Find the marker",{objectives={point(20,30)}})
quest(991003,"Meet the scout",{start=point(37,42)})
quest(991004,"Scout's reward",{parents={991003},start=point(76,77)})
quest(991005,"An unmapped quest",{})
quest(991006,"Rooted in place",{objectives={point(0,0)}})
function ns.UpgradeRows(c,mode,slot,source)
    if c.gear and source=="Quest" then
        return {{id=500001,name="Forest staff",questID=991002,verdict="Upgrade",gain=3.5},
                {id=500002,name="Scout's cloak",questID=991004,verdict="Upgrade",gain=6.1},
                {id=500003,name="Weak armor",questID=991001,verdict="Downgrade",gain=-1}}
    end
    return {}
end
""")
for name in ("Gear","Goals","LootData","MapData","BisData","Access","Planner","Journey","Insights","Navigation",
             "Guide","Circuits","Expeditions","DungeonPrep","QuestPaths","Farming","Trails","MapPins","ActivityMap"):
    lua.execute((src/(name+".lua")).read_text(encoding="utf8"),"ForeverAccountBook",lua.globals().ns)
lua.execute(r"""
local A,M,N,T,P=ns.ActivityMap,ns.MapPins,ns.Nav,ns.Trails,ns.Planner
local function location(x,y,name,map) return {map=map or 1429,x=x,y=y,label=name} end
local c={class="PRIEST",name="Player",level=10,raceToken="Human",faction="Alliance",completed={},gear={},
    active={{id=991001,title="Ready to return",done=true},{id=991002,title="Live objective"},
        {id=991005,title="No position"},{id=991006,title="Invalid origin"}},
    places={location(10.5,20,"Home [test]"),location(19,23,"Travel",1436),location(0,0,"Zero")},
    fabPoint=location(44,35,"Manual"),fieldSpots={location(22,23,"My copper")},routeQuests={991002}}
local alt={class="MAGE",name="Other",level=12,raceToken="Troll",faction="Horde",completed={},active={},
    places={location(24,26,"Other's home")},fabPoint=location(81,22,"Saved alt")}
ForeverAccountBookDB={characters={main=c,other=alt},ui={}}
local secret={}
function issecretvalue(v) return v==secret end
local inside,combat,where,scale,shift=false,false,1429,true,false
function InCombatLockdown() return combat end
function IsInInstance() return inside,inside and "party" or "none" end
function IsShiftKeyDown() return shift end
C_Map={
    GetBestMapForUnit=function() return where end,
    GetPlayerMapPosition=function() return {x=.1,y=.2} end,
    GetMapWorldSize=function() if scale then return 1000,2000 end end,
    GetMapInfo=function(m) return {name="Map "..m} end
}
local function click(r,mouse) assert(r and r.action);r.action(mouse or "LeftButton") end
local function eq(a,b) assert(a==b,tostring(a).." versus "..tostring(b)) end
local function get(rows,k,v)
    for _,r in ipairs(rows) do if r[k]==v then return r end end
end
local function name(rows,s) return get(rows,"name",s) end
local function rows(m,query,s) return A.rows(c,m,query,s) end
local function summary() return A.summary(c) end
local opts={world=false,mini=false,places="Off",gather="Off",entrance="Off",compass="Off",
    circuit="Off",trail="Off",farm="Off",kind="Treasure"}
c.mapLayers=opts
assert(T.add(c,location(28,38,"Trail point")))
eq(M.summary(c).points,0)
local s=summary()
eq(s.owner,c);eq(s.map,1429);assert(s.available and s.here)
assert(s.count>5 and s.gains==2 and s.ready==1)
eq(s.counts.places,2);eq(s.counts.quest,2)
local map=rows(1,"",s)
eq(#map,s.count);eq(map.here.map,1429);eq(map.mapID,1429)
eq(map[1].name,"Ready to return")
for _,k in ipairs({"quest","reward","gather","compass","places","farm","trail"}) do
    local r=get(map,"key",k)
    assert(r and r.loc.map==1429 and r.icon and r.tint and r.value and r.action,k)
end
assert(not name(map,"No position") and not name(map,"Zero") and not name(map,"Invalid origin"))
eq(name(map,"Home [test]").distance,5)
eq(#rows(2," [TEST] ",s),1)
eq(#rows(1,"[%."),0)
assert(name(rows(2,"Forest staff",s),"Live objective"))
local lead=name(map,"Scout's reward")
eq(lead.loc.x,37);eq(lead.loc.y,42)
assert(lead.extra:find("Meet the scout",1,true) and lead.extra:find("+6.1 pts",1,true))
click(lead,"RightButton");eq(tab,105);eq(c.pathQuest,991004)
click(lead);eq(c.guideWatch,991004);eq(c.fabPoint.x,37)
click(name(map,"Live objective"));eq(c.guideWatch,991002);eq(c.fabPoint.x,20)
assert(M.summary(c).points==0 and c.mapLayers==opts and not opts.world and not opts.mini)
c.activityNear=true;eq(rows(1)[1].name,"Home [test]")
local realVector=N.vector
N.vector=function(origin,dest)
    if dest.label=="Home [test]" then return 0,0,false end
    return realVector(origin,dest)
end
local mixed=rows(1)
eq(mixed[#mixed].name,"Home [test]")
N.vector=realVector
scale=false;assert(not rows(1)[1].distance)
scale=true;c.activityNear=nil
-- Layer toggles and single-layer views stay independent of map native settings.
eq(#rows(4),#A.layers)
click(name(rows(4),"Saved places"));assert(c.activityMuted.places)
assert(not get(rows(1),"key","places"))
A.filter(c,"places");eq(tab,112);eq(mode,1)
assert(not c.activityMuted.places);eq(#rows(1),1)
eq(#rows(3),2)
click(get(rows(3),"kind","#1436"))
eq(summary().map,1436);eq(rows(1)[1].name,"Travel");assert(not rows(1)[1].distance)
A.here(c);eq(summary().map,1429)
A.filter(c,"reward");eq(#rows(1),2)
for _,v in ipairs(rows(1)) do eq(v.key,"reward") end
A.filter(c,nil)
click(name(rows(4),"Quest log"))
assert(not get(rows(1),"key","quest"))
eq(name(rows(1),"Live objective").key,"reward")
click(name(rows(4),"Gear rewards"))
assert(not get(rows(1),"key","reward") and get(rows(1),"key","circuit"))
click(name(rows(4),"Quest log"));click(name(rows(4),"Gear rewards"))
A.filter(c,"circuit")
assert(get(rows(1),"key","circuit"))
A.filter(c,"farm")
local low=summary()
assert(low.count>0)
for _,r in ipairs(rows(1)) do eq(r.key,"farm") end
click(rows(1)[1],"RightButton");eq(tab,42)
A.filter(c,"entrance")
eq(#rows(3),0)
c.activityAll=true
assert(#rows(3)>0)
click(rows(3)[1]);local entrance=rows(1)[1]
eq(entrance.key,"entrance")
click(entrance,"RightButton");eq(tab,108)
A.filter(c,"farm");A.here(c)
assert(summary().counts.farm>low.counts.farm)
assert(not get(rows(3),"kind","#1411")) -- Horde-only Durotar landmarks
c.activityAll=nil;A.filter(c,nil)
eq(M.summary(c).points,0)
-- The selected character owns edits, while only Current can set directions.
local earlier=c.fabPoint
local other=A.summary(alt)
assert(not other.here)
local off=A.rows(alt,1,"",s)
assert(name(off,"Other's home") and not name(off,"Home [test]"))
local altPoint=alt.fabPoint
click(name(off,"Other's home"));eq(alt.fabPoint,altPoint);eq(c.fabPoint,earlier)
assert(P.message:find("Current"))
click(name(off,"Other's home"),"RightButton");eq(tab,41)
local places=get(rows(1),"key","places")
shift=true;click(places);shift=false
eq(T.summary(c).count,2);eq(c.fabPoint,earlier)
local stale=get(rows(1),"key","trail")
assert(T.input(c,4,"A different trail"));assert(T.add(c,location(9,9,"New stop")))
click(stale);eq(c.fabPoint,earlier);assert(P.message:find("Trail changed"))
click(name(rows(1),"New stop"));assert(T.summary(c).active and not c.guideWatch)
earlier=c.fabPoint
for _,r in ipairs({{true,false},{false,true},{secret,false},{false,secret}}) do
    combat=r[1];inside=r[2]
    assert(not summary().available and not summary().here)
    click(places);eq(c.fabPoint,earlier)
    click(lead);eq(c.fabPoint,earlier)
    assert(not get(rows(1),"key","circuit"))
end
combat=false;inside=false;where=secret
assert(not summary().here)
where=1429
click(places);eq(c.fabPoint.label,"Home [test]")
assert(#ns.issues==0)
print("PASS - Activity map layers, previews, quest hints, scoped compass controls and stale trail protection")
""")

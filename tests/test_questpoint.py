"""Forever quest location fallbacks with Lua 5.1 and the addon's real guarded API reader."""
from pathlib import Path

from lupa.lua51 import LuaRuntime


src = Path(__file__).resolve().parent.parent / "ForeverAccountBook"
lua = LuaRuntime(unpack_returned_tuples=True)
lua.execute("ns={}")
for file in ("Gear.lua", "Navigation.lua"):
    lua.execute((src / file).read_text(encoding="utf8"), "ForeverAccountBook", lua.globals().ns)
lua.execute(r"""
local N=ns.Nav
local function step() return N.questPoint(391,"Find the scout") end
local function check(map,x,y)
    local p=step()
    assert(p and p.map==map and math.abs(p.x-x)<.0001 and math.abs(p.y-y)<.0001)
    assert(p.label=="Find the scout")
end
local function fail() error("unsupported") end
local secret={}
function issecretvalue(v) return v==secret end
assert(not N.questZone(391) and not step())
C_QuestLog="unsupported"; C_Map=42
assert(not step())
C_QuestLog={GetNextWaypoint=fail,GetNextWaypointForMap=fail,GetQuestsOnMap=fail}
GetQuestUiMapID=fail
assert(not step() and not N.questZone(391))

local calls={}
local function note(name) calls[#calls+1]=name end
local function checkCalls(expected)
    assert(table.concat(calls,",")==expected,table.concat(calls,","))
    calls={}
end
local zone=1437
function GetQuestUiMapID(id,ignoreWaypoints)
    note("zone")
    if id==391 and ignoreWaypoints then return zone end
end
C_Map={
    GetBestMapForUnit=function(unit) note("current"); if unit=="player" then return 1429 end end,
    GetPlayerMapPosition=function() note("unnecessary"); error("no player position") end,
    GetMapInfo=function(id) note("info"); return {mapID=id} end,
}
C_QuestLog={
    GetNextWaypoint=function(id) note("direct"); if id==391 then return 1441,.14,.99 end end,
    GetNextWaypointForMap=function(id,m)
        note("step"..m)
        if id==391 and m==1437 then return .4,.7 end
    end,
    GetQuestsOnMap=function(m) note("poi"..m); return {{questID=391,mapID=m,x=.15,y=.01}} end,
}
check(1441,14,99); checkCalls("direct")
assert(N.questZone(391)==1437); checkCalls("zone,info")
C_QuestLog.GetNextWaypoint=fail
check(1437,40,70); checkCalls("current,step1429,zone,info,step1437")
C_QuestLog.GetNextWaypointForMap=function(id,m)
    note("step"..m)
    if id==391 and m==1429 then return 0,1 end
end
check(1429,0,100); checkCalls("current,step1429")
C_QuestLog.GetNextWaypointForMap=function(_,m) note("step"..m); return 0,0 end
check(1437,15,1); checkCalls("current,step1429,zone,info,step1437,poi1437")
zone=1429
check(1429,15,1); checkCalls("current,step1429,zone,info,poi1429")
zone=1437
C_Map.GetBestMapForUnit=nil
check(1437,15,1); checkCalls("zone,info,step1437,poi1437")
C_Map.GetMapInfo=function() return {mapID=1453} end
assert(not N.questZone(391) and not step())
C_Map.GetMapInfo=fail
assert(not N.questZone(391))
C_Map.GetMapInfo=nil
for _,value in ipairs({-2,0,.2,"1437",false,math.huge,0/0,secret,100001}) do
    zone=value
    assert(not N.questZone(391))
end
zone=1437
assert(N.questZone(391)==1437)
GetQuestUiMapID=nil
C_Map.GetBestMapForUnit=function() return 1429 end
assert(not N.questZone(391)) -- never guess from player location

local rows={
    "bad",secret,false,
    {questID=392,mapID=1429,x=.1,y=.2},
    {questID=secret,mapID=1429,x=.1,y=.2},
    {questID=391,mapID=secret,x=.1,y=.2},
    {questID=391,mapID=1437,x=.1,y=.2},
    {questID=391,mapID=1429,x=.1,y=.2,childDepth=1},
    {questID=391,mapID=1429,x=.1,y=.2,childDepth=secret},
    {questID=391,mapID=1429,x=.1,y=.2,isQuestStart=true},
    {questID=391,mapID=1429,x=.1,y=.2,isQuestStart=secret},
    {questID=391,mapID=1429,x=.1,y=secret},
    {questID=391,mapID=1429,x=0,y=0},
}
C_QuestLog.GetQuestsOnMap=function() return rows end
assert(not step())
rows[#rows+1]={questID=391,mapID=1429,x=.35,y=.5,childDepth=0,isQuestStart=false}
check(1429,35,50)
C_QuestLog.GetQuestsOnMap=function() return secret end
for _,invalid in ipairs({
    {0,.1,.3},{1429,0,0},{1429,36,.1},{1429,-.1,.2},{1429,.3,1.1},
    {1429,0/0,.1},{1429,secret,.3},{1429,".1",.3},{1429,.1,false},
}) do
    C_QuestLog.GetNextWaypoint=function() return unpack(invalid) end
    assert(not step())
end

-- A failed or withheld restriction probe must block the lookup before any map calls.
local function unexpected() note("unexpected") end
C_QuestLog={GetNextWaypoint=unexpected,GetNextWaypointForMap=unexpected,GetQuestsOnMap=unexpected}
GetQuestUiMapID=unexpected
C_Map.GetBestMapForUnit=unexpected
calls={}
local function blocked()
    assert(not step() and not N.questZone(391))
    checkCalls("")
end
for _,state in ipairs({fail,function() return true end,function() return secret end}) do
    InCombatLockdown=state;blocked()
    InCombatLockdown=nil;IsInInstance=state;blocked();IsInInstance=nil
end
IsInInstance=function() return nil,"party" end;blocked()
IsInInstance=function() return nil,secret end;blocked()
IsInInstance=function() return nil,"none" end
for _,bad in ipairs({0,-1,1.5,0/0,math.huge,"391",{},secret,false}) do
    assert(not N.questPoint(bad) and not N.questZone(bad))
end
checkCalls("")
C_QuestLog.GetNextWaypoint=function() return 1437,.65,.76 end
check(1437,65,76)
""")
print("PASS - native quest steps, zone-only fallback, exact POI matching and restricted API guards")

"""Replay the final reward and a timed-out save through actual WoW event handlers."""
import ast
from pathlib import Path
from lupa.lua51 import LuaRuntime

base = Path(__file__).parent
src = base.parent / "ForeverAccountBook"
mock = next(x.value for x in ast.walk(ast.parse((base/"test_ui.py").read_text(encoding="utf8")))
            if isinstance(x, ast.Constant) and isinstance(x.value, str) and "function emit(event," in x.value)

for deferred in (False, True, "timer"):
    lua = LuaRuntime(unpack_returned_tuples=True)
    lua.globals().deferred = deferred
    lua.execute(mock + r"""
function m:Show() if not self.shown then self.shown=true;self:run("OnShow") end end
function InCombatLockdown() return combat or false end
function IsInInstance() return inside or false end
function IsInGroup() return false end
function IsInRaid() return false end
function GetNumGroupMembers() return 1 end
function UnitClass() return "Priest","PRIEST" end
function UnitRace() return "Troll","Troll" end
function UnitFactionGroup() return "Horde" end
function GetRealZoneText() return "Stonetalon Mountains" end
level=31
function UnitLevel() return level end
function GetServerTime() return now end
function IsControlKeyDown() return false end
now=1797183546
C_Map={GetBestMapForUnit=function() return 1442 end,
 GetMapInfo=function() return {name=GetRealZoneText()} end,
 GetPlayerMapPosition=function() return {x=.4721,y=.6111} end,GetMapWorldSize=function() return 6000,6000 end}
logID=1087;ready=true;completed={}
C_QuestLog.GetMaxNumQuestsCanAccept=function() return 30 end
C_QuestLog.GetNumQuestLogEntries=function() local n=logID and 1 or 0;return n,n end
C_QuestLog.GetInfo=function() return logID and {questID=logID,title=ns.QuestIndex[logID].name,level=30} end
C_QuestLog.IsComplete=function(id) return id==logID and ready end
C_QuestLog.GetAllCompletedQuestIDs=function() return completed end
C_QuestLog.GetQuestObjectives=function() return {{text="Incendrites 3/10",numFulfilled=3,numRequired=10,finished=false}} end
C_GossipInfo={GetAvailableQuests=function() return offers end}
""")
    for file in (src/"ForeverAccountBook.toc").read_text(encoding="utf8").splitlines():
        if file.endswith(".lua"):
            if file == "LevelRoute.lua":
                lua.execute("pulseIndex=#objects+1")
            lua.execute((src/file).read_text(encoding="utf8"), "ForeverAccountBook", lua.globals().ns)
    lua.execute(r"""
ForeverAccountBookDB={characters={},ui={},schema=1}
emit("ADDON_LOADED","ForeverAccountBook");emit("PLAYER_LOGIN");emit("PLAYER_ENTERING_WORLD")
local c,R,A=ns.Journey.player(),ns.LevelRoute,ns.Activity
local cmd=SlashCmdList.FOREVERACCOUNTBOOK
local pulse=objects[pulseIndex]
local pending,stamp={},0
if deferred then
    C_Timer={After=function(_,fn) pending[#pending+1]=fn end}
    if deferred=="timer" then debugprofilestop=nil
    else function debugprofilestop() stamp=stamp+3;return stamp end end
end
local function settle()
    local count=0
    while #pending>0 do
        count=count+1;assert(count<6000,"refresh loop")
        table.remove(pending,1)()
    end
    assert(#ns.issues==0,ns.issues[1] and ns.issues[1].message)
end
local function advance(n)
    now=now+n;pulse:run("OnUpdate",n);settle()
end
c.fabPoint={map=1442,x=47,y=55,label="Personal"}
cmd("analyze")
local w=ForeverAccountBookWindow
w.coachList.cards[1]:run("OnClick","LeftButton");settle()
assert(R.owns(c) and R.current(c).steps[1].stage=="Turn in")
advance(60)
completed={1087};logID=nil
emit("QUEST_TURNED_IN",1087,1200);emit("QUEST_REMOVED",1087);emit("QUEST_LOG_UPDATE");settle()
local trip=A.route(c)
assert(trip and trip.quests==1 and not R.owns(c) and #R.current(c).steps==0)
assert(R.guidance and R.guidance(c),"no action after last hand-in")
local hint=R.guidance(c)
assert(hint.kind=="giver" and hint.id and not c.fabPoint,hint.kind)
local scans=R.current(c).state.discoveryRuns
for i=1,20 do advance(3) end
assert(R.current(c).state.discoveryRuns==scans,"stationary refresh rescanned the atlas")
cmd("analyze");settle()
assert(w.tools[1].main:GetText()~="View trip","empty analysis loops")
cmd("level")
offers={{questID=6393}};emit("GOSSIP_SHOW");settle()
assert(R.current(c).steps[1].stage=="Pick up" and R.owns(c))
assert(not R.act(c,hint),"stale preview was acted on")
emit("GOSSIP_CLOSED");settle()
assert(#R.current(c).steps==0 and R.guidance(c))
logID=6393;ready=false
emit("QUEST_ACCEPTED",1,logID);emit("QUEST_LOG_UPDATE");settle()
assert(R.owns(c) and R.current(c).steps[1].stage=="Objective")
assert(ns.QuestAnalysis.instruction(c,R.current(c).steps[1]):find("7 left"))
assert(not R.guidance(c))
-- A transient empty log line is a reason to check, never a new waypoint.
local read=C_QuestLog.GetQuestObjectives
C_QuestLog.GetQuestObjectives=function() return {} end
emit("QUEST_LOG_UPDATE");settle()
local pendingRead=R.guidance(c)
assert(pendingRead and pendingRead.kind=="check" and not R.owns(c))
assert(pendingRead.reason:find("unconfirmed"))
C_QuestLog.GetQuestObjectives=read
assert(R.act(c,pendingRead));settle()
assert(R.owns(c) and not R.guidance(c))
-- Just before expiry the action adds time to this trip only.
advance(3599-trip.seconds)
local small=R.guidance(c)
assert(small.kind=="short" and small.label=="Add 15 min")
assert(R.act(c,small));settle()
assert(R.owns(c) and trip.limitSeconds==4500 and not c.coachMinutes)
R.change(c,"budget",60);settle()
-- In a fixed trip, stop billing elapsed time at the deadline. Preserve older saves.
advance(1)
assert(A.route(c).seconds==3600 and R.guidance(c).kind=="expired")
advance(2) -- the 3-second HUD pulse also clears the old direction
assert(trip.seconds==3600 and R.guidance(c).kind=="expired" and not R.owns(c))
advance(30);assert(trip.seconds==3600)
R.command(c,"extend");settle()
assert(R.owns(c) and R.current(c).left==15 and c.coachMinutes==60)
trip.seconds=6441;trip.limitSeconds=nil;trip.continuous=nil;R.invalidate("scan");settle()
R.command(c,"pause");assert(R.guidance(c).kind=="expired")
local exhausted=R.guidance(c)
R.act(c,exhausted);settle()
assert(not A.route(c) and #A.history(c)==1 and A.history(c)[1].seconds==6441)
assert(not R.act(c,exhausted) and #A.history(c)==1)
assert(#ns.Planner.analysis.plan.steps>0)
R.change(c,"continuous",true);R.change(c,"budget",30)
R.command(c,"start",ns.QuestAnalysis.evaluate(c).plan);settle()
trip=A.route(c)
for i=1,4 do
    advance(1805)
    assert(A.route(c)==trip and R.current(c).left==30 and R.owns(c))
end
assert(trip.seconds==7220 and #A.history(c)==1)
local saved=trip.seconds
R.change(c,"continuous",false);settle()
assert(R.current(c).left==60 and trip.seconds==saved and not trip.continuous)
R.change(c,"continuous",true);settle()
assert(R.current(c).left==30 and trip.seconds==saved and trip.continuous)
assert(#R.tripState(c).changes<=3 and #R.tripState(c).changes>0)
R.command(c,"pause");now=now+100;R.command(c,"resume");settle()
assert(trip.seconds==saved and R.owns(c))
-- A quest with no direct child still produces an alternative in a long session.
ready=true;emit("QUEST_LOG_UPDATE");settle()
assert(R.current(c).steps[1].stage=="Turn in")
completed={1087,6393};logID=nil;emit("QUEST_TURNED_IN",6393,950);emit("QUEST_REMOVED",6393)
emit("QUEST_LOG_UPDATE");settle()
local nextHub=R.guidance(c)
assert(w.coachList.cards[1].record.name==nextHub.title,"held stale hand-in on visible coach")
local calls=0
local original=ns.LevelHorizon.build
ns.LevelHorizon.build=function(...) calls=calls+1;return original(...) end
level=32
emit("PLAYER_LEVEL_UP",32);emit("PLAYER_XP_UPDATE","player");emit("QUEST_LOG_UPDATE");settle()
assert(c.level==32 and A.route(c)==trip and R.current(c).ctx.level==32)
nextHub=R.guidance(c)
assert(nextHub and w.coachList.cards[1].record.name==nextHub.title)
if deferred then assert(calls==1,"regional search count "..calls) end
local sweepCount=calls
local scans=R.tripState(c).discoveryRuns
local changes=R.tripState(c).changes[1]
for i=1,60 do
    if i%4==0 then emit("QUEST_LOG_UPDATE");settle() end
    advance(3)
    assert(R.guidance(c) and R.guidance(c).kind=="giver")
end
assert(calls==sweepCount,"idle horizon storm")
assert(R.tripState(c).discoveryRuns<=scans+1,"idle giver search storm")
assert(R.tripState(c).changes[1]==changes,"false route-change history")
combat=true;emit("PLAYER_REGEN_DISABLED");settle()
assert(not R.owns(c))
combat=false;emit("PLAYER_REGEN_ENABLED");settle()
assert(R.guidance(c) and R.guidance(c).kind=="giver")
assert(nextHub and nextHub.kind=="giver" and nextHub.id~=6393 and not R.owns(c))
assert(#R.tripState(c).changes==3 and R.tripState(c).changes[1].title==nextHub.title)
-- No result from an abandoned search may take over a personal destination.
emit("QUEST_LOG_UPDATE")
if deferred then table.remove(pending,1)() end
assert(ns.Nav.set(c,{map=1442,x=40,y=45,label="My camp"}))
settle()
assert(not R.current(c) and not R.guidance(c) and c.fabPoint.label=="My camp")
R.command(c,"end");settle()
assert(#A.history(c)==2 and c.fabPoint.label=="My camp")
""")
print("PASS - last turn-in, giver discovery, stale actions, deadlines, rolling windows and personal pins")

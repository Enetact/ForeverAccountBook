"""Analyze against the bundled wings, quest data, eligibility and route solver."""
import ast
from pathlib import Path

from lupa.lua51 import LuaRuntime


base = Path(__file__).parent
src = base.parent / "ForeverAccountBook"
mock = next(x.value for x in ast.walk(ast.parse((base / "test_ui.py").read_text(encoding="utf8")))
            if isinstance(x, ast.Constant) and isinstance(x.value, str) and "function emit(event," in x.value)
lua = LuaRuntime(unpack_returned_tuples=True)
lua.execute(mock + r"""
function InCombatLockdown() return false end
function IsInInstance() return inside or false end
function IsInGroup() return size>1 end
function GetNumGroupMembers() return size end
function IsInRaid() return raid or false end
function UnitIsConnected(unit) return not (offline and unit=="party1") end
function UnitLevel(unit) return unit=="party1" and member or unit=="player" and 31 or 40 end
function GetServerTime() return 1797183546 end
function GetBuildInfo() return "Forever","test" end
size=1
map=1413
C_Map={GetBestMapForUnit=function() return map end,GetMapInfo=function() return {name="The Barrens"} end,
 GetPlayerMapPosition=function() return {x=.431,y=.902} end,GetMapWorldSize=function() return 6000,6000 end}
C_QuestLog.IsComplete=nil
C_QuestLog.GetMaxNumQuestsCanAccept=function() return 20 end
C_QuestLog.GetNumQuestLogEntries=function() return 8,8 end
""")
for file in (src / "ForeverAccountBook.toc").read_text(encoding="utf8").splitlines():
    if file.endswith(".lua"):
        lua.execute((src / file).read_text(encoding="utf8"), "ForeverAccountBook", lua.globals().ns)
lua.execute(r"""
ForeverAccountBookDB={characters={},ui={},schema=1}
emit("ADDON_LOADED","ForeverAccountBook");emit("PLAYER_LOGIN");emit("PLAYER_ENTERING_WORLD")
local c,B,R=ns.Journey.player(),ns.Expeditions.prep,ns.LevelRoute
c.level=31;c.zone="The Barrens";c.class="PRIEST";c.faction="Horde";c.raceToken="Troll"
c.access={};c.completed={};c.active={};c.coachMinutes=60;c.lockouts={}
c.levelPrefs={style="Prepare",wait=5}
c.dungeonChoice="Wailing Caverns"
c.dungeonShortlist={["Scarlet Monastery: Graveyard"]=true}
local function outdoor() return R.snapshot(c,nil,true,{style="Quests"}) end
local function analyze()
    local result=B.analyze(c,outdoor())
    assert(c.levelPrefs.style=="Prepare" and c.dungeonChoice=="Wailing Caverns" and not c.fabPoint)
    assert(not c.dungeonShortlist["Razorfen Kraul"] and not R.current(c))
    if result then
        assert(result.reason and result.detail)
        if result.block then assert(not result.plan and not result.recommend)
        else
            local s=result.plan
            assert(s and s.visit and s.wing==result.wing and #s.wings==1 and s.cost<=s.left)
            local count=0
            for _,v in ipairs(s.steps) do if v.visit then count=count+1 end end
            assert(count==1)
        end
    end
    return result
end
local prep=analyze()
assert(prep.wing.name=="Razorfen Kraul" and prep.held==0 and prep.block:find("prep"))
size=5;assert(not analyze().recommend);size=1
c.level=27;assert(not analyze());c.level=31
local stale=outdoor()
c.completed={};assert(not B.analyze(c,stale))
stale=outdoor()
local function active(id,done) return {id=id,title="Live "..id,done=done,objectives={"[-] Task 0/1"}} end
c.active={active(1109),active(1102),active(1221,true),active(1101),active(79360)}
assert(not B.analyze(c,stale))
local s=outdoor()
assert(not B.analyze({},s))
local d=B.lookup("Razorfen Kraul")
local v=analyze()
assert(v.wing==d and v.held==2 and #v.quests==2 and v.block:find("party"))
assert(v.quests[1].title=="Live "..v.quests[1].id)
s.exclusions.q1109=true;s.state.skip[1102]=true
assert(B.analyze(c,s).held==0)
s.state.skip[1102]=nil;s.exclusions.q1109=nil
s.state.skip.visit=true;assert(analyze().block:find("Skipped"));s.state.skip.visit=nil
s.state.visited=d.name;assert(analyze().block:find("finished"));s.state.visited=nil
C_QuestLog.IsOnQuest=function(id) return id~=1109 end
assert(analyze().held==1)
C_QuestLog.IsOnQuest=nil
c.active={active(1109),active(1102)}
size=2;assert(analyze().block:find("2/5"))
size=5;raid=true;assert(analyze().block);raid=false
offline=true;assert(analyze().block:find("offline"));offline=false
member=17;assert(analyze().block:find("level"));member=nil
inside=true;assert(analyze().block:find("inside"));inside=false
c.level=39;assert(analyze().block:find("38"));c.level=31
c.access={{name=d.name,status="In bank",kind="Key"}}
assert(analyze().block:find("bank"));c.access={}
c.lockouts={{name=d.name,reset=GetServerTime()+60}}
assert(analyze().block:find("lockout"));c.lockouts[1].reset=GetServerTime()-1
map=1420;assert(analyze().block:find("travel"));map=1413
c.coachMinutes=30;assert(analyze().block:find("budget"));c.coachMinutes=60
c.levelPrefs.hub=true;assert(analyze().block:find("Entrance"));c.levelPrefs.hub=false
v=analyze()
assert(v.recommend and v.held==2 and v.plan.xp==0 and not v.rate)
assert(v.plan.visit.work==53 and #v.plan.visit.pending==2)

-- A full party and projected rewards for uncleared dungeon quests cannot
-- displace an outdoor quest. A large outlier cannot carry the comparison.
local p={map=1413,x=43.1,y=90.2}
ns.QuestIndex[910101]={id=910101,name="Outside",objectives={p},finish=p,kind="normal",min=30,level=31,xp=1500}
c.active={active(1109),active(1102),active(910101)}
assert(outdoor().xp==1500)
v=analyze();assert(not v.recommend and v.plan and v.reason:find("3 matching"))
local function clear(xp)
    return {ended=true,patch="test",wing=d.name,instance=d.name,level=31,mode="Run now",size=5,
        origin=1413,seconds=1800,times={dungeon=1200,wait=300},cleared=true,dungeonXP=xp,rate=99999}
end
local log={clear(0),clear(99000),clear(2000)}
c.levelRouteLog=log
v=analyze();assert(not v.recommend and v.rate==math.floor(2000*60/28))
log[3].dungeonXP=4000
v=analyze();assert(v.recommend and v.rate==math.floor(4000*60/28))
assert(v.plan.xp==1500 and v.plan.visit.work==28 and v.plan.clear==20)
c.levelPrefs.wait=30;assert(not analyze().recommend);c.levelPrefs.wait=5
for key,value in pairs({patch="old",level=23,wing="Other",instance="Other",size=3,origin=1453,
    interrupted=true,discarded=true,incomplete=true,ended=false,cleared=false,mode="Prepare",seconds=10}) do
    log[3]=clear(4000);log[3][key]=value
    v=analyze()
    assert(not v.recommend and not v.rate and v.plan,key)
end
log[3]=clear(4000)
local unknown=outdoor();unknown.known=0;assert(not B.analyze(c,unknown).recommend)
local level=outdoor();level.levelAt=2;assert(not B.analyze(c,level).recommend)
c.active={active(910101)}
assert(analyze().recommend and analyze().held==0)
c.levelRouteLog={};assert(analyze().block:find("prep"))
-- The explicit wing wins regardless of shortlist or atlas order. Solver
-- work stays bounded even with more than two equivalent candidates.
c.level=37;c.active={active(1109),active(1102)}
local clone=B.lookup("Razorfen Downs")
clone.quests={{id=1102,side="Horde"}}
local raidWing=B.lookup("Hyjal Summit")
raidWing.quests=d.quests;raidWing.zone=d.zone;raidWing.min=d.min
local other=B.lookup("Wailing Caverns")
other.max=38;other.quests=clone.quests
local snapshot=R.snapshot
local calls=0
R.snapshot=function(...)
    calls=calls+1
    return snapshot(...)
end
v=analyze()
assert(v.wing==d and v.held==2 and calls<=3)
c.lockouts={{name=d.name,reset=GetServerTime()+60}}
v=analyze();assert(v.wing==clone and v.held==1 and v.recommend)
assert(#ns.issues==0)
""")
print("Analyze Dungeons passed • TOC, log, access, party, travel, budget, pace and bounded search")

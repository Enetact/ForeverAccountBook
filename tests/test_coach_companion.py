"""Coach context rows use local evidence and never change the route on render."""
import ast
from pathlib import Path

from lupa.lua51 import LuaRuntime

base = Path(__file__).parent
src = base.parent / "ForeverAccountBook"
mock = next(x.value for x in ast.walk(ast.parse((base / "test_ui.py").read_text(encoding="utf8")))
            if isinstance(x, ast.Constant) and isinstance(x.value, str) and "function emit(event," in x.value)
lua = LuaRuntime(unpack_returned_tuples=True)
lua.execute(mock + r"""
function m:Show() if not self.shown then self.shown=true;self:run("OnShow") end end
function InCombatLockdown() return combat or false end
function IsInInstance() return inside or false,"none" end
function IsInGroup() return false end
function GetNumGroupMembers() return 0 end
function UnitLevel() return 31 end
function GetServerTime() return 1797183546 end
function IsControlKeyDown() return false end
map=1442;px=.4721;py=.6111
C_Map={GetBestMapForUnit=function() return map end,GetMapInfo=function() return {name="Stonetalon Mountains"} end,
 GetPlayerMapPosition=function() return {x=px,y=py} end,GetMapWorldSize=function() return 6000,6000 end}
C_QuestLog.IsComplete=nil
C_QuestLog.GetMaxNumQuestsCanAccept=function() return 30 end
C_QuestLog.GetNumQuestLogEntries=function() return 2,2 end
""")
for file in (src / "ForeverAccountBook.toc").read_text(encoding="utf8").splitlines():
    if file.endswith(".lua"):
        lua.execute((src / file).read_text(encoding="utf8"), "ForeverAccountBook", lua.globals().ns)
lua.execute(r"""
ForeverAccountBookDB={characters={},ui={},schema=1}
emit("ADDON_LOADED","ForeverAccountBook");emit("PLAYER_LOGIN");emit("PLAYER_ENTERING_WORLD")
local c,R,V,J,E=ns.Journey.player(),ns.LevelRoute,ns.LevelingViews,ns.Journey,ns.QuestEligibility
c.level=31;c.class="PRIEST";c.faction="Horde";c.raceToken="Troll";c.zone="Stonetalon Mountains"
c.active={{id=1087,title=ns.QuestIndex[1087].name,done=true,objectives={}},
    {id=6393,title=ns.QuestIndex[6393].name,done=false,objectives={"[-] Incendrites 0/10"}}}
c.completed={};c.access={};c.lockouts={};c.coachMinutes=60
c.levelPrefs={style="Quests",gear=true}
local function rows(s,m) return V.rows(c,m,s) end
local function find(list,text)
    for _,r in ipairs(list) do if r.name:find(text,1,true) then return r end end
end
local function clean() assert(#ns.issues==0,ns.issues[1] and ns.issues[1].section.." • "..ns.issues[1].message) end
local first=ns.QuestAnalysis.evaluate(c).plan
R.command(c,"start",first)
local s=R.current(c)
assert(s and #s.steps>0 and R.owns(c))
local pin=c.fabPoint

-- Correction records are explicit, character-local and stale-row safe.
local note=find(rows(s,4),"Found it elsewhere?")
assert(note and not c.levelCorrections)
combat=true;note.action();combat=false
inside=true;note.action();inside=false
map=1413;note.action();map=1442
local original=ns.Guide.destination
ns.Guide.destination=function() return {map=map,x=22.1,y=74.5} end
note.action()
ns.Guide.destination=original
assert(not c.levelCorrections and c.fabPoint==pin)
note.action()
assert(#c.levelCorrections==1 and c.levelCorrections[1].id==s.steps[1].id)
assert(not c.levelCorrections[1].found.label and c.levelCorrections[1].at==J.clock())
local firstNote=find(rows(s,4),"Your note")
px=.55;note.action()
assert(#c.levelCorrections==1 and math.abs(c.levelCorrections[1].found.x-55)<.001)
firstNote.action("RightButton");assert(#c.levelCorrections==1)
local second=find(rows(s,4),"Your note")
local old=ns.QuestMap.showPoint
local seen
ns.QuestMap.showPoint=function(who,p) assert(who==c);seen=p end
second.action("LeftButton");ns.QuestMap.showPoint=old
assert(seen==c.levelCorrections[1].found or seen.x==c.levelCorrections[1].found.x)
second.action("RightButton");assert(#c.levelCorrections==0 and c.fabPoint==pin)
-- An estimated quest gain opens the real slot comparison or quest alternatives.
local qid=s.steps[1].id
local saved=s.ctx.best[qid]
s.ctx.best[qid]={questID=qid,slot=1,id=12345,name="Mock helm",verdict="Upgrade",gain=2}
local reward=find(rows(s,1),"Reward to watch")
assert(reward and reward.upgrade.id==12345 and reward.note:find("Head") and reward.value:find("2.0"))
s.ctx.best[qid].verdict="Downgrade";assert(not find(rows(s,1),"Reward to watch"))
s.ctx.best[qid]=saved
-- Reports received via the existing opt-in channel stay anonymous. No sends.
local sync=ns.RaidSocial.questSync
local mock={enabled=true,peers=2,same={[6393]=1},matches={[6393]=1},ready={},reported={[6282]=1,[9999999]=2}}
ns.RaidSocial.questSync=function(who,cmd) assert(who==c and not cmd);return mock end
local party=rows(s,2)
assert(find(party,"Shared route") and find(party,"Catch up"))
s.state.skip[6282]=true;assert(not find(rows(s,2),"Catch up"));s.state.skip[6282]=nil
mock.enabled=false;assert(not find(rows(s,2),"Shared route") and not find(rows(s,2),"Catch up"))
ns.RaidSocial.questSync=sync
-- Preview only a round trip which fits the wait. Never substitute a linked
-- quest or in-instance work for a measured outdoor leg.
s.wing={name="Mock wing"};s.style="Run now";s.wings={s.wing};s.block="Waiting for a party"
s.wait=30
assert(find(rows(s,1),"While waiting"))
s.wait=1;assert(not find(rows(s,1),"While waiting"))
s.wait=30;s.state.waiting=true;s.run.times.wait=1795
assert(not find(rows(s,1),"While waiting"));s.state.waiting=nil;s.run.times.wait=0
local lookup=ns.Expeditions.prep.lookup
s.wing.quests={{id=1087},{id=6393},{id=6393}}
ns.Expeditions.prep.lookup=function(n) if n=="Mock wing" then return s.wing end;return lookup(n) end
s.state.visited=s.wing.name
assert(find(rows(s,1),"After Mock wing").kind=="1 ready  •  1 open")
s.inside=true;assert(not find(rows(s,1),"After Mock wing"));s.inside=nil
c.access={{name=s.wing.name,kind="Door key",status="Bank record",detail="Retrieve a key"}}
c.skills={{name="Mining",rank=75,max=75}}
c.bankAt=J.clock()-3600
local town=rows(s,2)
assert(find(town,"Check trainer"))
assert(find(town,"Before Mock wing").extra:find("1h"))
c.skills[1].rank=74;assert(not find(rows(s,2),"Check trainer"))
ns.Expeditions.prep.lookup=lookup
s.wing=nil;s.state.visited=nil;s.style="Quests"
-- Only past runs within a comparable stratum enter the median.
local _,build=ns.Gear.read(GetBuildInfo)
c.levelRouteLog={}
for i=1,4 do
    c.levelRouteLog[i]={level=31,origin=s.map,mode="Quests",patch=tostring(build or "local"),size=1,
        ended=true,seconds=600,rate=i*3000,planned=30,forecast=3000,xp=i*500,questXP=500,otherXP=(i-1)*500,quests=1,start=J.clock()-600,
        times={travel=0,dungeon=0,wait=0,quest=600,unknown=0},discarded=i==4}
end
local forecast=find(rows(s,3),"Forecast check")
assert(forecast and forecast.value=="100% of estimate")
c.levelRouteLog[1].interrupted=true;assert(not find(rows(s,3),"Forecast check"))
c.levelRouteLog[1].interrupted=false;c.levelRouteLog[1].continuous=true;assert(not find(rows(s,3),"Forecast check"))
c.levelRouteLog=nil
s.run.paused=true;s.run.reconnected=true;c.fabTurnins={{title="Previous quest",at=J.clock()-60}}
assert(find(rows(s,1),"Welcome back").extra:find("Previous quest"))
s.run.paused=false
R.command(c,"end")
note.action();assert(#c.levelCorrections==0)
c.level=60
c.access={{kind="Attunement",name="Test raid",status="Unknown",detail="Check progress"}}
local cap=R.snapshot(c)
assert(find(rows(cap,1),"Attunement") and find(rows(cap,1),"Gear upgrades"))
assert(find(rows(cap,1),"Attunement").value=="Review")
-- Three explicit quest projects. Keep the existing goal, compass and route queue.
local chains=ns.Chains
ns.Chains=function() return {{name="Test raid",steps={{1087,"Test"}}}} end
c.reps={{id=81,name="Thunder Bluff",reaction=5,value=5980,max=6000}}
c.active={c.active[1],c.active[2],{id=6282,title="Harpies Threaten",done=false,objectives={}}}
c.gear=c.gear or {}
c.goals={{kind="item",id=12345,qty=3}};c.routeQuests={6283};c.fabPoint={map=1442,x=25,y=42}
local kept=c.fabPoint
cap=R.snapshot(c)
cap.ctx.best[6393]={questID=6393,slot=1,id=54321,name="Test helm",verdict="Upgrade",gain=4}
local list=rows(cap,1)
local keys=find(list,"Attunement")
local rank=find(list,"Next rank")
local gear=find(list,"Level 60  •  Gear upgrades")
assert(keys.value=="Track" and keys.questKey==1087)
assert(rank and rank.value=="Track" and rank.questKey==6282 and rank.note:find("100 base rep"))
assert(gear.value=="Track" and gear.questKey==6393 and gear.note:find("Test helm"))
assert(#c.goals==1)
cap.state.skip[1087]=true;keys.action();assert(#c.goals==1)
cap.state.skip[1087]=nil;combat=true;rank.action();combat=false;assert(#c.goals==1)
local preferences=ns.SessionPlan.preferences
ns.SessionPlan.preferences=function() return {q6282=true} end
rank.action();assert(#c.goals==1)
ns.SessionPlan.preferences=preferences
cap.ctx.best[6393].verdict="Downgrade";gear.action();assert(#c.goals==1)
cap.ctx.best[6393].verdict="Upgrade"
keys.action();rank.action();gear.action()
assert(#c.goals==4 and c.goals[4].qty==3 and c.fabPoint==kept and #c.routeQuests==1 and not R.current(c))
assert(find(rows(cap,1),"Attunement").value=="Tracked")
local nextPlan=R.snapshot(c)
assert(nextPlan.tracked[1087] and nextPlan.tracked[6282] and nextPlan.tracked[6393])
c.goals={};c.active={};keys.action();rank.action();gear.action();assert(#c.goals==0)
ns.Chains=chains
clean()
print("PASS - local observation checks, route rewards, optional catch-up, wait and return, town, calibrated pace, resume and cap projects")
""")

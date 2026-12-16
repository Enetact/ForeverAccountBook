"""Replay a leveling session through the shipped Coach and the actual 5.1 solver."""
import ast
from pathlib import Path
from lupa.lua51 import LuaRuntime

base = Path(__file__).parent
src = base.parent / "ForeverAccountBook"
mock = next(x.value for x in ast.walk(ast.parse((base/"test_ui.py").read_text(encoding="utf8")))
            if isinstance(x, ast.Constant) and isinstance(x.value, str) and "function emit(event," in x.value)
lua = LuaRuntime(unpack_returned_tuples=True)
lua.execute(mock + r"""
function m:Show() if not self.shown then self.shown=true;self:run("OnShow") end end
function InCombatLockdown() return combat or false end
function IsInInstance() return inside or false,"none" end
function IsInGroup() return grouped or false end
function IsInRaid() return false end
function IsControlKeyDown() return false end
function UnitLevel() return 31 end
local now=1797183546
function GetServerTime() return now end
function advance(n) now=now+n end
WorldMapFrame=CreateFrame("Frame");WorldMapFrame:Hide()
C_Map={GetBestMapForUnit=function() return 1413 end,GetMapInfo=function() return {name="The Barrens"} end,
 GetPlayerMapPosition=function() return {x=.62,y=.37} end,GetMapWorldSize=function() return 6000,6000 end}
C_QuestLog.IsComplete=nil
C_QuestLog.GetMaxNumQuestsCanAccept=function() return 20 end
C_QuestLog.GetNumQuestLogEntries=function() return 3,3 end
""")
for file in (src / "ForeverAccountBook.toc").read_text(encoding="utf8").splitlines():
    if file.endswith(".lua"):
        if file == "LevelRoute.lua":
            lua.execute("pulseIndex=#objects+1")
        lua.execute((src / file).read_text(encoding="utf8"), "ForeverAccountBook", lua.globals().ns)
lua.execute(r"""
ForeverAccountBookDB={characters={},ui={},schema=1}
emit("ADDON_LOADED","ForeverAccountBook");emit("PLAYER_LOGIN");emit("PLAYER_ENTERING_WORLD")
local S,R,A=ns.RouteSolver,ns.LevelRoute,ns.Activity
local function pos(x,y) return {map=1413,x=x,y=y or 37} end
local function job(i,x,xp,work)
    return {id=i,key="q"..i,stage="Turn in",p=pos(x),xp=xp,work=work,hub=true}
end
local function solve(v,m,t)
    return S.solve(v,{origin=pos(62),budget=m,slots=1,target=t})
end
-- Exhaustive comparator, including every subset. All three-stop permutations
-- fit in the solver's beam. Longer trips are heuristic.
local function brute(v,p,m,used)
    local best=0
    for i,a in ipairs(v) do
        if not used[i] then
            local d=S.distance(p,a.p)
            local cost=(d<=25 and 0 or d/300)+a.work
            if cost<=m then
                used[i]=true
                best=math.max(best,a.xp+brute(v,a.p,m-cost,used))
                used[i]=nil
            end
        end
    end
    return best
end
for k=1,72 do
    local v={job(1,k%43,925,4),job(2,14+k%73,810,7),job(3,72+k%11,510,k%6+1)}
    local r=solve(v,15)
    assert(r.xp==brute(v,pos(62),15,{}) and r.cost<=15)
    assert(solve(v,15).steps[1].key==r.steps[1].key)
end
local v={job(1,12,3000,20),job(2,67,2100,11),job(3,67.1,2100,12)}
assert(solve(v,30).xp==4200)
v[3].work=20
assert(solve(v,30).xp==3000)
assert(solve(v,30,1500).steps[1].id==2)
v[2].priority=1;assert(solve(v,30).steps[1].id==2)
local obj={id=7,key="q7",p=pos(62),stage="Objective",work=10,xp=4000,finish=pos(87)}
local ret={id=7,key="r7",p=obj.finish,work=1,stage="Turn in",xp=4000,needs="q7",forecast=true,hub=true}
local r=solve({obj,ret},15)
assert(r.xp==0 and #r.steps==1 and not r.steps[1].awardAt)
r=solve({obj,ret},16)
assert(r.xp==4000 and #r.steps==1 and r.steps[1].awardAt==16)
assert(not S.distance(pos(55),{map=1414,x=55,y=37}))
assert(not S.distance(pos(55),{map=1413,x=55,y=37,floor=2}))
-- Localized text can omit progress or lag behind the structured counts.
local ratio,progress=S.progress({objectives={"[-] Tokens 2/10"},counts={{have=8,need=10}}})
assert(ratio==.8 and progress=="8/10")
-- A future slot freed elsewhere cannot justify revisiting a live dialog.
local offer={id=8,key="q8",stage="Pick up",work=.5,p=pos(62)}
local after=S.solve({offer,job(9,65,800,1)},{origin=pos(62),budget=15,slots=0})
assert(#after.steps==1 and after.steps[1].id==9)
-- Reaching a level with kills still has to leave time to finish at the hub.
obj.countKills=true;obj.effort={groups={[1]={xp=500}}}
local hub=S.solve({obj,ret},{origin=pos(62),budget=16,target=400,hub=true})
assert(hub.levelAt==10 and hub.handins[7]==16 and hub.totalXP==4500 and #hub.steps==1)
local many={}
for i=1,21 do many[i]=job(i,62,1,1) end
assert(#solve(many,60).steps==12)
local c=ns.Journey.player()
c.level=31;c.zone="The Barrens";c.class="PRIEST";c.faction="Horde";c.raceToken="Troll"
c.access={};c.completed={};c.bagFree=9;c.active={};c.coachMinutes=30
for k=1,3 do
    local id=911100+k
    local title="Quest "..k
    local p=pos(63+k*.05)
    ns.QuestIndex[id]={id=id,name=title,objectives={p},finish=pos(65),kind="normal",min=30,level=31,xp=1500}
    c.active[k]={id=id,done=k==1,title=title,objectives={k==2 and "[-] Tokens 9/10" or "[-] Badges 0/10"}}
end
local details=c.active
C_QuestLog.GetInfo=function(i)
    local a=details[i]
    if a then return {questID=a.id,title=a.title,level=31} end
end
C_QuestLog.IsComplete=function(id) return id==911101 end
C_QuestLog.GetQuestObjectives=function(id) return {{text="Badges 0/10",finished=false}} end
c.routeQuests={1113,1048};c.dungeonChoice="Razorfen Kraul"
c.dungeonShortlist={["Scarlet Monastery: Graveyard"]=true,["Scarlet Monastery: Library"]=true}
R.change(c,"style","Prepare")
local s=R.snapshot(c)
assert(s.xp==4500 and #s.steps==3 and not s.visit and s.steps[1].shared>=1)
local by={}
for _,a in ipairs(s.steps) do by[a.id]=a end
assert(by[911102].work<by[911103].work and by[911102].shared==2)
local locked,link,lead=0,0,0
for _,a in ipairs(s.review) do
    if a.goal==1048 then locked=locked+1;assert(a.why:find("33")) end
    if a.goal==1113 then link=link+1;assert(a.id==1109) end
    if a.goal==1221 then lead=lead+1;assert(a.detour) end
end
assert(locked==1 and link==1 and lead==1,locked.."/"..link.."/"..lead)
R.change(c,"style","Run now");assert(R.snapshot(c).block=="Waiting for a party")
grouped=true;c.coachMinutes=120
s=R.snapshot(c)
local visits=0
for _,x in ipairs(s.steps) do if x.visit then visits=visits+1 end end
assert(visits==1 and s.visit.work==53)
c.access={{name=c.dungeonChoice,status="In bank",kind="Key"}}
assert(R.snapshot(c).block:find("bank"))
c.access={};c.lockouts={{name=c.dungeonChoice,reset=GetServerTime()+600}}
assert(R.snapshot(c).block:find("lockout"))
c.lockouts={};grouped=false;R.change(c,"style","Prepare")
local cmd=SlashCmdList.FOREVERACCOUNTBOOK
cmd("level")
local f=ForeverAccountBookWindow
local function clean()
    assert(#ns.issues==0,ns.issues[1] and ns.issues[1].section.." • "..ns.issues[1].message)
end
local function click(b)
    assert(b and b:visible(),"control hidden")
    b:run("OnEnter");b:run("OnLeave");b:run("OnClick","LeftButton");clean()
end
local function choose(title)
    for _,b in ipairs(f.menu.entries) do
        if b.choice and b.choice.name==title then click(b);return end
    end
    error("Missing menu entry "..title)
end
clean()
local first=f.coachList.cards[1]
assert(first.record.name=="Start guidance" and not c.fabPoint)
click(f.tools[2]);choose("30 minutes");assert(c.coachMinutes==30)
click(f.tools[3]);choose("Prepare for later")
for i=1,4 do click(f.filters[i]);assert(first.record) end
click(f.filters[1]);click(first)
assert(R.current(c) and R.owns(c) and first.record.name=="Pause")
click(f.tools[1]);choose("Direction arrow")
assert(not ns.Journey.setting("showCompass",true) and R.owns(c) and not ForeverAccountBookCompass:visible())
click(f.tools[1]);choose("Direction arrow")
assert(ns.Journey.setting("showCompass",false) and ForeverAccountBookCompass:visible())
local old=R.current(c).steps[1]
click(f.coachList.cards[2]);choose("Skip for now")
assert(R.current(c).steps[1].id~=old.id)
cmd("level undo");clean()
assert(#R.current(c).steps==3)
click(f.coachList.cards[3]);choose("Pin first")
local pinned=R.current(c).steps[1]
advance(61);R.invalidate("scan")
assert(R.current(c).steps[1].id==pinned.id)
cmd("level pause");assert(not c.fabPoint and A.route(c).paused)
cmd("level resume");assert(R.owns(c))
-- Deferred plan revisions may finish after the user has chosen a waypoint.
-- Exercise real coroutine yields rather than replacing the planner.
local pending,stamp={},0
C_Timer={After=function(_,fn) pending[#pending+1]=fn end}
function debugprofilestop() stamp=stamp+3;return stamp end
local function drain()
    local i=0
    while #pending>0 do
        i=i+1;assert(i<2000,"route did not settle")
        table.remove(pending,1)()
    end
    return i
end
R.invalidate("poi");assert(not c.fabPoint and R.current(c).refreshing)
table.remove(pending,1)()
assert(ns.Nav.set(c,{map=1413,x=30,y=40,label="Manual"}))
assert(drain()>0 and not R.current(c) and c.fabPoint.label=="Manual")
R.command(c,"resume");R.invalidate("poi");R.invalidate("scan")
assert(drain()>2 and R.owns(c) and not R.current(c).refreshing)
C_Timer=nil;debugprofilestop=nil
-- A distant destination must not convert time standing in town into travel.
-- Exercise both initial publication and the quiet-log pulse, including the
-- second return (nominal run speed), which is nonzero even while stationary.
local pulse=objects[pulseIndex]
local trip=A.route(c)
local idle,travel,wait=trip.times.unknown,trip.times.travel,trip.times.wait
local speed=0
function GetUnitSpeed(unit) assert(unit=="player");return speed,7 end
R.invalidate("scan")
assert(trip.phase=="unknown")
advance(12);speed=7;pulse:run("OnUpdate",3)
assert(trip.phase=="travel" and trip.times.unknown==idle+12 and trip.times.travel==travel)
advance(6);speed=0;pulse:run("OnUpdate",3)
assert(trip.phase=="unknown" and trip.times.travel==travel+6)
advance(3);R.command(c,"wait")
assert(trip.phase=="wait" and trip.times.unknown==idle+15)
advance(4);R.command(c,"wait")
assert(trip.phase=="unknown" and trip.times.wait==wait+4)
GetUnitSpeed=nil;pulse:run("OnUpdate",3);assert(trip.phase=="unknown")
local whereabouts=C_Map.GetPlayerMapPosition
local mark=R.current(c).steps[1].p
C_Map.GetPlayerMapPosition=function() return {x=mark.x/100,y=mark.y/100} end
pulse:run("OnUpdate",3);assert(trip.phase=="quest")
C_Map.GetPlayerMapPosition=whereabouts
function GetUnitSpeed() return 7 end
pulse:run("OnUpdate",3);assert(trip.phase=="travel")
combat=true;emit("PLAYER_REGEN_DISABLED");assert(not c.fabPoint)
assert(trip.phase=="unknown")
combat=false;emit("PLAYER_REGEN_ENABLED");assert(R.owns(c),tostring(#c.active).." active "..tostring(c.active[1] and c.active[1].id).." / "..tostring(c.zone).." / "..tostring(R.current(c) and #R.current(c).steps))
c.active={};R.invalidate("scan")
assert(not c.fabPoint and #R.current(c).steps==0)
R.command(c,"pin",pinned);assert(not c.fabPoint)
cmd("pace");clean();cmd("level end");clean()
assert(not R.current(c) and not c.levelRouteClock and #A.history(c)==1)
do
    -- The first objective is nearby. A distant return cannot contribute
    -- hand-in XP until explicitly allowing travel outside the local range.
    local a={id=911102,title="Two camps",objectives={"[-] Tokens 1/4"}}
    local q=ns.QuestIndex[a.id]
    local oldActive,oldRoute,oldZone=c.active,c.routeQuests,c.zone
    c.active={a};c.routeQuests={};c.zone="Test camps"
    R.change(c,"style","Quests");R.change(c,"budget",30)
    q.objectives={pos(63)};q.finish=pos(96)
    local near=R.snapshot(c)
    assert(#near.steps==1 and not near.steps[1].awardAt and near.xp==0)
    R.change(c,"near",false)
    assert(R.snapshot(c).xp==1500)
    R.change(c,"near",true);R.change(c,"budget",15)
    q.objectives[1].floor=2;assert(#R.snapshot(c).steps==0)
    q.objectives={pos(63),pos(65)};q.finish=pos(66)
    a.objectives[2]="[-] Badges 1/4"
    R.command(c,"start")
    local first=R.current(c).steps[1]
    assert(first.p.x==63 and R.command(c,"pin",first))
    assert(R.current(c).steps[1].priority==-3)
    -- Finishing one line changes neither the quest ID nor the stage.
    -- Progress text on both lines is identical. Invalidate old menu actions.
    a.objectives[1]="[+] Tokens 4/4";R.invalidate("scan")
    local second=R.current(c).steps[1]
    assert(second.p.x==65 and second.priority==nil and R.owns(c) and c.fabPoint.x==65)
    assert(not R.command(c,"skip",first) and not R.command(c,"pin",first))
    assert(R.current(c).steps[1].p.x==65 and R.owns(c))
    a.objectives[2]="[-] Badges 2/4"
    assert(not R.command(c,"skip",second) and R.current(c).steps[1].progress=="2/4")
    -- A coroutine started before pause must never overwrite a resumed plan.
    C_Timer={After=function(_,fn) pending[#pending+1]=fn end}
    function debugprofilestop() stamp=stamp+3;return stamp end
    R.invalidate("poi");table.remove(pending,1)()
    R.command(c,"pause");R.command(c,"resume")
    local active=R.current(c)
    assert(drain()>0 and active==R.current(c) and R.owns(c))
    -- A POI moves during an asynchronous solve with no intervening event.
    R.invalidate("poi");table.remove(pending,1)()
    q.objectives[2].x=68
    assert(drain()>0 and R.owns(c) and c.fabPoint.x==68 and R.current(c).steps[1].p.x==68)
    -- Expired routes lose the compass even before the queued solve finishes.
    advance(901);pulse:run("OnUpdate",3)
    assert(not R.owns(c) and not c.fabPoint and R.current(c).refreshing)
    assert(drain()>0 and not R.owns(c) and #R.current(c).steps==0)
    C_Timer=nil;debugprofilestop=nil
    R.command(c,"end")
    c.active=oldActive;c.routeQuests=oldRoute;c.zone=oldZone
end
cmd("level classic");assert(not ns.LevelingViews.enabled(c))
local alt={level=31,active={{id=911101,done=true}},access={},completed={}}
assert(#R.snapshot(alt).steps==0)
R.command(alt,"start");assert(not alt.fabPoint)
-- The new view is explicitly opt-in. Exercise its cards under each style,
-- in addition to the 473 legacy views in the common diagnostics.
for palette=1,8 do
    local opts=ns.Journey.opts()
    opts.theme=palette
    opts.contrast=not opts.contrast;opts.large=not opts.large
    ns.ApplyOptions()
    for _,lang in ipairs({"enUS","frFR","deDE","ptBR","esES"}) do
        assert(ns.SetLanguage(lang))
        for _,arg in ipairs({"level","level errands","pace","level options"}) do cmd(arg);clean() end
    end
end
clean()
print("PASS - 72 exhaustive comparisons, deadlines, range, camp changes, stale actions, dungeon errands, Coach, deferred cancellation, combat, alts, 160 styled leveling views")
""")

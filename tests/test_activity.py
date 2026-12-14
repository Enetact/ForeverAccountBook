"""Local Lua 5.1 tests of Activity, including real Journey and Collector callbacks."""
from pathlib import Path

from lupa.lua51 import LuaRuntime


src = Path(__file__).resolve().parents[1] / "ForeverAccountBook"
lua = LuaRuntime(unpack_returned_tuples=True)
lua.execute(r"""
ns={}
function ns.CurrentLanguage() return "enUS" end
function ns.VisitCharacter(id,t,m) visited={id=id,t=t,m=m} end
function ns.Navigate(t,m) visited={t=t,m=m} end
date=function(fmt,at) return os.date("!"..fmt,at) end
base=1750075200
now=base
observed={level=29,xp=970,max=1000,zone="Hillsbrad Foothills",money=14500,quests={},done={}}
function UnitNameUnmodified() return "Active" end
function UnitGUID() return "hero" end
function UnitClass() return "Priest","PRIEST" end
function UnitFactionGroup() return "Horde" end
function UnitLevel() return observed.level end
function UnitXP() return observed.xp end
function UnitXPMax() return observed.max end
function GetXPExhaustion() return 35 end
function GetMoney() return observed.money end
function GetRealZoneText() return observed.zone end
function GetServerTime() return now end
function time() return now end
function InCombatLockdown() return false end
function issecretvalue(v) return v=="secret" end
C_QuestLog={
    GetNumQuestLogEntries=function() return #observed.quests end,
    GetInfo=function(i) return observed.quests[i] end,
    GetAllCompletedQuestIDs=function() return observed.done end,
    IsComplete=function(id)
        for _,q in ipairs(observed.quests) do if q.questID==id then return q.done end end
    end
}
local frames={}
function CreateFrame()
    local f={events={}}
    function f:RegisterEvent(e) self.events[e]=true end
    function f:SetScript(k,fn) self[k]=fn end
    frames[#frames+1]=f
    return f
end
function emit(event,...)
    for _,f in ipairs(frames) do
        if f.events[event] and f.OnEvent then f:OnEvent(event,...) end
    end
    if ns.issues[1] then error(ns.issues[1].section.." "..ns.issues[1].message) end
end
function find(rows,id)
    for _,r in ipairs(rows) do if r.name==id or r.questKey==id then return r end end
end
""")

# Follow the actual manifest for dependency order, omitting unrelated UI modules.
needed = set("LootData BisData Access Goals Gear Collector Catalog Upgrades Planner Journey "
             "Insights QuestData Navigation Guide GuidePages Activity".split())
manifest = (src / "ForeverAccountBook.toc").read_text(encoding="utf-8-sig")
for line in manifest.splitlines():
    path = src / line.strip()
    if path.suffix == ".lua" and path.stem in needed:
        lua.execute(path.read_text(encoding="utf-8-sig"), "ForeverAccountBook", lua.globals().ns)
        needed.remove(path.stem)
assert not needed, f"Modules missing from manifest: {needed}"

lua.execute(r"""
emit("ADDON_LOADED","ForeverAccountBook")
emit("PLAYER_LOGIN")
J,A=ns.Journey,ns.Activity
hero=assert(J.player())
alt={name="Alt",level=60,class="MAGE",faction="Alliance",xp=0,xpMax=0,active={},completed={}}
ForeverAccountBookDB.characters.alt=alt
local c=hero
local s=assert(A.runs[c])
assert(not A.pace(c) and not c.paceLog and not A.runs[alt])
local initial=A.leveling(c,1)
assert(initial[1].progress==.97 and initial[1].value=="No estimate")
assert(find(initial,"Rested experience").value=="35 XP")
now=base+30;observed.xp=980
emit("PLAYER_XP_UPDATE")
assert(s.xp==10 and not A.pace(c) and #c.paceLog==1)
assert(A.leveling(c,2)[1].value=="Short" and #A.graph(c,2)==0)
-- XP rolled over before UnitLevel updated. The prior baseline must survive.
now=base+60;observed.xp=20
emit("PLAYER_XP_UPDATE")
assert(s.xp==10 and J.sessions[c].x==980)
local _,staleETA,staleRemaining=A.pace(c)
assert(not staleETA and not staleRemaining)
now=base+60;observed.level=30;observed.max=1300
emit("PLAYER_LEVEL_UP",30)
local v,eta,remain=A.pace(c)
assert(s.xp==50 and J.sessions[c].gained==50 and #c.paceLog==1)
assert(v==3000 and remain==1280 and eta==1536)
assert(A.leveling(c,1)[1].value==J.duration(eta))
emit("PLAYER_XP_UPDATE")
assert(s.xp==50)
-- A normal level transition and the zone switch arrive in the same scan.
now=base+120;observed.xp=30;observed.level=31;observed.max=1450;observed.zone="Gnomeregan"
emit("PLAYER_LEVEL_UP",31)
assert(s.xp==1360 and not s.incomplete)
assert(s.areas["Hillsbrad Foothills"].xp==1360 and s.areas["Hillsbrad Foothills"].seconds==120)
assert(find(A.leveling(c,3),"Gnomeregan").progress==0)
now=base+300;observed.xp=80;observed.money=14300
emit("PLAYER_DEAD");emit("PLAYER_XP_UPDATE")
assert(s.xp==1410 and s.deaths==1 and s.net==-200)
assert(A.pace(c)==16920)
local points=A.graph(c,1)
assert(#points==2 and points[1].value==1360 and points[2].value==50)
assert(points[2].note:find("Current interval"))
assert(#A.graph(c,2)==1 and A.graph(c,2)[1].value==16920)
now=base+360
local zones=A.leveling(c,3)
assert(zones[1].name=="Hillsbrad Foothills" and zones[1].rank==40800)
assert(zones[2].name=="Gnomeregan" and zones[2].rank==750)
assert(math.abs(zones[1].progress+zones[2].progress-1)<1e-9)
A.capture(c,base+290)
assert(s.lastAt==base+300)
now=base+31*300;observed.xp=90
emit("PLAYER_XP_UPDATE")
points=A.graph(c,1)
assert(#points==30 and points[1].value==0 and points[30].value==10)
assert(not s.blocks[0] and not s.blocks[1] and s.blocks[31]==10)
-- Unobserved levels mean no rate or projected ETA for this session.
now=now+60;observed.level=33;observed.xp=15
emit("PLAYER_LEVEL_UP",33)
assert(s.incomplete and not A.pace(c) and #A.graph(c,2)==0)
assert(A.leveling(c,2)[1].value=="Partial")
assert(A.leveling(c,1)[1].value=="No estimate")
assert(A.leveling(alt,1)[1].value=="At cap" and #A.graph(alt,1)==0)
assert(#A.leveling(alt,3)==0 and #A.leveling(alt,4)>0)
A.leveling(alt,1)[1].action();assert(visited.t==55)
-- Use new Journey sessions to exercise bounded chronological history.
for i=1,33 do
    now=now+100
    observed.xp=0;J.sessions[c]=nil
    emit("PLAYER_XP_UPDATE")
    now=now+60;observed.xp=i
    emit("PLAYER_XP_UPDATE")
end
assert(#c.paceLog==30 and c.paceLog[1].xp==33 and c.paceLog[30].xp==4)
points=A.graph(c,2)
assert(#points==30 and points[1].value==240 and points[30].value==1980)
assert(#A.leveling(c,2)==30)
ns.key="alt"
assert(not A.pace(c) and #A.graph(c,1)==0 and #A.graph(c,2)==30)
assert(A.leveling(c,1)[2].name=="Archived character")
ns.key="hero"
now=now+60;observed.xp=0;J.sessions[c]=nil
emit("PLAYER_XP_UPDATE")
now=now+61;emit("PLAYER_XP_UPDATE")
local zero,missing=A.pace(c)
assert(zero==0 and not missing and A.leveling(c,1)[1].value=="No estimate")
-- A level-crossing without a known prior XP cap must not imply a complete session.
now=now+60;observed.max=0;J.sessions[c]=nil
emit("PLAYER_XP_UPDATE")
now=now+60;observed.level=34;observed.max=1600
emit("PLAYER_LEVEL_UP",34)
assert(A.runs[c].incomplete and not A.pace(c))
print("PASS - collector and Journey rollover, ETA, partial levels, session history, zones and both charts")
""")

lua.execute(r"""
local c=hero
local daily,weekly=79098,82004
local missing=987654
local function count(rows,id)
    local n=0
    for _,r in ipairs(rows) do if r.questKey==id then n=n+1 end end
    return n
end
C_DateAndTime={
    GetSecondsUntilDailyReset=function() return 150 end,
    GetSecondsUntilWeeklyReset=function() return 400 end
}
-- Lifetime completion does not mean this cycle was completed.
observed.done={daily,weekly}
observed.level=60
emit("PLAYER_LEVEL_UP",60)
local dailyRows,header=A.today(c,2)
local old=assert(find(dailyRows,daily))
assert(old.value=="Check giver" and not old.verdict and header:match("2m 30s"))
local _,weeklyHeader=A.today(c,3)
assert(weeklyHeader:match("6m 40s"))
assert(not old.extra:find("Turned in"),"lifetime completion leaked into the daily tooltip")
assert(not find(dailyRows,79090) and find(A.today(alt,2),79090))
assert(find(A.today(c,3),weekly).value=="Check giver")
-- The active frequency can supersede a stale catalog cadence.
observed.quests={{questID=weekly,title="Temporary daily",frequency=1}}
emit("QUEST_LOG_UPDATE")
assert(find(A.today(c,2),weekly).name=="Temporary daily")
assert(not find(A.today(c,3),weekly))
-- Active records take priority, including an ID absent from the guide.
observed.quests={{questID=daily,title="Daily quest",frequency=1,done=true},
                 {questID=weekly,title="Weekly quest",frequency=2,done=false},
                 {questID=missing,title="New daily",frequency=1,done=true}}
emit("QUEST_LOG_UPDATE")
dailyRows=A.today(c,2)
assert(count(dailyRows,daily)==1 and find(dailyRows,daily).value=="Turn in")
assert(find(dailyRows,missing).name=="New daily" and not find(A.today(c,3),missing))
assert(find(A.today(c,3),weekly).value=="In log")
local s=A.runs[c]
observed.quests={}
emit("QUEST_TURNED_IN",missing)
emit("QUEST_TURNED_IN",missing)
assert(s.quests==1 and #c.fabTurnins==1 and c.fabTurnins[1].untilTime==now+150)
local event=assert(find(A.today(c,2),missing),"live-only daily missing after turn-in")
assert(event.name=="New daily" and event.value=="Observed" and count(A.today(c,2),missing)==1)
assert(not find(A.today(c,3),missing))
emit("QUEST_TURNED_IN",daily)
emit("QUEST_TURNED_IN",weekly)
assert(s.quests==3 and #c.fabTurnins==3)
assert(c.fabTurnins[1].cycle=="weekly" and c.fabTurnins[1].untilTime==now+400)
assert(find(A.today(c,2),daily).value=="Observed" and find(A.today(c,3),weekly).value=="Observed")
assert(#A.today(c,4)==3 and find(A.today(c,4),missing).name=="New daily")
now=now+150
assert(not find(A.today(c,2),missing) and find(A.today(c,2),daily).value=="Check giver")
assert(find(A.today(c,3),weekly).value=="Observed")
now=now+250
assert(find(A.today(c,3),weekly).value=="Check giver")
-- Unknown reset times never prove a current-cycle completion.
C_DateAndTime.GetSecondsUntilDailyReset=function() return "secret" end
C_DateAndTime.GetSecondsUntilWeeklyReset=function() return 9*86400 end
A.turnin(c,daily,now)
A.turnin(c,weekly,now)
assert(not c.fabTurnins[1].untilTime and not c.fabTurnins[2].untilTime)
local _,noReset=A.today(c,2)
assert(noReset:find("Reset unavailable"))
assert(find(A.today(c,2),daily).value=="Check giver")
assert(find(A.today(c,3),weekly).value=="Check giver")
C_DateAndTime={}
GetQuestResetTime=function() return 60 end
A.turnin(c,daily,now+1)
assert(c.fabTurnins[1].untilTime==now+61)
now=now+1
A.turnin(alt,daily,now)
assert(not alt.fabTurnins and not A.runs[alt])
for i=1,182 do A.turnin(c,200000+i,now+i) end
now=now+182
assert(#c.fabTurnins==180 and c.fabTurnins[1].id==200182 and c.fabTurnins[180].id==200003)
assert(#A.today(c,4)==180 and #A.today(alt,4)==0)
print("PASS - active and lifetime quests, observed-only daily, weekly, reset boundaries and history bounds")
""")

lua.execute(r"""
alt.active={{id=1,title="Turn in",done=true}}
alt.fabTurnins={{id=1,at=now},{id=2,at=now-86400}}
alt.lockouts={{reset=now+3600},{reset=now+500},{reset=now-10}}
alt.trade={mail={rows={{expires=now+4000,money=100},{expires=now+30,items={{id=1}}},
    {expires=now+10,items={}},{expires=now-1,money=1}}}}
local a=A.today(hero,1)
assert(a[1].when==now+30 and a[2].when==now+500 and a[3].name==hero.name)
assert(find(a,"Alt").note:find("1 turn%-ins today") and find(a,"Alt").note:find("2 lockouts"))
assert(find(a,"Alt").value=="1 ready")
a[1].action();assert(visited.id=="alt" and visited.t==22 and visited.m==1)
a[2].action();assert(visited.id=="alt" and visited.t==10)
find(a,"Alt").action();assert(visited.id=="alt" and visited.t==36 and visited.m==4)
find(a,hero.name).action();assert(visited.id=="hero")
assert(not A.runs[alt] and #A.today(alt,4)==2)
assert(A.today(alt,1)[3].name=="Alt")
assert(#ns.issues==0)
print("PASS - account calendar, expiring valuables, lockouts, alt isolation and navigation")
""")

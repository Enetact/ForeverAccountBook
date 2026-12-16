"""Replay XP, hand-in, dungeon and pause boundaries through the Lua 5.1 collector."""
import ast
from pathlib import Path

from lupa.lua51 import LuaRuntime

here = Path(__file__).resolve().parent
src = here.parent / "ForeverAccountBook"
mock = ast.parse((here / "test_activity.py").read_text(encoding="utf8"))
lua = LuaRuntime(unpack_returned_tuples=True)
lua.execute(next(n.value for n in ast.walk(mock) if isinstance(n, ast.Constant)
                 and isinstance(n.value, str) and "function emit(event," in n.value))
needed = set("LootData BisData Access Goals Gear Collector Catalog Upgrades Planner Journey "
             "Insights QuestData Navigation Guide GuidePages Activity".split())
for name in (src / "ForeverAccountBook.toc").read_text(encoding="utf-8-sig").splitlines():
    path = src / name.strip()
    if path.suffix == ".lua" and path.stem in needed:
        lua.execute(path.read_text(encoding="utf-8-sig"), "ForeverAccountBook", lua.globals().ns)
        needed.remove(path.stem)
assert not needed

lua.execute(r"""
J,A=ns.Journey,ns.Activity
local o=observed
o.xp,o.max=0,10000
function IsInInstance() return inside,"party" end
function GetNumGroupMembers() return 5 end
function GetInstanceInfo() return "Test Keep" end
ns.LevelRoute={invalidate=function(reason)
    assert(reason=="scan" or reason=="tick")
    lastReason=reason
    local c=J.player()
    assert(c.updated==now and A.runs[c].lastAt==now)
    scans=(scans or 0)+1
end}
emit("ADDON_LOADED","ForeverAccountBook")
emit("PLAYER_LOGIN")
hero=J.player()
local c=hero
assert(scans>0 and lastReason=="scan")
local r=A.route(c,"start",{wing="East",mode="dungeon",label="East run",phase="travel"})
now=base+59
assert(not A.recent(c) and not A.pace(c))
now=base+60
assert(A.recent(c)==0 and A.pace(c)==0)
now=base+101
inside=true
emit("PLAYER_ENTERING_WORLD")
now=base+600
o.xp=2500
emit("QUEST_TURNED_IN",101,2500)
assert(lastReason=="scan")
emit("PLAYER_XP_UPDATE")
assert(lastReason=="tick")
local v,eta,left,span=A.recent(c)
assert(v==15000 and eta==1800 and left==7500 and span==600)
assert(A.pace(c)==15000 and A.recent(c,5)==30000 and A.recent(c,30)==15000)
assert(not A.recent(c,99))
assert(A.runs[c].questXP==2500 and A.runs[c].otherXP==0)
assert(r.rate==15000 and r.questXP==2500 and r.dungeonXP==2500)
assert(r.times.travel==101 and r.times.dungeon==499 and r.group==5)
local rows=A.leveling(c,1)
assert(find(rows,"Last 15 minutes").progress==2/3)
assert(find(rows,"Last 30 minutes").value=="15000 XP/h")
assert(find(rows,"Quest turn-ins").progress==1)
assert(find(rows,"Active route  •  East run").extra:find("In dungeon"))
now=base+601
inside=false
emit("PLAYER_ENTERING_WORLD")
A.route(c,"phase",{phase="wait"})
now=base+621
A.route(c,"pause")
now=base+801
o.xp=2600
emit("QUEST_TURNED_IN",102,100)
assert(A.route(c,"pause").seconds==621 and r.xp==2500 and r.quests==1)
assert(A.runs[c].questXP==2600 and r.times.wait==20)
A.route(c,"resume",{phase="quest"})
now=base+900
assert(A.recent(c,5)==1200)
o.xp=2800
emit("PLAYER_XP_UPDATE")
emit("QUEST_TURNED_IN",103,200)
assert(A.runs[c].questXP==2800 and r.questXP==2700 and r.quests==2)
assert(r.seconds==720 and r.times.quest==99 and r.times.dungeon==500)
assert(A.pace(c)==11200 and r.rate==13500 and r.dungeonRate==18000)
now=base+901
emit("QUEST_TURNED_IN",104,10)
emit("QUEST_TURNED_IN",105,15)
emit("QUEST_TURNED_IN",104,10)
o.xp=2825
emit("PLAYER_XP_UPDATE")
assert(r.quests==4 and r.questXP==2725 and A.runs[c].quests==5)
now=base+902
o.xp=2890
emit("QUEST_TURNED_IN",106,55)
assert(r.otherXP==65 and A.runs[c].otherXP==65)
now=base+903
o.xp=2910
emit("QUEST_TURNED_IN",107,"secret")
assert(r.otherXP==85 and r.xp==r.otherXP+r.questXP)
now=base+1201
assert(A.recent(c,5)==1020) -- Exact edge in the middle of a ten-second bucket.
now=base+1203
assert(A.recent(c,5)==0 and A.recent(c,15)>0)
emit("PLAYER_LOGOUT")
assert(r.seconds==1023 and r.paused)
now=now+6000
o.xp=8000
J.sessions[c]=nil
emit("PLAYER_LOGIN")
assert(A.route(c).reconnected and r.paused and r.seconds==1023)
assert(A.runs[c].xp==0 and not A.recent(c))
A.route(c,"resume")
now=now+60
o.xp=8050
emit("PLAYER_XP_UPDATE")
assert(A.runs[c].xp==50)
local report=A.route(c,"end")
assert(report.ended and report.interrupted and report.xp==2860 and report.seconds==1083)
assert(report.wing=="East" and report.mode=="dungeon" and report.group==5)
assert(not A.route(c,"end") and not A.route(c) and not c.levelRouteClock)
assert(#A.history(c)==1 and A.history(c)[1]==report)
for i=1,35 do
    A.route(c,"start",{label="Run "..i})
    now=now+10
    A.route(c,"end")
end
assert(#A.history(c)==30 and A.history(c)[30].label=="Run 6")
local alt={name="Alt"}
assert(not A.route(alt,"start") and not A.recent(alt) and #A.history(alt)==0)
print("PASS - 5/15/30 min, session and dungeon splits, hand-ins, active time, reload and bounded history")
""")

lua.execute(r"""
local c,o=hero,observed
local function scan(dt,level,xp,cap)
    now=now+dt
    o.level,o.xp,o.max=level,xp,cap
    emit("PLAYER_XP_UPDATE")
end
J.sessions[c]=nil
scan(1,35,980,1000)
local s=A.runs[c]
scan(60,36,980,1300)
assert(not A.recent(c) and not A.pace(c) and s.xp==0)
scan(1,36,10,1300)
assert(s.xp==30 and J.sessions[c].x==10 and not s.incomplete)
scan(1,36,3,1300)
assert(s.xp==30 and not A.recent(c))
scan(1,37,3,1400)
assert(s.xp==1323 and not s.incomplete)
scan(1,37,3,1400)
assert(s.xp==1323)
local r=A.route(c,"start")
scan(1,37,81,"secret")
assert(s.incomplete and r.incomplete and not A.pace(c) and not A.recent(c))
scan(1,37,91,1400)
scan(60,37,111,1400)
assert(not A.pace(c) and A.recent(c)==1200 and s.xp==1343)
scan(1,39,9,1700)
assert(not A.recent(c) and not r.rate)
scan(60,39,49,1700)
assert(A.recent(c)==2400 and s.xp==1383)
scan(1,39,4,1700)
scan(6,39,4,1700)
assert(not A.recent(c))
scan(60,39,7,1700)
assert(A.recent(c)==180)
for i=1,301 do scan(10,39,7+i,1700) end
local count=0
for k in pairs(s.buckets) do count=count+1 end
assert(count<=181 and A.recent(c,30)==360 and A.recent(c,5)==360)
J.sessions[c]=nil
scan(1,55,900,1000)
scan(60,55,1000,1000)
assert(not A.recent(c) and A.runs[c].xp==0)
scan(1,56,10,1000)
local _,eta,left=A.recent(c)
assert(not eta and not left and A.runs[c].xp==110)
scan(1,56,15,1400)
assert(A.runs[c].xp==115 and not A.runs[c].incomplete and select(3,A.pace(c))==1385)
J.sessions[c]=nil
scan(1,59,999,1000)
scan(60,60,0,0)
assert(A.runs[c].xp==1 and not A.recent(c) and not A.pace(c))
assert(not find(A.leveling(c,1),"Last 15 minutes"))
assert(#ns.issues==0)
print("PASS - both event orders, missing XP cap, delayed and skipped levels, recovery and level cap")
""")

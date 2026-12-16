"""Replay outdoor planning through 60, including a non-greedy zone choice."""
from pathlib import Path

from lupa.lua51 import LuaRuntime

root = Path(__file__).resolve().parents[1]
lua = LuaRuntime(unpack_returned_tuples=True)
lua.execute(r"""
ns={key="main",CurrentLanguage=function() return "enUS" end}
function CreateFrame() return {SetScript=function() end,RegisterEvent=function() end} end
C_Map={GetMapWorldSize=function() return 10000,10000 end}
local held,turned={},{}
C_QuestLog={IsOnQuest=function(id) return held[id] or false end,
    IsQuestFlaggedCompleted=function(id) return turned[id] or false end}
function setFlags(id,a,b) held[id]=a;turned[id]=b end
""")
for name in ("Gear", "QuestData", "LootData", "Access", "Planner", "Journey", "Navigation",
             "Guide", "QuestEligibility", "GuidePages", "Circuits", "RouteSolver", "QuestEffort", "LevelHorizon"):
    lua.execute((root / "ForeverAccountBook" / f"{name}.lua").read_text(encoding="utf8"),
                "ForeverAccountBook", lua.globals().ns)

lua.execute(r"""
local H,Q,E=ns.LevelHorizon,ns.Guide,ns.QuestEligibility
local c={level=31,raceToken="Scourge",class="PRIEST",faction="Horde",completed={},active={},
    zone="Stonetalon Mountains",fabPoint={map=1442,x=1,y=2}}
ForeverAccountBookDB={characters={main=c}}
local plan={slots=7,state={skip={}},tracked={},exclusions={},near=true,
    origin={map=1442,x=47.21,y=61.11},steps={},left=30,cost=10,speed=300,detour=2}
local function scan()
    plan.ctx=ns.Circuits.context(c,false)
    return H.build(c,plan,{})
end
local function validate(h)
    local seen,total,count={},0,0
    local level=c.level
    for _,b in ipairs(h.bands) do
        assert(b.lo==level and b.hi==math.min(60,level+4))
        level=b.hi
        local xp=0
        for _,id in ipairs(b.ids) do
            local q=ns.QuestIndex[id]
            assert(not seen[id] and q.min<=b.lo and q.observed and q.kind=="normal" and Q.allowed(c,q))
            assert(not plan.ctx.done[id] and not q.event and not q.repeatable and q.finish.map==b.map)
            xp=xp+E.projectXP(b.lo,q,plan.ctx.live[id])
            count=count+1;seen[id]=true
        end
        assert(b.xp==xp and #b.ids==b.count)
        total=total+xp
    end
    assert(level==60 and total==h.xp and count==h.count)
    assert(not c.guideWatch and c.fabPoint.x==1 and not c.levelPrefs and not plan.steps[1])
end
local t=os.clock()
local h=scan()
local elapsed=os.clock()-t
assert(#h.bands==8 and h.current.zone==c.zone and #h.alternatives>1 and h.best==h.bands[1])
assert(h.current.count>=3 and h.current.xp>0 and h.current.why:find("est. XP",1,true))
validate(h)
t=os.clock()
local warm=scan()
print(string.format("Level 31 replay: %.1f ms cold, %.1f ms warm, %d opening zones",
    1000*elapsed,1000*(os.clock()-t),#h.alternatives+1))
assert(warm.xp==h.xp and warm.best.id==h.best.id)
plan.slots=0
assert(not scan().best)
plan.slots=nil
assert(not scan().best)
plan.slots=7

-- A is better for a short trip. With the level 56 follow-up in B, going
-- straight to B saves the transfer at the start of the second range.
c.level=52
ns.QuestIDs={}
plan.origin={map=1,x=50,y=50}
local function point(map) return {map=map,x=50,y=50,zone=map==1 and "A" or "B"} end
local function add(id,map,lv,xp,props)
    local q={id=id,observed=true,name="Test "..id,level=lv,min=lv,kind="normal",xp=xp,
        starter="NPC "..id,startKind="npcs",starterID=id,start=point(map),finish=point(map)}
    for k,v in pairs(props or {}) do q[k]=v end
    ns.QuestIndex[id]=q
    ns.QuestIDs[#ns.QuestIDs+1]=id
    return q
end
C_Map.GetWorldPosFromMapPos=function(map,v)
    return 1,{x=3000*map+v.x*10000,y=v.y*10000}
end
local a=add(300001,1,52,1000)
local b=add(300002,2,52,1450)
assert(scan().best.id==a.id)
local future=add(300003,2,56,4000)
h=scan()
assert(h.best.id==b.id and h.current.id==a.id and h.alternatives[1]==h.current)
assert(h.best.travel==10 and h.best.minutes==23 and h.bands[2].travel==0)
assert(h.count==2 and h.xp==5450 and h.bands[2].id==future.id)
validate(h)
ns.QuestIDs[#ns.QuestIDs+1]=b.id
add(300004,2,56,8000,{parents={b.id},prev=b.id})
add(300005,2,56,8000,{parents={b.id,a.id}})
add(300006,2,56,8000,{faction="Alliance"})
add(300007,2,56,8000,{class="MAGE"})
add(300008,2,56,8000,{repReq="Check status"})
add(300009,2,56,8000,{min=0})
add(300010,2,56,8000,{max=55})
add(300011,2,56,8000,{race="Human"})
add(300012,2,56,8000,{kind="dungeon"})
add(300013,2,56,8000,{event=true})
add(300014,2,56,8000,{observed=false})
add(300015,2,56,8000,{min=60})
add(300016,2,56,8000,{repeatable=true})
add(300017,2,56,8000,{profession="Mining"})
add(300018,2,56,8000,{startItem=1})
add(300019,2,56,8000,{access="Key"})
add(300020,2,56,8000,{parents={300020}})
add(300021,2,56,8000,{excludes={400000}})
add(300022,2,56,nil)
add(300023,2,56,8000).finish.legacy=true
add(300024,2,56,8000).start.x=105
add(300025,2,56,8000,{objectives={point(1)}})
add(300026,2,56,8000)
add(300027,2,56,8000)
add(300028,2,56,8000)
add(300029,2,56,8000)
add(300030,2,56,8000)
add(300031,2,40,8000)
plan.state.skip[300026]=true;plan.exclusions.q300027=true
setFlags(300028,true,false);setFlags(300029,false,true)
c.completed={400000,300030}
h=scan()
assert(h.xp==5450 and h.count==2)
validate(h)
c.fabTurnins={{id=b.id}}
h=scan()
assert(h.best.id==a.id and h.bands[2].count==2 and h.xp==13000)
c.fabTurnins=nil
c.completed={400000,300030,b.id}
h=scan()
assert(h.best.id==a.id and h.bands[2].count==2 and h.xp==13000)
c.active={{id=a.id,title=a.name,done=true}}
setFlags(a.id,true,false)
plan.slots=0
h=scan()
assert(h.best.held==1 and h.best.count==1 and h.best.id==a.id and h.best.minutes==1)
assert(h.best.xp==1000 and h.best.travel==0)
-- A lone high-value turn-in with no measured travel cannot displace an
-- actual quest hub in the multi-level forecast.
local errand=add(310000,3,52,9000)
local work=add(310004,1,52,1800)
c.active={c.active[1],{id=errand.id,title=errand.name,done=true},
    {id=work.id,title=work.name,objectives={"[-] Task"}}}
work.objectives={point(1)}
setFlags(work.id,true,false);setFlags(errand.id,true,false)
local world=C_Map.GetWorldPosFromMapPos
C_Map.GetWorldPosFromMapPos=nil
h=scan()
assert(h.best.map==1 and not h.best.handinsOnly)
assert(h.alternatives[1].handinsOnly and h.alternatives[1].partial)
C_Map.GetWorldPosFromMapPos=world

-- Shared kill credit, quest upgrade and personal timings. Never add a
-- speculative gear bonus to XP, and never transfer today's samples to 56.
ns.QuestIDs={}
c.active={};c.completed={}
plan.slots=10
local one=add(310001,1,52,2000)
local two=add(310002,1,52,2300)
add(310003,1,56,4200)
plan.ctx=ns.Circuits.context(c,false)
plan.ctx.best[one.id]={verdict="Upgrade",gain=20}
ns.QuestEffort.estimate=function(player,q)
    if player~=c then return {} end
    local xp=q==one and 300 or 400
    return {minutes=3,groups={[15]={xp=xp}},killXP=xp}
end
h=scan()
assert(h.best.gains==1 and h.best.killXP==400 and h.best.minutes==8 and h.best.xp==4300)
assert(h.bands[2].killXP==0 and h.bands[2].minutes==13 and h.xp==8500)
plan.origin=nil
assert(scan().best.partial and not scan().best.travel)
c.active={{id=one.id}}
assert(not H.build(c,plan,{}).best)
c.level=60
assert(#scan().bands==0 and not scan().best)
""")
print("Horizon passed real atlas, XP projection, zone transitions, gates, uncertainty and deduplication checks.")

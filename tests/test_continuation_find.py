"""Exercise automatic post-hand-in discovery without a game client or player data."""
from pathlib import Path

from lupa.lua51 import LuaRuntime

root = Path(__file__).resolve().parents[1]
lua = LuaRuntime(unpack_returned_tuples=True)
lua.execute(r"""
ns={key="main",CurrentLanguage=function() return "enUS" end}
function CreateFrame()
    latest={SetScript=function(self,key,fn) self[key]=fn end,RegisterEvent=function() end}
    return latest
end
C_Map={GetMapWorldSize=function() return 6000,6000 end}
function issecretvalue(v) return v=="SECRET" end
function UnitGUID(unit) if unit=="npc" then return guid end end
function InCombatLockdown() return combat end
function IsInInstance() return inside end
local held,turned={},{}
capacity=30;occupied=0
C_QuestLog={IsOnQuest=function(id) return held[id] or false end,
    IsQuestFlaggedCompleted=function(id) return turned[id] or false end,
    GetMaxNumQuestsCanAccept=function() return capacity end,
    GetNumQuestLogEntries=function() return occupied,occupied end}
C_GossipInfo={GetAvailableQuests=function() return offers end}
function setFlags(id,a,b) held[id]=a;turned[id]=b end
function event(kind,id,quest) listener:OnEvent(kind,id,quest) end
""")
for name in ("Gear", "QuestData", "LootData", "Access", "Planner", "Journey", "Navigation",
             "Guide", "QuestEligibility", "GuidePages", "Circuits", "RouteSolver", "QuestEffort", "LevelHorizon"):
    lua.execute((root / "ForeverAccountBook" / f"{name}.lua").read_text(encoding="utf8"),
                "ForeverAccountBook", lua.globals().ns)
    if name == "QuestEligibility":
        lua.execute("listener=latest")

lua.execute(r"""
local E,C=ns.QuestEligibility,ns.Circuits
local personal={map=1442,x=12,y=24,label="Keep this"}
local c={level=31,raceToken="Troll",class="PRIEST",faction="Horde",completed={},active={},
    zone="Stonetalon Mountains",fabPoint=personal}
ForeverAccountBookDB={characters={main=c}}
local s={slots=30,state={skip={}},tracked={},exclusions={},review={},near=false,progression=true,
    origin={map=1442,x=47.21,y=61.11},steps={},left=60,cost=0,speed=300,detour=2,analyze=true}
local function refresh()
    s.ctx=C.context(c,false)
end
local function check(id)
    refresh()
    return E.continuation(c,s,id)
end
local function follow(id)
    refresh()
    return E.followups(c,s,id)
end
-- A removed parent and an unclaimed reward both leave the chain locked.
event("QUEST_REMOVED",1087);c.active={}
assert(not follow(1087))
c.active={{id=1087,done=true}}
setFlags(1087,true,false)
assert(not follow(1087))
c.active={};setFlags(1087,false,true)
assert(not follow(1087))
c.fabTurnins={{id=1087,at=42}}
local h=check(1087)
assert(h.kind=="giver" and h.sameGiver and h.id==1088 and h.title:find("Braelyn"))
assert(h.detail:find("Ordanus") and h.label=="Map giver")
assert(h.p~=ns.QuestIndex[h.id].start and E.currentSuggestion(c,s,h))
s.state.skip[h.id]=true
assert(not E.currentSuggestion(c,s,h) and not follow(1087))
s.state.skip[h.id]=nil;s.exclusions.q1088=true
assert(not follow(1087));s.exclusions={}
capacity=0;assert(not E.currentSuggestion(c,s,h));capacity=30
combat=true;assert(not E.currentSuggestion(c,s,h));combat=false
inside=true;assert(not E.currentSuggestion(c,s,h));inside=false
s.origin.x=35;assert(not follow(1087));s.origin.x=47.21
guid="Creature-0-1-2-3-4198-ABCD"
offers={{questID=1088},{questID="SECRET"}};event("GOSSIP_SHOW")
assert(not E.currentSuggestion(c,s,h))
local offered=follow(1087)
assert(offered.kind=="offer" and offered.id==1088 and not offered.p)
assert(E.currentSuggestion(c,s,offered))
local rev=E.discoveryRevision(c)
event("GOSSIP_SHOW")
assert(E.discoveryRevision(c)==rev)
event("GOSSIP_CLOSED")
assert(not E.currentSuggestion(c,s,offered))
assert(E.discoveryRevision(c)>rev)
-- A decline remains in force through a table rebuild and unrelated NPC.
c.completed={1087};E.missing(c,1088);c.completed={1087}
guid="Creature-0-1-2-3-11860-ABCD";offers={{questID=6282}}
event("GOSSIP_SHOW");event("GOSSIP_CLOSED")
assert(not follow(1087))
E.restore(c,1088)
assert(follow(1087).id==1088)
event("QUEST_ACCEPTED",1,1088)
assert(not follow(1087))
event("QUEST_REMOVED",1088);c.active={}
assert(not follow(1087))
offers={{questID=1088}};event("GOSSIP_SHOW")
assert(follow(1087).kind=="offer")
event("GOSSIP_CLOSED")
c.completed={6282};assert(not follow(6282))
s.elite=true;assert(follow(6282).id==6283);s.elite=false
c.completed={1109};s.origin={map=1458,x=48.68,y=68.88}
h=follow(1109)
assert(h and h.id==1113 and h.reason:find("Scarlet Monastery"))
s.origin={map=1442,x=47.21,y=61.11}
c.completed={6393};c.fabTurnins=nil;c.questRead="partial"
c.active={{id=123456,title="Unknown",partial=true}}
setFlags(123456,true,false);occupied=1
refresh()
-- Cancelling a yielded search never exposes a partial atlas index.
local cancelled=coroutine.create(function()
    E.continuation(c,s,6393,function() coroutine.yield() end)
end)
assert(coroutine.resume(cancelled) and coroutine.status(cancelled)=="suspended")
local calls=0
h=E.continuation(c,s,6393,function() calls=calls+1 end)
assert(h.kind=="giver" and not h.sameGiver and h.id~=6393 and #h.leads>=2)
assert(h.reason:find("unavailable") and calls>20 and E.currentSuggestion(c,s,h))
assert(c.fabPoint==personal and not c.guideWatch and #s.steps==0)
setFlags(h.id,"SECRET",false);assert(not E.currentSuggestion(c,s,h));setFlags(h.id,false,false)
c.questRead="unavailable";assert(check(6393).kind=="check");c.questRead=nil
s.slots=0;assert(check(6393).kind=="full")
s.slots=nil;assert(check(6393).kind=="log")
s.slots=29;s.inside=true;assert(check(6393).kind=="check");s.inside=false
c.active[1].done=true;assert(check(6393).status=="turnin")
c.active={};occupied=0;assert(E.continuation(c,s,6393).kind=="check")
refresh()
local changed=false
h=E.continuation(c,s,6393,function()
    if not changed then event("QUEST_REMOVED",6393);changed=true end
end)
assert(changed and h.kind=="check")
local slices=0
local horizon=ns.LevelHorizon.build(c,s,{},function() slices=slices+1 end)
assert(horizon.best and slices>30)
-- A child must be eligible in its own right. Hidden first branch, future
-- level, ambiguous prerequisite, live offer and text-only sibling.
ns.QuestIDs={}
local function add(id,extras)
    local q={id=id,observed=true,name="Quest "..id,level=31,min=20,kind="normal",
        starter="Shared",starterID=123,startKind="npcs",zone=c.zone,xp=1600,
        start={map=1442,x=47.21,y=61.11},finish={map=1442,x=47.21,y=61.11}}
    for k,v in pairs(extras or {}) do q[k]=v end
    ns.QuestIDs[#ns.QuestIDs+1]=id;ns.QuestIndex[id]=q
    return q
end
local parent=add(40000,{finisherID=123,finishKind="npcs",children={40001,40002,40003,40004,40005}})
add(40001,{parents={40000},faction="Alliance"})
add(40002,{parents={40000},min=32})
add(40003,{parents={40000,40005}})
local text=add(40004,{parents={40000}});text.start=nil
local mapped=add(40005,{parents={40000},xp=2500})
c.completed={40000}
h=check(40000)
assert(h.sameGiver and h.id==40005 and h.p and E.currentSuggestion(c,s,h))
s.state.skip[40005]=true
h=check(40000)
assert(h.sameGiver and h.id==40004 and not h.p and h.label=="Quest info" and E.currentSuggestion(c,s,h))
offers={{questID=40002},{questID=40004}};event("GOSSIP_SHOW")
h=follow(40000)
assert(h.kind=="offer" and h.id==40004)
event("GOSSIP_CLOSED");E.missing(c,40004)
assert(not follow(40000))
assert(check(40000).kind=="zone")
s.tracked[40002]=true
s.review={{id=40002,goal=40002,status="blocked",why="Needs level 32"}}
assert(check(40000).kind=="blocked")
s.state.skip[40005]=nil
s.review={};s.tracked={}
local single=add(40006,{starterID=456,xp=2510})
ns.QuestIDs={unpack(ns.QuestIDs)}
assert(check(nil).id==single.id)
add(40007,{xp=1000})
ns.QuestIDs={unpack(ns.QuestIDs)}
h=check(nil)
assert(h.id==mapped.id and #h.leads[1].also==1 and h.leads[1].value.xp==2500)
assert(c.fabPoint==personal and #s.steps==0 and not c.guideWatch)
""")
print("PASS - hand-in branches, preview evidence, cancellation, partial log, hub preferences and no waypoint changes")

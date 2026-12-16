"""Replay real and synthetic Forever quest gates in Lua 5.1, with no live client."""
from pathlib import Path
import runpy

from lupa.lua51 import LuaRuntime

root = Path(__file__).resolve().parents[1]
# A clean-install test tree contains only tests and packaged addon assets.
audit_path = root / "tools" / "audit_quests.py"
if audit_path.is_file():
    audit = runpy.run_path(str(audit_path))
    report = audit["audit"]()
    audit["verify"](report)
    assert report["totals"]["wings"] == 34
    assert report["counts"]["conflicting_minimum"] == 17
    assert report["counts"]["orphan_parent"] == report["counts"]["orphan_child"] == report["counts"]["loops"] == 0
    print("Quest data gates and links match the reviewed 6,863 quest / 435 dungeon quest snapshot.")

lua = LuaRuntime(unpack_returned_tuples=True)
lua.execute(r"""
ns={key="main",CurrentLanguage=function() return "enUS" end}
function GetServerTime() return 1000 end
function issecretvalue(v) return v=="SECRET" end
function UnitGUID(unit) if unit=="npc" then return guid end end
function CreateFrame()
    local t={events={}}
    function t:RegisterEvent(v) self.events[v]=true end
    function t:SetScript(k,fn) self[k]=fn end
    latest=t
    return t
end
function emit(event,k)
    assert(listener.events[event])
    listener:OnEvent(event,k)
end
function GetQuestID() return detail end
C_GossipInfo={GetAvailableQuests=function() return offers end}
C_QuestLog={
    GetMaxNumQuestsCanAccept=function() return maxQ end,
    GetNumQuestLogEntries=function() return entries,total end
}
""")
for name in ("Gear", "QuestData", "LootData", "Access", "Planner", "Journey", "Navigation",
             "Guide", "QuestEligibility", "GuidePages", "Circuits"):
    lua.execute((root / "ForeverAccountBook" / f"{name}.lua").read_text(encoding="utf8"),
                "ForeverAccountBook", lua.globals().ns)
    if name == "QuestEligibility":
        lua.execute("listener=latest")

lua.execute(r"""
local E,Q,C,N=ns.QuestEligibility,ns.Guide,ns.Circuits,ns.Nav
local c={name="Main",level=29,raceToken="Scourge",faction="Horde",class="PRIEST",completed={},active={}}
local alt={name="Alt",level=35,faction="Horde",class="PRIEST",completed={1109},active={}}
ForeverAccountBookDB={characters={main=c,other=alt}}
local changes=0
ns.LevelRoute={current=function() end,invalidate=function(s) assert(s=="offer");changes=changes+1 end}
N.refresh=function() end
N.questPoint=function() end
local function resolve(id) return E.resolve(Q.context(c),id) end
local function expect(id,status,target,why)
    local e=resolve(id)
    assert(e.status==status and e.id==(target or id) and e.goal==id and e.q.id==e.id,
        id.." got "..e.status.." @"..e.id.." "..e.reason)
    assert(type(e.eligible)=="boolean" and e.eligible==(status=="offer" or status=="objective" or status=="turnin"))
    assert(not why or e.reason:find(why,1,true),e.reason)
    return e
end
local function offer(id)
    offers={{questID=id},{questID="SECRET"},{questID=0},{questID=id},{title="Same name",questID="1113"}}
    emit("GOSSIP_SHOW")
end
local function close() emit("GOSSIP_CLOSED") end
local function point(n) return {map=1458,x=n,y=23} end
local queue={1113}
c.routeQuests=queue
local manual=point(88)
c.fabPoint=manual
maxQ,entries,total=20,26,19
local free,maximum=E.capacity(c)
assert(free==1 and maximum==20 and not E.capacity(alt))
offer(1113)
expect(1113,"blocked",1109,"Needs level 30")
Q.follow(c,1113)
assert(c.fabPoint==manual and not c.guideWatch and c.routeQuests==queue and #queue==1)
assert(not C.resolve(C.context(c),ns.QuestIndex[1113],{leads=true}))
c.level=31
expect(1048,"blocked",nil,"Needs level 33")
expect(1113,"lead",1109)
c.active={{id=1109,title="Guano",done=false,objectives={"[-] Guano 0/1"}}}
expect(1113,"objective",1109)
assert(not Q.destination(Q.context(c),ns.QuestIndex[1113]))
Q.follow(c,1113)
assert(c.fabPoint==manual)
c.active[1].done=true
expect(1113,"turnin",1109,"Turn in Guano")
assert(Q.follow(c,1113) and c.guideWatch==1113 and c.fabPoint.y==68.88)
emit("QUEST_TURNED_IN",1109)
assert(not c.fabPoint)
expect(1113,"unknown",1109)
c.active={};c.fabTurnins={{id=1109,at=1000}}
expect(1113,"lead")
Q.update(c)
assert(not c.fabPoint)
assert(not C.resolve(Q.context(c),ns.QuestIndex[1113],{}))
local lead=C.resolve(Q.context(c),ns.QuestIndex[1113],{leads=true})
assert(lead.preview and lead.stage=="Preview giver")
assert(not N.set(c,point(55),1113))
guid="Creature-0-1-2-3-2055-ABCD"
offer(1113)
expect(1113,"offer")
assert(#E.offers(c)==1 and E.offers(c)[1]==1113 and #E.offers(alt)==0)
assert(not E.resolve(Q.context(alt),1113).eligible)
guid="Creature-0-1-2-3-3446-ABCD"
expect(1113,"lead")
assert(#E.offers(c)==0)
guid=nil
detail=1113;emit("QUEST_DETAIL")
expect(1113,"offer")
total=20;expect(1113,"blocked",nil,"full")
total=21;expect(1113,"unknown",nil,"space")
total="SECRET";assert(not E.capacity(c))
total=nil;expect(1113,"unknown")
entries,total=1,1
assert(E.capacity(c)==19)
C_QuestLog.IsOnQuest=function() return true end
expect(1113,"unknown")
C_QuestLog.IsOnQuest=nil
expect(1113,"offer")
emit("QUEST_FINISHED")
expect(1113,"lead")
offer(1221)
expect(1113,"lead")
expect(1221,"offer")
emit("QUEST_ACCEPTED",1221)
expect(1221,"lead")
assert(changes>5)
E.missing(c,1221);expect(1221,"blocked",nil,"Not offered")
assert(E.resolve(Q.context(alt),1221).status=="lead")
E.restore(c,1221);expect(1221,"lead")
E.missing(c,1221);c.level=33;expect(1221,"lead")
expect(1048,"lead")
offer(1048);expect(1048,"offer")
c.completed={1109,2841}
offer(2842);expect(2842,"unknown",nil,"Conflicting")
offer(6383);expect(6383,"unknown",nil,"branches")
c.active={{id=6383,title="Ashenvale",done=true}}
expect(6383,"turnin")
emit("QUEST_REMOVED",6383)
expect(6383,"unknown")
c.active={}
expect(6383,"unknown")
assert(not Q.context(c).done[6383])
close()

local function fake(id,parents,mode)
    local q={id=id,name="Synthetic "..id,parents=parents,parentMode=mode,min=10,level=30,observed=true,
        start=point(10),finish=point(30),objectives={{map=1458,x=12,y=51,line=1},{map=1458,x=26,y=44,line=2}}}
    ns.QuestIndex[id]=q
    return q
end
local first=fake(80101)
local left=fake(80102,{first.id})
local right=fake(80103,{first.id})
local all=fake(80104,{left.id,right.id},"all")
local either=fake(80105,{left.id,right.id},"any")
local choice=fake(80106,{left.id,right.id},"exclusive")
local story=fake(80107,{first.id},"suggested")
c.completed={}
c.active={{id=first.id,title="First",objectives={"[+] Collected","[-] Explore"}}}
assert(expect(all.id,"objective",first.id).nodes==4)
assert(Q.destination(Q.context(c),all).x==26)
assert(not E.canFollowAt(c,first.id,first.objectives[1]))
assert(E.canFollowAt(c,first.id,first.objectives[2]))
assert(not E.canFollowAt(c,all.id,all.start))
assert(E.canFollowAt(c,all.id,first.objectives[2]))
assert(E.canFollowAt(c,all.id,{map=1458,x=26,y=44}))
assert(not E.canFollowAt(c,all.id,all.objectives[2]))
assert(not E.canFollowAt(c,all.id,first.objectives[1]))
assert(Q.follow(c,all.id) and c.guideWatch==all.id and c.fabPoint.x==26)
expect(story.id,"lead")
all.min=44
expect(all.id,"objective",first.id)
all.faction="Alliance";expect(all.id,"blocked",nil,"Other character");all.faction=nil;all.min=10
c.completed={first.id,left.id}
c.active={{id=right.id,done=true}}
expect(all.id,"turnin",right.id)
expect(either.id,"lead")
expect(choice.id,"unknown")
c.active={}
expect(all.id,"lead",right.id)
expect(choice.id,"lead")
c.completed={first.id,left.id,right.id}
expect(all.id,"lead")
expect(choice.id,"unknown")
all.excludes={right.id}
expect(all.id,"blocked",nil,"Exclusive")
local circular=fake(80111,{80112})
fake(80112,{80111})
local orphan=fake(80113,{80555})
expect(circular.id,"unknown",nil,"loop")
expect(orphan.id,"unknown",80555,"Missing")
for k=81000,81051 do fake(k,{k+1}) end
expect(81000,"unknown",81049,"depth")
local wide=fake(81999,{},"all")
for k=82000,82119 do fake(k);wide.parents[#wide.parents+1]=k end
expect(wide.id,"unknown",82119,"limit")
local restricted=fake(83000)
local id=restricted.id
restricted.min=0
expect(id,"unknown")
restricted.min=10;restricted.max=30
expect(id,"blocked")
restricted.max=nil;restricted.race="Undead";restricted.class="MAGE"
expect(id,"blocked")
restricted.class=nil;restricted.race="Tauren"
expect(id,"blocked")
restricted.race="Undead";restricted.repReq="Argent Dawn 3000"
expect(id,"unknown")
c.reps={{name="Argent Dawn",absolute=2999}}
expect(id,"blocked")
c.reps[1].absolute=3000
expect(id,"lead")
restricted.event=true
expect(id,"unknown")
offer(id);expect(id,"offer")
restricted.startItem=99
c.bank={{id=99,count=1}}
expect(id,"blocked",nil,"bank")
c.bags={{id=99,count=1}}
expect(id,"offer")
restricted.profession="Mining";restricted.skill=100
expect(id,"unknown")
c.skills={{name="Mining",rank=87}}
expect(id,"blocked")
c.skills[1].rank=100
restricted.access="Key"
expect(id,"unknown")
c.access={Key=true}
expect(id,"offer")
restricted.repeatable=true
c.completed={id}
c.fabTurnins={{id=id,cycle="daily",untilTime=1001}}
expect(id,"blocked",nil,"reset")
c.fabTurnins[1].untilTime=1000
expect(id,"offer")
close();restricted.event=nil
expect(id,"lead")
c.fabTurnins={}
expect(id,"unknown")
c.active={{id=id,title="Fresh repeat",done=false}}
expect(id,"objective")
C_QuestLog.IsOnQuest=function() error("hidden") end
expect(id,"unknown")
C_QuestLog.IsOnQuest=nil
alt.active={{id=id,title="Alt quest",done=true}}
C_QuestLog.IsOnQuest=function() error("never query the current player for an alt") end
local saved=E.resolve(Q.context(alt),id)
assert(saved.status=="turnin" and not saved.eligible and not Q.follow(alt,id))

-- Verify the direction against a changing live log without replacing the
-- collector snapshot. One NPC gives and receives this quest.
local route=fake(83001)
route.start=point(30)
route.objectives[1].count=5
route.objectives[2].count=8
local live={id=route.id,title=route.name,done=false,objectives={"[-] First 1/5","[-] Second 1/8"}}
c.active={live};c.completed={}
local on,ready,flag=true,false,false
local steps={{finished=false,numFulfilled=1,numRequired=5},{finished=false,numFulfilled=2,numRequired=8}}
C_QuestLog.IsOnQuest=function(k) return k==route.id and on or false end
C_QuestLog.IsComplete=function() return ready end
C_QuestLog.IsQuestFlaggedCompleted=function() return flag end
C_QuestLog.GetQuestObjectives=function() return steps end
local pin
N.questPoint=function()
    if pin then return {map=pin.map,x=pin.x,y=pin.y} end
end
assert(Q.follow(c,route.id) and c.fabPoint.x==12)
pin=route.objectives[1]
steps[1].finished=true
Q.update(c)
assert(c.fabPoint.x==26 and not E.canFollowAt(c,route.id,route.objectives[1]))
assert(E.canFollowAt(c,route.id,route.objectives[2]))
pin=route.finish
Q.update(c)
assert(c.fabPoint.x==26 and not E.canFollowAt(c,route.id,route.finish))
-- Two objectives share coordinates but represent different lines.
route.objectives[2].x=12;route.objectives[2].y=51
pin=route.objectives[2]
assert(not E.canFollowAt(c,route.id,route.objectives[1]) and E.canFollowAt(c,route.id,route.objectives[2]))
route.objectives[2].x=26;route.objectives[2].y=44
-- A missing, reordered, secret or already full line never authorizes the old pin.
steps[2].numRequired=99
Q.update(c)
assert(not c.fabPoint and c.guideWatch==route.id)
steps[2].numRequired=8;steps[2].numFulfilled=8
assert(not Q.destination(Q.context(c),route))
steps[2]="SECRET"
assert(not Q.destination(Q.context(c),route))
steps[2]=nil
assert(not Q.destination(Q.context(c),route))
steps[2]={finished=false,numRequired=8,numFulfilled=4}
ready=true
Q.update(c)
assert(c.fabPoint.x==30 and not live.done)
assert(E.canFollowAt(c,route.id,route.finish) and not E.canFollowAt(c,route.id,route.start))
assert(not E.canFollowAt(c,route.id,route.objectives[2]))
ready=false;pin=nil
Q.update(c)
assert(c.fabPoint.x==26)
ready="SECRET";Q.update(c);assert(not c.fabPoint)
ready=false;Q.update(c);assert(c.fabPoint.x==26)
flag=true;Q.update(c);assert(not c.fabPoint)
flag=false;Q.update(c);assert(c.fabPoint.x==26)
on=false;Q.update(c);assert(not c.fabPoint and not Q.follow(c,route.id))
on=true;Q.update(c);assert(c.fabPoint.x==26)
local old=Q.context(c)
emit("QUEST_REMOVED",route.id)
assert(not c.fabPoint and not E.canFollowAt(c,route.id,route.objectives[2]))
c.active={}
assert(not E.resolve(old,route.id).eligible and not Q.destination(old,route))
-- Missing live APIs use the recorded line and count, never an absent line.
C_QuestLog.IsOnQuest=nil;C_QuestLog.IsComplete=nil;C_QuestLog.GetQuestObjectives=nil
c.active={{id=route.id,title=route.name,objectives={"[+] First 5/5"}}}
assert(not Q.destination(Q.context(c),route))
c.active[1].objectives[2]="[-] Second 0/4"
assert(not Q.destination(Q.context(c),route))
c.active[1].objectives[2]="[-] Second 0/8"
assert(Q.destination(Q.context(c),route).x==26)
c.active={};offer(route.id)
N.here=function() return {map=1413,x=64,y=21} end
assert(Q.follow(c,route.id) and c.fabPoint.map==1413 and c.fabPoint.x==64)
close();assert(not c.fabPoint)
""")
print("Eligibility, chain gates, live objective lines, stale waypoints, hand-ins, offers and alts passed.")

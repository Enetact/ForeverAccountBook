"""Exercise the dashboard, live-offer events, analyzer, route handoff and solver in Lua 5.1."""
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
function IsInInstance() return inside or false end
function IsInGroup() return size>1 end
function GetNumGroupMembers() return size end
function IsInRaid() return false end
function UnitLevel() return 31 end
function GetServerTime() return 1797183546 end
function IsControlKeyDown() return false end
size=1;map=1442;px=.4721;py=.6111;maxLog=30
C_Map={GetBestMapForUnit=function() return map end,
 GetMapInfo=function() return {name=map==1442 and "Stonetalon Mountains" or "The Barrens"} end,
 GetPlayerMapPosition=function() return {x=px,y=py} end,GetMapWorldSize=function() return 6000,6000 end}
C_QuestLog.IsComplete=nil
C_QuestLog.GetMaxNumQuestsCanAccept=function() return maxLog end
C_QuestLog.GetNumQuestLogEntries=function() return occupied or 0,occupied or 0 end
C_GossipInfo={GetAvailableQuests=function() return offers end}
""")
for file in (src / "ForeverAccountBook.toc").read_text(encoding="utf8").splitlines():
    if file.endswith(".lua"):
        lua.execute((src / file).read_text(encoding="utf8"), "ForeverAccountBook", lua.globals().ns)
lua.execute(r"""
ForeverAccountBookDB={characters={},ui={},schema=1}
emit("ADDON_LOADED","ForeverAccountBook");emit("PLAYER_LOGIN");emit("PLAYER_ENTERING_WORLD")
local c,P,R,A,Y=ns.Journey.player(),ns.Planner,ns.LevelRoute,ns.Activity,ns.QuestAnalysis
local cmd=SlashCmdList.FOREVERACCOUNTBOOK
local function clean()
    assert(#ns.issues==0,ns.issues[1] and ns.issues[1].section.." • "..ns.issues[1].message)
end
local function click(b,mouse)
    assert(b and b:visible(),"control hidden")
    b:run("OnEnter");b:run("OnLeave");b:run("OnClick",mouse or "LeftButton");clean()
end
local function row(i) return ForeverAccountBookWindow.coachList.cards[i] end
c.level=31;c.class="PRIEST";c.faction="Horde";c.raceToken="Troll";c.zone="Stonetalon Mountains"
c.active={};c.completed={};c.access={};c.lockouts={};c.coachMinutes=60
c.levelPrefs={style="Prepare"};c.dungeonChoice="Wailing Caverns"
local saved={map=1442,x=38,y=62,label="Personal"}
c.fabPoint=saved
cmd("guide")
local f=ForeverAccountBookWindow
click(f.analyze)
assert(P.analysis and P.analysis.c==c and f.head:GetText()=="Quest analysis")
assert(c.fabPoint==saved and not A.route(c) and #P.analysis.leads>=3)
assert(not P.analysis.plan.steps[1] and row(1).record.name:find("Check "))
assert(P.analysis.plan.progression and not P.analysis.plan.near)
assert(P.analysis.horizon.bands[1].lo==31 and P.analysis.horizon.bands[8].hi==60)
click(f.action)
assert(P.mode==5 and f.head:GetText()=="Road to 60")
click(row(1));assert(P.mode==6 and row(2).record)
click(row(1));assert(P.mode==5)
for i=1,4 do click(f.filters[i]);assert(row(1).record and f.filters[i].cap:GetText()==Y.tabs[i]) end
click(f.tools[2])
click(row(1),"RightButton");assert(not P.analysis)
click(f.back);assert(P.analysis and P.mode==2)
offers={{questID=6282},{questID=86576}}
emit("GOSSIP_SHOW")
cmd("analyse");clean()
local a=P.analysis
assert(#a.offered==2 and a.plan.steps[1].stage=="Pick up" and a.plan.xp==0)
click(f.filters[2]);assert(row(1).record.name:find("Available now"))
click(f.filters[1]);emit("GOSSIP_CLOSED")
click(row(1))
assert(not A.route(c) and P.analysis.notice and c.fabPoint==saved)
local function quest(id,done,text)
    return {id=id,done=done,title=ns.QuestIndex[id].name,objectives={text or "[-] Task 0/1"}}
end
c.active={quest(6393,false,"[-] Incendrites 0/10"),quest(1087,true)}
occupied=2
cmd("analyze");clean()
a=P.analysis
assert(#a.ready==1 and #a.plan.steps==2 and a.plan.totalXP==2800)
assert(row(1).record.value=="Start route" and row(1).record.step==1)
assert(row(2).record.step==2 and (row(1).record.note..row(2).record.note):find("Incendrites"))
local target=a.plan.steps[1].id==6393 and 1 or 2
assert(row(target).record.note:find("Collect Incendrites") and row(target).record.note:find("10 left"))
click(row(target),"RightButton")
assert(P.mode==7 and f.head:GetText()=="How to do this step" and not A.route(c))
assert(row(1).record.note:find("10 left") and row(2).record.value=="Show map")
assert(row(3).record.note:find("0/10") and row(5).record.name:find("Tsunaman"))
assert(row(4).record.kind=="Source unknown" and row(5).record.kind=="Later" and row(6).record.value=="XP & loot")
local inspected,selection=0,1087
function GetQuestLogQuestText() inspected=inspected+1;return "Look near the rocks.","Find the fire elementals." end
C_QuestLog.GetSelectedQuest=function() return selection end
ns.ShowQuestAnalysis(a,7);assert(inspected==0)
selection=6393;ns.ShowQuestAnalysis(a,7);clean()
assert(inspected>0 and row(4).record.note:find("fire elementals") and row(4).record.extra:find("rocks"))
C_QuestLog.GetSelectedQuest=nil;GetQuestLogQuestText=nil
click(row(1));assert(P.mode==1)
click(row(3));assert(P.mode==7 and P.analysis.focus==1)
click(row(1));assert(P.mode==1 and c.fabPoint==saved)
local task={id=1,stage="Objective",q={objectives={
    {name="Leaves",kind="item",count=10,map=1442,x=50,y=60},
    {name="Wolves",kind="monster",count=12,map=1442,x=30,y=40}}},p={map=1442,x=30,y=40}}
local live={id=1,objectives={"[-] Leaves 4/10","[-] Wolves 3/12"},counts={[2]={have=8,need=12}}}
assert(Y.instruction({active={live}},task)=="Defeat Wolves  •  4 left")
live.counts[2].have=12
assert(not Y.instruction({active={live}},task):find("Wolves"))
live.counts[2].need=15
assert(not Y.instruction({active={live}},task):find("left"))
local moved={id=1,stage="Objective",q={objectives={task.q.objectives[1]}},p={map=1442,x=52,y=61}}
live.objectives={"[-] 4/10 Leaves"}
assert(Y.instruction({active={live}},moved)=="Collect Leaves  •  6 left")
live.objectives={"[-] 4/10 Berries"}
assert(Y.instruction({active={live}},moved)=="4/10 Berries")
click(f.filters[4]);click(row(2))
for _,b in ipairs(f.menu.entries) do
    if b.choice and b.choice.name=="Assume 25% per kill" then click(b);break end
end
assert(P.analysis.rate==25 and P.mode==4)
local found
for _,v in ipairs(P.analysis.plan.steps) do
    if v.id==6393 then found=v.effort.assumed and v.effort.kills==40 and v.work==20 end
end
assert(found and P.analysis.plan.killXP==0)
click(f.filters[1]);click(row(1))
assert(R.current(c) and R.owns(c) and R.current(c).analyze and not P.analysis)
assert(c.levelPrefs.style=="Prepare" and c.dungeonChoice=="Wailing Caverns")
local trip=A.route(c)
Y.openStep(c,R.current(c).steps[1]);clean()
assert(P.mode==7 and P.analysis.trip==R.current(c))
click(row(1));assert(A.route(c)==trip and not P.analysis)
click(f.analyze);assert(f.tools[1].main:GetText()=="View trip")
click(f.tools[1]);assert(A.route(c)==trip and R.owns(c))
cmd("level pause");cmd("analyze");click(f.tools[1])
assert(A.route(c)==trip and trip.paused and not R.owns(c))
cmd("analyze");assert(row(1).record.value=="Resume")
click(row(1));assert(A.route(c)==trip and not trip.paused and R.owns(c))
cmd("level end");assert(c.fabPoint.label=="Personal")
occupied=30;cmd("analyze")
assert(#P.analysis.leads==0 and P.analysis.reason:find("full"))
click(f.filters[2]);assert(row(2).record.name:find("Turn in"))
occupied=1;c.active={quest(6393)}
cmd("analyze");combat=true;click(f.tools[1])
assert(not A.route(c) and not R.owns(c))
combat=false;inside=true;cmd("analyze");assert(P.analysis.plan.inside and #P.analysis.plan.steps==0)
inside=false;map=1413;px=.431;py=.902;c.zone="The Barrens"
c.active={quest(1109),quest(1102)};occupied=2
cmd("analyze");clean()
assert(not P.analysis.dungeon.recommend and P.analysis.dungeon.held==2)
size=5;cmd("analyze")
assert(P.analysis.dungeon.recommend and P.analysis.plan.visit)
click(f.filters[3]);assert(row(1).record.name=="Razorfen Kraul")
size=4;click(f.tools[1]);assert(not R.current(c) and P.analysis.notice)
size=5;click(f.analyze);click(f.tools[1])
assert(A.route(c).wing=="Razorfen Kraul" and c.dungeonChoice=="Wailing Caverns")
R.invalidate("scan");assert(R.current(c).wing.name=="Razorfen Kraul")
cmd("level pause");cmd("level resume")
assert(R.current(c).visit and R.current(c).wing.name=="Razorfen Kraul")
cmd("level end");assert(R.preview(c).style=="Prepare")
size=1;f:Hide()
local o=ns.Journey.opts();o.questOverlay=true
ns.UpdateLevelHUD()
click(ForeverAccountBookQuests.analyze)
assert(P.analysis and not A.route(c))
ForeverAccountBookDB.characters.alt={name="Alt",level=31,active={},completed={}}
ns.VisitCharacter("alt",1,1)
click(f.analyze)
assert(P.analysis.c==c and ns.SelectedCharacter()==c)
clean()

-- Multiple objectives for the same creature count each observed kill once.
local p={map=1413,x=43.1,y=90.2}
local function kill(id,xp,mob)
    return {id=id,key="q"..id,stage="Objective",p=p,work=2,countKills=true,effort={groups={[mob]={xp=xp}}}}
end
local S=ns.RouteSolver
local k={kill(1,350,7),kill(2,450,7),kill(3,250,8)}
local r=S.solve(k,{origin=p,budget=10,target=800})
assert(r.killXP==700 and r.xp==0 and r.totalXP==700 and not r.levelAt)
r=S.solve(k,{origin=p,budget=2,target=400})
assert(r.steps[1].id==2 and r.killXP==450 and r.levelAt==2)
local t1={key="q4",id=4,stage="Turn in",p=p,work=1,xp=1000}
local t2={key="q5",id=5,stage="Turn in",p=p,work=1,xp=980,bonus=ns.QuestEligibility.rewardBonus(980,20,10000)}
r=S.solve({t1,t2},{origin=p,budget=1,target=1100})
assert(r.steps[1].id==5 and r.totalXP==980 and not r.levelAt)
r=S.solve({t1,t2},{origin=p,budget=1,target=1000})
assert(r.steps[1].id==4 and r.levelAt==1)
local ret={id=1,key="return1",stage="Turn in",p=p,work=1,hub=true,xp=300,forecast=true,needs="q1"}
r=S.solve({k[1],ret},{origin=p,budget=15,target=300,hub=true,progression=true})
assert(#r.steps==1 and r.levelAt==2 and r.cost==3 and r.totalXP==650)
local pickup={id=6,key="q6",stage="Pick up",p=p,work=.5,xp=5000}
r=S.solve({pickup,t1},{origin=p,slots=1,budget=1,target=900,progression=true})
assert(r.levelAt==1 and r.totalXP==1000 and r.steps[1].id==4)
r=S.solve({t1,t2},{origin=p,budget=5,checkpoint=500,progression=true})
assert(#r.steps==2 and r.levelAt==1 and r.totalXP==1980)
local E=ns.QuestEligibility
local old=ns.QuestIndex[6393]
assert(E.projectXP(30,old)==2000 and E.projectXP(31,old)==1600 and E.projectXP(39,old)==200)
GetQuestLogRewardXP=function() return 1999 end
C_QuestLog.GetSelectedQuest=function() return 123 end
assert(E.projectXP(31,old,true)==1600)
C_QuestLog.GetSelectedQuest=function() return old.id end
assert(E.projectXP(31,old,true)==1999)
-- No radius cutoff. A valuable distant turn-in beats the closest hand-in
-- when the budget fits only one, in this zone or across a measured border.
local function sample(id,map,x,xp)
    ns.QuestIndex[id]={id=id,level=31,min=25,name="Target "..id,finish={map=map,x=x,y=90.2},xp=xp,kind="normal"}
    return quest(id,true)
end
local near=sample(991010,1413,20,400)
local far=sample(991011,1413,96,4500)
local border=sample(991012,1414,43,7000)
ns.QuestIndex[border.id].finish.y=32
c.levelPrefs={near=true};c.coachMinutes=15;c.active={near,far,border};occupied=3
local test=Y.evaluate(c,nil,true).base
assert(#test.steps==1 and test.steps[1].id==far.id and test.steps[1].distance>1800)
assert(c.levelPrefs.near and not test.overland and test.totalXP==4500)
C_Map.GetWorldPosFromMapPos=function(id,v) return 1,{x=v.x*6000,y=v.y*6000} end
test=Y.evaluate(c,nil,true).base
assert(test.overland and test.steps[1].id==border.id and test.totalXP==7000)
assert(not S.distance(p,ns.QuestIndex[border.id].finish))
assert(S.distance(p,ns.QuestIndex[border.id].finish,true)>1800)
assert(not S.distance(p,{map=1414,x=10,y=10,floor=3},true))
clean()
""")
print("PASS - one-click quest analysis, offers, stale plan, active trip, solo/group handoff, rewards and kill XP")

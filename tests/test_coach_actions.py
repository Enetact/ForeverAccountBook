"""Use real frame clicks and quest events to test recovery and empty-trip guidance."""
import ast
from pathlib import Path

from lupa.lua51 import LuaRuntime

base = Path(__file__).parent
src = base.parent / "ForeverAccountBook"


def fixture(file, marker):
    tree = ast.parse((base / file).read_text(encoding="utf8"))
    return next(x.value for x in ast.walk(tree)
                if isinstance(x, ast.Constant) and isinstance(x.value, str) and marker in x.value)


lua = LuaRuntime(unpack_returned_tuples=True)
lua.execute(fixture("test_ui.py", "function emit(event,") +
            fixture("test_quest_continuation.py", "function UnitLevel()") + r"""
function m:IsVisible() return self:visible() end
function IsShiftKeyDown() return false end
""")
for file in (src / "ForeverAccountBook.toc").read_text(encoding="utf8").splitlines():
    if file.endswith(".lua"):
        lua.execute((src / file).read_text(encoding="utf8"), "ForeverAccountBook", lua.globals().ns)
lua.execute(r"""
ForeverAccountBookDB={characters={},ui={},schema=1}
emit("ADDON_LOADED","ForeverAccountBook");emit("PLAYER_LOGIN");emit("PLAYER_ENTERING_WORLD")
local c,R,A=ns.Journey.player(),ns.LevelRoute,ns.Activity
local cmd=SlashCmdList.FOREVERACCOUNTBOOK
cmd("analyze")
local w=ForeverAccountBookWindow
local function row(i) return w.coachList.cards[i] end
local function clean()
    assert(#ns.issues==0,ns.issues[1] and ns.issues[1].section.." / "..ns.issues[1].message)
end
local function click(b,mouse)
    assert(b and b:visible(),"control hidden")
    b:run("OnEnter");b:run("OnLeave");b:run("OnClick",mouse or "LeftButton");clean()
end
local function choose(title)
    for _,b in ipairs(w.menu.entries) do
        if b.choice and b.choice.name==title then click(b);return end
    end
    error("missing choice "..title)
end
local function tracker()
    w:Hide()
    ns.Journey.opts().questOverlay=true
    ns.QuestTracker.refresh()
    clean()
    return ForeverAccountBookQuests.strip
end
local manual={map=1442,x=47,y=55,label="Personal"}
c.fabPoint=manual
assert(w.tools[4].main:GetText()=="Timed trip")
click(w.tools[4]);choose("Keep leveling")
assert(w.tools[4].main:GetText()=="Keep leveling")
click(w.tools[4]);choose("30 minutes")
assert(c.levelPrefs.lookAhead==30 and not c.coachMinutes)
assert(ns.Planner.analysis.plan.continuous and ns.Planner.analysis.plan.budget==30)
assert(c.fabPoint==manual and not A.route(c))
click(row(1))
local trip=A.route(c)
assert(trip.continuous and R.current(c).steps[1].id==1087)
assert(w.tools[2].main:GetText()=="Keep leveling")
completed={1087};logID=nil
emit("QUEST_TURNED_IN",1087,1200);emit("QUEST_REMOVED",1087);emit("QUEST_LOG_UPDATE");clean()
local d=R.guidance(c)
assert(d.kind=="giver" and not R.owns(c))
assert(row(1).record.name==d.title and row(1).record.extra:find("Preview only"))
assert(row(2).record.value=="I can't find it")
click(row(2));choose("Skip for now")
assert(R.tripState(c).skip[d.id] and R.guidance(c).id~=d.id)
click(row(1),"RightButton");choose("Undo last edit")
assert(not R.tripState(c).skip[d.id] and R.guidance(c).id==d.id)
cmd("analyze")
assert(w.tools[1].main:GetText()==d.label and row(1).record.name==d.title)
click(row(2));choose("Not offered here")
assert(R.guidance(c).id~=d.id)
click(row(2));choose("Undo last edit")
assert(R.guidance(c).id==d.id and A.route(c)==trip)
local b=tracker()
assert(b.decide:visible() and b.badge:visible() and b.explain:visible())
assert(not b.map:visible() and not b.resume:visible() and not b.now:visible())
assert(b.action.y+b.action.h<=b.decide.y and b.decide.y+b.decide.h<=b.h)
assert(b.decide.x+b.decide.w<=b.explain.x and b.explain.x+b.explain.w<=b.w)
assert(b.decide.cap:GetText()==d.label)
click(b.explain)
assert(w:visible() and row(1).record.name==d.title)
click(w.tools[2]);choose("Timed trip")
assert(not trip.continuous and A.route(c)==trip and trip.limitSeconds==trip.seconds+3600)
click(w.tools[2]);choose("Add 15 min to this trip")
assert(trip.limitSeconds==trip.seconds+4500 and not c.coachMinutes)
trip.seconds=6441;R.invalidate("scan");R.command(c,"pause")
b=tracker()
assert(b.decide:visible() and not b.resume:visible() and b.decide.cap:GetText()=="Plan next trip")
combat=true;click(b.decide);combat=false
assert(A.route(c)==trip and #A.history(c)==0)
click(b.decide)
assert(not A.route(c) and #A.history(c)==1 and A.history(c)[1].seconds==6441)
assert(ns.Planner.analysis and #ns.Planner.analysis.plan.steps==0)
assert(row(1).record.value~="Start guidance")
click(w.tools[4]);choose("Keep leveling")
assert(w.tools[1].main:GetText()=="Start guidance" and row(1).record.value=="Start guidance")
c.fabPoint=manual
click(row(1))
assert(A.route(c).continuous and R.guidance(c) and not R.owns(c))
assert(c.fabPoint==manual)
offers={{questID=6393}};emit("GOSSIP_SHOW");clean()
assert(R.current(c).steps[1].stage=="Pick up" and R.owns(c))
b=tracker()
assert(b.map:visible() and not b.decide:visible() and not b.badge:visible() and b.now:visible())
assert(ns.QuestAnalysis.instruction({active={{id=6393,partial=true,objectives={"Old task 7/10"}}}},
    {stage="Objective",id=6393})=="Check the quest log for progress")
-- With no atlas coverage at level cap the recovery action must reach
-- real goal shortcuts instead of looping back to an empty coach.
offers=nil;emit("GOSSIP_CLOSED");R.command(c,"end")
c.level=60;c.zone="Unknown"
C_Map.GetBestMapForUnit=function() return 9999 end
cmd("analyze")
click(row(1))
assert(R.guidance(c).kind=="cap" and row(1).record.value=="Choose goal")
click(row(1))
assert(ns.Planner.mode==4 and row(1).record.name=="Keep questing")
assert(row(2).record.name=="Prepare dungeons" and row(3).record.name=="Attunements")
assert(row(4).record.name=="Gear upgrades")
clean()
""")
print("PASS - coach mode menus, recovery actions, tracker layout, report safety and empty continuous start")

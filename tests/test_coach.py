"""Real Coach navigation, level plan, dungeon decisions and mini frame in Lua 5.1."""
import ast
from pathlib import Path
from lupa.lua51 import LuaRuntime

here = Path(__file__).parent
src = here.parent / "ForeverAccountBook"
tree = ast.parse((here / 'test_ui.py').read_text(encoding='utf8'))
mock = next(n.value for n in ast.walk(tree) if isinstance(n, ast.Constant) and
            isinstance(n.value, str) and "function emit(event," in n.value)
lua = LuaRuntime(unpack_returned_tuples=True)
lua.execute(mock + r"""
function m:Show() if not self.shown then self.shown=true;self:run("OnShow") end end
function InCombatLockdown() return combat end
function IsInInstance() return instance,"none" end
function IsInGroup() return grouped end
function IsControlKeyDown() return ctrl end
WorldMapFrame=CreateFrame("Frame");WorldMapFrame:Hide()
function UnitLevel() return 30 end
C_Map={GetBestMapForUnit=function() return 1429 end,
 GetMapInfo=function() return {name="Elwynn Forest"} end,
 GetPlayerMapPosition=function() return {x=.24,y=.32} end,
 GetMapWorldSize=function() return 1100,780 end}
""")
for name in (src / 'ForeverAccountBook.toc').read_text(encoding='utf8').splitlines():
    if name.endswith('.lua'):
        lua.execute((src / name).read_text(encoding='utf8'), "ForeverAccountBook", lua.globals().ns)
lua.execute(r"""
local alt={name="Other",class="PRIEST",level=2}
ForeverAccountBookDB={characters={alt=alt},ui={},schema=1}
emit("ADDON_LOADED","ForeverAccountBook");emit("PLAYER_LOGIN");emit("PLAYER_ENTERING_WORLD")
local c=ns.Journey.player()
local L,R,M=ns.LevelCoach,ns.Readiness,ns.MiniDash
local cmd=SlashCmdList.FOREVERACCOUNTBOOK
local function clean()
    assert(#ns.issues==0,ns.issues[1] and ns.issues[1].section.." / "..ns.issues[1].message)
end
local function click(b,right)
    assert(b and b:visible(),"Expected visible button")
    b:run("OnEnter");b:run("OnLeave");b:run("OnClick",right and "RightButton" or "LeftButton");clean()
end
local function point(x) return {x=x,y=31,map=1429,source="Test"} end
local id=909123
ns.QuestIndex[id]={id=id,name="Scout the path",kind="normal",zone="Elwynn Forest",observed=true,level=30,min=15,
    start=point(24),objectives={point(30)},finish=point(35)}
c.class="PRIEST";c.raceToken="Human";c.faction="Alliance";c.zone="Elwynn Forest"
c.talents={tree=3,points={0,0,21}};c.skills={{name="Mining",rank=10,max=75}};c.gear={}
c.active={{id=id,title="Scout the path",done=true}};c.completed={};c.sessionPlan={minutes=90,goal="Reputation",leads=false}
c.bagFree=10;c.durability=.91;c.access={};c.lockouts={}
cmd("coach");clean()
local f=ForeverAccountBookWindow
local function choose(title)
    for _,b in ipairs(f.menu.entries) do
        if b.choice and b.choice.name==title then click(b);return end
    end
    error(title)
end
assert(f.coachNav[1]:visible() and #f.coachNav==8 and f.coachList:visible() and not f.hubLinks:visible())
assert(not c.miniOn and not ForeverAccountBookMiniDash)
local names={"advisor","coach","lens","harvest","profits","ready","builds","mini"}
for i,k in ipairs(names) do
    local n=118+i
    cmd(k);clean();assert(f.head.txt==ns.PageName(n),k)
    for m=1,4 do
        click(f.filters[m]);assert(ns.Planner.mode==m)
        assert(not f.rows[1]:visible())
        if n==121 and (m==1 or m==3) then assert(not f.coachList:visible())
        elseif n==126 and m==1 then assert(f.miniEditor:visible())
        else assert(f.coachList:visible() and #f.coachList.cards==7) end
    end
end
click(f.coach);click(f.tools[2]);choose("15 minutes")
assert(c.coachMinutes==15 and c.sessionPlan.minutes==90 and c.sessionPlan.goal=="Reputation")
local first=f.coachList.cards[1]
assert(first.record.questKey==id and first.record.step==1)
click(first,true);assert(f.lensBranches:visible())
cmd("coach");local show=ns.QuestMap.showQuest;local shown
ns.QuestMap.showQuest=function(owner,quest) assert(owner==c);shown=quest end
ctrl=true;click(first);ctrl=nil;assert(shown==id);ns.QuestMap.showQuest=show
f.edit:SetText("nonsense-no-result");assert(f.coachList.empty.txt:find("No matches") and not first:visible())
f.edit:SetText("");assert(first:visible())
c.active={};c.completed={id}
local function has(s,kind)
    for _,r in ipairs(s.steps) do if r.kind==kind then return true end end
end
for _,v in ipairs({15,30,45,60,90,120}) do
    c.coachMinutes=v
    local s=L.snapshot(c);local cost=0
    for i,r in ipairs(s.steps) do
        assert(r.questKey~=id and r.kind~="Dungeon")
        cost=cost+(r.cost or 0)
        if r.cost then assert(r.progress<=1 and r.eta==cost and r.step==i) end
    end
    assert(cost==s.used and cost<=v)
end
c.coachMinutes=60;c.coachGoal="Gathering"
assert(has(L.snapshot(c),"Gather"))
c.bagFree=0;local full=L.snapshot(c);assert(full.full and not has(full,"Gather"));c.bagFree=5
c.coachGoal="Dungeons";assert(not has(L.snapshot(c),"Dungeon"))
click(f.filters[4]);click(first);assert(c.coachGroup and has(L.snapshot(c),"Dungeon"))
c.coachMinutes=30;assert(not has(L.snapshot(c),"Dungeon"))
assert(not c.dungeonChoice and not c.gatherRoute and c.sessionPlan.goal=="Reputation")
c.level=60;c.coachGoal="Leveling";assert(L.snapshot(c).goal=="Balanced");c.level=30
cmd("ready");click(first);assert(c.dungeonChoice and ns.Planner.mode==2)
c.dungeonChoice="Gnomeregan";c.lockouts={{name=c.dungeonChoice,reset=ns.Journey.clock()+300}}
c.access={{name=c.dungeonChoice,kind="Shortcut",status="Bank record",detail="Workshop Key"}}
c.durability=.12;c.bagFree=0
local s=R.snapshot(c,2)
assert(s.name==c.dungeonChoice and s.locked and s.counts.Alert>=4 and s.checks[1].status=="Alert")
assert(s.review==s.counts.Alert+s.counts.Check+s.counts.Unknown)
c.lockouts=nil;c.access=nil;c.durability=nil;c.bags=nil
assert(R.snapshot(c,2).counts.Unknown>=4)
ns.Navigate(124,3);assert(first.record.questKey);click(first);assert(f.lensBranches:visible())
ns.Navigate(124,4);assert(first.record and not first.record.questKey)
click(f.coach,true)
local editor=f.miniEditor
assert(editor:visible() and editor.preview:visible() and #M.keys(c)==4)
click(editor.cards[1],true);assert(M.keys(c)[2]=="xp" and editor.preview.cells[2].data.key=="xp")
click(f.filters[2]);click(f.coachList.cards[5]);click(f.coachList.cards[6]);click(f.coachList.cards[7])
assert(#M.keys(c)==6);click(f.tools[3]);choose("85%");assert(c.miniScale==85)
click(first);click(f.tools[1]);assert(c.miniOn)
f:Hide();local live=ForeverAccountBookMiniDash
assert(live and live:visible() and live:GetScale()==.85 and live.cells[6]:visible())
click(live.fold);assert(c.miniFold and not live.cells[1]:visible());click(live.fold)
c.miniLock=true;live:run("OnDragStart");assert(not live.dragging)
c.miniLock=nil;live:run("OnDragStart");assert(live.dragging);live:run("OnDragStop");assert(c.miniX)
combat=true;emit("PLAYER_REGEN_DISABLED");assert(not live:visible())
combat=nil;emit("PLAYER_REGEN_ENABLED");assert(live:visible())
WorldMapFrame:Show();M.refresh();assert(not live:visible());WorldMapFrame:Hide()
c.miniOutside=true;instance=true;M.refresh();assert(not live:visible())
instance=nil;c.miniQuiet=true;grouped=true;M.refresh();assert(not live:visible())
grouped=nil;M.refresh();click(live.edit);assert(not live:visible() and editor:visible())
ns.VisitCharacter("alt",126,1);assert(#M.keys(alt)==4 and not alt.miniOn)
click(editor.cards[1],true);assert(M.keys(alt)[2]=="xp" and #M.keys(c)==6)
click(f.tools[1]);assert(not alt.miniOn and c.miniOn)
assert(f.coachLinks.build.txt:find("Plan") or f.coachLinks.build.txt:find("Saved"))
cmd("mini toggle");assert(not c.miniOn);f:Hide();assert(not live:visible())
clean()
print("PASS - all Coach tabs, budgets, quest and dungeon actions, mini preview, placement, combat, map and alt isolation")
""")

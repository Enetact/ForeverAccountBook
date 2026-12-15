"""Exercise encounter dispatch, personal snapshots and both recap layouts in Lua 5.1."""
import ast
from pathlib import Path

from lupa.lua51 import LuaRuntime

here = Path(__file__).resolve().parent
src = here.parent / "ForeverAccountBook"
tree = ast.parse((here / "test_ui.py").read_text(encoding="utf8"))
mock = next(n.value for n in ast.walk(tree) if isinstance(n, ast.Constant)
            and isinstance(n.value, str) and "function emit(event," in n.value)
lua = LuaRuntime(unpack_returned_tuples=True)
lua.execute(mock + r"""
now=1797183546
location="Onyxia's Lair"
secret={}
durability=94
amount=8
function issecretvalue(v) return v==secret end
function InCombatLockdown() return combat end
function IsEncounterInProgress() return fighting end
function GetServerTime() return now end
function IsInInstance() return location~=nil,"raid" end
function GetInstanceInfo() return location,"raid" end
function GetNumGroupMembers() return 40 end
function GetInventoryItemDurability(slot) if slot==16 then return durability,100 end end
C_Item.GetItemCount=function(id) if id==13444 then return amount end end
""")
for name in (src / "ForeverAccountBook.toc").read_text(encoding="utf8").splitlines():
    if name.endswith(".lua"):
        lua.execute((src / name).read_text(encoding="utf8"), "ForeverAccountBook", lua.globals().ns)

lua.execute(r"""
local J,P=ns.Journey,ns.PullSummary
local function clean()
    local e=ns.issues[1]
    assert(not e,e and (e.section..": "..e.message))
end
local function click(b)
    assert(b and b:visible(),"Hidden control")
    b:run("OnEnter");b:run("OnLeave");b:run("OnClick","LeftButton");clean()
end
assert(not P.summary().active and not P.open())
ForeverAccountBookDB={schema=1,ui={large=true,scale=1.1},characters={}}
emit("ADDON_LOADED","ForeverAccountBook");emit("PLAYER_LOGIN");emit("PLAYER_ENTERING_WORLD")
local c=J.player()
local t=J.sessions[c].run
local name="Onyxia"
c.repair=15132;c.repairAt=t.start-1800
assert(P.summary().active and P.summary().attempts==0 and not c.pullAuto)
assert(not ForeverAccountBookPullRecap)
local function start(id,boss)
    emit("ENCOUNTER_START",id or 123,boss or name,1,40)
end
local function finish(result,id,boss)
    emit("ENCOUNTER_END",id or 123,boss or name,1,40,result)
end
local function enter()
    combat=true;fighting=true;emit("PLAYER_REGEN_DISABLED")
end
local function leave()
    combat=false;fighting=false;emit("PLAYER_REGEN_ENABLED")
end
enter();start();start()
now=now+105;emit("PLAYER_DEAD");amount=6;durability=83
finish(0);leave();clean()
assert(not ForeverAccountBookPullRecap)
local report=P.summary()
assert(report.boss==name and report.failed==1 and report.deaths==1 and report.timed==1 and report.firsts==0)
local first=t.encounters[1]
assert(first.personal and first.personal.deaths==1 and first.personal.net==-2)
assert(first.personal.before==94 and first.personal.after==83 and first.personal.quote==15132)
assert(first.personal.changes[1].id==13444 and first.personal.changes[1].n==-2)
SlashCmdList.FOREVERACCOUNTBOOK("pulls")
local window=ForeverAccountBookPullRecap
assert(window:IsShown())
local f=P.render(window.host)
assert(f.current.e==first and f.stats[1].value.txt=="1" and f.stats[3].value.txt=="-2")
assert(f.metrics[1].number.txt=="1:45" and f.badge.txt=="#1  Failed")
f.edit:SetText("   |cffaabbccValid|r\n note |T123|t  ");click(f.save)
assert(first.pullNote=="Valid note")
f.edit:SetText("unwanted");f.edit:run("OnEscapePressed");assert(f.edit:GetText()=="Valid note")
click(f.toggle);assert(c.pullAuto)
now=now+28;enter();start();assert(not window:IsShown() and not P.open())
now=now+94;finish(1);emit("BOSS_KILL",123,name)
assert(not window:IsShown())
leave();clean()
assert(window:IsShown() and f.badge.txt=="#2  Kill")
local a=P.detail(f.list,1)
assert(a.attempt==2 and a.previous.e==first and a.best==94 and a.change==-11 and a.gap==28)
assert(a.bossSeconds==199 and a.total.seconds==199 and a.total.kills==1 and a.total.firsts==0)
assert(f.metrics[2].number.txt=="-0:11" and f.metrics[4].number.txt=="0:28")
assert(f.stats[3].value.txt=="+0" and f.stats[1].value.txt=="0")
click(window.close)
emit("BOSS_KILL",123,name)
assert(not window:IsShown() and #P.list(c)==2)
now=now+2;start(54,"Boss 2")
now=now+10;emit("BOSS_KILL",54,"Boss 2");finish(1,54,"Boss 2")
assert(window:IsShown() and P.summary().firsts==1 and P.summary().kills==2)
click(f.older);click(f.filterButton);assert(#f.list==2 and f.index==1)
click(f.bars[2]);assert(f.current.e==first and f.edit:GetText()=="Valid note")
click(f.newer);click(f.filterButton);assert(#f.list==3 and f.index==2)
click(f.latest);assert(f.current.e.name=="Boss 2")
click(f.toggle);click(window.close)
now=now+1;finish(1,78,"Late");finish(1,79,secret);finish(secret,80,"Redacted")
assert(P.summary().kills==3 and P.summary().firsts==1 and #P.list(c)==4)
assert(not P.list(c)[1].e.personal)
now=now+1;start(22,"Unknown")
now=now+1;start(23,"Other")
durability=secret;amount=secret;now=now+2;finish(0,23,"Other")
assert(P.summary().unknown==1 and P.summary().attempts==6)
local unknown=P.list(c)[1].e.personal
assert(unknown.deaths==0 and unknown.before==nil and unknown.net==nil)
fighting=secret;assert(not P.open());fighting=false
combat=secret;assert(not P.open());combat=false
location=nil;ns.Capture()
assert(not P.summary().active and P.summary().attempts==0)
assert(c.visits[1]==t and #P.list(c)==6)
now=now+8*86400;location=t.name;ns.Capture()
durability=73;amount=5
start();now=now+64;finish(1)
a=P.detail(P.list(c),1)
assert(a.total.firsts==1 and a.record and a.best==64 and a.priorBest==94)
assert(a.lastVisit.e==a.priorWeek.e and a.lastVisit.e==t.encounters[2])
assert(not a.current.e.personal.quote)
assert(P.open() and f.metrics[3].caption.txt=="NEW RECORD")
click(f.previous);assert(f.current.e==t.encounters[2])
click(f.latest);click(f.prevWeek);assert(f.current.e==t.encounters[2])
click(f.older);assert(f.current.e==first and f.edit:GetText()=="Valid note")
f.edit:SetText("");f.edit:run("OnEnterPressed");assert(not first.pullNote)
local foreign={e=first,t={}}
assert(not P.note(foreign,"invalid"))
local old=P.list(c)[1]
SlashCmdList.FOREVERACCOUNTBOOK("social pulls")
local room=ForeverAccountBookRaidSocial
local host=room.pulls
assert(host:visible() and host.w==526 and host.h==335)
local embedded=P.render(host)
assert(embedded~=f and embedded.current.e==old.e)
local S=ns.RaidSocial
S.room={theme=1}
for i,theme in ipairs(ns.SocialCards.themes) do
    S.room.theme=i
    assert(P.render(host).icon.texture==theme.icon)
end
S.room=nil
P.render(host)
-- Keep edits private and avoid overwriting a newer note in a second view.
click(f.latest)
embedded.edit:SetText("My draft")
f.edit:SetText("Later note");click(f.save)
click(embedded.save);assert(old.e.pullNote=="Later note")
embedded.edit:run("OnEscapePressed")
assert(embedded.edit:GetText()=="Later note")
local count=#objects
for i=1,100 do
    assert(P.render(host)==embedded)
    click(embedded.older);click(embedded.newer)
end
assert(count==#objects)
for _,w in ipairs({500,800,1280,1920,2560}) do
    UIParent:SetSize(w,w*.6);emit("DISPLAY_SIZE_CHANGED")
    assert(window.w*window:GetScale()<=UIParent.w and window.h*window:GetScale()<=UIParent.h)
end
local function contained(o)
    local p=o.parent
    while p do
        if p==host or p==window then return true end
        p=p.parent
    end
end
for _,o in ipairs(objects) do
    if contained(o) then
        assert(o.x>=0 and o.y>=0 and o.x+o.w<=o.parent.w and o.y+o.h<=o.parent.h,o.txt)
    end
end
click(room.actions[1])
assert(not host:visible() and window:visible())
alt=true;emit("PLAYER_LOGIN");emit("PLAYER_ENTERING_WORLD")
SlashCmdList.FOREVERACCOUNTBOOK("social pulls")
assert(J.player()~=c and not J.player().pullAuto and not P.note(old,"Wrong owner"))
assert(#P.list(c)==0 and #P.list(J.player())==0)
assert(P.render(host)==embedded and embedded.blank:visible() and not embedded.body:visible())
GetInventoryItemDurability=nil;C_Item.GetItemCount=nil
start();now=now+20;finish(0)
assert(P.list(J.player())[1].e.personal.net==nil)
-- Deferring until combat ends is essential on Forever. A stale callback must
-- never open the previous encounter after a fresh start, logout or map leave.
local timer
C_Timer={After=function(_,fn) timer=fn end}
J.player().pullAuto=true
start();fighting=true;now=now+4;finish(0)
assert(timer and not window:IsShown())
fighting=false;timer();assert(window:IsShown())
start();fighting=true;now=now+5;finish(0)
local stale=timer
fighting=false;now=now+1;start()
stale();assert(not window:IsShown())
now=now+2;finish(0)
assert(window:IsShown());click(f.toggle);click(window.close)
C_Timer=nil
-- Bound retained UI and avoid treating missing times as successful pulls.
for i=1,100 do
    now=now+5;start()
    now=now+10;finish(0)
end
local bounded=P.summary()
assert(bounded.limited and bounded.attempts==80 and bounded.failed==80)
assert(#P.list(J.player())==80)
P.open()
assert(f.current.e.name==name and f.bars[5]:visible() and not f.newer:visible())
for i=1,79 do click(f.older) end
assert(f.index==80 and not f.older:visible() and not f.bars[2]:visible())
click(f.latest);assert(f.index==1)
f.edit:SetText(string.rep("é",85));click(f.save)
assert(f.current.e.pullNote==string.rep("é",80))
emit("PLAYER_LOGOUT")
assert(not window:IsShown() and not P.summary().active and #P.list(J.player())==80)
-- Maximum history in the visit journal. A kill on a different difficulty or
-- in a different instance must never replace the matching personal best.
local owner=J.player()
for i=2,60 do
    local v={start=now-i*86400,name=i==2 and "Other instance" or location,encounters={}}
    for j=1,80 do
        local at=v.start+j*60
        v.encounters[j]={id=123,name=name,difficulty=i==3 and 2 or 1,start=at,
            finish=at+i,result=j==80 and "Kill" or "Failed"}
    end
    owner.visits[i]=v
end
local all=P.list(owner)
local detail=P.detail(all,1)
assert(#all==4800 and detail.best==4 and detail.lastVisit.t==owner.visits[4])
assert(detail.priorWeek.t==owner.visits[8] and detail.total.limited)
local dropped=all[#all]
table.remove(owner.visits)
assert(not P.note(dropped,"Removed visit"))
clean()
""")
print("Pull recap passed: snapshots, timing, mixed visit history, combat, notes, layouts and privacy.")

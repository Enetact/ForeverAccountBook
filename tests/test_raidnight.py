"""Run the real TOC and UI across a synthetic raid, relog, departure and old saves."""
import ast
from pathlib import Path
from lupa.lua51 import LuaRuntime

here = Path(__file__).parent
src = here.parent / "ForeverAccountBook"
tree = ast.parse((here / "test_ui.py").read_text(encoding="utf8"))
mock = next(n.value for n in ast.walk(tree) if isinstance(n, ast.Constant)
            and isinstance(n.value, str) and "function emit(event," in n.value)
lua = LuaRuntime(unpack_returned_tuples=True)
lua.execute(mock + r"""
now=1797183546; size=20; seat=8; lock=101; reset=now+36000
secret={}
function issecretvalue(v) return v==secret end
function GetServerTime() return now end
function GetInstanceInfo() return location, "raid", nil,nil,nil,nil,nil,2981 end
function IsInInstance() return location~=nil, location and "raid" or "none" end
function GetNumSavedInstances() return lock and 1 or 0 end
function GetSavedInstanceInfo() return "Hyjal Summit",lock,reset-now,nil,true,false,nil,nil,nil,nil,10,3 end
function IsInRaid() return location~=nil end
function GetNumGroupMembers() return size end
function UnitInRaid() return seat end
function GetRaidRosterInfo(i) return "Unstored"..i,0,restricted and secret or math.ceil(i/5) end
function InCombatLockdown() return combat end
function UnitLevel() return 60 end
function UnitClass() return "Priest","PRIEST" end
function GetCursorPosition() return 120,280 end
function m:GetLeft() return 0 end
function m:GetTop() return 400 end
function m:Show() if not self.shown then self.shown=true;self:run("OnShow") end end
function SendChatMessage() error("unexpected chat") end
function RollOnLoot() error("unexpected roll") end
function EquipItemByName() error("unexpected equip") end
function InitiateTrade() error("unexpected trade") end
""")
for name in (src / "ForeverAccountBook.toc").read_text(encoding="utf8").splitlines():
    if name.endswith(".lua"):
        lua.execute((src / name).read_text(encoding="utf8"), "ForeverAccountBook", lua.globals().ns)

lua.execute(r"""
local old={name="Archive",class="MAGE",level=60,goals={{id=100,kind="item",qty=1}}}
ForeverAccountBookDB={characters={old=old},schema=1,ui={large=true,scale=1.1}}
emit("ADDON_LOADED","ForeverAccountBook");emit("PLAYER_LOGIN");emit("PLAYER_ENTERING_WORLD")
local J,R,cmd=ns.Journey,ns.RaidNight,SlashCmdList.FOREVERACCOUNTBOOK
local function clean()
    local e=ns.issues[1]
    assert(not e,e and (e.section..": "..e.message))
end
local function click(b,right)
    assert(b and b:visible(),"Button must be visible")
    b:run("OnEnter");b:run("OnLeave");b:run("OnClick",right and "RightButton" or "LeftButton");clean()
end
local c=J.player()
assert(not c.raidNight and not old.raidNight)
cmd("raid")
local w=ForeverAccountBookWindow
assert(w:IsShown() and not ForeverAccountBookRaidNight)
cmd("raidnight")
local f=ForeverAccountBookRaidNight
assert(f:IsShown() and not w:IsShown() and f.mode==1 and not R.active(c))
local function pick(k)
    while f.page>1 do click(f.prev) end
    for i=1,f.pages do
        for _,b in ipairs(f.entries) do
            local r=b.record
            if r and (r.name==k or r.value==k or r.id==k) then return b end
        end
        if i<f.pages then click(f.next) end
    end
    error("No "..k.." on "..f.mode)
end
local function walk()
    for i=1,#R.tabs do
        click(f.nav[i]);assert(f.mode==i and f.page==1)
        for p=1,f.pages do
            assert(p==f.page)
            for _,b in ipairs(f.entries) do
                if b:visible() then
                    assert(b.record and b.record.name and b.title.txt~="")
                    b:run("OnEnter");b:run("OnLeave")
                end
            end
            if p<f.pages then click(f.next) end
        end
    end
    clean()
end
walk()
cmd("raid plan 48 Hyjal run");assert(f.mode==17 and c.raidNight.calendar[1].at==now+48*3600)
location="Hyjal Summit";ns.Capture()
assert(not R.active(c))
cmd("raid home");click(pick("Join"))
local n=R.active(c)
assert(n.zone==location and R.linked(c,n) and n.group==2 and n.lock==101)
assert(not R.start(c,"Other") and not R.attach(old,n))
click(pick("Run companion HUD"))
local h=ForeverAccountBookRunCompanion
assert(h.raid:visible() and h.raid.cap.txt:find("G2"))
click(h.raid);click(f.nav[2]);click(pick("Step away"))
assert(n.away.group==2 and f.seats[2].top.txt=="You")
local calls=0
local original=GetRaidRosterInfo
function GetRaidRosterInfo(i) calls=calls+1;return original(i) end
for _,v in ipairs({10,20,40}) do
    size=v;seat=v;calls=0
    for i=1,60 do emit("GROUP_ROSTER_UPDATE") end
    assert(calls==0)
    for _,o in ipairs(objects) do
        if o.events.GROUP_ROSTER_UPDATE and o.handlers.OnUpdate then o:run("OnUpdate",.4) end
    end
    assert(n.group==v/5 and calls==v)
end
assert(f.seats[8].top.txt=="You" and n.away.group==2)
restricted=true;R.scanGroup(c);assert(not R.seats(c))
cmd("raid group 7");assert(n.group==7 and n.manual)
cmd("raid group 11");assert(n.group==7)
restricted=false;seat=18;size=20;R.scanGroup(c);assert(n.group==4 and not n.manual)
cmd("raid duty Check the spare potions");assert(n.duty=="Check the spare potions")
cmd("raid loan Two potions");assert(n.tasks[1].phase=="Raid")
cmd("raid town Repair");cmd("raid next Candles")
assert(R.openTasks(n)==3)
click(pick("Repair"),true);assert(n.tasks[2].later)
click(pick("Repair"));assert(n.tasks[2].done and R.openTasks(n)==2)
click(pick("Repair"));assert(not n.tasks[2].done)
assert(R.clean("x|cffaabbccHi|r|Ttexture|t")=="xHi")
assert(R.clean("你你",5)=="你")
cmd("raid catchup")
click(pick("Ancient of Decay"))
assert(R.status(c,n,"Ancient of Decay")=="Reported" and not next(n.kills))
click(pick("Ancient of Decay"));assert(R.status(c,n,"Ancient of Decay")=="Unknown")
local t=J.sessions[c].run
assert(not next(t.bosses))
cmd("raid item 278210");assert(n.loot.id==278210)
click(pick("Main-spec limit"));assert(R.allowance(n)==1)
click(pick("Record a win"));assert(R.winCount(n)==1 and R.allowance(n)==0)
click(pick("Undo win #1"));assert(R.allowance(n)==1 and #n.tasks==3)
click(pick("Record a win"))
combat=true;emit("PLAYER_REGEN_DISABLED")
assert(not f:IsShown() and not h:IsShown())
cmd("raid loan Forbidden");cmd("raidnight")
assert(#n.tasks==4 and not f:IsShown())
now=now+100
emit("ENCOUNTER_START",334,"Bandalar",1,20)
emit("ENCOUNTER_END",334,"Bandalar",1,20,1)
emit("BOSS_KILL",334,"Bandalar")
for i=1,2 do emit("ENCOUNTER_LOOT_RECEIVED",334,278210,"link",1,c.name,c.class) end
emit("ENCOUNTER_LOOT_RECEIVED",334,278209,"link",1,"Other","MAGE")
combat=false;emit("PLAYER_REGEN_ENABLED");ns.Capture()
assert(not f:IsShown() and n.kills.Bandalar and #n.receipts==1 and n.receipts[1].boss=="Bandalar")
assert(n.receipts[1].qty==1 and R.winCount(n)==1 and R.allowance(n)==0)
local info=GetInstanceInfo
GetInstanceInfo=nil;R.observe(c);GetInstanceInfo=info
assert(R.attach(c,n) and #n.receipts==1)
assert(not R.attach(old,n))
cmd("raid catchup");assert(pick("Bandalar").record.kind=="Since break")
click(pick("Back from break"))
cmd("raid map");cmd("raid meet Gate by the tree")
click(pick("Open Hyjal Summit"));assert(w.dungeonMap:visible())
local map=w.dungeonMap
pin=true;map.surface:run("OnClick");pin=false
assert(#n.marks==1 and n.marks[1].label=="Gate by the tree" and map.landmarks[1]:visible())
click(map.landmarks[1]);assert(f.mode==16)
click(pick("Gate by the tree"))
if f:IsShown() then click(pick("Show")) end
assert(w.dungeonMap:visible())
cmd("raid card");click(f.grid[1]);click(f.grid[2]);assert(R.bingo(n).marked==2)
cmd("raid bingo GUILD-20");assert(f.cancel:visible())
click(f.cancel);assert(R.bingo(n).marked==2)
cmd("raid bingo GUILD-20");click(f.theme);assert(R.bingo(n).code=="GUILD-20" and R.bingo(n).marked==0)
click(f.nav[10]);f.edit:SetText("Fishing hats!");click(f.save);assert(n.quote=="Fishing hats!")
click(pick("Pin item"));assert(f.mode==11 and c.raidNight.pins[1].id==278210)
cmd("raid story My lucky item");assert(c.raidNight.pins[1].story=="My lucky item")
cmd("raid thanks Remember the organizer");assert(#c.raidNight.thanks==1)
walk()
print("PASS - real raid window, all 17 sections, 10/20/40 rosters, combat, personal receipts, HUD, map and bingo")
-- Rebuild Journey state for a reconnect. No automatic association by zone.
location=nil;now=now+20;ns.Capture()
location="Hyjal Summit";now=now+20;ns.Capture()
assert(not R.linked(c,n))
lock=202;assert(not R.attach(c,n));assert(n.lock==101)
lock=101;assert(R.attach(c,n) and n.gap and n.partial)
assert(#n.receipts==1 and R.allowance(n)==0)
now=now+1;emit("ENCOUNTER_LOOT_RECEIVED",335,278210,"link",1,c.name,c.class)
assert(#n.receipts==2 and not n.receipts[2].boss and R.allowance(n)==0)
assert(R.attach(c,n) and #n.receipts==2)
cmd("raid leave");click(pick("Archive Hyjal Summit"),true)
assert(not R.active(c) and c.raidNight.history[1]==n and n.pack.frozen)
assert(not R.start(c,n.zone))
cmd("raid recap");click(pick("Postcard"));assert(f.mode==10 and pick("Viewing an archived night"))
assert(f.zone.txt==n.zone and f.state.txt:find("Archived"))
assert(f.landscape:visible())
click(pick("Remove archived night"));click(pick("Keep this night"));assert(#c.raidNight.history==1)
walk()
now=now+1;location="Unknown raid";lock=nil;ns.Capture();cmd("raid start")
local custom=R.active(c)
assert(custom and not custom.lock and not R.wing(custom))
walk()
location=nil;ns.Capture();location="Unknown raid";now=now+20;ns.Capture()
c.lockouts={{name="Unknown raid",reset=reset}}
assert(not R.attach(c,custom) and not custom.reset,"Never borrow a reset from a new visit")
cmd("raid recap");click(pick("Hyjal Summit  •  "..date("%d %b %H:%M",n.started)));assert(f.mode==10 and R.archiveView(c)==n)
assert(not R.input(c,"quote","This must not change tonight's quote") and not custom.quote)
click(pick("Remove archived night"));click(pick("Confirm removing this night?"))
assert(#c.raidNight.history==0 and #c.raidNight.pins==1 and R.active(c)==custom)
cmd("raid leave");click(pick("Archive Unknown raid"),true)
location="Hyjal Summit";lock=101;now=now+15;ns.Capture()
cmd("raid start");local third=R.active(c)
assert(third.reset==reset)
now=reset+1;R.observe(c);assert(not R.linked(c,third) and not R.attach(c,third))
alt=true;emit("PLAYER_LOGIN");cmd("raidnight")
assert(f.owner==J.player() and not R.active(J.player()) and not old.raidNight)
assert(not R.input(c,"task","wrong owner"))
clean()
print("PASS - archived notes, lockout continuity, unknown raid, reset boundaries and character isolation")
""")

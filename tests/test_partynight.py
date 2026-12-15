"""Party and Raid Night share one private book, independent of addon discovery."""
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
now=1797183546;size=0;rosterReads=0
secret={}
function issecretvalue(v) return v==secret end
function InCombatLockdown() return combat end
function GetServerTime() return now end
function IsInInstance() return location~=nil,location and (raid and "raid" or "party") or "none" end
function GetInstanceInfo() return location,raid and "raid" or "party" end
function IsInRaid() return raid end
function IsInGroup() return size~=0 and size~=secret end
function GetNumGroupMembers() return size end
function UnitInRaid() return raid and 6 end
function GetRaidRosterInfo(i)
    rosterReads=rosterReads+1
    return "Hidden"..i,0,math.ceil(i/5)
end
function GetRealZoneText() return location or "Stormwind City" end
function SendAddonMessage() error("Private journal sends no messages") end
""")
for name in (src / "ForeverAccountBook.toc").read_text(encoding="utf8").splitlines():
    if name.endswith(".lua"):
        lua.execute((src / name).read_text(encoding="utf8"), "ForeverAccountBook", lua.globals().ns)

lua.execute(r"""
emit("ADDON_LOADED","ForeverAccountBook");emit("PLAYER_LOGIN");emit("PLAYER_ENTERING_WORLD")
local J,R,cmd=ns.Journey,ns.RaidNight,SlashCmdList.FOREVERACCOUNTBOOK
local c=J.player()
local function clean()
    local e=ns.issues[1]
    assert(not e,e and (e.section..": "..e.message))
end
local function tick()
    for _,o in ipairs(objects) do
        if o.handlers.OnUpdate and o:visible() then o:run("OnUpdate",.4) end
    end
    clean()
end
local function click(b,right)
    assert(b and b:visible(),"Hidden control")
    b:run("OnEnter");b:run("OnLeave");b:run("OnClick",right and "RightButton" or "LeftButton");clean()
end
cmd("party")
local f=ForeverAccountBookRaidNight
assert(f:IsShown() and f.heading.txt=="Party Night" and not R.active(c))
local function pick(key)
    while f.page>1 do click(f.prev) end
    for i=1,f.pages do
        for _,b in ipairs(f.entries) do
            if b.record and b.record.name==key then return b end
        end
        if i<f.pages then click(f.next) end
    end
    error("No row for "..key)
end
assert(pick("The Deadmines"))
cmd("raidnight")
assert(f.heading.txt=="Raid Night" and pick("Hyjal Summit"))
size=3;emit("GROUP_ROSTER_UPDATE");tick()
assert(f.heading.txt=="Party Night" and pick("Start with current group").record.value=="3 players")
click(pick("Start with current group"))
local n=R.active(c)
assert(n.openGroup and n.kind=="party" and not R.linked(c,n))
cmd("party catchup")
assert(f.seats[1].top.txt=="You" and f.seats[3].top.txt=="In" and f.seats[4].top.txt=="Open" and not f.seats[6]:visible())
size=5;emit("GROUP_ROSTER_UPDATE");tick()
assert(f.seats[5].top.txt=="In" and rosterReads==0)
cmd("party duty Meet at the fountain")
cmd("party task Bring food")
cmd("party bingo GUILD-32")
assert(n.duty=="Meet at the fountain" and #n.tasks==1 and R.bingo(n).code=="GUILD-32")
cmd("party start Something else")
assert(R.active(c)==n)
-- Entering a dungeon never silently changes an existing group notebook.
location="Deadmines";emit("PLAYER_LEAVING_WORLD");now=now+30;emit("PLAYER_ENTERING_WORLD");tick()
cmd("party home")
assert(R.live(c) and not R.linked(c,n) and n.openGroup)
click(pick("Link current visit"))
assert(R.linked(c,n) and n.zone=="The Deadmines" and n.origin=="Party in Stormwind City")
assert(R.wing(n).name==n.zone and not n.lock and not n.reset and #n.tasks==1)
assert(R.hud(c):find("Party Night"))
now=now+15;emit("BOSS_KILL",321,"Test boss")
for i=1,2 do emit("ENCOUNTER_LOOT_RECEIVED",321,278210,"link",1,c.name,c.class) end
assert(n.kills["Test boss"] and #n.receipts==1 and n.receipts[1].boss=="Test boss")
for i=1,#R.tabs do
    click(f.nav[i]);assert(f.mode==i)
    for _,b in ipairs(f.entries) do if b:visible() then b:run("OnEnter");b:run("OnLeave") end end
    clean()
end
location=nil;now=now+11;ns.Capture();location="The Deadmines";ns.Capture()
assert(not R.linked(c,n))
cmd("party home");click(pick("Link current visit"))
assert(R.linked(c,n) and n.partial and n.gap and not n.reset and #n.receipts==1)
cmd("party leave");click(pick("Archive The Deadmines"),true)
assert(not R.active(c) and R.book(c).history[1]==n)
assert(not R.start(c,"The Deadmines"))
location=nil;now=now+21;ns.Capture()
cmd("party start Gnomeregan")
local second=R.active(c)
assert(second.kind=="party" and not second.openGroup)
location="Wailing Caverns";ns.Capture();cmd("party home")
assert(pick("Different instance") and not R.attach(c,second) and second.zone=="Gnomeregan")
location="Gnomeregan";now=now+38;ns.Capture();cmd("party home")
click(pick("Link current visit"));assert(R.linked(c,second))
size=secret;R.scanGroup(c);assert(not R.seats(c))
size=4
cmd("party leave");click(pick("Archive Gnomeregan"),true)
location=nil;ns.Capture()
-- A raid can also start the journal in town without entering an instance.
raid=true;size=10;cmd("raidnight");click(pick("Start with current group"))
local third=R.active(c)
assert(third.kind=="raid" and third.openGroup and R.seats(c).mine==2 and rosterReads>0)
cmd("party");assert(R.active(c)==third and third.kind=="raid")
for _,opening in ipairs({"party social","party games","raidnight games","raidnight social","party table"}) do
    cmd(opening);local social=ForeverAccountBookRaidSocial
    assert(social:IsShown() and not f:IsShown() and social.page==(opening=="party table" and 3 or 1))
    assert(not ns.RaidSocial.prefs().enabled and #ns.RaidSocial.out==0)
    ns.RaidSocial.hide()
end
ns.RaidSocial.hide()
for _,action in ipairs({"party","raidnight"}) do
    combat=true;emit("PLAYER_REGEN_DISABLED");cmd(action);tick();assert(not f:IsShown())
    combat=false;emit("PLAYER_REGEN_ENABLED");tick()
    assert(f:IsShown() and f.owner==c and R.active(c)==third)
end
cmd("raid leave");click(pick("Archive "..third.zone),true)
raid=false;size=2;cmd("party start")
assert(R.active(c).kind=="party" and #R.book(c).history==3)
assert(R.book(c).history[3]==n and n.duty=="Meet at the fountain")
clean()
""")
print("Party Night passed: solo, open world, explicit dungeon links, all pages, raid groups, combat queue and archives.")

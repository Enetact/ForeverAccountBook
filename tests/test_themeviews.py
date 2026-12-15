"""Exercise portrait and landscape placement in the journal, games and pull recap."""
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
function GetServerTime() return now end
function IsInRaid() return true end
function IsInInstance() return true,"raid" end
function GetInstanceInfo() return "Onyxia's Lair","raid" end
function GetNumGroupMembers() return 40 end
function UnitInRaid() return 8 end
function GetRaidRosterInfo(i) return "Guest"..i,0,math.ceil(i/5) end
function m:SetTexCoord(...) self.coords={...} end
""")
for name in (src / "ForeverAccountBook.toc").read_text(encoding="utf8").splitlines():
    if name.endswith(".lua"):
        lua.execute((src / name).read_text(encoding="utf-8-sig"), "ForeverAccountBook", lua.globals().ns)

lua.execute(r"""
ForeverAccountBookDB={schema=1,ui={large=true},characters={}}
emit("ADDON_LOADED","ForeverAccountBook");emit("PLAYER_LOGIN");emit("PLAYER_ENTERING_WORLD")
local J,R,S,P=ns.Journey,ns.RaidNight,ns.RaidSocial,ns.PullSummary
local cmd=SlashCmdList.FOREVERACCOUNTBOOK
local function clean()
    local e=ns.issues[1];assert(not e,e and e.section.." "..e.message)
end
local function rgb(o)
    local c=o.color
    return string.format("%02x%02x%02x",math.floor(c[1]*255+.5),math.floor(c[2]*255+.5),math.floor(c[3]*255+.5))
end
local function art(o,ratio)
    assert(o and o:visible() and o.texture and o.w==ratio*o.h)
    assert(o.x>=0 and o.y>=0 and o.x+o.w<=o.parent.w and o.y+o.h<=o.parent.h)
    if ratio==1 then
        assert(o.texture==ns.Heroes.path)
        assert(math.floor(o.coords[1]*16)+math.floor(o.coords[3]*16)*16==ns.Heroes.index(J.player()))
    else
        assert(math.floor(o.coords[3]*4)+1==ns.Art.scene())
    end
end
local function shaded(o,shade)
    assert(shade:visible() and shade.color[4]>=.8 and shade.color[4]<1)
    assert(o.x>=shade.x and o.y>=shade.y and o.x+o.w<=shade.x+shade.w and o.y+o.h<=shade.y+shade.h)
end
cmd("raidnight");clean()
local raid=ForeverAccountBookRaidNight
art(raid.hero,1);art(raid.landscape,4)
assert(raid.title.x+raid.title.w<=raid.landscape.x and raid.context.x+raid.context.w<=raid.landscape.x)
assert(raid.landscape.x+raid.landscape.w<=raid.stat.x and raid.landscape.x+raid.landscape.w<=raid.info.x)
cmd("raid start");R.go(J.player(),2);clean()
assert(raid.seats[8]:visible() and not raid.landscape:visible())
R.go(J.player(),10);art(raid.landscape,4)
cmd("social");clean()
local social=ForeverAccountBookRaidSocial
assert(not social.art.landscape,"Postcard art allocated before the yearbook was opened")
S.options().color="7ee2bc"
cmd("social yearbook");clean()
art(social.hero,1);art(social.landscape,4);art(social.art.landscape,4)
shaded(social.score,social.shade);shaded(social.time,social.shade)
shaded(social.art.title,social.art.shade);shaded(social.art.stamp,social.art.shade)
assert(social.art.trophy.y>=social.art.landscape.y+social.art.landscape.h)
cmd("social pulls");clean()
local embedded=P.render(social.pulls)
art(embedded.landscape,4)
assert(embedded.blank.y>=embedded.landscape.y+embedded.landscape.h)
for i=1,4 do
    J.opts().landscape=i;S.refresh()
    art(embedded.landscape,4);art(social.landscape,4)
    assert(ns.Art.scene()==i)
end
J.opts().landscape=nil
cmd("pulls")
local win=ForeverAccountBookPullRecap
local pop=P.render(win.host)
art(win.hero,1);art(pop.landscape,4)
cmd("social yearbook");clean()
local count=#objects
for repeatView=1,2 do
    local gameInk=repeatView==1 and "7ee2bc" or "6ee0c6"
    S.options().color=gameInk
    for i=1,8 do
        J.opts().theme=i
        local _,base,panel=ns.Toolkit.swatch(i)
        cmd("raidnight");art(raid.hero,1);art(raid.landscape,4)
        assert(rgb(raid.base)==base and rgb(raid.sidebar)==panel)
        cmd("social yearbook");art(social.art.landscape,4)
        assert(rgb(social.base)==base and rgb(social.art.base)==base)
        assert(rgb(social.trim)==gameInk and rgb(social.subtitle)==gameInk)
        assert(rgb(social.nav[10].line)==gameInk)
        cmd("social pulls");art(embedded.landscape,4)
        assert(rgb(embedded.base)==base)
        cmd("pulls");art(win.hero,1);art(pop.landscape,4)
        assert(rgb(win.base)==panel and rgb(pop.base)==base)
        clean()
    end
end
assert(#objects==count,"A theme change allocated more native controls")
emit("ENCOUNTER_START",123,"Onyxia",1,40)
now=now+80;emit("ENCOUNTER_END",123,"Onyxia",1,40,1)
cmd("social pulls");clean()
assert(not embedded.landscape:visible() and embedded.badge.txt=="#1  Kill" and embedded.body:visible())
embedded.edit:SetText("Private reminder")
local kill=rgb(embedded.badge)
J.opts().theme=3;ns.ApplyOptions();clean()
assert(embedded.edit:GetText()=="Private reminder" and rgb(embedded.badge)==kill)
cmd("pulls");clean()
assert(pop.body:visible() and not pop.landscape:visible() and pop.metrics[1].number.txt=="1:20")
pop.edit:SetText("Quiet reminder")
J.opts().theme=7;ns.ApplyOptions();clean()
assert(pop.edit:GetText()=="Quiet reminder" and rgb(win.base)==ns.Art.palette().panel)
print("PASS - eight palettes, class portraits, 40 seats, shaded score and yearbook, pull recap, no repeat allocation")
""")

"""Exercise Home preset isolation and the shared Home/Play deck geometry."""
import ast
from pathlib import Path
from lupa.lua51 import LuaRuntime

here=Path(__file__).resolve().parent
src=here.parent/"ForeverAccountBook"
ui=ast.parse((here/"test_ui.py").read_text(encoding="utf8"))
mock=next(n.value for n in ast.walk(ui) if isinstance(n,ast.Constant) and isinstance(n.value,str) and "function emit(event," in n.value)
lua=LuaRuntime(unpack_returned_tuples=True)
lua.execute(mock+r"""
function InCombatLockdown() return false end
function IsShiftKeyDown() return shift end
""")
for name in (src/"ForeverAccountBook.toc").read_text(encoding="utf8").splitlines():
    if name.endswith(".lua"):
        lua.execute((src/name).read_text(encoding="utf8"),"ForeverAccountBook",lua.globals().ns)
lua.execute(r"""
emit("ADDON_LOADED","ForeverAccountBook");emit("PLAYER_LOGIN");emit("PLAYER_ENTERING_WORLD")
local cmd,c,E=SlashCmdList.FOREVERACCOUNTBOOK,ns.Journey.player(),ns.Explore
local other={name="Other",class="PRIEST",level=30,realm="Vale"}
ForeverAccountBookDB.characters.homeAlt=other
local personal={68,80,78,76,79,83}
c.accountHome=personal;c.accountStart=81
cmd("home")
local f=ForeverAccountBookWindow
local function click(control,mouse)
    assert(control:visible(),"invisible control")
    control:run("OnEnter");control:run("OnLeave");control:run("OnClick",mouse or "LeftButton")
    assert(#ns.issues==0,ns.issues[1] and ns.issues[1].message)
end
local function choose(i)
    click(f.tools[4]);assert(f.overlay:visible() and f.menu.entries[i].choice)
    click(f.menu.entries[i])
end
local function pages(expected)
    assert(f.deck:visible() and f.head.txt=="My home")
    for i,n in ipairs(expected) do
        local b=f.deck.cards[i]
        assert(b.record.page==n and b.heading.txt==ns.PageName(n),"unexpected page "..i)
        if n>=112 then assert(b.top.txt:find("HUB"))
        elseif n>=102 then assert(b.top.txt:find("TRACK")) end
    end
end
local function geometry(wide)
    assert(f.deck.wide==wide)
    for i,b in ipairs(f.deck.cards) do
        assert(b.w==(wide and 784 or 387) and b.h==(wide and 60 or 123))
        assert(b.x==(wide and 0 or (i-1)%2*397))
        assert(b.y==(wide and (i-1)*65 or math.floor((i-1)/2)*131))
        assert(b.bg.w==b.w and b.bg.h==b.h and b.accent.h==b.h)
        assert(b.note.w==(wide and 514 or 356) and b.action.align==(wide and "RIGHT" or "LEFT"))
        assert(b.x+b.w<=f.deck.w and b.y+b.h<=f.deck.h)
        for _,v in ipairs({b.top,b.n,b.heading,b.note,b.action,b.rim,b.image}) do
            assert(v.x>=0 and v.y>=0 and v.x+v.w<=b.w and v.y+v.h<=b.h)
        end
    end
end
pages(personal);geometry(false);assert(E.homeLayout(c)=="Personal")
choose(6);pages(personal);geometry(true)
cmd("play");geometry(false)
cmd("home");geometry(true)
choose(5);geometry(false)
choose(7);assert(f.head.txt==ns.PageName(73))
cmd("home")
local lvl={107,109,112,105,113,106}
local run={108,115,113,114,102,100}
local econ={114,110,104,111,93,54}
choose(2);assert(E.homeLayout(c)=="Leveling");pages(lvl)
assert(not c.homeLayouts and c.accountHome==personal)
click(f.deck.cards[1],"RightButton");click(f.menu.entries[3])
pages({109,112,107,105,113,106})
assert(c.homeLayouts.Leveling[3]==107 and c.accountHome==personal)
choose(3);pages(run)
click(f.deck.cards[2],"RightButton");click(f.menu.entries[8])
assert(#c.homeLayouts.Dungeons==5 and not f.deck.cards[6].record.page)
cmd("drops");shift=true;click(f.star);shift=false
assert(c.homeLayouts.Dungeons[6]==75)
cmd("home");choose(4);pages(econ)
cmd("drops");shift=true;click(f.star);shift=false;click(f.menu.entries[3])
assert(c.homeLayouts.Economy[3]==75)
cmd("home");click(f.deck.cards[2],"RightButton");click(f.menu.entries[7])
f.edit:SetText("Field notes");click(f.rows[1]);assert(c.homeLayouts.Economy[2]==83)
click(f.filters[2]);click(f.action);click(f.menu.entries[1])
assert(c.homeLayouts.Economy[3]==75)
click(f.action);click(f.menu.entries[2]);pages(econ)
assert(not c.homeLayouts.Economy and c.homeLayouts.Dungeons[6]==75 and c.homeLayouts.Leveling[3]==107)
choose(6);geometry(true);choose(1);geometry(true);pages(personal)
assert(c.accountHome==personal and not c.homeLayout and c.accountStart==81)
ns.VisitCharacter("homeAlt",81,1);geometry(false)
assert(not other.homeWide and not other.homeLayouts and not other.accountHome)
choose(2);pages(lvl)
choose(3);pages(run)
choose(4);pages(econ)
ns.VisitCharacter(ns.key,81,1);geometry(true);pages(personal)
choose(2);pages({109,112,107,105,113,106})
choose(1);choose(5);geometry(false);pages(personal)
assert(not c.homeWide and E.homeLayout(other)=="Economy" and not other.accountStart)
-- Empty is a valid custom set. A pending replacement cannot leak to another
-- preset, and old stored tables should survive the next redraw unchanged.
choose(4)
for _,id in ipairs(econ) do E.pin(c,id) end
cmd("home")
assert(#c.homeLayouts.Economy==0 and not f.deck.cards[1].record.page and not f.deck.cards[2]:visible())
choose(2);click(f.deck.cards[1],"RightButton");click(f.menu.entries[7])
assert(E.views[c].replace==109)
choose(4);assert(not E.views[c].replace and #c.homeLayouts.Economy==0)
click(f.filters[2]);click(f.action);click(f.menu.entries[2]);pages(econ)
choose(1);pages(personal)
local legacy={accountHome={80,80,9999,81,78},homeLayout="Old preset"}
local fallback=E.rows(legacy,81,1)
assert(fallback[1].page==80 and fallback[2].page==78 and not fallback[3].page)
assert(#legacy.accountHome==5 and E.homeLayout(legacy)=="Personal")
assert(#ns.issues==0)
print("PASS - personal and three editable Home layouts, isolated resets, Wide cards, Play restoration and alt selection")
""")

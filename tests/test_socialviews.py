"""Drive actual native controls on 12 pages with a pre-3.4 character and fresh alt."""
import ast
from pathlib import Path
from lupa.lua51 import LuaRuntime
here = Path(__file__).resolve().parent
src = here.parent / "ForeverAccountBook"
mock = next(n.value for n in ast.walk(ast.parse((here / "test_ui.py").read_text(encoding="utf8")))
            if isinstance(n, ast.Constant) and isinstance(n.value,str) and "function emit(event," in n.value)
lua = LuaRuntime(unpack_returned_tuples=True)
lua.execute(mock + r'''
RANDOM_ROLL_RESULT="%s rolls %d (%d-%d)"
function InCombatLockdown() return combat end
function RandomRoll(lo,hi)
    calls=(calls or 0)+1
    emit("CHAT_MSG_SYSTEM","Rowan Vale rolls "..hi.." ("..lo.."-"..hi..")","","","","","","","","","",calls)
end
function GetNumGroupMembers() return 0 end
function SendChatMessage() error("Visible chat prohibited") end
function UnitNameUnmodified(u) if u=="player" then return alt and "Ash" or "Rowan",alt and "Dawn" or "Vale" end end
''')
for name in (src/"ForeverAccountBook.toc").read_text(encoding="utf8").splitlines():
    if name.endswith(".lua"):
        lua.execute((src/name).read_text(encoding="utf-8-sig"),"ForeverAccountBook",lua.globals().ns)
lua.execute(r'''
ForeverAccountBookDB={schema=1,ui={large=true},characters={b={name="Rowan Vale",raidNight={history={},pins={}},legacyFlag=42}}}
emit("ADDON_LOADED","ForeverAccountBook");emit("PLAYER_LOGIN");emit("PLAYER_ENTERING_WORLD")
cmd=SlashCmdList.FOREVERACCOUNTBOOK;S=ns.RaidSocial
function clean()
    for _,err in ipairs(ns.issues) do error(err.section.." "..err.message) end
end
function click(x,right)
    assert(x and x:visible() and x.fn, "missing button "..tostring(x and x.cap.txt))
    x:run("OnEnter");x:run("OnLeave");x:run("OnClick",right and "RightButton" or "LeftButton");clean()
end
cmd("raidnight");clickRaid=ForeverAccountBookRaidNight.social;clickRaid:run("OnClick")
f=ForeverAccountBookRaidSocial
assert(f:visible() and not ForeverAccountBookRaidNight:visible() and #f.nav==12)
function page(i) click(f.nav[i]);assert(f.page==i) end
function typein(t)
    assert(f.edit:visible());f.edit:SetText(t);f.edit:run("OnEnterPressed");clean()
end
assert(not S.prefs().enabled and not S.prefs().keep and not S.prefs().share and #S.out==0)
page(12);click(f.rows[2]);click(f.rows[3]);click(f.rows[4])
assert(S.prefs().keep and S.prefs().names and S.prefs().share)
page(1);click(f.actions[3]);local r=S.room;assert(r and not r.sharedMode)
click(f.actions[3]);assert(f.page==2)
typein("0 99999");assert(S.options().lo==1 and S.options().hi==100)
typein("5 97");assert(S.options().lo==5 and S.options().hi==97)
click(f.actions[1]);assert(f.page==3 and r.game and not r.game.t.done)
click(f.actions[1]);assert(calls==1 and r.game.t.done and r.games==1)
page(4);click(f.next);click(f.rows[2]);typein("Friday #7ee2bc")
page(2);click(f.rows[2]);typein("Sing a tune");assert(#S.options().custom==1)
click(f.actions[2]);click(f.actions[1]);assert(f.page==3 and f.card:visible() and r.game.kind=="bingo")
assert(f.tint=="7ee2bc" and r.style=="Friday" and #r.game.t.cards[S.me].cells==25)
local function doCard()
    local view=f.card.socialCardView
    local hit
    for _,b in ipairs(objects) do
        if b.kind=="Button" and b:visible() and b.ready and b.handlers.OnClick then
            local par=b
            while par and par~=view do par=par.parent end
            if par then b:run("OnClick","LeftButton");hit=true;break end
        end
    end
    assert(hit);clean()
end
doCard();assert(r.game.t.cards[S.me].count==1)
click(f.actions[4]);click(f.actions[4]);assert(r.game.cancelled)
for _,i in ipairs({3,4,5}) do
    page(2);click(f.rows[i]);click(f.actions[1]);assert(f.page==3)
    doCard()
    if not r.game.t.done then click(f.actions[3]) end
    assert(r.game.t.done)
end
page(2);click(f.rows[6]);click(f.actions[1]);typein("7");assert(r.game.t.locked);typein("8");assert(r.game.t.done)
page(9);click(f.side[1]);click(f.actions[1]);assert(r.game.kind=="vote");click(f.rows[1]);click(f.actions[3])
assert(r.game.t.done and r.game.t.winners[1]==S.me)
page(10);typein("The last portal");click(f.actions[1]);assert(S.prefs().cards[1].quote=="The last portal")
click(f.side[1]);assert(f.details.quote=="The last portal")
page(6);click(f.actions[5]);assert(f.chart:visible())
function walk()
    for i=1,12 do
        page(i)
        for j=1,3 do if f.next:visible() then click(f.next) end end
        for j=1,3 do if f.sn:visible() then click(f.sn) end end
        assert(f.w*f.scale<=UIParent.w and f.h*f.scale<=UIParent.h)
        for _,v in ipairs(objects) do
            if v.parent==f and v:visible() then assert(v.x>=0 and v.y>=0 and v.x+v.w<=f.w and v.y+v.h<=f.h,v.kind.." "..v.txt) end
        end
    end
end
walk();local n=#objects
for _,size in ipairs({{800,600},{1280,720},{1920,1080},{3440,1440}}) do
 for _,z in ipairs({.75,1,1.2}) do
    UIParent:SetSize(unpack(size));ForeverAccountBookDB.ui.scale=z
    walk()
 end
end
for i=1,500 do page(i%12+1) end
assert(#objects==n,"Frame growth "..#objects.." vs "..n)
page(1);click(f.actions[4]);click(f.actions[4]);assert(not S.room)
combat=true;emit("PLAYER_REGEN_DISABLED");assert(not f:visible());cmd("social");assert(not f:visible())
combat=false;emit("PLAYER_REGEN_ENABLED");cmd("social stats");assert(f.page==5 and f:visible())
local p=S.prefs();assert(p.cards and p.boards and #p.cards==1)
f:Hide();alt=true;emit("PLAYER_LOGIN");cmd("social")
assert(not S.prefs().enabled and not S.prefs().cards and S.me=="Ash Dawn")
assert(ForeverAccountBookDB.characters.b.legacyFlag==42 and p.cards[1].quote=="The last portal")
clean();assert(#S.out==0)
print("PASS • Social UI controls, 12 pages x 12 layouts, 500 navigation switches, private migration, game paths and combat.")
''')

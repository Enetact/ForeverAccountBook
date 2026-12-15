"""Exercise the player card, theme gallery and artwork in the full Lua client."""
import ast
from pathlib import Path
import runpy
import struct

from lupa.lua51 import LuaRuntime

here = Path(__file__).resolve().parent
src = here.parent / "ForeverAccountBook"
data = (src / "Realms.tga").read_bytes()
assert data[:18] == struct.pack("<BBB9xHHBB", 0, 0, 2, 256, 256, 32, 8)
assert len(data) == 18 + 256 * 256 * 4 and set(data[21::4]) == {255}
assert len({data[18+i*65536:18+(i+1)*65536] for i in range(4)}) == 4
gen = here.parent / "tools" / "landscape_art.py"
if gen.exists():
    assert runpy.run_path(str(gen))["build"]() == data

tree = ast.parse((here / "test_ui.py").read_text(encoding="utf8"))
mock = next(n.value for n in ast.walk(tree) if isinstance(n, ast.Constant)
            and isinstance(n.value, str) and "function emit(event," in n.value)
lua = LuaRuntime(unpack_returned_tuples=True)
lua.execute(mock + """
function m:SetTexCoord(...) self.uv={...} end
function m:SetTexture(id,h,v,filter)
    if old and filter then error("Old client") end
    self.texture=id
end
function UnitSex() return 3 end
function InCombatLockdown() return combat end
function SetPortraitTexture(t,unit)
    assert(unit=="player")
    attempts=(attempts or 0)+1
    if reject then error("No portrait") end
    t:SetTexture("Live")
end
""")
for mod in (src / "ForeverAccountBook.toc").read_text(encoding="utf8").splitlines():
    if mod.endswith(".lua"):
        lua.execute((src / mod).read_text(encoding="utf8"), "ForeverAccountBook", lua.globals().ns)

lua.execute("""
emit("ADDON_LOADED","ForeverAccountBook");emit("PLAYER_LOGIN");emit("PLAYER_ENTERING_WORLD",true,false)
local A,J,cmd=ns.Art,ns.Journey,SlashCmdList.FOREVERACCOUNTBOOK
local w=ForeverAccountBookWelcome
local c=J.player()
assert(A.palette().name=="Sunspire" and A.scene()==1)
assert(c.sex==3 and w:visible() and w.player.txt==c.name and w.hero:visible() and not attempts)
assert(w.sky.texture:find("Realms") and w.hero.texture:find("Heroes") and w.who==c)
w:run("OnUpdate",5.5);assert(w.age.w<40 and w:IsShown())
w:run("OnUpdate",1);assert(not w:IsShown() and not w.handlers.OnUpdate)
emit("PLAYER_ENTERING_WORLD",false,false);assert(not w:IsShown())
cmd("gallery")
local f=ForeverAccountBookGallery
local function ok()
    local e=ns.issues[1]
    assert(not e,e and e.section.." "..e.message)
end
local function click(b)
    assert(b:visible())
    b:run("OnEnter");b:run("OnLeave");b:run("OnClick","LeftButton");ok()
end
assert(f:visible() and f.hero:visible() and f.player.txt==c.name)
for i,b in ipairs(f.swatches) do
    click(b);assert(A.palette().index==i and b.line:IsShown() and J.opts().theme==i)
end
old=true
for i,b in ipairs(f.skies) do
    click(b);assert(A.scene()==i and b.line:IsShown())
    assert(f.sky.uv[3]==((i-1)*64+.5)/256 and f.sky.uv[4]==(i*64-.5)/256)
    click(f.swatches[6]);assert(A.scene()==i)
    click(b);assert(J.opts().landscape==nil and A.scene()==2)
end
old=false
click(f.mode);assert(f.live:visible() and not f.hero:visible() and f.live.texture=="Live")
reject=true;emit("UNIT_PORTRAIT_UPDATE","player");assert(f.hero:visible() and not f.live:visible())
reject=false
local before=attempts
local altRecord={name="Vale",level=44,class="PRIEST",raceToken="Scourge",talents={points={0,2,31},tree=3}}
A.open(altRecord);assert(f.hero:visible() and f.player.txt=="Vale" and attempts==before)
assert(ns.Heroes.index(altRecord)==210)
for _,wh in ipairs({{420,310},{1280,720},{1920,1080},{3840,2160}}) do
    for _,zoom in ipairs({.65,1,1.4}) do
        UIParent:SetSize(wh[1],wh[2]);J.opts().scale=zoom;emit("DISPLAY_SIZE_CHANGED")
        assert(f.w*f.scale<=wh[1] and f.h*f.scale<=wh[2])
    end
end
local count=#objects
for i=1,250 do A.open(i%2==0 and altRecord or c);click(f.swatches[1+i%8]) end
assert(#objects==count)
click(f.login);assert(J.opts().loginArt==false)
click(f.preview);assert(w:IsShown() and w.who==c and w.live:IsShown())
combat=true;emit("PLAYER_REGEN_DISABLED");assert(not w:IsShown())
cmd("art");assert(not f:IsShown())
combat=false;emit("PLAYER_REGEN_ENABLED")
emit("PLAYER_LOGIN");emit("PLAYER_ENTERING_WORLD",true,false);assert(not w:IsShown())
J.opts().loginArt=true
emit("PLAYER_LOGIN");emit("PLAYER_ENTERING_WORLD",false,true);assert(not w:IsShown())
cmd("portrait");click(f.doll)
local main=ForeverAccountBookWindow
assert(main:IsShown() and main.crest and main.crest.live:visible())
click(main.crest);assert(f:IsShown() and f.player.txt==c.name)
for i,b in ipairs(f.swatches) do
    click(b)
    assert(main.paletteID==i and main.realmID==A.scene())
    for j,k in ipairs(main.cards) do
        if j>1 then assert(main.cards[j-1].view.uv[2]<k.view.uv[1]) end
        assert(k.scrim.color[4]>=.8 and k.view.uv[3]*4<A.scene())
    end
end
J.opts().contrast=true;ns.ApplyOptions();assert(main.cards[4].scrim.color[4]==1)
click(f.mode);assert(main.crest.hero:visible())
click(f.close);cmd("theme");click(main.rows[5]);assert(f:visible())
emit("PLAYER_LEAVING_WORLD");assert(not f:visible())
ok()
""")
print("PASS - player gallery, login, alt privacy, legacy textures, 8 themes, 4 skies, 12 layouts and 250 switches")

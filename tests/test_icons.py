"""Run the installed icon renderer through the real inventory and shopping controls."""
import ast
from pathlib import Path
import struct
import subprocess
import sys
from lupa.lua51 import LuaRuntime

root = Path(__file__).resolve().parents[1]
src = root / "ForeverAccountBook"
generator = root / "tools" / "icon_art.py"
if generator.is_file():
    subprocess.run([sys.executable, "-B", str(generator), "--check"], check=True)
atlas = (src / "Icons.tga").read_bytes()
assert atlas[:18] == struct.pack("<BBB9xHHBB", 0, 0, 2, 256, 256, 32, 8)
assert len(atlas) == 18 + 256 * 256 * 4
tree = ast.parse((root / "tests" / "test_ui.py").read_text(encoding="utf8"))
mock = next(n.value for n in ast.walk(tree) if isinstance(n, ast.Constant)
            and isinstance(n.value, str) and "function emit(event," in n.value)
lua = LuaRuntime(unpack_returned_tuples=True)
lua.execute(mock + r"""
function m:SetFrameStrata(value) self.strata=value end
function m:SetTexCoord(...) self.uv={...} end
function m:GetTexCoord() return unpack(self.uv or {0,0,0,1,1,0,1,1}) end
function m:SetTexture(file,h,v,filter)
    if legacy and filter then error("Old client") end
    if reject and type(file)=="string" and file:find("Icons$") then return false end
    self.texture=file
end
local items={8838,6149,3928,3858,6451,1710}
function C_Item.GetItemIconByID(id) return id+10000000 end
function C_Container.GetContainerItemInfo(i,s)
    local id=items[s]
    if not id or i~=0 then return end
    return {itemID=id,itemName="Test "..id,iconFileID=C_Item.GetItemIconByID(id),
            stackCount=s,quality=1,hyperlink="item:"..id}
end
""")
for mod in (src / "ForeverAccountBook.toc").read_text(encoding="utf8").splitlines():
    if mod.endswith(".lua"):
        lua.execute((src/mod).read_text(encoding="utf8"),"ForeverAccountBook",lua.globals().ns)
data = lua.globals().ns.IconData
for mapping in (data["items"], data.files, data.kinds, data.quest):
    for key, index in mapping.items():
        assert 0 <= index < 256 and int(index) == index, (key, index)
        x, y = (index % 16)*16, (index // 16)*16
        rgba = {atlas[18+i*4:22+i*4] for r in range(y+1, y+14)
                for i in range((255-r)*256+x+1, (255-r)*256+x+14)}
        assert len(rgba) >= 3, (key, index)
lua.execute(r"""
emit("ADDON_LOADED","ForeverAccountBook");emit("PLAYER_LOGIN");emit("PLAYER_ENTERING_WORLD")
local cmd,J,D=SlashCmdList.FOREVERACCOUNTBOOK,ns.Journey,ns.IconData
local function clean()
    local e=ns.issues[1]
    assert(not e,e and e.section.." "..e.message)
end
local function click(b)
    assert(b and b:visible())
    b:run("OnClick","LeftButton");clean()
end
local function cell(t,index)
    assert(t and t.texture=="Interface\\AddOns\\ForeverAccountBook\\Icons",t and tostring(t.texture))
    local x,y=index%16*16+1,math.floor(index/16)*16+1
    assert(t.uv[1]==(x+.5)/256 and t.uv[2]==(x+12.5)/256 and t.uv[3]==(y+.5)/256 and t.uv[4]==(y+12.5)/256)
end
assert(D.items[3928]~=D.items[6149] and D.items[3858]~=D.items[8838])
local c=J.player()
cmd("bagatlas");clean()
local f=ForeverAccountBookWindow
local b=f.trackPages[111]
assert(b:visible())
for i,id in ipairs({8838,6149,3928,3858,6451,1710}) do
    local card=b.cards[i]
    assert(card.record.id==id and card.record.link=="item:"..id)
    cell(card.art,D.items[id])
end
assert(not b.cards[7].art:visible())
click(b.cards[1]);assert(ns.BagAtlas.summary(c).item.id==8838)
cell(f.nav[3].icon,D.files[133633])
cmd("browse 8838");clean()
local v=f.browse
assert(v.selected.id==8838 and v.selected.total==1)
cell(v.cells[1].image,D.items[8838]);cell(v.image,D.items[8838])
cmd("gallery");clean()
local g=ForeverAccountBookGallery
assert(g.icons.cap.txt=="Pixel icons")
assert(f.strata=="HIGH" and g.strata=="DIALOG" and g.inset.layer=="BORDER")
assert(ForeverAccountBookWelcome.inset.layer=="BORDER" and ForeverAccountBookWelcome.age.layer=="ARTWORK")
cell(g.samples[2],D.items[3928])
click(g.icons)
assert(g.icons.cap.txt=="WoW icons" and J.opts().pixelIcons==false)
assert(v.cells[1].image.texture==10008838 and v.cells[1].image.uv[1]==.07)
assert(f.nav[3].icon.texture==133633 and f.nav[3].icon.uv[1]==.08)
assert(b.cards[2].art.texture==10006149)
local n=#objects
for i=1,10 do click(g.icons);click(g.icons) end
assert(#objects==n)
click(g.icons);cell(v.image,D.items[8838]);click(g.close)
cmd("shop 6149 10");clean()
local shop=f.trackPages[114]
assert(shop:visible() and c.shopping.manual[6149].qty==10)
local target
for _,card in ipairs(shop.cards) do if card.record and card.record.id==6149 then target=card end end
assert(target and target.record.link=="item:6149")
cell(target.art,D.items[6149]);click(target);assert(ns.Planner.mode==2)
local t=UIParent:CreateTexture()
t:SetTexCoord(.07,.93,.07,.93)
C_Item.GetItemInfoInstant=function(id) return id,"Quest","","",1,12,0 end
local seen={}
for i=1,24 do
    local id=999700+i
    ns.PaintIcon(t,10009999,id);cell(t,D.quest[id%24])
    assert(not seen[D.quest[id%24]]);seen[D.quest[id%24]]=true
end
ns.PaintIcon(t,10009999,271745);cell(t,D.items[271745])
C_Item.GetItemInfoInstant=nil
ns.PaintIcon(t,10009999,nil,nil,false)
legacy=true;ns.PaintIcon(t,10008838,8838);cell(t,D.items[8838]);legacy=false
ns.PaintIcon(t,10006149,6149);cell(t,D.items[6149])
ns.PaintIcon(t,10006149,nil,nil,false);assert(t.texture==10006149 and t.uv[1]==.07)
reject=true;ns.PaintIcon(t,10008838,8838);assert(t.texture==10008838 and t.uv[2]==.93);reject=false
ns.PaintIcon(t,10008838,8838);cell(t,D.items[8838])
ns.PaintIcon(t,9000000,9000000);assert(t.texture==9000000 and t.uv[1]==.07)
for _,page in ipairs({11,45,91,117}) do ns.Navigate(page,1);clean();assert(not f.action:visible(),page) end
assert(f.filters[3].cap.txt=="Options");click(f.filters[3]);assert(ns.Planner.mode==3)
ns.Navigate(44,1);click(f.action);assert(ns.Planner.mode==4)
for _,on in ipairs({true,false}) do
    ns.SetPixelIcons(on)
    cmd("check");clean()
    assert(ns.check.passed==473 and ns.check.total==473)
end
""")
print("PASS - pixel atlas, real item links, live toggles, pooled crops, shopping, bags and both 473-view sweeps")

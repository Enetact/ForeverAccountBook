"""Check the shipped pixel atlas and all 240 class, race and talent variants."""
from pathlib import Path
import runpy
import struct

from lupa.lua51 import LuaRuntime


root = Path(__file__).resolve().parents[1]
src = root / "ForeverAccountBook"
atlas = (src / "Heroes.tga").read_bytes()
assert atlas[:18] == struct.pack("<BBB9xHHBB", 0, 0, 2, 1024, 1024, 32, 8)
assert len(atlas) == 18 + 1024 * 1024 * 4
# The source generator is available in CI, but not in the installed package.
generator = root / "tools" / "hero_art.py"
if generator.is_file():
    assert atlas == runpy.run_path(str(generator))["atlas"]()

lua = LuaRuntime(unpack_returned_tuples=True)
lua.execute("""
ns={}; secret={}
function issecretvalue(x) return x==secret end
function CreateFrame() error("must reuse a texture") end
function UnitClass() error("must use the requested character") end
tex={}
function tex:SetTexture(path,h,v,filter)
    if oldClient and filter then error("legacy client") end
    self.path=path; self.filter=filter
end
function tex:SetTexCoord(a,b,c,d) self.a=a;self.b=b;self.c=c;self.d=d end
""")
lua.execute((src / "Heroes.lua").read_text(encoding="utf8"), "ForeverAccountBook", lua.globals().ns)
lua.execute("""
local H=ns.Heroes
assert(H and H.path=="Interface\\\\AddOns\\\\ForeverAccountBook\\\\Heroes" and not H.draw(nil))
assert(H.index(nil)==0 and H.index(3)==0 and H.index(secret)==0)
assert(H.index({race="Night Elf",sex=3})==5 and H.index({race="Undead"})==10)
assert(H.index({race="Nachtelf",raceToken="NightElf"})==4)
assert(H.index({class="PRIEST",raceToken=secret,race=secret,sex=secret,talents=secret})==100)
for _,points in ipairs({123,"bad",secret,{1,0,secret},{0,0,0},{1,0,1},{2,1,0},{true}}) do
    assert(H.index({class="PRIEST",talents={tree=3,points=points}})==100)
end
local jobs={"","WARRIOR","PALADIN","HUNTER","ROGUE","PRIEST","SHAMAN","MAGE","WARLOCK","DRUID","PRIEST","MAGE"}
local races={"Human","Dwarf","NightElf","Gnome","Orc","Scourge","Tauren","Troll","BloodElf","Draenei"}
for j,job in ipairs(jobs) do
    for k,race in ipairs(races) do
        for sex=2,3 do
            local hero={class=job,raceToken=race,sex=sex}
            if j==11 then hero.talents={tree=3,points={8,0,31}}
            elseif j==12 then hero.talents={tree=2,points={8,31,0}} end
            local n=(j-1)*20+(k-1)*2+sex-2
            assert(H.draw(tex,hero) and H.index(hero)==n)
            assert(tex.path==H.path and tex.filter=="NEAREST")
            assert(tex.a*1024==n%16*64+.5 and tex.b-tex.a==63/1024)
            assert(tex.c*1024==math.floor(n/16)*64+.5 and tex.d-tex.c==63/1024)
        end
    end
end
oldClient=true
assert(H.draw(tex,{}) and tex.path==H.path and not tex.filter)
""")

tiles = set()
for index in range(240):
    rows = []
    for y in range(64):
        start = 18 + 4096 * (1023 - (index // 16) * 64 - y) + (index % 16) * 256
        rows.append(atlas[start:start + 256])
    tile = b"".join(rows)
    alpha = tile[3::4]
    assert set(alpha) == {0, 255} and alpha.count(255) >= 2100
    assert not any(alpha[:64] + alpha[-64:] + alpha[::64] + alpha[63::64])
    assert len({tile[p:p + 4] for p in range(0, len(tile), 4)}) >= 20
    tiles.add(tile)
assert len(tiles) == 240
print("PASS • 240 unique 64px portraits, deterministic source, transparent borders, UVs and legacy characters.")

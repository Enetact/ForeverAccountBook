"""Equipment comparisons for duplicate school resistances and small upgrades."""
from pathlib import Path
from lupa.lua51 import LuaRuntime

src = Path(__file__).resolve().parent.parent / "ForeverAccountBook"
lua = LuaRuntime(unpack_returned_tuples=True)
lua.execute("""
ns={}
cache={}
C_Item={GetItemStats=function(s) return cache[s] end}
""")
lua.execute((src / "Gear.lua").read_text(encoding="utf8"), "ForeverAccountBook", lua.globals().ns)
lua.execute("""
local g=ns.Gear
local old,new={id=1},{id=2}
cache["item:1"]={}
cache["item:2"]={ITEM_MOD_NATURE_RESISTANCE_SHORT=10, NATURE_RESISTANCE=10}
for _,compact in ipairs({true,false}) do
    assert(g.delta(old,new,compact)=="+10 Nature Resistance")
end
assert(cache["item:2"].NATURE_RESISTANCE==10)
cache["item:1"]={RESISTANCE3_NAME=4}
RESISTANCE3_NAME="Localized school"
assert(g.delta(old,new)=="+6 Localized school")
ITEM_MOD_NATURE_RESISTANCE_SHORT="Localized Nature"
assert(g.delta(old,new)=="+6 Localized Nature")
assert(g.delta(new,old)=="-6 Localized Nature")
cache["item:1"]={ITEM_MOD_NATURE_RESISTANCE=10}
assert(g.delta(old,new)=="No comparable stat changes")
cache["item:2"].ITEM_MOD_NATURE_SPELL_DAMAGE_SHORT=10
assert(g.delta(old,new)=="+10 NATURE SPELL DAMAGE")
cache["item:2"]={ITEM_MOD_FIRE_RESISTANCE_SHORT=7,RESISTANCE2_NAME=7}
assert(g.delta(old,new)=="+7 Fire Resistance    -10 Localized Nature")
assert(g.delta(old,{id=3})=="Inspect item tooltips for stats")
assert(g.formatGain(.04)=="+0.04" and g.formatGain(-.04)=="-0.04")
assert(g.formatGain(28.1)=="+28.1" and g.formatGain(0)=="+0.0")
""")
print("Equipment stat aliases and gain formatting passed.")

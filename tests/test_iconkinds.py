"""Exercise item art hints with no inventory scan, server query or localized-name parsing."""
from pathlib import Path
import re

from lupa.lua51 import LuaRuntime


src = Path(__file__).resolve().parents[1] / "ForeverAccountBook"
lua = LuaRuntime(unpack_returned_tuples=True)
lua.execute("""
ns={}; private={}
function issecretvalue(v) return v==private end
function unexpected() error("Icon lookup must not start a scan or fetch") end
C_Item={GetItemInfo=unexpected,RequestLoadItemDataByID=unexpected}
ns.CatalogByID=unexpected
""")
for filename in ("IconKinds.lua", "GatherData.lua"):
    lua.execute((src / filename).read_text(encoding="utf8"), "ForeverAccountBook", lua.globals().ns)

lua.execute("""
local kind=ns.IconKind
for id,name in pairs(ns.GatherData.names) do assert(kind(id),name) end
for key,id in pairs({ore=2770,stone=7912,gem=12363,herb=2447,leather=2318,fish=6522,cloth=14047,
    dust=10940,heal=118,mana=2455,bandage=6451,key=277507,potion=250943,flask=13510,drink=8766}) do
    assert(kind(id)==key,key)
end
for i,expected in ipairs({"head","neck","shoulder","shirt","chest","belt","legs","feet","wrist","hands",
    "ring","ring","trinket","trinket","back","mainhand","offhand","ranged","tabard"}) do
    assert(kind(901000,i)==expected)
end
assert(not kind(nil) and not kind(private,private) and not kind(901000,20))
local n=0
C_Item.GetItemInfoInstant=function(id)
    n=n+1
    if id==901007 then return id,"Verbrauchbar","Trank","",777,0,1 end
    if id==901008 then return id,nil,nil,private,nil,private,private end
    if id==901009 then return private,"","","INVTYPE_HEAD",nil,4,1 end
    if id==901010 then return id+1,"","","INVTYPE_HEAD",nil,4,1 end
    if id==901011 then error("Unavailable") end
end
for _,v in ipairs({private,0,-1,0/0,math.huge,2^32,2.3,{},"2447",false}) do assert(not kind(v)) end
assert(kind(250937)=="potion" and n==0)
for i=1,120 do assert(kind(901007)=="potion") end
assert(n==1)
assert(not kind(901008) and not kind(901009) and not kind(901010) and not kind(901011))
assert(kind(901008,5)=="chest")
-- Cold lookups and errors must not persist as negative results.
assert(not kind(901012))
function GetItemInfoInstant(id) return id,"Autre","Autre","INVTYPE_ROBE",0,4,1 end
assert(kind(901012)=="chest" and kind(901011)=="chest")
C_Item=nil
local meta={
    {7,9,"","herb"},{7,7,"","material"},{7,6,"","leather"},{7,5,"","cloth"},
    {12,0,"","quest"},{9,0,"","recipe"},{1,0,"INVTYPE_BAG","bag"},{0,5,"","food"},
    {0,0,"","consumable"},{0,7,"","bandage"},{2,19,"INVTYPE_RANGEDRIGHT","wand"},
    {2,10,"INVTYPE_2HWEAPON","staff"},{4,6,"INVTYPE_SHIELD","shield"},{4,1,"INVTYPE_WRIST","wrist"},
    {4,0,"INVTYPE_FINGER","ring"},{4,7,"INVTYPE_RELIC","ranged"},{5,0,"","reagent"},
    {15,0,"",nil},{99,99,"",nil}
}
for i,row in ipairs(meta) do
    GetItemInfoInstant=function(id) return id,"Trank","Leder",row[3],999,row[1],row[2] end
    -- IDs deliberately collide in the bounded session cache.
    assert(kind(903000+i*512)==row[4],i)
end
""")

kind = lua.globals().ns.IconKind
plans = (src / "Planner.lua").read_text(encoding="utf8").split("local supplies={", 1)[1].split("\n}", 1)[0]
for item_id, name in re.findall(r'\{(\d+),"([^"]+)"', plans):
    assert kind(int(item_id)), name

data = src / "IconData.lua"
if data.exists():
    lua.execute(data.read_text(encoding="utf8"), "ForeverAccountBook", lua.globals().ns)
    names = set(re.findall(r'"([a-z]+)"', (src / "IconKinds.lua").read_text(encoding="utf8")))
    missing = names - {"number", "table", "string", "function"} - set(lua.globals().ns.IconData.kinds.keys())
    assert not missing, missing
print("PASS - pixel item hints, gathering and raid supplies, 19 slots, locale, hidden data and cache recovery")

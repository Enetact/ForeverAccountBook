"""Personal service stops and past sightings, with no game client or account."""
import ast
from pathlib import Path
from lupa.lua51 import LuaRuntime

here=Path(__file__).parent
src=here.parent/"ForeverAccountBook"
ui=ast.parse((here/"test_ui.py").read_text(encoding="utf8"))
mock=next(n.value for n in ast.walk(ui) if isinstance(n,ast.Constant) and isinstance(n.value,str) and "function emit(event," in n.value)
lua=LuaRuntime(unpack_returned_tuples=True)
lua.execute(mock+r"""
function IsControlKeyDown() return ctrl end
function InCombatLockdown() return combat end
function issecretvalue(x) return x=="secret" end
function IsInInstance() return false,"none" end
x=.25
C_Map={GetBestMapForUnit=function() return 1429 end,GetMapInfo=function(id) return {mapID=id,name="Map "..id} end,
    GetPlayerMapPosition=function() if x then return {x=x,y=.35} end end,
    GetMapWorldSize=function() return 1000,500 end}
""")
for name in (src/"ForeverAccountBook.toc").read_text(encoding="utf8").splitlines():
    if name.endswith(".lua"):
        lua.execute((src/name).read_text(encoding="utf8"),"ForeverAccountBook",lua.globals().ns)
lua.execute(r"""
emit("ADDON_LOADED","ForeverAccountBook");emit("PLAYER_LOGIN");emit("PLAYER_ENTERING_WORLD")
local cmd,c=SlashCmdList.FOREVERACCOUNTBOOK,ns.Journey.player()
local F=ns.Field
local function rows(mode) return ns.FieldRows(c,57,mode) end
local function find(list,name)
    for _,v in ipairs(list) do if v.name==name then return v end end
    error("Missing "..name)
end
local function pointCount(list)
    local n=0
    for _,r in ipairs(list) do if r.loc then n=n+1 end end
    return n
end
local scans=0
function UnitClassification() scans=scans+1 end
function UnitName(unit) if unit=="target" or unit=="npc" then scans=scans+1 end end
cmd("mark")
local marks=rows(1)
assert(not c.fieldSpots and not c.fabPoint)
assert(find(marks,"Vendor").kind=="Service" and find(marks,"Rare").kind=="Sighting")
x=.45;find(marks,"Vendor").action()
assert(c.fieldSpots[1].x==45 and c.fieldSpots[1].kind=="Vendor")
x=.3;cmd("mark merchant Supplies");x=.4;cmd("mark repair Forge")
x=.5;cmd("mark rare Ridge patrol");cmd("mark sighting ridge patrol")
assert(#c.fieldSpots==4 and c.fieldSpots[1].visits==2 and c.fieldSpots[1].kind=="Rare")
assert(c.fieldSpots[1].label:find("Ridge patrol",1,true))
x=.25
local list=rows(2)
assert(list[2].name:find("Supplies",1,true) and list[2].note:find("~50 yd",1,true))
assert(list[3].name:find("Forge",1,true) and list[4].kind=="Past sighting")
assert(list[4].extra:find("unknown",1,true) and pointCount(list)==4)
assert(#F.circuit(c,1429)==4 and not c.fabPoint)
local preview
ns.QuestMap.showPoint=function(who,p) assert(who==c);preview=p end
ctrl=true;list[3].action("LeftButton");ctrl=false
assert(preview.x==40 and not c.fabPoint)
list[4].action("LeftButton");assert(c.fabPoint.x==50)
local other={name="Ash",fieldSpots={{kind="Vendor",label="Alt",x=25,y=35,map=1429}}}
ForeverAccountBookDB.characters.a=other
assert(not F.mark(other,"vendor"))
rows(4)[1].action()
assert(#F.points(c)==5 and rows(2)[2].name==list[2].name)
local maps=ns.MapPins.catalog(c)
local n=0
for _,p in ipairs(maps[1429]) do
    if p.layer.key=="gather" then n=n+1;assert(p.label~="Alt") end
end
assert(n==4 and ns.ActivityMap.summary(c).counts.gather==4)
for _,kind in ipairs({"Flight","Rare","Repair","Vendor"}) do
    rows(2)[1].action("RightButton")
    assert(rows(2)[1].value==kind)
    for _,p in ipairs(F.points(c)) do assert(p.kind==kind) end
    find(ns.MapPins.rows(c,1),"Gathering filter").action("RightButton")
    assert(c.mapLayers.kind==kind and not c.mapLayers.world and not c.mapLayers.mini)
end
local scale=C_Map.GetMapWorldSize
C_Map.GetMapWorldSize=nil
assert(rows(2)[2].kind~="Saved stop")
C_Map.GetMapWorldSize=scale
x=nil;assert(not F.mark(c,"repair"))
assert(F.mark(c,"shop Camp",{map=100,x=10,y=15}))
assert(#F.points(c,100)==1 and #F.points(c,1429)==5)
x=.25;combat=true;assert(not F.mark(c,"vendor"))
combat="secret";assert(not F.mark(c,"rare"))
combat=false;assert(not F.mark(c,"repair","secret"))
assert(not F.mark(c,"rare",{map=10,x="secret",y=20}))
assert(scans==0 and #c.fieldSpots==5)
assert(#ns.issues==0,ns.issues[1] and ns.issues[1].message)
print("PASS - manual vendor, repair and rare bookmarks, local distance, character isolation and native map catalog")
""")

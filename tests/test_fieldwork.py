"""Manual field journal and learned profession paths with real Nav and Trade code."""
from pathlib import Path
import re
from lupa.lua51 import LuaRuntime

src = Path(__file__).resolve().parents[1] / "ForeverAccountBook"
thresholds = re.findall(r"^(\d+) (\d+) (\d+) (\d+) (\d+)$",
                        (src / "Fieldwork.lua").read_text(encoding="utf8"), re.MULTILINE)
assert len(thresholds) == len({r[0] for r in thresholds}) == 2508
assert all(0 < int(y) <= int(g) <= int(gray) for _, _, y, g, gray in thresholds)
lua = LuaRuntime(unpack_returned_tuples=True)
lua.execute(r"""
local clock=1000
function GetServerTime() clock=clock+1;return clock end
function InCombatLockdown() return combat end
function GetSubZoneText() return "Test Valley" end
function CreateFrame() return {RegisterEvent=function() end,SetScript=function() end} end
function IsShiftKeyDown() return shifted end
local position={x=.3,y=.45}
C_Map={GetBestMapForUnit=function() return 1429 end,GetMapWorldSize=function() return 1000,800 end,
    GetMapInfo=function(id) return {name="Map "..id} end,
    GetPlayerMapPosition=function() if not blocked then return position end end}
c={name="Player",realm="One",bags={},bank={},faction="Alliance"}
alt={name="Alt",realm="Two",bags={},bank={}}
ForeverAccountBookDB={characters={main=c,second=alt}}
ns={key="main",Planner={},Journey={clock=GetServerTime,player=function() return ForeverAccountBookDB.characters[ns.key] end},
    Navigate=function(t,m) target=t;mode=m end,
    Guide={open=function(_,id) quest=id end}}
""")
for filename in ("Gear.lua", "Trade.lua", "Navigation.lua", "Fieldwork.lua"):
    lua.execute((src / filename).read_text(encoding="utf8"), "ForeverAccountBook", lua.globals().ns)
lua.execute(r"""
local F=ns.Field
local function rows(t,m) return ns.FieldRows(c,t,m) end
local function get(list,name)
    for _,r in ipairs(list) do if r.name==name then return r end end
    error("No row "..name)
end
local function click(t,m,name,mouse) get(rows(t,m),name).action(mouse or "LeftButton") end
for t=57,58 do for m=1,4 do
    local a,note=rows(t,m);assert(a[1] and type(note)=="string")
end end
assert(not c.fieldSpots and not c.fabPoint)
blocked=true
assert(not F.mark(c,"herb") and not F.mark(c,"unknown"))
assert(not F.mark(c,"herb",{map=0,x=10,y=20}))
assert(not F.mark(c,"ore",{map=1,x=0/0,y=20}))
assert(not F.mark(c,"fish",{map=1,x=0,y=0}))
blocked=nil;combat=true
assert(not F.mark(c,"skin"))
combat=nil
assert(not F.mark(alt,"chest"))
assert(F.mark(c,"herb Peacebloom"))
assert(c.fieldSpots[1].x==30 and c.fieldSpots[1].y==45)
assert(F.mark(c,"herb peacebloom",{map=1429,x=30.04,y=45}))
assert(#c.fieldSpots==1 and c.fieldSpots[1].visits==2)
assert(F.mark(c,"herb Silverleaf"))
assert(F.mark(c,"ore Copper|c\nline"))
assert(not c.fieldSpots[1].label:find("[|%c]"))
assert(#F.points(c,1429)==3 and not c.fabPoint)
local copy=F.points(c,1429)
copy[1].x=90;assert(c.fieldSpots[1].x==30)
get(rows(57,2),"Spot category").action("LeftButton")
assert(#F.points(c,1429)==2)
get(rows(57,2),"Spot category").action("RightButton")
c.fabPoint={map=1413,x=37,y=31,label="Destination"}
c.places={{map=1413,x=28,y=25,label="Saved"}}
rows(57,1)[1].action("LeftButton");click(57,1,"Fishing")
assert(c.fieldSpots[1].map==1413 and c.fieldSpots[1].x==37)
rows(57,1)[1].action("LeftButton");click(57,1,"Treasure")
assert(c.fieldSpots[1].map==1413 and c.fieldSpots[1].x==28)
assert(c.fabPoint.x==37)
local route=F.circuit(c,1413,{map=1413,x=27,y=25})
assert(#route==2 and route[1].x==28 and math.abs(route[1].distance-10)<.01)
assert(F.circuit(c,1429)[1].map==1429)
click(57,2,"Map 1413");assert(target==57 and mode==3)
rows(57,3)[3].action();assert(c.fabPoint.map==1413)
ns.key="second";assert(F.mark(alt,"fish Pond"));ns.key="main"
assert(#F.points(c,1429)==3)
rows(57,4)[1].action();assert(#F.points(c,1429)==4 and F.points(c,1429)[1].shared)
assert(#F.points(alt,1429)==1)
local before=#c.fieldSpots
rows(57,4)[3].action();assert(#c.fieldSpots==before)
rows(57,4)[3].action("RightButton");assert(#c.fieldSpots==before)
rows(57,4)[3].action()
for i=1,16 do GetServerTime() end
assert(rows(57,4)[3].value=="Remove" and #c.fieldSpots==before)
rows(57,4)[3].action();rows(57,4)[3].action()
assert(#c.fieldSpots==before-1 and #alt.fieldSpots==1)
rows(57,4)[1].action()
for i=#c.fieldSpots+1,F.limit do
    assert(F.mark(c,"landmark "..i,{map=1429,x=i%90+2,y=i%80+1}))
end
assert(not F.mark(c,"landmark extra") and #c.fieldSpots==F.limit)
assert(#F.circuit(c,1429,ns.Nav.here())==18)
assert(not F.points(c,1429)[1].shared)

c.skills={{name="First Aid",rank=30,max=75},{name="Alchemy",rank=70,max=75}}
c.trade={book={["First Aid"]={rows={
    {name="Linen Bandage",key="s3275",output=1251,mats={{id=2589,name="Linen Cloth",count=1}}},
    {name="Unknown",key="s9999999",mats={},partial=true}}},
    Alchemy={rows={{name="Minor Mana Potion",key="s2331",mats={},choices=true}}}}}
c.bags={{id=2589,count=2}}
assert(#rows(58,1)==12)
for _,r in ipairs(rows(58,1)) do
    r.action()
    assert(#rows(58,2)>=6 and #rows(58,3)>=6 and #rows(58,4)>1)
end
click(58,1,"First Aid");assert(target==58 and mode==2)
click(58,2,"Triage");assert(quest==6624)
c.faction="Horde";click(58,2,"Triage");assert(quest==6622)
local recipe=c.trade.book["First Aid"].rows[1]
assert(F.difficulty(recipe,20)=="Orange" and F.difficulty(recipe,30)=="Yellow")
assert(F.difficulty(recipe,45)=="Green" and F.difficulty(recipe,60)=="Gray")
assert(F.difficulty({key="cFirst Aid/Linen Bandage",output=1251},45)=="Green")
assert(F.difficulty({key="s9999999",output=1251},45)=="Check")
local r=get(rows(58,4),"Linen Bandage")
assert(r.kind=="Yellow" and r.note:find("2 batches"))
r.action("LeftButton");assert(c.trade.plan.s3275==1)
shifted=true;r.action("LeftButton");assert(c.trade.plan.s3275==6)
shifted=nil;r.action("RightButton");assert(c.trade.plan.s3275==5)
local needs=false
for _,v in ipairs(rows(58,3)) do if v.name=="Linen Cloth" and v.value=="Need 3" then needs=true end end
assert(needs)
click(58,1,"Herbalism");click(58,2,"Gathering journal")
assert(target==57 and mode==2 and #F.points(c,1429)==2)
click(58,1,"Cooking");click(58,2,"Clamlette Surprise");assert(quest==6610)
click(58,1,"Fishing");click(58,2,"Nat Pagle, Angler Extreme");assert(quest==6607)
assert(#alt.fieldSpots==1 and not alt.trade)
""")
print("Fieldwork OK, manual marks, character isolation, map and circuits, recipe windows and craft plan.")

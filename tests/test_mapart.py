"""Embedded quest maps with simulated Forever art, phase changes and unavailable tiles."""
import ast
from pathlib import Path

from lupa.lua51 import LuaRuntime

here = Path(__file__).parent
src = here.parent / "ForeverAccountBook"
ui = ast.parse((here / "test_ui.py").read_text(encoding="utf8"))
mock = next(n.value for n in ast.walk(ui) if isinstance(n, ast.Constant)
            and isinstance(n.value, str) and "function emit(event," in n.value)
lua = LuaRuntime(unpack_returned_tuples=True)
lua.execute(mock + r"""
function m:SetTexCoord(l,r,t,b) self.right=r;self.bottom=b end
function issecretvalue(v) return v=="SECRET" end
function InCombatLockdown() return combat end
function IsInInstance() return inside,inside and "party" or "none" end
C_Map={
    GetBestMapForUnit=function() return 1429 end,
    GetMapInfo=function(id) return {name="Map "..id} end,
    GetPlayerMapPosition=function() return {x=.5,y=.3} end
}
""")
for name in (src / "ForeverAccountBook.toc").read_text(encoding="utf8").splitlines():
    if name.endswith(".lua"):
        lua.execute((src / name).read_text(encoding="utf8"), "ForeverAccountBook", lua.globals().ns)

lua.execute(r"""
emit("ADDON_LOADED","ForeverAccountBook");emit("PLAYER_LOGIN");emit("PLAYER_ENTERING_WORLD")
local player=ns.Journey.player()
SlashCmdList.FOREVERACCOUNTBOOK("hub")
local z=ForeverAccountBookWindow.zoneMap
local function update(map,c)
    z:update(c or player,{mapID=map},0,"No quests","activity")
end
local function grid()
    assert(not z.drawn and z.bottom.txt:find("Coordinate grid"))
    for _,tile in ipairs(z.tiles) do assert(not tile:visible()) end
end
local function near(a,b) assert(math.abs(a-b)<.0001) end
assert(z:visible());grid()
local layer={layerWidth=500,layerHeight=360,tileWidth=256,tileHeight=256}
local files={21,22,23,24}
local phase,requests=1,0
C_Map.GetMapArtID=function() return phase end
C_Map.GetMapArtLayers=function() return {layer} end
local function textures(id,index)
    requests=requests+1
    assert(index==1 and (id==1429 or id==1437))
    return files
end
C_Map.GetMapArtLayerTextures=textures
update(1429)
assert(z.drawn and z.bottom.txt:find("WoW map art") and #z.tiles==4)
local last=z.tiles[4]
assert(last:visible() and last.texture==24 and z.tiles[2].texture==22)
near(last.x+last.w,z.surface.w);near(last.y+last.h,z.surface.h)
near(last.right,244/256);near(last.bottom,104/256)
update(1429);assert(requests==1)
files={31,32,33,34};phase=2
update(1429);assert(requests==2 and last.texture==34 and z.tiles[4]==last)
update(1437);assert(requests==3 and z.map==1437)

-- Missing APIs invalidate even a previously good cache. Incomplete or refused
-- tiles must leave the whole grid readable, and the next update may recover.
C_Map.GetMapArtLayerTextures=nil;update(1437);grid()
C_Map.GetMapArtLayerTextures=textures
for _,bad in ipairs({false,0,-1,0/0,math.huge,5.5,2147483648,"SECRET"}) do
    files={31,32,bad,34};update(1437);grid()
end
files={31,32,33};update(1437);grid()
files={31,32,33,34}
last.SetTexture=function() return false end
update(1437);grid()
last.SetTexture=function() error("texture unavailable") end
update(1437);grid()
last.SetTexture=nil;update(1437);assert(z.drawn and last:visible())
phase=3
C_Map.GetMapArtLayers=function() error("no art") end
update(1437);grid()
C_Map.GetMapArtLayers=function() return {{layerHeight=1,layerWidth=49,tileWidth=1,tileHeight=1}} end
update(1437);grid();assert(#z.tiles==4)
C_Map.GetMapArtLayers=function() return {{layerHeight="SECRET"}} end
update(1437);grid()
C_Map.GetMapArtLayers=function() return {layer,{layerWidth=100,layerHeight=80,tileWidth=128,tileHeight=128}} end
C_Map.GetMapArtLayerTextures=function(_,index) return index==1 and {1,2} or {81} end
update(1437)
assert(z.drawn and z.tiles[1].texture==81 and not z.tiles[2]:visible() and not last:visible())
near(z.tiles[1].w,z.surface.w);near(z.tiles[1].h,z.surface.h)
C_Map.GetMapArtID=nil;C_Map.GetMapArtLayers=nil
update(1437);grid()

-- The bridge must receive the selected zone even when the player is elsewhere
-- and the embedded view has fallen back to a grid.
local shown={}
ns.QuestMap={show=function(c,id) assert(c==player);shown[#shown+1]=id end}
local function world(id)
    assert(z.world:visible() and z.world.cap.txt=="World map")
    local before=#shown
    z.world:run("OnEnter");z.world:run("OnLeave");z.world:run("OnClick","LeftButton")
    assert(#shown==before+1 and shown[#shown]==id)
end
update(1437);world(1437)
ns.ZoneMap.map=1436
z:update(player,{},0,"No matches");world(1436)
for _,mode in ipairs({"trail",true}) do
    z:update(player,{{loc={map=1428,number=1,x=45,y=80},name="Stop",note="Turn in"}},0,"",mode)
    world(1428)
end
update(nil);assert(not z.world:visible())
update(1437,{});assert(not z.world:visible())
update(1429);combat=true
z.world:run("OnClick","LeftButton");combat=false;inside=true
z.world:run("OnClick","LeftButton");inside=false
assert(#shown==4 and #ns.issues==0)
print("PASS - native quest art, tile clipping and rejection, alternate layers, phase cache and four World map shortcuts")

-- Three separate goals begin with one pickup in Orgrimmar. Another quest has
-- exactly the same displayed title and coordinates, but a different quest ID.
local Q,M=ns.Guide,ns.ZoneMap
local goals={71001,71002,71003,71004}
local titles={"First delivery","A second errand","The final shipment","Separate errand"}
local shared={id=72001,name="Report for duty"}
local other={id=72002,name=shared.name}
local ctx={c=player,best={},live={},done={},steps={}}
local ranked={}
for i,id in ipairs(goals) do
    ns.QuestIndex[id]={id=id,name=titles[i]}
    ctx.best[id]={name="Reward "..i,gain=i,verdict="Upgrade"}
    ranked[i]={questKey=id}
end
ns.QuestIndex[shared.id]=shared;ns.QuestIndex[other.id]=other
Q.context=function(c) assert(c==player);return ctx end
Q.picks=function(context,m) assert(context==ctx and (m==1 or m==3));return ranked end
local split
Q.destination=function(context,q)
    assert(context==ctx)
    local actual=q.id==goals[4] and other or shared
    local p={map=1454,x=49.8,y=43.2,label=actual.name}
    if split and q.id==goals[3] then p[split]=p[split]+1 end
    return p,"Earlier quest",actual
end
M.focus[player]=1454
local nearby=M.rows(player,1)
assert(#nearby==2,"Nearby should have two actual pickups, got "..#nearby)
local index=nearby[1].questKey==shared.id and 1 or 2
local pickup=nearby[index]
assert(pickup.questKey==shared.id and nearby[3-index].questKey==other.id)
for i=1,3 do
    assert(pickup.keywords:find(tostring(goals[i]),1,true),"Missing search ID "..goals[i])
    assert(pickup.extra:find(titles[i],1,true),"Missing follow-up "..titles[i])
end
assert(not pickup.extra:find(titles[4],1,true))
assert(not pickup.keywords:find(tostring(goals[4]),1,true))
local opened
Q.open=function(c,id) assert(c==player);opened=id end
ns.QuestMap.modified=function() return false end
z:update(player,nearby,0,"")
z.buttons[index]:run("OnClick","LeftButton")
assert(opened==shared.id,"Nearby click must open the current prerequisite")
for _,axis in ipairs({"x","y"}) do
    split=axis
    assert(#M.rows(player,1)==3,"Separate "..axis.." positions must remain distinct")
end
split="map"
for _,r in ipairs(M.rows(player,1)) do
    assert(r.loc.map==1454 and not r.extra:find(titles[3],1,true),"A different map leaked into Nearby")
end
split=nil

-- Comparing gear and reviewing a saved route still operate on original goals.
player.routeQuests={goals[4],goals[2],goals[3],goals[1]}
for mode=2,3 do
    local rows=M.rows(player,mode)
    assert(#rows==#goals,"Expected one row per original goal in mode "..mode)
    local seen={}
    for i,r in ipairs(rows) do
        assert(not seen[r.questKey]);seen[r.questKey]=true
        if mode==3 then assert(r.questKey==player.routeQuests[i]) end
    end
    for _,id in ipairs(goals) do assert(seen[id],"Missing goal "..id) end
end
print("PASS - Orgrimmar shared prerequisites, same-name pickups, quest clicks and separate gear and route goals")
""")

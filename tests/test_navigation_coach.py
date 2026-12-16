"""Check the published Quest Coach stop on both live navigation surfaces."""
import ast
from pathlib import Path

from lupa.lua51 import LuaRuntime

tests = Path(__file__).resolve().parent
src = tests.parent / "ForeverAccountBook"
mock = next(node.value for node in ast.walk(ast.parse((tests / "test_ui.py").read_text(encoding="utf8")))
            if isinstance(node, ast.Constant) and isinstance(node.value, str) and "function emit(event," in node.value)
lua = LuaRuntime(unpack_returned_tuples=True)
lua.execute(mock + r"""
function m:GetTexture() return self.texture end
function m:IsVisible() return self:visible() end
function m:EnableMouse(on) self.mouse=on end
function m:SetPoint(point,relative,from,x,y) self.relative=relative; self.x=x; self.y=-y end
function InCombatLockdown() return combat end
function IsInInstance() return inside,inside and "party" or "none" end
function UnitOnTaxi() return taxi end
function GetPlayerFacing() return 0 end
local function forbidden() violations=violations+1;error("Player action required") end
violations=0
AcceptQuest=forbidden;CompleteQuest=forbidden;GetQuestReward=forbidden
map,x=1444,.5
Minimap:SetSize(192,192)
C_Map={GetBestMapForUnit=function() return map end,
    GetPlayerMapPosition=function() if x then return {x=x,y=.5} end end,
    GetMapWorldSize=function() return 1000,1000 end,
    GetMapInfo=function(id) return {mapID=id,name=id==1444 and "Feralas" or "Tanaris"} end,
    SetUserWaypoint=forbidden,ClearUserWaypoint=forbidden}
C_Minimap={GetUiMapID=function() return map end,GetViewRadius=function() return 100 end}
C_CVar={GetCVarBool=function() return false end,SetCVar=forbidden}
""")
for file in (src / "ForeverAccountBook.toc").read_text(encoding="utf8").splitlines():
    if file.endswith(".lua"):
        lua.execute((src / file).read_text(encoding="utf8"), "ForeverAccountBook", lua.globals().ns)
lua.execute(r"""
emit("ADDON_LOADED","ForeverAccountBook");emit("PLAYER_LOGIN");emit("PLAYER_ENTERING_WORLD")
local J,N,T=ns.Journey,ns.Nav,ns.MinimapRoute
local c,o=J.player(),J.opts()
local point={map=1444,x=55,y=50}
local q={objectives={{map=1444,x=55,y=50,name="Runestones",kind="item",count=7}},
    finish=point,finisher="The Herbalist"}
local live={id=9100091,title="Stones of the forest",objectives={"[-] Runestones 4/7"},counts={{have=4,need=7}}}
c.active={live}
local step={id=live.id,title=live.title,p=point,stage="Objective",q=q}
local plan={steps={step},revision=1}
local pin=N.copy(point)
pin.levelRoute=true;c.fabPoint=pin
local r=setmetatable({current=function() return plan end, owns=function() return c.fabPoint==pin end},
    {__index=ns.LevelRoute})
ns.LevelRoute=r
local previews=0
ns.QuestMap.showLevel=function(who) assert(who==c);previews=previews+1 end
local function update()
    N.refresh()
    assert(#ns.issues==0,ns.issues[1] and ns.issues[1].message)
    assert(violations==0)
end
update()
local f,b=ForeverAccountBookCompass,ForeverAccountBookMinimapRoute
assert(f:visible() and b:visible() and f.motif.mouse==false)
local function motif(key,parent,size)
    assert(f.motif:visible() and f.motif.key==key and f.motif.relative==parent and f.motif.w==size)
    local visible=0
    for _,piece in ipairs(objects) do
        if piece.parent==f.motif and piece.layer=="ARTWORK" and piece:visible() then
            assert(piece.x>=0 and piece.y>=0 and piece.x+piece.w<=size and piece.y+piece.h<=size)
            visible=visible+1
        end
    end
    assert(visible>1)
end
motif("Objective",f.badge,18)
assert(f.arrow:visible() and f.cell==8 and b.markers[1]:visible() and not b.action:visible())
o.stillCompass=true;update()
assert(f.letter:visible() and b.fallback:visible() and b.fallback.txt=="E" and not b.arrow:visible())
o.stillCompass=false;o.contrastCompass=true;update();assert(f.motif.tint=="ffffff")
o.contrastCompass=false
x=.545;update()
motif("Objective",f.dial,36)
assert(f.nameText.txt=="3 left • Collect Runestones" and f.text.txt==live.title)
assert(not f.info.txt:find("Pin") and not f.letter:visible() and not f.arrow:visible())
assert(b.here:visible() and b.action:visible() and b.action.txt=="3 LEFT")
live.counts[1].have=5;update()
assert(f.nameText.txt:find("^2 left") and b.action.txt=="2 LEFT")
-- A mismatched count is not evidence for the estimated work at this pin.
q.objectives[1].count=8;update()
assert(not f.nameText.txt:find(" left") and b.action.txt=="SEARCH")
q.objectives[1].count=7
Minimap:SetSize(94,94);update();assert(b.here:visible() and not b.action:visible())
Minimap:SetSize(192,192)
local count=#objects
for _,v in ipairs({{"Turn in","TURN IN","Turn in at The Herbalist"},{"Pick up","ACCEPT","Pick up quest"},
    {"Entrance","ENTRY","Go to dungeon entrance"},{"Patrol","GATHER","Look for nodes"}}) do
    step.stage=v[1];x=.5;update()
    motif(step.stage,f.badge,18)
    x=.545;update();motif(step.stage,f.dial,36)
    assert(b.action:visible() and b.action.txt==v[2] and f.nameText.txt==v[3])
    assert(c.fabPoint==pin and plan.steps[1]==step and not live.done)
end
assert(#objects==count)
step.stage="Objective";map=1446;update();motif("Paused",f.dial,36)
assert(not b:visible() and not f.arrow:visible() and f.text.txt=="Feralas")
assert(f.info.txt:find("Click for map") and previews==0)
f:run("OnClick","LeftButton");assert(previews==1 and c.fabPoint==pin)
map=1444;x=nil;update()
assert(not T.drawn and f.info.txt:find("Click to preview"))
x=.5;taxi=true;update();assert(not T.drawn and f.info.txt:find("In transit"))
taxi=false;inside=true;update();assert(not T.drawn and f.info.txt:find("Read your log"))
inside=false;update();assert(T.drawn and f.arrow:visible())
-- A preview, stale click or a delayed update cannot revive retired pins.
local function quiet()
    update()
    assert(not T.drawn and not f:visible())
    f:run("OnClick","LeftButton");assert(previews==1)
end
plan.refreshing=true;quiet();plan.refreshing=nil
step.preview=true;quiet();step.preview=nil
step.forecast=true;quiet();step.forecast=nil
plan.decision={kind="giver",p=point};plan.steps={};quiet()
plan=nil;quiet()
assert(N.set(c,{map=1446,x=40,y=40,label="Personal"}))
assert(f:visible() and not f.motif:visible() and f.letter:visible() and f.letter.txt=="MAP")
assert(not T.drawn and not c.fabPoint.levelRoute and #ns.issues==0 and violations==0)
print("PASS - coach artwork, arrival counts, travel hints, map preview and stale pin isolation")
""")

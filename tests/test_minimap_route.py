"""Replay the real minimap driver, overlay, player controls and level route in Lua 5.1."""
import ast
from pathlib import Path
from lupa.lua51 import LuaRuntime

base = Path(__file__).resolve().parent
src = base.parent / "ForeverAccountBook"
tree = ast.parse((base / "test_ui.py").read_text(encoding="utf8"))
mock = next(n.value for n in ast.walk(tree) if isinstance(n, ast.Constant)
            and isinstance(n.value, str) and "function emit(event," in n.value)
lua = LuaRuntime(unpack_returned_tuples=True)
lua.execute(mock + r"""
function m:GetTexture() return self.texture end
function m:SetTexCoord(...) self.uv={...};self.repaints=(self.repaints or 0)+1 end
function m:IsVisible() return self:visible() end
function m:EnableMouse(on) self.mouse=on end
function m:GetZoom() return zoom end
function m:GetZoomLevels() return levels end
function m:SetFrameLevel(n) self.level=n end
function m:GetFrameLevel() return self.level or 2 end
function issecretvalue(v) return v=="secret" end
function InCombatLockdown() return combat or false end
function IsInInstance() return inside or false,inside and "party" or "none" end
function UnitOnTaxi() return taxi end
function UnitInVehicle() return vehicle end
function GetPlayerFacing() return face end
function GetNumGroupMembers() return 0 end
function IsControlKeyDown() return false end
function IsShiftKeyDown() return false end
function IsOutdoors() return outside end
function IsInGroup() return false end
function IsInRaid() return false end
function C_QuestLog.GetNumQuestLogEntries() return 0,0 end
local function forbidden() violations=violations+1;error("Never set native navigation controls") end
violations=0;Minimap.SetZoom=forbidden;SetCVar=forbidden
x,y,map,shownMap,span,radius=.5,.5,1429,1429,1000,100
face,rotate,zoom,levels,outside=0,false,0,6,true
C_Map={
    GetBestMapForUnit=function() return map end,
    GetPlayerMapPosition=function() return {x=x,y=y} end,
    GetMapWorldSize=function() return span,span end,
    GetMapInfo=function(id) return {mapID=id,name="Test "..id} end,
    SetUserWaypoint=forbidden,ClearUserWaypoint=forbidden
}
C_Minimap={GetUiMapID=function() return shownMap end,GetViewRadius=function() return radius end}
C_CVar={GetCVarBool=function(key) if key=="rotateMinimap" then return rotate end end,SetCVar=forbidden}
Minimap:SetSize(192,192)
""")
for module in (src / "ForeverAccountBook.toc").read_text(encoding="utf8").splitlines():
    if module.endswith(".lua"):
        lua.execute((src / module).read_text(encoding="utf8"), "ForeverAccountBook", lua.globals().ns)
lua.execute(r"""
emit("ADDON_LOADED","ForeverAccountBook");emit("PLAYER_LOGIN");emit("PLAYER_ENTERING_WORLD")
local J,N,M,T,R=ns.Journey,ns.Nav,ns.MapPins,ns.MinimapRoute,ns.LevelRoute
local c,o=J.player(),J.opts()
local driver
for _,v in ipairs(objects) do if v.events.QUEST_POI_UPDATE and v.handlers.OnEvent then driver=v end end
local function clean()
    assert(#ns.issues==0,ns.issues[1] and ns.issues[1].section.." • "..ns.issues[1].message)
    assert(violations==0)
end
local function tick()
    assert(driver.handlers.OnUpdate,"Minimap driver stopped")
    driver:run("OnUpdate",.21)
    clean()
end
local function close(a,b)
    assert(math.abs(a-b)<.00001,tostring(a).." expected "..tostring(b))
end
local function point(east,north)
    return {map=map,x=50+east/10,y=50-north/10,label="Camp"}
end
local function click(b)
    assert(b:visible())
    b:run("OnEnter");b:run("OnLeave");b:run("OnClick","LeftButton");clean()
end
assert(T.enabled(c) and not T.drawn and not ForeverAccountBookMinimapRoute)
assert(N.set(c,point(0,150)))
local root=ForeverAccountBookMinimapRoute
assert(T.drawn and root:visible() and root.mouse==false and root.parent==Minimap)
local function hidden()
    clean();assert(not T.drawn and not root:IsShown(),T.status)
end
-- A compass bearing on a fixed minimap is independent of player facing.
-- With rotation, a player facing west sees north to the right.
local turn=2*math.pi
for mode=0,1 do
    rotate=mode==1
    for i=0,31 do
        local angle=i*turn/32
        c.fabPoint=point(150*math.sin(angle),150*math.cos(angle))
        face=turn*8/32
        tick()
        local cell=(i+mode*8)%32
        assert(root.cell==cell and root.arrow:visible() and not root.markers[1]:visible(),i)
        close(root.ax,80*math.sin(cell*turn/32));close(root.ay,80*math.cos(cell*turn/32))
        close(root.arrow.uv[1],(cell%8*32+.5)/256)
        close(root.arrow.uv[3],(math.floor(cell/8)*32+.5)/256)
    end
end
local repaints=root.arrow.repaints
tick();tick();assert(root.arrow.repaints==repaints)
o.contrastCompass=true;tick();assert(root.cell==39)
o.contrastCompass=false
face="secret";tick();hidden()
C_Minimap.IsRotateMinimapIgnored=function() return true end
tick();assert(T.drawn and root.cell==31)
C_Minimap.IsRotateMinimapIgnored=nil
-- No texture available. The fallback names world bearings while its
-- position follows the rotating map.
local art=root.art
root.art=nil;face=turn/4;c.fabPoint=point(0,150);tick()
assert(root.fallback:visible() and root.fallback.txt=="N" and not root.arrow:visible())
close(root.ax,80);close(root.ay,0);root.art=art
face=turn/4;rotate=false;c.fabPoint=point(54,0);tick()
assert(root.markers[1]:visible() and root.markers[1].num.txt=="1")
close(root.markers[1].cx,54*96/100)
rotate=true;tick();close(root.markers[1].cx,0);close(root.markers[1].cy,-54*96/100)
rotate=false;face=0
radius=150;tick();close(root.markers[1].cx,54*96/150)
Minimap:SetSize(256,256);tick();close(root.markers[1].cx,54*128/150)
Minimap:SetSize(192,192)
-- Unreliable scale means a direction only, never a fabricated numbered pin.
for _,v in ipairs({0,-1,0/0,"secret"}) do
    radius=v;tick();assert(T.status=="Bearing only" and root.arrow:visible() and not root.markers[1]:visible())
end
radius=100;span=nil;tick();assert(T.status=="Bearing only" and not root.here:visible())
span=1000;Minimap:SetSize(192,150);tick();assert(T.status=="Bearing only")
Minimap:SetSize(192,192)
local modern=C_Minimap.GetViewRadius
C_Minimap.GetViewRadius=nil
for z=0,5 do
    zoom=z;tick()
    assert(root.markers[1]:visible(),T.status);close(root.markers[1].cx,54*96/((7-z)*100/3))
end
for _,z in ipairs({-1,1.5,6,"secret"}) do zoom=z;tick();assert(T.status=="Bearing only") end
zoom=3;levels=7;tick();assert(T.status=="Bearing only")
levels=6;outside=false;tick();assert(T.status=="Bearing only")
outside=true;C_Minimap.GetViewRadius=modern
-- HERE has a distinct enter and exit threshold. It does not complete a step.
c.fabPoint=point(10,0);tick()
assert(root.here:visible() and root.here.txt=="HERE" and not root.arrow:visible() and root.used==3)
x=.495;tick();assert(root.here:visible())
x=.491;tick();assert(not root.here:visible() and root.arrow:visible())
x=.5;c.fabPoint=point(54,0);tick()
-- Suspend and resume through the real driver. No map layer needs enabling.
Minimap:Hide();tick();hidden()
Minimap:Show();Minimap:SetSize(80,80);tick();hidden()
Minimap:SetSize(192,192)
for _,id in ipairs({1430,0,"secret",false}) do
    shownMap=id or nil;tick()
    assert(T.status=="Bearing only" and root.arrow:visible() and root.used>0)
    for _,b in ipairs(root.markers) do assert(not b:visible()) end
end
shownMap=map;c.fabPoint.map=1430;tick();hidden()
c.fabPoint.map=map;taxi=true;tick();hidden()
taxi=nil;vehicle=true;tick();hidden()
vehicle=nil;x="secret";tick();hidden()
x=.5;tick();assert(T.drawn)
combat=true;emit("PLAYER_REGEN_DISABLED");hidden()
combat=false;emit("PLAYER_REGEN_ENABLED");assert(T.drawn)
inside=true;M.refresh();hidden()
inside=nil;M.refresh();assert(T.drawn)
-- A dashboard toggle affects the active character only. It leaves the
-- existing waypoint and the independent floating compass alone.
SlashCmdList.FOREVERACCOUNTBOOK("")
local f=ForeverAccountBookWindow
local pin=c.fabPoint
local alt={}
T.toggle(alt);assert(alt.miniGuide==nil and T.enabled(c))
click(f.miniGuide);hidden()
assert(not T.enabled(c) and c.fabPoint==pin and ForeverAccountBookCompass:visible())
click(f.miniGuide);assert(T.drawn and c.fabPoint==pin)
click(f.arrow);assert(T.drawn and not ForeverAccountBookCompass:visible())
f:Hide()
local function setting(name)
    for _,r in ipairs(M.rows(c,1)) do
        if r.name==name then r.action();return end
    end
    error("Missing map control "..name)
end
setting("Hide both overlays");hidden();assert(c.fabPoint==pin and not T.enabled(c))
setting("Minimap route");assert(T.drawn and not c.mapLayers.mini and c.fabPoint==pin)
N.clear(c);hidden();assert(not driver.handlers.OnUpdate)
-- Four distinct, genuine turn-ins provide one gold leg and three teal legs.
local locations={point(0,70),point(70,0),point(0,-70),point(-70,0)}
c.active={};c.completed={};c.level=46;c.coachMinutes=60
for i,p in ipairs(locations) do
    local id=932100+i
    local title="Return "..i
    ns.QuestIndex[id]={id=id,name=title,finish=p,level=46,min=40,kind="normal",xp=2400}
    c.active[i]={id=id,done=true,title=title}
end
C_QuestLog.IsComplete=function() return true end
C_QuestLog.GetNumQuestLogEntries=function() return 4,4 end
R.command(c,"start")
local s=R.current(c)
assert(s and #s.steps==4 and R.owns(c) and T.drawn)
for i,v in ipairs(s.steps) do
    local b=root.markers[i]
    assert(b:visible() and b.mouse==false and b.num.txt==tostring(i))
    close(b.cx,(v.p.x-50)*9.6);close(b.cy,(50-v.p.y)*9.6)
end
local gold,teal=0,0
for i=1,root.used do
    local d=root.dots[i]
    assert(d:visible() and d.mouse==false and d.core:visible())
    local color=d.core.color
    if d.primary then assert(color[1]>color[2] and color[2]>color[3]);gold=gold+1
    else assert(color[2]>color[1] and color[3]>color[1]);teal=teal+1 end
end
assert(gold>0 and teal>0)
-- Large maps hit the capped pool. A stable update creates no new objects.
Minimap:SetSize(560,560);tick()
assert(root.used==48 and #root.dots==48)
local count=#objects
for i=1,40 do tick() end
assert(#objects==count)
Minimap:SetSize(192,192);tick()
assert(root.used<48)
for i=root.used+1,48 do assert(not root.dots[i]:visible()) end
-- Do not connect a later route marker across an invalid intervening leg.
local second=s.steps[2].p
for _,p in ipairs({point(250,0),{map=1430,x=50,y=50},{map=map,x=0,y=0},{map=map,x=60,y=50,floor=2}}) do
    s.steps[2].p=p;tick()
    assert(root.markers[1]:visible() and not root.markers[2]:visible() and not root.markers[3]:visible())
end
s.steps[2].p=second
s.refreshing=true;tick();hidden()
s.refreshing=nil;local exact=c.fabPoint
c.fabPoint=N.copy(exact);tick();hidden()
c.fabPoint=exact;local first=s.steps[1].p
s.steps[1].p=point(14,12);tick();hidden()
s.steps[1].p=first;tick();assert(T.drawn and root.markers[1]:visible())
-- A fresh publish of the same destination preserves HERE at 15 yards.
local dx,dy=(first.x-50)/7,(first.y-50)/7
x=first.x/100-.010*dx;y=first.y/100-.010*dy;tick();assert(root.here:visible())
x=first.x/100-.015*dx;y=first.y/100-.015*dy;tick();assert(root.here:visible())
R.command(c,"refresh");tick();assert(root.here:visible(),"Same destination lost arrival on republish")
R.invalidate("scan");tick();assert(root.here:visible(),"Same stop lost arrival on refresh")
R.current(c).steps[1].stage="Objective"
tick();assert(not root.here:visible(),"New quest stage retained old arrival")
R.command(c,"pause");hidden();assert(not R.current(c) and not c.fabPoint)
c.fabPoint=exact;M.refresh();hidden()
c.fabPoint=nil;x=.5;y=.5;R.command(c,"resume")
assert(T.drawn and R.owns(c))
assert(N.set(c,point(0,-130)))
assert(not R.current(c) and not R.owns(c) and T.drawn and root.cell==16)
R.command(c,"end");assert(c.fabPoint and T.drawn)
N.clear(c);hidden();clean()
print("PASS - minimap route, 64 bearings, modern and legacy zoom, restrictions, controls, pooling, stale routes and takeover")
""")

"""Lua 5.1 tests for native map overlays with synthetic frames and public API reads."""
from pathlib import Path

from lupa.lua51 import LuaRuntime

src = Path(__file__).resolve().parents[1] / "ForeverAccountBook"
lua = LuaRuntime(unpack_returned_tuples=True)
lua.execute("""
ns={key="me",Planner={},Navigate=function(t,m) tab=t;mode=m end}
function CreateFrame() return {SetScript=function() end,RegisterEvent=function() end} end
function GetServerTime() return 1000 end
""")
for file in ("Gear","Journey","Navigation","LootData","MapData","Farming"):
    lua.execute((src / f"{file}.lua").read_text(encoding="utf8"), "ForeverAccountBook", lua.globals().ns)
lua.execute("""
local methods={}
local function noop() end
function methods:SetScript(k,fn) self[k]=fn end
function methods:SetPoint(at,parent,anchor,x,y) self.where=anchor;self.x=x;self.y=y end
function methods:ClearAllPoints() self.x=nil;self.y=nil end
function methods:SetParent(t) self.host=t end
function methods:EnableMouse(v) self.mouse=v end
function methods:SetScale(s) self.zoom=s end
function methods:SetSize(w,h) self.w=w;self.h=h end
function methods:SetText(s) self.value=s end
function methods:SetFrameLevel(n) self.level=n end
function methods:GetFrameLevel() return 5 end
function methods:Hide() self.visible=false end
function methods:Show() self.visible=true end
function methods:IsVisible() return self.visible end
function methods:GetWidth() return self.w end
function methods:GetHeight() return self.h end
function methods:GetCanvasScale() return self.scale end
function methods:GetCanvas() return self.canvas end
function methods:GetMapID() return self.map end
methods.RegisterEvent=noop;methods.SetFont=noop;methods.SetTextColor=noop;methods.SetColorTexture=noop;methods.SetAllPoints=noop
local function widget() return setmetatable({visible=true},{__index=methods}) end
methods.CreateTexture=widget;methods.CreateFontString=widget
frames={}
function CreateFrame(kind,n,parent)
    local f=widget();f.host=parent
    if parent then frames[#frames+1]=f else driver=f end
    return f
end
STANDARD_TEXT_FONT="Test"
WorldMapFrame=widget();WorldMapFrame.scale=1;WorldMapFrame.map=1429
canvas=widget();canvas.w=1000;canvas.h=700;WorldMapFrame.canvas=canvas
Minimap=widget();Minimap.w=200;Minimap.h=200
timeNow=12345;radius=100;heading=0;rotating=false;ignore=false
combat=false;instance=false;playerMap=1429;miniMap=1429;scale=1000
function GetTime() return timeNow end
function GetPlayerFacing() return heading end
function IsInInstance() if instance then return true,"party" end return nil,"none" end
function InCombatLockdown() return combat end
C_CVar={GetCVarBool=function(key) assert(key=="rotateMinimap");return rotating end}
C_Minimap={GetUiMapID=function() return miniMap end,GetViewRadius=function() return radius end,
    IsRotateMinimapIgnored=function() return ignore end}
C_Map={
    GetBestMapForUnit=function() return playerMap end,
    GetPlayerMapPosition=function() return {x=.50,y=.50} end,
    GetMapInfo=function(m) return {name="Test "..m} end,
    GetMapWorldSize=function() return scale,scale end
}
c={name="Current",level=10,faction="Alliance",fabPoint={map=1429,x=55,y=50,label="Goal"},
    places={{map=1429,x=45,y=50,label="My place"},{map=1429,x=0,y=0,label="Invalid"}},
    fieldSpots={{map=1429,x=50,y=55,label="A leaf",kind="Herb"},
        {map=1429,x=53,y=53,label="A rock",kind="Ore"},
        {map=1429,x=0/0,y=54,label="Bad point",kind="Ore"}},
    fieldShowAlts=true}
alt={name="Other",level=10,fieldSpots={{map=1429,x=49,y=49,label="Private",kind="Ore"}}}
ForeverAccountBookDB={characters={me=c,other=alt}}
builds=0
ns.Circuits={points=function(v)
    builds=builds+1
    return {{map=1429,x=50,y=44,label="Quest",number=1,questKey=99,action=function() followed=true end},
        {map=1429,x=55,y=50,label="Overlap",number=2},
        {map=1429,x=50,y=50,label="Center",number=3}}
end}
ns.Nav.refresh=function() end
""")
lua.execute((src / "MapPins.lua").read_text(encoding="utf8"), "ForeverAccountBook", lua.globals().ns)
lua.execute("""
local M=ns.MapPins
local function tick(dt) timeNow=timeNow+(dt or .25);driver:OnUpdate(dt or .25) end
local function near(x,y) return math.abs(x-y)<.00001 end
local function pin(host,token)
    for _,f in ipairs(frames) do
        if f.host==host and f.visible and f.token==token then return f end
    end
end
local function click(m,i,mouse) M.rows(c,m)[i].action(mouse or "LeftButton") end
local function lookup(label)
    for _,r in ipairs(M.rows(c,3)) do if r.name==label then return r end end
end
driver:OnEvent("PLAYER_LOGIN")
assert(#frames==0 and driver.OnUpdate==nil and not c.mapLayers and builds==0)
assert(not M.summary(c).world and not M.summary(c).mini)
assert(#M.rows(c,1)==7 and #M.rows(c,2)==7 and #M.rows(c,4)>=4)
click(1,1);click(1,2)
local s=M.summary(c)
assert(s.world and s.mini and s.worldDrawn==3 and s.miniDrawn==2 and s.points==4)
assert(pin(canvas,"+").x==550 and pin(canvas,"+").y==-350 and pin(canvas,"+").where=="TOPLEFT")
assert(pin(canvas,"1") and not pin(canvas,"2") and pin(canvas,"3"))
assert(pin(Minimap,"+").where=="CENTER" and near(pin(Minimap,"+").x,50) and near(pin(Minimap,"+").y,0))
assert(near(pin(Minimap,"1").y,60) and not pin(Minimap,"2") and not pin(Minimap,"3"))
for _,f in ipairs(frames) do assert(f.mouse==false and not f.OnClick) end
local built,objects=builds,#frames
for i=1,5 do tick() end
assert(builds==built and #frames==objects)
WorldMapFrame.scale=2;tick()
assert(pin(canvas,"+").glyph.zoom==.5 and pin(canvas,"+").x==550)
WorldMapFrame.GetViewRect=function() return {
    GetLeft=function() return .1 end,GetRight=function() return .52 end,
    GetTop=function() return .1 end,GetBottom=function() return .45 end} end
tick();assert(not pin(canvas,"+") and pin(canvas,"1") and M.summary(c).worldDrawn==1)
WorldMapFrame.GetViewRect=nil;tick();assert(pin(canvas,"+"))
radius=200;tick();assert(near(pin(Minimap,"+").x,25))
rotating=true;heading=math.pi/2;tick()
assert(near(pin(Minimap,"+").y,-25) and near(pin(Minimap,"+").x,0))
ignore=true;tick();assert(near(pin(Minimap,"+").x,25))
ignore=false;heading=nil;tick();assert(not pin(Minimap,"+") and pin(canvas,"+"))
rotating=false;radius=0;tick();assert(M.summary(c).miniDrawn==0)
radius=100;miniMap=1411;tick();assert(M.summary(c).miniDrawn==0)
miniMap=1429;scale=nil;tick();assert(M.summary(c).miniDrawn==0)
scale=1000;tick();assert(pin(Minimap,"+"))
function issecretvalue(v) return v==1429 end
tick();assert(not pin(Minimap,"+") and not pin(canvas,"+"))
issecretvalue=nil
WorldMapFrame.map=1436;tick();assert(not pin(canvas,"+") and pin(Minimap,"+"))
click(1,4);assert(lookup("The Deadmines"))
WorldMapFrame.map=1429
click(2,4);click(2,5);click(2,6)
assert(lookup("My place") and lookup("A leaf") and lookup("A rock"))
assert(not lookup("Invalid") and not lookup("Private") and not lookup("Bad point"))
assert(pin(canvas,"G") and pin(canvas,"S") and pin(canvas,"F"))
local trailStop
local trail={{map=1429,x=73,y=28,label="Trail camp"}}
ns.Trails={points=function() return trail end,follow=function(ch,i) assert(ch==c);trailStop=i end}
assert(not lookup("Trail camp"))
click(2,7)
local camp=lookup("Trail camp")
assert(camp and pin(canvas,"T1"))
camp.action("RightButton");assert(tab==106 and mode==1 and not trailStop)
camp.action("LeftButton");assert(trailStop==1)
trailStop=nil;trail[1].x=39;camp.action("LeftButton");assert(not trailStop)
click(2,7,"RightButton");assert(not lookup("Trail camp") and not pin(canvas,"T1"))
click(1,5);assert(lookup("A leaf") and not lookup("A rock"))
click(2,5);assert(pin(canvas,"G") and not pin(Minimap,"G"))
click(2,5);assert(not pin(canvas,"G") and pin(Minimap,"G"))
click(2,5);assert(not lookup("A leaf"))
lookup("Quest").action("LeftButton");assert(followed)
lookup("My place").action("LeftButton");assert(c.fabPoint.label=="My place")
assert(pin(canvas,"+").x==450)
M.rows(alt,1)[1].action()
assert(alt.mapLayers.world and not alt.mapLayers.mini and M.summary(alt).worldDrawn==0)
assert(c.mapLayers.mini and pin(Minimap,"+"))
combat=true;driver:OnEvent("PLAYER_REGEN_DISABLED")
assert(not driver.OnUpdate and not pin(canvas,"+") and not pin(Minimap,"+") and #M.rows(c,3)==0)
M.refresh();assert(not driver.OnUpdate)
combat=false;instance=true;driver:OnEvent("PLAYER_REGEN_ENABLED")
assert(not driver.OnUpdate and not pin(canvas,"+"))
instance=false;driver:OnEvent("PLAYER_ENTERING_WORLD");assert(pin(canvas,"+"))
local api=C_Minimap;C_Minimap=nil;tick()
assert(not pin(Minimap,"+") and pin(canvas,"+"))
C_Minimap=api;WorldMapFrame.canvas=nil;tick()
assert(not pin(canvas,"+") and pin(Minimap,"+"))
WorldMapFrame.canvas=canvas
for i=1,60 do c.places[i]={map=1429,x=2+(i%10)*8,y=3+math.floor(i/10)*9,label="Point "..i} end
M.refresh()
assert(M.summary(c).worldDrawn==48 and M.summary(c).miniDrawn<=12)
local count=#frames
for i=1,25 do tick() end
assert(#frames==count)
click(1,7);assert(not driver.OnUpdate and not M.summary(c).world and not M.summary(c).mini)
assert(c.mapLayers.farm=="Both" and #c.places==60)
for _,f in ipairs(frames) do if f.host==canvas or f.host==Minimap then assert(not f.visible) end end
""")
print("Map layer checks passed for defaults, privacy, rotation, zoom, scale, hidden APIs, filters and frame reuse.")

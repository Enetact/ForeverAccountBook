"""Lua 5.1 tests for native map overlays with synthetic frames and public API reads."""
from pathlib import Path

from lupa.lua51 import LuaRuntime

src = Path(__file__).resolve().parents[1] / "ForeverAccountBook"
lua = LuaRuntime(unpack_returned_tuples=True)
lua.execute("""
ns={key="me",Planner={},Insights={},Navigate=function(t,m) tab=t;mode=m end}
function CreateFrame() return {SetScript=function() end,RegisterEvent=function() end} end
function GetServerTime() return 1000 end
""")
for file in ("Gear","Journey","Navigation","LootData","MapData","Farming","Guide","GatherData"):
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
methods.RegisterForClicks=noop;methods.SetJustifyH=noop;methods.SetWordWrap=noop;methods.SetHighlightTexture=noop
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
lua.execute((src / "QuestMap.lua").read_text(encoding="utf8"), "ForeverAccountBook", lua.globals().ns)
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
assert(#M.rows(c,1)==10 and #M.rows(c,2)==8 and #M.rows(c,4)>=4)
assert(M.rows(c,2)[8].value=="Off")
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

-- One-shot preview while the two native layers are off. Never modify saved settings.
local opts=c.mapLayers
local pt={map=1429,x=55,y=50,label="Selected quest"}
local oldPoint=c.fabPoint
local oldBuilds=builds
assert(not M.previewQuest(alt,pt) and not M.previewQuest(c,{map=1429,x=0,y=0}))
assert(M.previewQuest(c,pt) and M.previewing(c).label==pt.label and not M.previewing(alt))
local raised=pin(canvas,"!")
assert(raised.level>2000 and raised.glyph.level>raised.level and not raised.glyph.mouse)
assert(raised.diameter>=22 and #raised.halo==3 and raised.halo[3].visible)
local highest=3740
local manager={GetValidFrameLevel=function(self,kind,i)
    assert(kind=="PIN_FRAME_LEVEL_TOPMOST" and i>100);return highest
end}
WorldMapFrame.GetPinFrameLevelsManager=function() return manager end
tick();assert(raised.level>highest and raised.level<highest+10)
highest=4870;tick();assert(raised.glyph.level>highest and raised.halo[1].visible)
local unchanged=raised.halo
assert(M.previewQuest(c,pt) and raised.halo==unchanged)
pt.x=17
assert(M.previewing(c).x==55 and pin(canvas,"!").x==550 and not pin(canvas,"+"))
assert(not pin(Minimap,"!") and c.mapLayers==opts and c.fabPoint==oldPoint and builds==oldBuilds)
assert(driver.OnUpdate and not M.previewQuest(alt,nil) and M.previewing(c))
assert(M.previewQuest(c,nil) and not driver.OnUpdate and not pin(canvas,"!"))
assert(M.previewQuest(c,pt))
WorldMapFrame.map=1436;tick()
assert(not driver.OnUpdate and not pin(canvas,"!") and not M.previewing(c))
assert(not M.previewQuest(c,pt))
WorldMapFrame.map=1429;WorldMapFrame.canvas=nil
assert(not M.previewQuest(c,pt) and not M.previewing(c) and not driver.OnUpdate)
WorldMapFrame.canvas=canvas
assert(M.previewQuest(c,pt))
WorldMapFrame.visible=false;tick()
assert(not M.previewing(c) and not driver.OnUpdate and not pin(canvas,"!"))
WorldMapFrame.visible=true
assert(M.previewQuest(c,pt))
driver:OnEvent("PLAYER_LEAVING_WORLD")
assert(not M.previewing(c) and not driver.OnUpdate)
driver:OnEvent("PLAYER_ENTERING_WORLD");assert(not driver.OnUpdate)
assert(M.previewQuest(c,pt));combat=true;driver:OnEvent("PLAYER_REGEN_DISABLED")
assert(not M.previewing(c) and not pin(canvas,"!") and not driver.OnUpdate)
assert(not M.enableQuests(c) and not M.previewQuest(c,pt) and c.mapLayers==opts)
combat=false;driver:OnEvent("PLAYER_REGEN_ENABLED");assert(not driver.OnUpdate)
assert(M.previewQuest(c,pt));instance=true;tick()
assert(not driver.OnUpdate and not M.previewing(c) and not M.enableQuests(c))
instance=false
assert(M.previewQuest(c,pt));ns.key=nil;tick()
assert(not driver.OnUpdate and not M.previewing(c) and not M.enableQuests(nil))
ns.key="me"
assert(M.previewQuest(c,pt));click(1,7);assert(not M.previewing(c) and not driver.OnUpdate)

-- Preview every gathering loop at a small map size. Even a shared glyph retains all stop numbers.
do
    canvas.w=500;canvas.h=330;WorldMapFrame.scale=1
    local opts,before=c.mapLayers,builds
    local overlaps=0
    for _,r in ipairs(ns.GatherData.routes) do
        local stops,found={},{}
        for i,p in ipairs(r.points) do stops[i]={map=r.map,x=p[1],y=p[2],label=p[3]} end
        WorldMapFrame.map=r.map
        assert(M.previewRoute(c,stops) and not M.previewing(c))
        for _,f in ipairs(frames) do
            if f.host==canvas and f.visible then
                assert(not f.glyph.mouse and not f.glyph.OnClick)
                assert(f.level>highest and (not f.halo or not f.halo[1].visible))
                if f.token:find("/") then overlaps=overlaps+1 end
                for n in f.token:gmatch("%d+") do
                    local i=tonumber(n)
                    assert(stops[i] and not found[i]);found[i]=true
                end
            end
        end
        for i=1,#stops do assert(found[i],r.title.." missing stop "..i) end
    end
    assert(overlaps>0 and builds==before and c.mapLayers==opts and c.fabPoint==oldPoint)
    WorldMapFrame.map=1429;canvas.w=1000;canvas.h=700
    local a={map=1429,x=24,y=50}
    local b={map=1429,x=25,y=50}
    local z={map=1429,x=75,y=40}
    local route={a,b,z}
    assert(not M.previewRoute(alt,route) and not M.previewRoute(c,{a,b}))
    assert(not M.previewRoute(c,{a,b,z,a,b,z,a}) and not M.previewRoute(c,{a,b,{map=1436,x=75,y=50}}))
    assert(not M.previewRoute(c,{a,b,{map=1429,x=0,y=0}}))
    assert(M.previewRoute(c,route) and pin(canvas,"1/2") and pin(canvas,"3").x==750)
    z.x=88;WorldMapFrame.scale=3;tick()
    assert(pin(canvas,"1") and pin(canvas,"2") and pin(canvas,"3").x==750)
    assert(near(pin(canvas,"2").glyph.zoom,1/3) and pin(canvas,"1").glyph.w==opts.size)
    local left=.6
    WorldMapFrame.GetViewRect=function() return {
        GetLeft=function() return left end,GetRight=function() return 1 end,
        GetTop=function() return 0 end,GetBottom=function() return 1 end} end
    tick();assert(not pin(canvas,"1") and pin(canvas,"3"))
    left=.95;tick();assert(not pin(canvas,"3") and driver.OnUpdate)
    WorldMapFrame.GetViewRect=nil;tick();assert(pin(canvas,"1") and pin(canvas,"3"))
    WorldMapFrame.scale=1
    assert(M.previewQuest(c,pt) and pin(canvas,"!") and not pin(canvas,"3"))
    assert(M.previewRoute(c,route) and not pin(canvas,"!") and pin(canvas,"3"))
    WorldMapFrame.visible=false;tick();assert(not driver.OnUpdate and not pin(canvas,"3"))
    WorldMapFrame.visible=true
    assert(M.previewRoute(c,route));WorldMapFrame.map=1436;tick();assert(not driver.OnUpdate)
    WorldMapFrame.map=1429;WorldMapFrame.canvas=nil
    assert(not M.previewRoute(c,route) and not driver.OnUpdate)
    WorldMapFrame.canvas=canvas;assert(M.previewRoute(c,route))
    combat=true;driver:OnEvent("PLAYER_REGEN_DISABLED")
    assert(not M.previewRoute(c,route) and not driver.OnUpdate and not pin(canvas,"3"))
    combat=false;assert(M.previewRoute(c,route));driver:OnEvent("PLAYER_LOGOUT")
    assert(not driver.OnUpdate and not pin(canvas,"3"))
    assert(c.mapLayers==opts and c.fabPoint==oldPoint)
end

-- Real guide resolution over a synthetic log. Client waypoints beat reference points.
function ns.Chains() return {} end
local function point(x,y,map) return {x=x,y=y,map=map or 1429} end
ns.QuestIndex={
    [501]={id=501,name="Scout",objectives={point(16,20),point(52,55)},finish=point(49,23)},
    [502]={id=502,name="Return",finish=point(45,47)},
    [503]={id=503,name="Way",objectives={point(14,33)}},
    [504]={id=504,name="Already done",finish=point(50,38)},
    [505]={id=505,name="Wrong map",objectives={point(22,31,1436)}},
    [506]={id=506,name="No objective",finish=point(1,1)},
    [507]={id=507,name="Origin",objectives={point(0,0)}}
}
local calls=0
C_QuestLog={GetNextWaypoint=function(id)
    calls=calls+1
    if id==503 then return 1429,.56,.50 end
end}
c.active={{id=501,title="Find scout",objectives={"[+] a","[-] b"}},{id=502,done=true},
    {id=503},{id=505},{id=506},{id=507},{id=999},{id=503}}
c.completed={504}
alt.active={{id=501,title="Alt only"}}
c.mapLayers={world=false,mini=true,circuit="Off",entrance="Off",places="Off",size=14}
M.refresh()
assert(not pin(Minimap,"Q") and calls==0)
local altSettings=alt.mapLayers
assert(not M.enableQuests(alt) and not M.disableQuests(alt) and alt.mapLayers==altSettings)
assert(M.enableQuests(c) and M.summary(c).quests=="World" and c.mapLayers.world and c.mapLayers.mini)
assert(c.mapLayers.circuit=="Off" and c.mapLayers.size==14 and not pin(Minimap,"Q"))
assert(pin(canvas,"Q").x==520 and near(pin(canvas,"Q").y,-385))
assert(raised.level==10 and not raised.halo[1].visible and pin(canvas,"Q").level==10)
assert(pin(canvas,"?").x==450 and near(pin(canvas,"W").x,560))
assert(lookup("Turn in  •  Return").questKey==502)
assert(not lookup("Turn in  •  Already done") and not lookup("Objective  •  Alt only"))
assert(lookup("Live waypoint  •  Way") and M.summary(c).points==4)
local reads=calls
for i=1,7 do tick() end
assert(calls==reads)
local catalog=M.catalog(c,false)
for _,a in pairs(catalog) do for _,p in ipairs(a) do assert(p.layer.key~="quests") end end
assert(calls==reads)
WorldMapFrame.map=1436;tick();assert(pin(canvas,"Q").x==220 and not pin(canvas,"W"))
WorldMapFrame.map=1429;tick()
click(2,8);assert(c.mapLayers.quests=="Mini" and pin(Minimap,"Q") and not pin(canvas,"Q"))
assert(M.enableQuests(c) and c.mapLayers.quests=="Both" and pin(canvas,"Q") and pin(Minimap,"Q"))
assert(M.previewQuest(c,point(52,55)))
assert(pin(canvas,"!") and not pin(canvas,"Q") and pin(Minimap,"Q") and not pin(Minimap,"!"))
WorldMapFrame.visible=false;tick()
assert(not M.previewing(c) and not pin(canvas,"!") and pin(Minimap,"Q") and driver.OnUpdate)
WorldMapFrame.visible=true;tick();assert(pin(canvas,"Q"))
local r=lookup("Objective  •  Find scout")
r.action("RightButton");assert(tab==40 and ns.Guide.selected[c]==501 and c.fabPoint==oldPoint)
combat=true;r.action("LeftButton");assert(c.fabPoint==oldPoint)
combat=false;c.active={{id=501,done=true}}
r.action("LeftButton");assert(c.fabPoint==oldPoint and not pin(canvas,"Q") and pin(canvas,"?"))
local ready=lookup("Turn in  •  Scout")
ready.action("LeftButton")
assert(c.guideWatch==501 and c.fabPoint.x==49 and c.fabPoint.y==23)
c.active={};tick(1.1)
assert(M.summary(c).points==1 and lookup("Turn in  •  Scout").loc.layer.key=="compass")
assert(M.disableQuests(c) and c.mapLayers.world and c.mapLayers.mini and c.mapLayers.quests=="Off")
click(1,8);assert(c.mapLayers.quests=="World")
click(1,8);assert(c.mapLayers.quests=="Off" and c.mapLayers.mini and c.mapLayers.world)
click(1,7)
assert(not driver.OnUpdate)
for _,f in ipairs(frames) do assert(f.mouse==false and not f.OnClick) end

-- Overlapping live quest destinations, optional interaction and gear filters.
GameTooltip={lines={},SetOwner=function(self,owner) self.owner=owner;self.lines={} end,
    IsOwned=function(self,owner) return self.owner==owner end,
    SetText=function(self,s) self.title=s end,AddLine=function(self,s) self.lines[#self.lines+1]=s end,
    Show=function(self) self.shown=true end,Hide=function(self) self.shown=false end}
function OpenWorldMap(map) opened=map;WorldMapFrame.map=map;WorldMapFrame:Show() end
local rankings=0
local offers={{questID=602,id=201,name="Keeper's Gloves",slot=10,gain=12.25,verdict="Upgrade"},
    {questID=602,id=202,name="Future reward",slot=10,gain=25,verdict="Future"},
    {questID=605,id=203,name="Unknown",slot=10,gain=14,verdict="Check stats"},
    {questID=606,id=204,name="Sidegrade",slot=10,gain=0,verdict="Upgrade"}}
function ns.Insights.candidates(ch,slot,source)
    assert(ch==c and not slot and source=="Quest");rankings=rankings+1;return offers
end
local compass=c.fabPoint
c.active={};c.gear={}
for i=1,6 do
    local id=600+i
    local place=point(54+i*.1,50)
    ns.QuestIndex[id]={id=id,name="Step "..id,objectives={place},finish=place}
    c.active[i]={id=id,title="Step "..id,done=i==3}
end
c.active[7]={id=503,done=true}
c.mapLayers={world=true,mini=true,compass="Off",circuit="Off",entrance="Off",quests="Both"}
M.refresh()
local function groupPin()
    for _,f in ipairs(frames) do
        if f.host==canvas and f.visible and f.glyph.group then return f.glyph end
    end
end
local function picker()
    for _,f in ipairs(frames) do if f.host==WorldMapFrame and f.rows then return f end end
end
assert(not groupPin() and not picker() and rankings==0)
assert(pin(canvas,"6Q") and not pin(canvas,"6Q").glyph.mouse)
assert(not M.setInspect(alt,true) and not c.mapLayers.inspectQuests)
click(1,9)
local g=assert(groupPin())
assert(g.mouse and #g.group.items==6 and M.summary(c).inspectQuests)
assert(rankings==0 and pin(Minimap,"Q") and not pin(Minimap,"Q").glyph.mouse)
local originalOpts=c.mapLayers
assert(M.previewRoute(c,{point(54,50),point(80,82),point(48,25)}) and not groupPin())
assert(pin(canvas,"1") and not pin(canvas,"1").glyph.mouse and not pin(canvas,"6Q"))
assert(pin(Minimap,"Q") and not pin(Minimap,"1") and c.mapLayers==originalOpts)
assert(M.previewQuest(c,nil) and groupPin()==g and pin(canvas,"6Q"))
g:OnEnter()
local tips=table.concat(GameTooltip.lines," ")
assert(GameTooltip.shown and tips:find("Keeper's Gloves",1,true) and tips:find("Hands",1,true))
assert(not tips:find("Future reward") and tips:find("+2 more",1,true))
GameTooltip.owner=WorldMapFrame;g:OnLeave();assert(GameTooltip.shown)
g:OnEnter();g:OnLeave();assert(not GameTooltip.shown)
g:OnClick("LeftButton")
local list=assert(picker())
assert(list.visible and list.rows[1].nameLine.value:find("Step 601"))
assert(list.rows[2].detail.value:find("Keeper's Gloves",1,true) and list.next.visible)
list.next:OnClick("LeftButton");assert(list.rows[2].index==6 and not list.rows[3].visible)
local created,ranked=#frames,rankings
tick(4.2);assert(list.visible and #frames==created and ranked==rankings)
list.rows[2]:OnClick("LeftButton")
assert(not list.visible and opened==1429 and M.previewing(c).label:find("606") and c.fabPoint==compass)
assert(not pin(canvas,"!").glyph.mouse and not pin(canvas,"!").glyph.OnClick)
assert(pin(canvas,"!").level>highest and pin(canvas,"!").halo[1].visible)
M.previewQuest(c,nil);assert(groupPin() and groupPin().mouse and groupPin().level==11)
groupPin():OnClick("LeftButton")
list.rows[2]:OnClick("RightButton");assert(ns.Guide.selected[c]==602 and not list.visible)
M.previewQuest(c,nil)
g=groupPin();g:OnClick("LeftButton")
combat=true;list.rows[1]:OnClick("LeftButton")
assert(not M.previewing(c) and not list.visible)
driver:OnEvent("PLAYER_REGEN_DISABLED");assert(not driver.OnUpdate and not g.mouse and not g.OnClick)
combat=false;driver:OnEvent("PLAYER_REGEN_ENABLED")
g=groupPin();g:OnClick("LeftButton")
WorldMapFrame.map=1436;tick();assert(not list.visible and not g.mouse)
WorldMapFrame.map=1429;tick()
click(1,10);assert(M.summary(c).questFilter=="In progress" and M.summary(c).points==5)
click(1,10);assert(M.summary(c).questFilter=="Turn-in" and M.summary(c).points==2)
click(1,10);assert(M.summary(c).questFilter=="Live" and M.summary(c).points==1 and pin(canvas,"W"))
click(1,10);assert(M.summary(c).questFilter=="Upgrades" and M.summary(c).points==1)
assert(groupPin().group.items[1].link==602)
groupPin():OnClick("LeftButton");assert(M.previewing(c).label:find("602"))
M.previewQuest(c,nil)
c.gear=nil;M.refresh();assert(M.summary(c).points==0)
click(1,10);assert(M.summary(c).questFilter=="All" and M.summary(c).points==7)
g=groupPin();g:OnClick("LeftButton")
c.active={};list.rows[1]:OnClick("LeftButton");assert(not M.previewing(c) and not list.visible)
click(1,9);assert(not c.mapLayers.inspectQuests and not groupPin())
-- A compass overlap is still a compass marker in normal click-through mode.
c.active={{id=810,title="Overlap"}}
c.fabPoint=point(28,32);ns.QuestIndex[810]={id=810,name="Overlap",objectives={point(28,32)}}
c.mapLayers.compass="Both";M.refresh()
assert(pin(canvas,"+") and not pin(canvas,"+").glyph.mouse)
click(1,9);assert(pin(canvas,"Q+") and groupPin().group.items[1].link==810)
g=groupPin();g:OnEnter();assert(GameTooltip.shown)
click(1,9);assert(not g.mouse and not g.OnClick and not GameTooltip.shown and pin(canvas,"+"))
c.fabPoint=compass
click(1,7);assert(not driver.OnUpdate and c.fabPoint==compass)
""")
print("Map layers passed for gathering loops, quest filters, clusters, tooltips, rewards, opt-in, zoom and reuse.")

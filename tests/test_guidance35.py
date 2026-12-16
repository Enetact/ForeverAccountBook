"""Exercise the installed compass, tracker and native maps together with deterministic positions."""
import ast
import struct
from pathlib import Path
from lupa.lua51 import LuaRuntime

here = Path(__file__).resolve().parent
src = here.parent / "ForeverAccountBook"
art = (src / "Direction.tga").read_bytes()
assert struct.unpack("<BBB9xHHBB", art[:18]) == (0, 0, 2, 256, 256, 32, 8)
assert len(art) == 18 + 256 * 256 * 4
tiles = set()
for cell in range(64):
    row, col = divmod(cell, 8)
    data = bytearray()
    for y in range(32):
        pos = 18 + ((255 - row * 32 - y) * 256 + col * 32) * 4
        line = art[pos:pos + 128]
        assert line[3] == line[-1] == 0
        if y in (0, 31):
            assert not any(line[3::4])
        data.extend(line)
    assert 180 < data[3::4].count(255) < 700
    tiles.add(bytes(data))
assert len(tiles) == 64
generator = here.parent / "tools" / "direction_art.py"
if generator.is_file():
    import runpy
    assert runpy.run_path(str(generator))["build"]() == art

ui = ast.parse((here / "test_ui.py").read_text(encoding="utf8"))
mock = next(n.value for n in ast.walk(ui) if isinstance(n, ast.Constant)
            and isinstance(n.value, str) and "function emit(event," in n.value)
lua = LuaRuntime(unpack_returned_tuples=True)
lua.execute(mock + r"""
function m:GetTexture() return self.texture end
function m:SetTexCoord(...) self.uv={...};self.repaints=(self.repaints or 0)+1 end
function m:IsVisible() return self:visible() end
function m:GetMapID() return self.map end
function m:GetCanvas() return self.canvas end
function m:GetCanvasScale() return zoom or 1 end
function m:SetParent(parent) self.parent=parent end
function m:EnableMouse(on) self.mouse=on end
function m:SetFrameLevel(n) self.level=n end
WorldMapFrame=CreateFrame("Frame")
WorldMapFrame.canvas=CreateFrame("Frame",nil,WorldMapFrame)
WorldMapFrame.canvas:SetSize(1000,700)
WorldMapFrame:Hide()
function OpenWorldMap(map)
    WorldMapFrame.map=map;WorldMapFrame:Show()
end
function issecretvalue(value) return value=="secret" end
function InCombatLockdown() return combat end
function IsInInstance() return instance,instance and "party" or "none" end
function UnitOnTaxi() return taxi end
function GetNumGroupMembers() return 0 end
function GetPlayerFacing() return heading end
function IsControlKeyDown() return ctrl end
function IsShiftKeyDown() return shift end
function C_QuestLog.GetNumQuestLogEntries() return 0,0 end
local function forbidden() error("Never alter Blizzard waypoints.") end
x,y,map,span,heading=.5,.5,1429,1000,0
C_Map={
    GetBestMapForUnit=function() return map end,
    GetMapInfo=function(m) return {mapID=m,name="Test "..m} end,
    GetPlayerMapPosition=function() return {x=x,y=y} end,
    GetMapWorldSize=function() return span,span end,
    SetUserWaypoint=forbidden,ClearUserWaypoint=forbidden
}
C_Minimap={GetUiMapID=function() return map end,GetViewRadius=function() return 180 end}
C_CVar={GetCVarBool=function() return false end}
""")
for module in (src / "ForeverAccountBook.toc").read_text(encoding="utf8").splitlines():
    if module.endswith(".lua"):
        lua.execute((src / module).read_text(encoding="utf8"), "ForeverAccountBook", lua.globals().ns)
lua.execute(r"""
emit("ADDON_LOADED","ForeverAccountBook");emit("PLAYER_LOGIN");emit("PLAYER_ENTERING_WORLD")
local J,N,M,W,H=ns.Journey,ns.Nav,ns.MapPins,ns.QuestMap,ns.QuestTracker
local c,o=J.player(),J.opts()
local turn=math.pi*2
for i=0,31 do
    for _,delta in ipairs({-.49,0,.49}) do
        assert(N.heading(turn*(i+delta)/32)==i)
        assert(N.heading(turn*((i+delta)/32-1))==i)
    end
end
assert(not N.heading("secret") and not N.heading(0/0))
local p={map=map,x=60,y=50,label="Camp"}
local steps={
    {id=900001,goal=900002,title="Collect feathers",stage="Objective",progress="4/7",p=p,why="First link",nearby="Optional gathering",shared=2},
    {id=900003,goal=900003,title="Turn in at camp",stage="Turn in",p={map=map,x=60.1,y=50}},
    {id=900004,goal=900004,title="Another zone",stage="Entrance",p={map=1430,x=44,y=55}},
}
for i=4,9 do steps[i]={id=900100+i,stage="Objective",title="Action "..i,p={map=map,x=i*10,y=80}} end
local plan={revision=2,steps=steps}
local now,invalidations,pauses=nil,0,0
local R={
    current=function(who) assert(who==c);return now end,
    preview=function(who) assert(who==c);return plan end,
    owns=function() return now~=nil end,
    invalidate=function(reason) if reason=="poi" then invalidations=invalidations+1 end end,
    pause=function(who) assert(who==c);pauses=pauses+1;now=nil end,
}
-- The route engine has its own event tests. Isolate the UI contract from its
-- scoring here so exact compass angles and zone boundaries are reproducible.
local realRoute=ns.LevelRoute
ns.LevelRoute=setmetatable(R,{__index=realRoute})
local function arm()
    now=plan;R.painting=true;assert(N.set(c,p));R.painting=false
end
local function tick()
    for _,frame in ipairs(objects) do
        if frame.events.QUEST_POI_UPDATE then frame:run("OnUpdate",.21) end
    end
end
local function glyph(parent,token)
    for _,t in ipairs(objects) do
        if t.kind=="Font" and t.txt==token and t:visible() and t.parent and t.parent.parent
            and t.parent.parent.parent==parent then
            assert(not t.parent.mouse,"Route pins must pass clicks through")
            return t
        end
    end
end
local canvas=WorldMapFrame.canvas
assert(not W.showLevel({}) and not W.showLevel(c,1429,3))
assert(W.showLevel(c))
local page=M.levelPreview(c)
assert(#page==6 and page[3].token=="4" and page[1].id==steps[1].id and page[1].goal==900002)
assert(glyph(canvas,"1+1") and not c.fabPoint)
zoom=30;tick();assert(glyph(canvas,"1") and glyph(canvas,"2"))
zoom=1;tick();assert(glyph(canvas,"1+1"))
W.command(c,"questmap","next");page=M.levelPreview(c)
assert(#page==2 and page[1].token=="8" and page[2].token=="9")
assert(W.showLevel(c,1430));assert(#M.levelPreview(c)==1 and glyph(canvas,"3"))
plan.revision=3;W.refresh(c);assert(not M.levelPreview(c) and not glyph(canvas,"3"))
WorldMapFrame:Hide()
arm()
local compass=ForeverAccountBookCompass
local function poll() compass:run("OnUpdate",.16) end
assert(compass:visible() and compass.hasArt and compass.cell==8)
assert(compass.arrow.uv[1]==.5/256 and compass.arrow.uv[3]==32.5/256)
assert(compass.badge.symbol.txt=="+" and compass.text.txt:find("Chain") and compass.text.txt:find("4/7"))
assert(compass.info.txt:find("60.0, 50.0",1,true) and not compass.info.txt:find("Test 1429"))
local count=compass.arrow.repaints
heading=.001;poll();poll();assert(compass.arrow.repaints==count)
heading=math.pi*1.5;poll();assert(compass.cell==0)
o.contrastCompass=true;o.smallCompass=true;N.refresh();assert(compass.cell==32 and compass.scale==.82)
o.stillCompass=true;poll();assert(not compass.arrow:visible() and compass.letter.txt=="E")
o.stillCompass=false;o.contrastCompass=false;heading="secret";poll()
assert(not compass.arrow:visible() and compass.letter.txt=="E")
heading=0;span=nil;poll();assert(compass.info.txt:find("approx") and not compass.info.txt:find("yd"))
x=.6;poll();assert(not compass.arrow:visible() and not compass.arrival)
span=1000;x=.589;poll();assert(compass.arrival and compass.info.txt:find("Search here"))
x=.585;poll();assert(compass.arrival and now==plan)
x=.581;poll();assert(not compass.arrival and compass.arrow:visible())
x=.585;poll();assert(not compass.arrival)
x="secret";poll();assert(not compass.arrow:visible() and compass.info.txt:find("Check map"))
x=.5;map=1430;poll();assert(not compass.arrow:visible() and compass.info.txt:find("Review travel"))
map=1429;instance=true;poll();assert(not compass.arrow:visible() and not compass.info.txt:find("yd"))
instance=false;taxi=true;poll();assert(not compass.arrow:visible())
taxi=false;poll();assert(compass.arrow:visible())
steps[1].stage="Turn in";steps[1].goal=steps[1].id;plan.revision=4;poll()
assert(compass.badge.symbol.txt=="?" and compass.text.txt:find("Turn in"))
local old=ns.Activity.recent
ns.Activity.recent=function(who,window) assert(who==c and window==15);return 3210,900,800,123 end
o.questOverlay=true;o.questPinOnly=true;c.questStars={};ns.UpdateLevelHUD()
local f=ForeverAccountBookQuests
assert(f:visible() and f.strip:visible() and f.strip.title.txt==steps[1].title)
assert(f.strip.second.txt:match("^2") and f.strip.third.txt:match("^3") and f.strip.detail:find("Optional gathering"))
assert(f.xp.txt:find("3210 XP/h") and f.xp.txt:find("2m 3s"))
o.questSmall=true;H.refresh();assert(f.strip:visible() and not f.strip.second:visible())
o.qFold=true;H.refresh();assert(not f.strip:visible() and f.h==37)
o.qFold=false;o.questSmall=false;H.refresh()
local before=#objects
for i=1,8 do H.refresh();poll() end
assert(#objects==before)
f.strip.map:run("OnClick","LeftButton");assert(not f:visible() and M.levelPreview(c))
plan.revision=5;tick();assert(not M.levelPreview(c))
assert(W.showLevel(c));steps[2].p.y=41;tick();assert(not M.levelPreview(c))
WorldMapFrame:Hide();H.refresh()
c.mapLayers={world=true,mini=true,entrance="Off",inspectQuests=true}
OpenWorldMap(map);M.refresh()
assert(glyph(canvas,"1") and glyph(canvas,"2") and glyph(Minimap,"1") and glyph(Minimap,"2"))
steps[2].p.y=50;plan.revision=6;tick();assert(glyph(canvas,"1+1") and not glyph(Minimap,"2"))
c.mapLayers={};M.refresh();assert(not glyph(canvas,"1+1"))
emit("QUEST_POI_UPDATE");assert(invalidations>=1)
WorldMapFrame:Hide()
assert(not N.set(c,{map=0,x=5,y=5}) and pauses==0)
assert(N.set(c,{map=map,x=65,y=40,label="My own destination"}))
assert(pauses==1 and not now and compass.nameText.txt=="My own destination" and not compass.badge:visible())
arm();N.clear(c);assert(pauses==2 and not c.fabPoint and not compass:visible())
ns.Activity.recent=old
ns.LevelRoute=realRoute
-- Smoke-test the actual runner as well. A manual point must win, including
-- when more POI events arrive between the takeover and a deliberate resume.
local id=900911
local q={id=id,name="At the bridge",min=1,level=46,zone="Feralas",
    objectives={{map=map,x=60,y=50}},finish={map=map,x=61,y=55}}
ns.QuestIndex[id]=q
c.active={{id=id,title=q.name,level=q.level,objectives={"[-] Feathers 4/7"},counts={{have=4,need=7}}}}
c.completed={};o.questPinOnly=false
-- A hidden watched quest is still the player's chosen quest. Resolve
-- its current stage on pause, and defer resolving it on logout.
o.showCompass=false
assert(ns.Guide.follow(c,id) and c.fabPoint.y==50)
realRoute.command(c,"start")
assert(realRoute.owns(c) and not c.guideWatch)
realRoute.invalidate("scan")
c.active[1].done=true
function C_QuestLog.IsComplete(key) return key==id end
realRoute.command(c,"pause")
assert(c.guideWatch==id and c.fabPoint.y==55 and not compass:visible())
c.active[1].done=nil
function C_QuestLog.IsComplete() return false end
realRoute.command(c,"resume")
assert(realRoute.owns(c))
realRoute.command(c,"pause")
assert(c.guideWatch==id and c.fabPoint.y==50)
realRoute.command(c,"end")
N.clear(c);o.showCompass=true
-- Map opening and native quest pin refreshes do not dismiss the requested
-- preview. Old points disappear until a new snapshot is available.
assert(W.showLevel(c) and glyph(canvas,"1"))
emit("QUEST_POI_UPDATE");assert(not glyph(canvas,"1"))
tick();assert(glyph(canvas,"1") and M.levelPreview(c)[1].id==id)
WorldMapFrame:Hide();tick()
realRoute.command(c,"start")
assert(realRoute.owns(c) and realRoute.current(c).steps[1].id==id)
assert(compass:visible() and f.strip:visible() and f.strip.title.txt==q.name)
f.strip.map:run("OnClick","LeftButton")
assert(glyph(canvas,"1"))
emit("QUEST_POI_UPDATE");tick()
assert(glyph(canvas,"1") and M.levelPreview(c)[1].x==60)
local pending={}
local savedTimer,savedProfiler=C_Timer,debugprofilestop
C_Timer={After=function(_,fn) pending[#pending+1]=fn end}
debugprofilestop=function() return 0 end
q.objectives[1].x=65
emit("QUEST_POI_UPDATE");emit("QUEST_POI_UPDATE");tick()
assert(not glyph(canvas,"1") and realRoute.current(c).refreshing)
for _,fn in ipairs(pending) do fn() end
tick()
assert(glyph(canvas,"1") and M.levelPreview(c)[1].x==65)
realRoute.invalidate("scan")
WorldMapFrame:Hide();tick()
for _,fn in ipairs(pending) do fn() end
OpenWorldMap(map);tick()
assert(not glyph(canvas,"1") and not M.levelPreview(c))
C_Timer,debugprofilestop=savedTimer,savedProfiler
WorldMapFrame:Hide();H.refresh()
assert(N.set(c,{map=map,x=42,y=46,label="Personal"}))
assert(not realRoute.current(c) and not realRoute.owns(c))
assert(f.strip:visible() and f.strip.title.txt=="Paused")
emit("QUEST_POI_UPDATE")
assert(c.fabPoint.label=="Personal" and not realRoute.current(c))
realRoute.command(c,"resume")
assert(realRoute.owns(c) and compass.badge.symbol.txt=="Q")
c.active={{id=id,title=q.name,level=q.level,done=true,objectives={"[+] Feathers 7/7"}}}
function C_QuestLog.IsComplete(key) return key==id end
realRoute.invalidate("scan")
assert(realRoute.owns(c) and compass.badge.symbol.txt=="?" and c.fabPoint.y==55,
    tostring(realRoute.owns(c)).." "..tostring(compass.badge.symbol.txt).." "..tostring(c.fabPoint and c.fabPoint.y)..
    " "..tostring(realRoute.current(c) and realRoute.current(c).refreshing))
c.active={}
function C_QuestLog.IsComplete() return false end
realRoute.invalidate("scan")
local recovery=realRoute.guidance(c)
assert(not c.fabPoint and not compass:visible() and recovery and f.strip.title.txt==recovery.title)
assert(f.strip.decide:visible() and f.strip.decide.cap.txt==recovery.label and f.strip.explain:visible())
realRoute.command(c,"end")
assert(not f.strip:visible() and c.fabPoint.label=="Personal" and c.fabPoint.x==42)
-- Full logout also runs the collector. The next login supplies fresh log data.
c.active={{id=id,title=q.name,level=q.level,objectives={"[-] Feathers 4/7"}}}
assert(ns.Guide.follow(c,id))
realRoute.command(c,"start")
assert(realRoute.owns(c) and not c.guideWatch)
emit("PLAYER_LOGOUT")
assert(c.guideWatch==id and not c.fabPoint)
c.active={{id=id,title=q.name,level=q.level,objectives={"[-] Feathers 4/7"}}}
ns.Guide.update(c)
assert(c.fabPoint and c.fabPoint.y==50)
assert(#ns.issues==0,ns.issues[1] and ns.issues[1].message)
print("PASS - 64 compass cells, hysteresis, missing data, live route HUD, paging, native markers, POI and takeover")
""")

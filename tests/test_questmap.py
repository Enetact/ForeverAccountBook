"""Exercise manual World Map previews through the real addon with simulated Blizzard frames."""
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
function m:IsVisible() return self:visible() end
function m:GetMapID() return self.map end
function m:GetCanvas() return self.canvas end
function m:GetCanvasScale() return 1 end
function m:SetParent(p) self.parent=p end
WorldMapFrame=CreateFrame("Frame")
WorldMapFrame.canvas=CreateFrame("Frame",nil,WorldMapFrame)
WorldMapFrame.canvas:SetSize(1000,700)
WorldMapFrame:Hide()
function UnitFactionGroup() return "Alliance" end
function UnitClass() return "Priest","PRIEST" end
function UnitRace() return "Human","Human" end
function InCombatLockdown() return combat end
function IsInInstance() return instance,"none" end
function IsControlKeyDown() return ctrl end
function IsShiftKeyDown() return shift end
function issecretvalue(x) return x=="SECRET" end
function C_QuestLog.GetNumQuestLogEntries() return 0 end
function C_QuestLog.GetAllCompletedQuestIDs() return {6141} end
function C_QuestLog.GetNextWaypoint(id) if live and id==70001 then return 1429,.51,.63 end end
function GetQuestUiMapID(id) if id==70002 then return 1416 end end
calls=0;changes=0
local function touch() changes=changes+1 end
C_Map={GetBestMapForUnit=function() return 1429 end,
    GetMapInfo=function(map) return {mapID=wrongInfo or map,name="Zone "..map} end,
    SetUserWaypoint=touch,ClearUserWaypoint=touch}
C_SuperTrack={SetSuperTrackedQuestID=touch,SetSuperTrackedUserWaypoint=touch}
function OpenWorldMap(map)
    calls=calls+1
    if broken=="hidden" then return end
    if broken=="error" then error("blocked") end
    if broken=="false" then return false end
    WorldMapFrame.map=broken or map
    WorldMapFrame:Show()
end
""")
for file in (src / "ForeverAccountBook.toc").read_text(encoding="utf8").splitlines():
    if file.endswith(".lua"):
        lua.execute((src / file).read_text(encoding="utf8"), "ForeverAccountBook", lua.globals().ns)
lua.execute(r"""
emit("ADDON_LOADED","ForeverAccountBook");emit("PLAYER_LOGIN");emit("PLAYER_ENTERING_WORLD")
local c=ns.Journey.player()
local M,W,Q=ns.MapPins,ns.QuestMap,ns.Guide
local cmd=SlashCmdList.FOREVERACCOUNTBOOK
local function click(b)
    assert(b:visible())
    b:run("OnEnter");b:run("OnLeave");b:run("OnClick","LeftButton")
end
local function pin(x,y)
    local p=assert(M.previewing(c),"Missing preview")
    assert(math.abs(p.x-x)<.001 and math.abs(p.y-y)<.001,p.label.." "..p.x.." "..p.y)
end
local id=70001
ns.QuestIndex[id]={id=id,name="Two stops",level=12,min=10,zone="Test",start={map=1429,x=2,y=4},
    objectives={{map=1429,x=10,y=20},{map=1429,x=30,y=40}},finish={map=1429,x=80,y=90}}
local liveQuest={id=id,title="Two stops",level=12,done=false,objectives={"[-] A","[-] B"}}
c.active={liveQuest}
local compass={map=1429,x=8,y=7,label="Personal"}
c.fabPoint=compass
cmd("quests")
local f=ForeverAccountBookWindow
assert(f.rows[1].record.questKey==id)
assert(f.tools[3].main.txt=="1 / 1" and f.rows[1].record.note:find("10.0, 20.0"))
ctrl=true;click(f.rows[1]);ctrl=false
assert(calls==1 and WorldMapFrame.map==1429 and not f:IsShown())
pin(10,20)
assert(c.fabPoint==compass and not c.guideWatch and not c.mapLayers)
liveQuest.objectives[1]="[+] A";W.refresh(c);pin(30,40)
live=true;emit("QUEST_POI_UPDATE");emit("QUEST_POI_UPDATE");pin(30,40)
for _,frame in ipairs(objects) do
    if frame.events.QUEST_POI_UPDATE then frame:run("OnUpdate",.21) end
end
pin(51,63)
live=false;liveQuest.done=true;W.refresh(c);pin(80,90)
c.active={};W.refresh(c);assert(not M.previewing(c) and calls==1)
cmd("quest 70001")
assert(f.rows[3].record.name=="Show next step on World Map")
assert(f.rows[3].record.extra:find("/fabook to return",1,true))
click(f.rows[3]);pin(2,4)
c.active={liveQuest};W.refresh(c);pin(80,90)
c.active={};c.completed={6141,id};W.refresh(c)
assert(not M.previewing(c) and not W.showQuest(c,id) and calls==2)
c.completed={6141}
c.active={{id=70002,title="Zone hint",level=20}}
assert(W.showQuest(c,70002) and WorldMapFrame.map==1416 and not M.previewing(c))
assert(ns.Planner.message:match("Zone only"))
c.active={{id=70003,title="Unknown",level=20}}
assert(not W.showQuest(c,70003) and not W.showQuest(c,99999999))
assert(not W.showQuest(c,9033) and not W.showQuest(c,4903))
local root=Q.root(Q.context(c),ns.QuestIndex[1052])
assert(root.id==261 and W.showQuest(c,1052));pin(root.start.x,root.start.y)
local before=calls
cmd("questmap -1");cmd("questmap 70001 rubbish");cmd("questmap 0")
assert(not W.show({},1429) and not W.show(c,0/0) and not W.show(c,"SECRET"))
assert(not W.showPoint(c,{map=1429,x=0,y=0}))
combat=true;cmd("worldmap");assert(not W.showQuest(c,id));combat=false
instance=true;cmd("questmap 70001");instance=false
wrongInfo=91;assert(not W.show(c,1429));wrongInfo=nil
assert(calls==before)
WorldMapFrame:Hide();W.refresh(c);assert(not M.previewing(c))
cmd("quests")
for _,bad in ipairs({"hidden","error","false",681}) do
    broken=bad;assert(not W.showQuest(c,id) and f:IsShown() and not M.previewing(c))
end
broken=nil
local opener=OpenWorldMap;OpenWorldMap=nil
assert(not W.show(c,1429) and f:IsShown())
C_Map.OpenWorldMap=opener
cmd("worldmap");assert(not f:IsShown() and WorldMapFrame.map==1429)
cmd("questpins on");assert(c.mapLayers.world and c.mapLayers.quests=="World")
cmd("questpins off");assert(c.mapLayers.world and c.mapLayers.quests=="Off")
local canvas=WorldMapFrame.canvas
WorldMapFrame.canvas=nil
assert(W.showQuest(c,id) and not M.previewing(c) and ns.Planner.message:find("2.0, 4.0"))
WorldMapFrame.canvas=canvas
c.active={liveQuest};Q.selected[c]=id
cmd("questmap");pin(80,90)
WorldMapFrame.map=1416;W.refresh(c);assert(not M.previewing(c))
WorldMapFrame.map=1429;W.refresh(c);assert(not M.previewing(c))
assert(W.showPoint(c,{map=1429,x=19,y=20}));pin(19,20)
W.refresh(c);pin(19,20)
cmd("map")
click(f.zoneMap.world);assert(not M.previewing(c))
assert(changes==0 and c.fabPoint==compass and not c.guideWatch)
-- Prefer a watched step, then same-zone turn-ins, using real yardage to break ties.
function C_Map.GetPlayerMapPosition(m) return {x=.5,y=.5} end
function C_Map.GetMapWorldSize(m) return 1000,800 end
ns.QuestIndex[70005]={id=70005,name="Close",finish={map=1429,x=52,y=50}}
c.active={liveQuest,{id=70005,title="Close",done=true}}
local title
local function tile(i,k,v,s) if i==4 then title=s end end
local notes=W.toolbar(c,tile)
assert(title=="Close" and notes[70005]:find("~20 yd"))
c.guideWatch=id;W.toolbar(c,tile);assert(title=="Two stops");c.guideWatch=nil
-- Keep expensive map queries bounded even for a full quest log.
c.mapLayers=true;c.active={}
for i=1,25 do c.active[i]={id=80000+i,title="Quest "..i} end
local queries=0
function C_QuestLog.GetQuestsOnMap(m) queries=queries+1;return {} end
function GetQuestUiMapID(id) return 1416 end
W.toolbar(c,function() end);assert(queries==2,queries)
W.showQuest(c,80001);assert(queries==4,queries)
-- The gathering button must preview the entire ordered loop, even after a search.
c.mapLayers=nil;c.faction="Horde";c.level=40;c.skills={{name="Herbalism",rank=172,max=225}}
cmd("gatherroute herbalism");click(f.filters[3])
local z=f.zoneMap
assert(z.circuit=="gather" and z.map==1417 and #z.routePoints==5)
local markers,preview=nil,M.previewRoute
function M.previewRoute(who,stops)
    markers=stops
    return preview(who,stops)
end
local rows={z.buttons[2].record}
z:update(c,rows,0,"","gather")
click(z.world)
assert(WorldMapFrame.map==1417 and not f:IsShown() and #markers==5 and markers[1].x==34)
assert(not M.previewing(c) and ns.Planner.message:find("5 stops"))
assert(c.fabPoint==compass and not c.mapLayers and not c.guideWatch and changes==0)
before=calls
assert(not W.showRoute(c,1417,nil) and not W.showRoute(c,1417,{}) and not W.showRoute(c,1416,markers))
markers[2].number=3;assert(not W.showRoute(c,1417,markers))
markers[2].number=2;markers[2].x=0/0;assert(not W.showRoute(c,1417,markers))
assert(calls==before and z.routePoints[2].x==45)
cmd("map");assert(not z.routePoints)
assert(#ns.issues==0)
print("PASS - World Map previews, quest transitions, opt-in pins, unavailable APIs, existing waypoints")
""")

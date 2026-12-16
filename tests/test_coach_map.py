"""Quest lens integration with Guide, native preview, player isolation and real dashboard events."""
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
function InCombatLockdown() return combat end
function IsInInstance() return instance,"none" end
function IsControlKeyDown() return ctrl end
function IsShiftKeyDown() return shift end
function issecretvalue(x) return x=="SECRET" end
function C_QuestLog.GetNextWaypoint(id)
    if live and id==80001 then return 1429,.35,.45 end
end
calls=0;changes=0
local function touch() changes=changes+1 end
C_Map={
    GetBestMapForUnit=function() return 1429 end,
    GetPlayerMapPosition=function() return {x=playerX or .25,y=.66} end,
    GetMapInfo=function(id) return {mapID=id,name="Zone "..id} end,
    GetMapArtID=function(id) return art end,
    GetMapArtLayers=function(id) return {{layerWidth=300,layerHeight=200,tileWidth=256,tileHeight=256}} end,
    GetMapArtLayerTextures=function() if art then return {art,art+1} end end,
    SetUserWaypoint=touch,ClearUserWaypoint=touch
}
C_SuperTrack={SetSuperTrackedQuestID=touch,SetSuperTrackedUserWaypoint=touch}
function OpenWorldMap(map)
    calls=calls+1
    WorldMapFrame.map=map
    WorldMapFrame:Show()
end
""")
for file in (src / "ForeverAccountBook.toc").read_text(encoding="utf8").splitlines():
    if file.endswith(".lua"):
        lua.execute((src / file).read_text(encoding="utf8"), "ForeverAccountBook", lua.globals().ns)
lua.execute(r"""
emit("ADDON_LOADED","ForeverAccountBook");emit("PLAYER_LOGIN");emit("PLAYER_ENTERING_WORLD")
local c=ns.Journey.player()
local M,W,Q,L=ns.MapPins,ns.QuestMap,ns.Guide,ns.QuestLens
local function click(b,mouse)
    assert(b:visible(),"Control was hidden")
    b:run("OnEnter");b:run("OnLeave");b:run("OnClick",mouse or "LeftButton")
end
-- Check the actual in-game quest catalogue first.
ns.checking=true
for m=1,4 do
    local rows,info=L.rows(c,m)
    assert(type(rows)=="table" and type(info)=="string")
end
assert(not c.questLens and calls==0 and not c.mapLayers)
ns.checking=false
local function point(x,y,map) return {map=map or 1429,x=x or 25,y=y or 66} end
local function quest(i)
    local id=80000+i
    local q={id=id,level=c.level,min=1,name="Path "..i,zone="Test",observed=true,
        start=point(),objectives={point()},finish=point()}
    ns.QuestIndex[id]=q
    ns.QuestIDs[#ns.QuestIDs+1]=id
    return q
end
ns.QuestIDs={}
local a,b,d,e,h,g,solo,blocked=quest(1),quest(2),quest(3),quest(4),quest(5),quest(6),quest(7),quest(8)
a.children={b.id,d.id}
b.parents={a.id}
d.parents={a.id,d.id,a.id};d.children={e.id,e.id}
e.parents={d.id,b.id}
-- Preserve six overlapping pins without promoting the cyclic branch to a destination.
local extra=quest(18)
h.kind="dungeon";g.start.legacy=true;solo.start=point(67,53,1428)
blocked.faction="Alliance"
local finished=quest(9)
finished.start=point(0,0)
c.completed={finished.id}
c.active={{id=a.id,title=a.name,level=c.level,done=false},{id=80100,title="Ready",level=c.level,done=true}}
local ready=quest(100)
local original=ns.Insights.candidates
local choices={
    {id=100,questID=a.id,slot=1,name="Better helm",gain=.04,verdict="Upgrade"},
    {id=101,questID=a.id,slot=1,name="Later helm",gain=3,verdict="Future"},
    {id=102,questID=b.id,slot=1,name="New helm",gain=7,verdict="Upgrade"},
    {id=103,questID=blocked.id,slot=1,name="Alliance only",gain=17,verdict="Upgrade"},
    {id=104,questID=finished.id,slot=1,name="Already done",gain=19,verdict="Upgrade"},
    {id=105,questID=a.id,slot=2,name="Neck",gain=.03,verdict="Upgrade"}
}
function ns.Insights.candidates(who,slot,source)
    if source=="Quest" then return choices end
    return original(who,slot,source)
end
local rows=L.rows(c,2)
assert(#rows==3 and rows[1].value=="+0.04 pts" and rows[3].verdict=="Future")
local s=L.snapshot(c,1)
assert(s.zone.id==1429 and #s.zones==2 and #s.rows==6 and s.rows[1].style=="ready",#s.rows)
for _,r in ipairs(s.rows) do assert(r.questKey~=d.id and r.questKey~=e.id) end
assert(s.rows[2].style=="gain" and s.rows[2].note:find("+0.04",1,true))
assert(s.rows[3].style=="earlier" and s.rows[3].actual==a.id and s.rows[3].questKey==b.id)
assert(not c.questLens)
local filters=L.rows(c,4)
filters[5].action()
assert(#L.rows(c,1)==5)
filters[4].action()
assert(#L.rows(c,1)==4)
filters[6].action()
assert(#L.rows(c,1)==2)
filters[2].action()
assert(#L.rows(c,1)==0)
local offline={name="Offline",level=c.level,class=c.class,faction=c.faction,active=c.active,completed=c.completed}
assert(#L.rows(offline,1)==6 and #L.rows(offline,2)==0 and not offline.questLens)
c.questLens=nil
local cmd=SlashCmdList.FOREVERACCOUNTBOOK
cmd("lens")
local f=ForeverAccountBookWindow
local p=assert(f.lensMap)
assert(p:visible() and not p.drawn and #p.records==6 and p.world:visible())
assert(p.player:visible())
for i,v in ipairs(p.cards) do
    assert(v.pin:visible() and v.pin.record==v.record and v.record==p.records[i])
    -- All six positions coincide with the player. True-position dots must
    -- never cover the player cross or any neighboring numbered glyph.
    assert(not v.anchor:visible())
    for j=1,i-1 do
        local pin=p.cards[j].pin
        assert(math.abs(v.pin.x-pin.x)>=25 or math.abs(v.pin.y-pin.y)>=25)
    end
end
local originalX,originalRow=p.player.x,p.records[1]
playerX=.4;p:run("OnUpdate",.51)
assert(p.player.x>originalX and p.records[1]==originalRow)
combat=true;p:run("OnUpdate",.51);assert(not p.player:visible())
combat=false;playerX=nil;p:run("OnUpdate",.51);assert(p.player.x==originalX and p.player:visible())
art=61000;ns.Changed()
assert(p.drawn and #p.tiles==2 and p.tiles[2].texture==61001 and p.tiles[2]:visible())
art=nil;ns.Changed()
assert(not p.drawn and not p.tiles[1]:visible())
click(p.cards[2].pin)
local links=assert(f.lensBranches)
assert(not p:visible() and links:visible() and links.id==a.id)
assert(links.cards[1].record.questKey==b.id and links.cards[2].record.questKey==d.id)
click(links.cards[2])
assert(links.id==d.id and links.cards[1].record.kind=="Prior" and links.cards[2].record.questKey==e.id)
assert(not links.cards[3]:visible())
click(links.cards[2])
assert(links.id==e.id and links.focus.state.txt=="Check branches" and not links.preview:visible())
click(links.back)
assert(links.id==d.id)
click(f.action)
assert(f.overlay:visible() and f.menu.entries[3].choice)
click(f.menu.entries[3])
assert(links.id==a.id)
L.open(c,solo.id)
assert(links.id==solo.id and not links.trunk:visible() and links.empty.txt~="")
ns.Navigate(121,1)
f.edit:SetText("Better helm")
assert(#p.records==1 and p.records[1].questKey==a.id and not p.cards[2].pin:visible())
f.edit:SetText("impossible input")
assert(#p.records==0 and not p.world:visible() and p.filters:visible())
f.edit:SetText("")
local compass=point(6,9)
c.fabPoint=compass
local old=c.mapLayers
local records=p.records
click(p.world)
assert(calls==1 and WorldMapFrame.map==1429 and not f:IsShown())
local preview=assert(M.lensPreview(c))
assert(#preview==6 and preview[1].token=="1" and preview[6].token=="6")
assert(not M.previewing(c) and changes==0 and c.mapLayers==old and c.fabPoint==compass)
W.refresh(c);assert(M.lensPreview(c)==preview)
live=true
emit("QUEST_POI_UPDATE")
for _,frame in ipairs(objects) do
    if frame.events.QUEST_POI_UPDATE then frame:run("OnUpdate",.21) end
end
assert(not M.lensPreview(c) and not W.showLens(c,1429,records) and calls==1)
local current=L.snapshot(c,1)
assert(current.rows[2].step=="Live waypoint")
assert(W.showLens(c,1429,{current.rows[2]}) and #M.lensPreview(c)==1)
c.active[1].done=true
W.refresh(c)
assert(not M.lensPreview(c))
c.active[1].done=false
assert(W.showLens(c,1429,{current.rows[2]}) and #M.lensPreview(c)==1)
WorldMapFrame.map=1428
assert(not M.lensPreview(c))
combat=true;assert(not W.showLens(c,1429,records))
combat=false;instance=true;assert(not W.showLens(c,1429,records));instance=false
assert(not W.showLens(offline,1429,records) and not W.showLens(c,1428,records))
assert(calls==3 and changes==0 and c.mapLayers==old and c.fabPoint==compass)
cmd("lens")
click(f.tools[1])
assert(f.overlay:visible() and f.menu.entries[2].choice)
click(f.menu.entries[2])
assert(p.map==1428 and #p.records==1 and p.records[1].questKey==solo.id)
assert(not p.cards[1].anchor:visible())
ns.Navigate(121,4)
assert(not p:visible() and not links:visible())
click(f.coachList.cards[5])
assert(c.questLens.hints==false and f.coachList.cards[5].value.txt=="Off")
click(f.coachList.cards[7])
assert(not c.questLens and p:visible() and p.map==1429)
ns.Navigate(121,2)
assert(not p:visible() and not links:visible())
click(f.coachList.cards[3],"RightButton")
assert(links.id==b.id and links:visible())
ns.Navigate(121,2)
ctrl=true;click(f.coachList.cards[1]);ctrl=false
assert(calls==4 and M.previewing(c).x==35 and changes==0)
-- Paging must not leave stale numbered buttons or transfer a quest to a
-- different number when we open the second page in the native map.
for i=10,17 do
    local nextQuest=quest(i)
    nextQuest.start=point(99,99)
    a.children[#a.children+1]=nextQuest.id
end
Q.revision=Q.revision+1
cmd("lens")
assert(f.pages==3 and #p.records==6)
local first=p.records[1].questKey
f:run("OnMouseWheel",-1)
assert(#p.records==6 and p.records[1].questKey~=first)
f:run("OnMouseWheel",-1)
assert(#p.records==2 and not p.cards[3].pin:visible())
assert(not p.cards[1].anchor:visible() and not p.cards[2].anchor:visible())
local point1=p.records[1].loc
click(p.world)
assert(#M.lensPreview(c)==2 and M.lensPreview(c)[1].x==point1.x)
L.open(c,a.id)
assert(f.pages==2 and links.cards[6].record)
f:run("OnMouseWheel",-1)
assert(links.cards[4].record and not links.cards[5]:visible())
ns.Navigate(1,1)
assert(not p:visible() and not links:visible())
""")
print("Quest lens filters, linked branches, gear comparisons, art fallback and native previews passed.")

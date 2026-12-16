"""Guide, routes and navigation in an independent fresh client. No external services."""
import ast
from pathlib import Path
from lupa.lua51 import LuaRuntime
here=Path(__file__).parent
src=here.parent/"ForeverAccountBook"
ui=ast.parse((here/"test_ui.py").read_text(encoding="utf8"))
mock=next(n.value for n in ast.walk(ui) if isinstance(n,ast.Constant) and isinstance(n.value,str) and "function emit(event," in n.value)
lua=LuaRuntime(unpack_returned_tuples=True)
lua.execute(mock+r"""
function m:CreateLine(_,layer) return frame("Line",nil,self) end
function m:SetThickness(t) self.thick=t end
function m:SetStartPoint(_,ref,x,y) self.fromX=x;self.fromY=y end
function m:SetEndPoint(_,ref,x,y) self.toX=x;self.toY=y end
local now=1797183546
function GetServerTime() return now end
function advance(n) now=now+n end
local money=11900
function GetMoney() return money end
function change(n) money=money+n end
function UnitLevel() return 30 end
function UnitClass() return "Priest","PRIEST" end
function UnitRace() return "Human","Human" end
function UnitFactionGroup() return "Alliance" end
function GetRealZoneText() return "Elwynn Forest" end
function GetSubZoneText() return "Northshire" end
function InCombatLockdown() return combat end
function GetPlayerFacing() return facing or 0 end
function issecretvalue(t) return t=="SECRET" end
C_Map={
 GetBestMapForUnit=function() return 1429 end,
 GetMapInfo=function(m) if m<9999 then return {name=m==1429 and "Elwynn" or "Map"..m} end end,
 GetPlayerMapPosition=function(m) return {x=px or .5,y=py or .5} end,
 GetMapWorldSize=function(m) return 2000,1000 end,
 GetWorldPosFromMapPos=function(m,v) return m==3000 and 1 or 0,{x=1000-1000*v.y,y=2000-2000*v.x-(m==2000 and 2000 or 0)} end,
 CanSetUserWaypointOnMap=function() return true end,
 SetUserWaypoint=function(t) pin=t;return true end
}
UiMapPoint={CreateFromCoordinates=function(m,x,y) return {uiMapID=m,x=x,y=y} end}
function C_QuestLog.GetAllCompletedQuestIDs() return {783,9121,6141} end
function C_QuestLog.GetNumQuestLogEntries() return 0 end
function C_QuestLog.GetNextWaypoint(id) if id==7 and liveMark then return 1429,.55,.61 end end
""")
for name in (src/"ForeverAccountBook.toc").read_text(encoding="utf8").splitlines():
    if name.endswith(".lua"):
        lua.execute((src/name).read_text(encoding="utf8"),"ForeverAccountBook",lua.globals().ns)
lua.execute(r"""
emit("ADDON_LOADED","ForeverAccountBook");emit("PLAYER_LOGIN");emit("PLAYER_ENTERING_WORLD")
local c=ns.Journey.player()
local Q,N=ns.Guide,ns.Nav
assert(Q.sections[3][3][1]=="Overview") -- Steps opens the separate walkthrough.
local matches,summary=Q.rows(c,39,1,"secret communication")
assert(#matches==1 and matches[1].bookQuest==8318 and summary:find("^1 quest "))
local cmd=SlashCmdList.FOREVERACCOUNTBOOK
local function click(b,mouse)
    assert(b:visible())
    b:run("OnEnter");b:run("OnLeave");b:run("OnClick",mouse or "LeftButton")
end
local function near(x,y) return math.abs(x-y)<0.0001 end
local here=N.here()
assert(here.x==50 and here.y==50 and here.map==1429)
for _,v in ipairs({{50,20,0,300,"N"},{99,50,math.pi/2,980,"E"},{50,70,-math.pi,200,"S"},{1,50,-math.pi/2,980,"W"}}) do
    local a,d,s=N.bearing(here,{map=1429,x=v[1],y=v[2]},0)
    assert(near(a,v[3]) and d==v[4] and s==v[5])
end
local a,d=N.bearing(here,{map=1429,x=40,y=50},math.pi/2)
assert(near(a,0) and near(d,200))
a,d=N.bearing(here,{map=2000,x=5,y=50},0)
assert(near(a,math.pi/2) and near(d,1100))
assert(not N.bearing(here,{map=3000,x=5,y=50},0))
assert(not N.bearing(here,here,0))
assert(not N.bearing(here,{map=1429,x=44,y=50},nil))
px="SECRET";assert(not N.here());px=nil
assert(not N.parse("103 40",here))
assert(not N.parse("48 63.2.2",here))
assert(not N.parse("1429 48 63.2.2",here))
assert(not N.parse("9999 10 10 Unavailable",here))
assert(not N.parse("42 42",nil))
assert(not N.parse("abc",here))
assert(N.parse("1429 62.8 14.9 Chest",nil).label=="Chest")
assert(not N.set({},here))
assert(not N.set(c,{map=1429,x=0/0,y=42}))
cmd("way 60, 50 East gate")
local f=ForeverAccountBookWindow
local hud=ForeverAccountBookCompass
assert(f.head.txt=="Navigation" and c.fabPoint.label=="East gate")
assert(hud:visible() and #hud.lines==3 and hud.lines[1].fromX>17)
assert(not pin)
click(f.rows[4]);assert(near(pin.x,.6) and pin.uiMapID==1429)
pin=nil
click(f.rows[3]);cmd("here Base");assert(#c.places==2 and c.places[1].label=="Base")
cmd("places");click(f.rows[1],"RightButton");assert(#c.places==1)
cmd("nav");click(f.filters[3]);f.edit:SetText("1429 32.5 70.1 Ridge");f.edit:run("OnEnterPressed")
assert(c.fabPoint.label=="Ridge")
local old=c.fabPoint
cmd("way 200 500");assert(c.fabPoint==old)
combat=true;emit("PLAYER_REGEN_DISABLED");assert(not hud:visible())
assert(not N.set(c,here))
combat=false;emit("PLAYER_REGEN_ENABLED");assert(hud:visible())
cmd("clear");assert(not hud:visible() and not c.fabPoint)
click(f.guides)
assert(f.head.txt=="Quest guide" and #f.guideNav==12)
for _,btn in ipairs(f.guideNav) do
    click(btn);assert(f.head.txt==btn.title.txt)
    for i=1,4 do click(f.filters[i]) end
end
-- Native tiles have a cropped final column and row. The same grid must work without them.
C_Map.GetMapArtLayers=function() return {{layerWidth=1002,layerHeight=668,tileWidth=256,tileHeight=256}} end
C_Map.GetMapArtLayerTextures=function() return {11,12,13,14,15,16,17,18,19,20,21,22} end
local z=f.zoneMap
z.surface.GetTop=function() return 500 end
z.surface.GetLeft=function() return 100 end
GetCursorPosition=function() return 343,338 end
cmd("map");assert(f.head.txt=="Zone map" and z:visible() and z.drawn)
assert(#z.tiles==12 and z.tiles[12].texture==22 and z.tiles[12].w<122 and z.tiles[12].h<120)
assert(z.dot:visible())
click(z.surface,"RightButton")
assert(c.fabPoint and c.fabPoint.x==50 and c.fabPoint.y==50 and c.fabPoint.map==1429)
click(f.filters[4]);assert(z.buttons[1].record and z.buttons[1].pin:visible())
click(z.buttons[1].pin,"RightButton")
C_Map.GetMapArtLayers=nil;C_Map.GetMapArtID=function() return 2 end
cmd("map");assert(not z.drawn and not z.tiles[1]:visible())
cmd("clear")
C_GossipInfo={GetAvailableQuests=function() return {{questID=7}} end}
function C_QuestLog.GetNumQuestLogEntries() return 0,0 end
function C_QuestLog.GetMaxNumQuestsCanAccept() return 20 end
function C_QuestLog.IsComplete(id) if id==7 then return handIn end end
emit("GOSSIP_SHOW")
cmd("quest Kobold Camp Cleanup")
assert(f.rows[1].record.questKey==7)
click(f.rows[1],"RightButton")
assert(c.routeQuests[1]==7)
click(f.rows[1])
assert(f.head.txt=="Quest details" and f.rows[1].record.kind=="#7")
click(f.rows[2]);assert(c.guideWatch==7 and near(c.fabPoint.x,48.86))
assert(not pin)
c.active={{id=7,title="Kobold Camp Cleanup",objectives={"[-] Vermin 0/10"}}}
emit("GOSSIP_CLOSED")
Q.update(c)
assert(c.fabPoint and near(c.fabPoint.y,36.33))
cmd("map");click(f.filters[3])
assert(z.buttons[1].record.questKey==7 and z.buttons[1].record.loc.map==1429)
click(z.buttons[1].pin);assert(f.head.txt=="Quest details" and Q.selected[c]==7)
liveMark=true;Q.update(c);assert(near(c.fabPoint.x,55))
liveMark=false;handIn=true;c.active[1].done=true;Q.update(c)
assert(near(c.fabPoint.y,41.66))
c.completed={7,783,9121,6141};c.active={};Q.update(c)
assert(not c.fabPoint and not c.guideWatch)
cmd("itinerary");assert(not f.rows[1].record)
click(f.filters[4]);assert(f.rows[1].record.questKey==7)
cmd("quest 1052");click(f.filters[2]);assert(f.rows[1].record.questKey==6141)
click(f.rows[2]);assert(f.rows[1].record.kind=="#261")
click(f.back);assert(ns.Planner.mode==2 and Q.selected[c]==1052)
local ctx=Q.context(c)
assert(Q.root(ctx,ns.QuestIndex[1052]).id==261)
assert(Q.root(ctx,ns.QuestIndex[9033]).id==9033)
local p,why=Q.destination(ctx,ns.QuestIndex[9033])
assert(p==nil and why=="Check branches")
assert(not Q.allowed(c,ns.QuestIndex[4903]))
c.active={{id=1140,title="The Tower of Althalaxx",objectives={"[+] Other step","[-] Circle"}}}
cmd("quest 1140")
local saw=false
for _,v in ipairs(f.rows) do
    if v.record and v.record.name=="Other step" then assert(not v.record.extra) end
    if v.record and v.record.name=="Circle" then assert(v.record.extra:match("Circle"));saw=true end
end
assert(saw)
c.active={}
cmd("quest 5944");click(f.filters[3])
assert(f.rows[1].record.kind=="Choice" and f.rows[5].record.kind=="Choice")
cmd("questgear")
assert(f.rows[1].record and f.rows[1].record.questKey)
for _,result in ipairs(Q.picks(Q.context(c,true),3)) do
    local item=ns.QuestIndex[result.questKey]
    assert(item.level<=c.level+3 and item.observed and item.level>0)
end
local id=f.rows[1].record.questKey
click(f.rows[1]);click(f.tools[3])
local found=false
for _,b in ipairs(f.rows) do
    if b.record and b.record.raw and b.record.raw.gain then
        click(b);assert(f.head.txt=="Comparison")
        click(f.action);assert(Q.selected[c]==id and f.head.txt=="Quest details")
        found=true;break
    end
end
assert(found)
cmd("attune");assert(f.rows[1].record.name:find("Onyxia"))
click(f.rows[1]);assert(ns.Planner.mode==2 and f.rows[1].record.questKey==4182)
cmd("zones");click(f.rows[1]);assert(f.head.txt=="Quest library" and ns.Planner.mode==4)
cmd("gold");click(f.rows[1]);assert(ns.Planner.mode==3)
click(f.rows[4]);assert(c.fabPoint and c.fabPoint.map)
click(f.rows[2]);assert(ns.Farming.active(c) and f.head.txt=="Farm log")
advance(600);change(10000);emit("PLAYER_MONEY")
f:run("OnUpdate",1.1);click(f.rows[1])
assert(not ns.Farming.active(c) and c.farmLog[1].net==10000)
cmd("goldrank");assert(f.rows[1].record)
cmd("people");assert(f.head.txt=="People")
cmd("privacy");assert(f.head.txt=="Group finder")
click(f.rows[1]);assert(c.social.remember)
click(f.rows[2],"RightButton");assert(not c.social.remember)
c.active={{id=7,title="Kobold Camp Cleanup",objectives={"[-] Vermin 0/10"}}}
c.completed={783};c.routeQuests={1140}
cmd("loop");click(f.filters[3])
assert(#c.routeQuests==1 and f.rows[1].record.value=="Add route")
click(f.rows[1])
assert(f.head.txt=="My route" and #c.routeQuests==2 and c.routeQuests[1]==1140 and c.routeQuests[2]==7)
cmd("loop");click(f.filters[3]);assert(f.rows[1].record.value~="Add route")
cmd("check");assert(ns.check.passed==473 and ns.check.total==473)
assert(#ns.issues==0,ns.issues[1] and ns.issues[1].message)
print("PASS - compass geometry, coordinate commands, guide chain and branch navigation, rewards, adaptive stops, timed gold and privacy")
""")

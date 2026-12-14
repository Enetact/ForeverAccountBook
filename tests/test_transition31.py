"""Explicit outdoor previews and exact quest-to-floor joins against the bundled atlas."""
from pathlib import Path

from lupa.lua51 import LuaRuntime

src = Path(__file__).resolve().parents[1] / "ForeverAccountBook"
lua = LuaRuntime(unpack_returned_tuples=True)
lua.execute(r"""
ns={key="self"};date=os.date
function print() end
function time() return 1797183546 end
function ns.CurrentLanguage() return "enUS" end
function ns.Navigate(t,m,d) tab=t;mode=m end
function ns.Changed() end
function CreateFrame() return {SetScript=function() end,RegisterEvent=function() end} end
function IsAltKeyDown() return altKey end
function IsControlKeyDown() return ctrl end
function IsShiftKeyDown() return shift end
function InCombatLockdown() return combat end
function IsInInstance() return instance,instance and "party" or "none" end
calls=0
WorldMapFrame={IsVisible=function() return true end,GetMapID=function(self) return self.map end}
C_Map={GetMapInfo=function(id) return {name="Zone "..id,mapID=id} end}
function OpenWorldMap(map)
    assert(type(map)=="number")
    WorldMapFrame.map=map;calls=calls+1
end
""")
for name in ("LootData", "BisData", "Rewards", "Access", "Goals", "Gear", "Catalog", "Enchants",
             "Sources", "Upgrades", "Planner", "Journey", "Insights", "QuestData", "Navigation",
             "Guide", "GuidePages", "QuestPaths", "Pack", "Expeditions", "MapData", "MapPins",
             "QuestMap", "DungeonMaps", "DungeonPrep"):
    lua.execute((src / (name + ".lua")).read_text(encoding="utf8"), "ForeverAccountBook", lua.globals().ns)
lua.execute(r"""
local D,B=ns.DungeonMap,ns.DungeonPrep
local c={name="Current",class="PRIEST",level=38,faction="Alliance",raceToken="Human",
    active={},completed={},gear={},bags={},bank={}}
local h={name="Horde",class="PRIEST",level=38,faction="Horde",active={},completed={}}
ForeverAccountBookDB={characters={self=c,alt=h}}
local compass={map=1429,x=30,y=40};c.fabPoint=compass
local function find(rows,key,id)
    for _,r in ipairs(rows) do if r[key]==id then return r end end
end
-- Stub only the pin renderer. Exercise the real World Map guard, opener and coordinates.
local marked
ns.MapPins.previewQuest=function(ch,p) assert(ch==c);marked=p;return true end
local refs=ns.MapData.instances
for _,d in ipairs(ns.LootData) do
    assert(D.approach(c,d) and WorldMapFrame.map==refs[d.name].zone)
    assert(marked.map==WorldMapFrame.map and marked.x==d.x and marked.y==d.y)
    assert(not D.approach(h,d))
end
assert(calls==37 and c.fabPoint==compass and not c.mapLayers)
assert(not D.approach(c,"Scarlet Monastery") and not D.openQuests(c,"Scarlet Monastery"))
local g="Gnomeregan"
combat=true;assert(not D.approach(c,g));combat=false
instance=true;assert(not D.approach(c,g));instance=false
assert(calls==37)
B.open(c,g)
local entrance=assert(find(B.rows(c,2),"name","Entrance"))
ctrl=true;entrance.action("LeftButton");ctrl=false
assert(calls==38 and marked.map==1426 and c.fabPoint==compass)
entrance.action("RightButton");assert(tab==78 and mode==2)
assert(D.openQuests(c,g) and tab==78 and mode==4)
local r=assert(find(D.rows(c,4),"questKey",2929))
assert(#r.floorTargets==1 and r.floorTargets[1].boss.id==7800 and r.extra:find("Classic hint"))
r.action("LeftButton");assert(tab==40 and mode==1)
r.action("RightButton");assert(tab==40 and mode==2)
altKey=true;r.action("LeftButton")
local focus=D.rows(c,2)[1]
assert(tab==78 and mode==2 and focus.boss.id==7800 and focus.loc.floor==refs[g].pins[7800].floor)
local board=assert(find(B.rows(c,3),"questKey",2929))
assert(board.floorTargets and board.floorTargets[1].boss.id==7800)
board.action("LeftButton");assert(tab==78 and mode==2 and calls==38)
c.active={{id=2929,done=true}}
tab=0;r.action("LeftButton");assert(tab==0 and ns.Planner.message:find("changed"))
assert(not find(D.rows(c,4),"questKey",2929).floorTargets)
-- Similar item IDs do not count as monsters. Personal pins override the Classic location.
c.active={}
local obj=ns.QuestIndex[2929].objectives[1]
obj.kind="item";assert(not find(D.rows(c,4),"questKey",2929).floorTargets);obj.kind="monster"
c.dungeonPins={[g]={[7800]={floor=refs[g].floors[1],x=43,y=27}}}
r=find(D.rows(c,4),"questKey",2929);assert(r.extra:find("Personal pin"))
r.action("LeftButton");assert(D.rows(c,2)[1].loc.x==43)
-- One quest spans three wings. Never offer an unrelated floor in that complex.
for wing,n in pairs({Library=1,Armory=1,Cathedral=2}) do
    local name="Scarlet Monastery: "..wing
    assert(D.openQuests(c,name))
    local q=assert(find(D.rows(c,4),"questKey",1053))
    assert(#q.floorTargets==n)
    for _,v in ipairs(q.floorTargets) do assert(refs[name].pins[v.boss.id]) end
    assert(not find(D.rows(c,4),"questKey",1048))
end
-- A repeated explicit selection cycles exact targets and skips completed lines.
D.openQuests(h,"Ragefire Chasm")
local both=assert(find(D.rows(h,4),"questKey",5728))
both.action("LeftButton");assert(D.rows(h,2)[1].boss.id==11519)
both.action("LeftButton");assert(D.rows(h,2)[1].boss.id==11518)
h.active={{id=5728,objectives={"[+] Done","[-] Active"}}}
assert(#find(D.rows(h,4),"questKey",5728).floorTargets==1)
both.action("LeftButton");assert(D.rows(h,2)[1].boss.id==11518)
assert(calls==38 and c.fabPoint==compass and not h.fabPoint)
-- Exercise the actual panel callbacks. No addon redraw or physical input is required.
local function noop() end
local function button(parent,x,y,w,h,title,click)
    local b=CreateFrame();b.OnClick=click;b.RegisterForClicks=noop;b.bg={};b.cap={}
    return b
end
function CreateFrame()
    return {SetScript=function(self,k,v) self[k]=v end,SetWordWrap=noop,Hide=noop}
end
local ui={at=function(f) return f end,button=button,label=CreateFrame,box=noop,paint=noop,
    color=noop,tip=noop,hideTip=noop,draw=noop,first=noop}
local f=D.make(CreateFrame(),ui)
local wing=assert(find(ns.LootData,"name",g))
local original=refs[g].floors[2]
f.c=c;f.state={d=wing,floor=original}
altKey=false;ctrl=true
f.entry:OnClick("LeftButton");assert(calls==39 and f.state.floor==original and marked.map==1426)
f.portal:OnClick("LeftButton");assert(calls==40 and c.fabPoint==compass)
ctrl=false;f.entry:OnClick("LeftButton")
assert(f.state.floor=="entrance" and calls==40)
f.questLinks:OnClick("LeftButton");assert(tab==78 and mode==4 and D.selection(c)==wing)
f.c=h;ctrl=true;f.portal:OnClick("LeftButton")
assert(calls==40 and not h.fabPoint and f.state.message:find("Choose Current"))
""")
print("PASS - 37 outdoor approaches, exact quest floors, shared wing filtering and manual transitions")

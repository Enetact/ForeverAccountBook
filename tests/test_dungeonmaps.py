"""Run the atlas reference checks and a synthetic UI in Lua 5.1."""
from pathlib import Path

from lupa.lua51 import LuaRuntime

src = Path(__file__).resolve().parents[1] / "ForeverAccountBook"
lua = LuaRuntime(unpack_returned_tuples=True)
lua.execute("""
function CreateFrame() return {RegisterEvent=function() end,SetScript=function() end} end
function GetServerTime() return 1000 end
ns={key="main",CurrentLanguage=function() return "enUS" end}
ns.Navigate=function(t,m,d,b) tab=t;mode=m;dest=d;who=b end
""")
for file in ("Gear","Goals","LootData","BisData","Rewards","QuestData","Access",
             "Planner","Journey","Insights","Navigation","Guide","MapData","DungeonMaps"):
    lua.execute((src / f"{file}.lua").read_text(encoding="utf8"), "ForeverAccountBook", lua.globals().ns)
lua.execute("""
local M,D=ns.MapData,ns.DungeonMap
local data,counts,used={},{journal=0,spawn=0,group=0},{}
local sheets,locations,interiors,refs,links,loot=0,0,0,0,0,0
for _,d in ipairs(ns.LootData) do
    data[d.name]=d
    local ref=assert(M.instances[d.name],d.name)
    locations=locations+1
    assert(ref.id and ref.zone and d.x>=0 and d.x<=100 and d.y>=0 and d.y<=100)
    local floors,bosses={},{}
    for _,v in ipairs(ref.floors) do
        floors[v]=true;used[v]=true
        assert(M.floors[v])
    end
    if #ref.floors>0 then interiors=interiors+1;assert(next(ref.pins)) end
    for _,v in ipairs(d.bosses) do
        if v.id then bosses[v.id]=v end
        loot=loot+#v.items
    end
    for id,p in pairs(ref.pins) do
        assert(bosses[id] and floors[p.floor] and p.x>0 and p.x<100 and p.y>0 and p.y<100)
        counts[p.source]=counts[p.source]+1;refs=refs+1
    end
    links=links+#d.quests
end
for id,v in pairs(M.floors) do
    assert(used[id] and #v.files==12 and v.title)
    for _,file in ipairs(v.files) do assert(type(file)=="number" and file>0) end
    sheets=sheets+1
end
assert(sheets==53 and locations==37 and interiors==26 and refs==190 and links==562 and loot==1997)
assert(counts.journal==107 and counts.spawn==73 and counts.group==10)
assert(M.floors["213"].files[1]==449736 and M.floors.spire7.files[1]==447734)
assert(M.instances["Wailing Caverns"].pins[3670]==nil)
assert(M.instances["Gnomeregan"].pins[7800].x==31.15)
assert(M.instances["Scarlet Monastery: Library"].pins[6487].floor=="303")
assert(M.instances["Blackrock Depths"].pins[9027].source=="group")

local c={name="Player",level=38,class="PRIEST",faction="Horde",completed={}}
local alt={name="Alt",level=16,class="MAGE",faction="Alliance"}
ForeverAccountBookDB={characters={main=c,other=alt}}
local shift,combat,instanceID,mapID=false,false,nil,nil
function IsShiftKeyDown() return shift end
function InCombatLockdown() return combat end
function GetInstanceInfo() return "Local name","party",0,nil,nil,nil,nil,instanceID end
function GetCursorPosition() return 243,162 end
C_Map={
    GetBestMapForUnit=function() return mapID end,
    GetPlayerMapPosition=function() return {x=.13,y=.45} end,
    GetMapInfo=function(m) return {name="Test map",mapType=m==5555 and 4 or 3} end,
    GetMapArtLayers=function() return {{tileWidth=256,tileHeight=256,layerWidth=500,layerHeight=360}} end,
    GetMapArtLayerTextures=function() return {11,12,13,14} end
}
local methods={}
function methods:Show() self.visible=true end
function methods:Hide() self.visible=false end
function methods:SetText(v) self.text=v end
function methods:SetScript(k,h) self[k]=h end
function methods:GetLeft() return 0 end
function methods:GetTop() return 324 end
function methods:GetEffectiveScale() return 1 end
function methods:SetPoint(...) self.points={...} end
function methods:SetTexture(id) self.file=id;return id~=missingFile end
function methods:SetTexCoord(...) self.coords={...} end
local function noop() end
methods.SetWordWrap=noop;methods.RegisterForClicks=noop;methods.SetSize=noop;methods.ClearAllPoints=noop
function CreateFrame() return setmetatable({},{__index=methods}) end
methods.CreateTexture=CreateFrame
local function button(_,x,y,w,h,caption,fn)
    local b=CreateFrame()
    b.cap=CreateFrame();b.bg=CreateFrame();b.OnClick=fn
    return b
end
local ui={at=function(f) return f end,label=CreateFrame,box=CreateFrame,button=button,
          visible=function(b,show) b.visible=not not show end,paint=noop,color=noop,
          tip=noop,hideTip=noop,first=noop,draw=noop}
local f=D.make(CreateFrame(),ui)
local function update(character,offset)
    local rows,info,empty=D.rows(character or c,2)
    f:update(character or c,rows,offset or 0,empty)
    return rows
end
assert(#D.rows(c,1)==37)
D.open(c,"invalid")
assert(tab==78 and mode==1)
for _,d in ipairs(ns.LootData) do
    D.open(c,d)
    local list=update()
    assert(#list==#d.bosses and #D.rows(c,3)==#list)
    local qs=D.rows(c,4)
    assert(#qs<=#d.quests)
    for _,r in ipairs(qs) do assert(r.questKey and r.value~="Other character") end
    for i=1,#M.instances[d.name].floors do
        assert(f.key and M.floors[f.key] and f.tiles[12].visible)
        assert(f.tiles[12].coords[2]==234/256 and f.tiles[12].coords[4]==156/256)
        f.next:OnClick();update()
    end
    assert(f.portal.visible and f.key==M.instances[d.name].zone and not f.tiles[12].visible)
    for _,b in ipairs(d.bosses) do
        D.open(c,d,b)
        local first=update()[1]
        assert(first.boss==b)
        local selected,focus=D.selection(c)
        assert(selected==d and focus==b)
        if first.loc then assert(f.entries[1].pin.visible and f.key==first.loc.floor) end
        first.action("RightButton")
        assert(tab==16 and mode==3 and dest==d and who==b)
    end
end

local g=data.Gnomeregan
D.open(c,g,g.bosses[1]);update()
assert(f.key=="226")
f.entries[1].pin:OnClick()
assert(tab==16 and mode==3 and dest==g and who==g.bosses[1])
f.next:OnClick();update();assert(f.key=="227")
f.prev:OnClick();update();assert(f.key=="226")
f.surface:OnClick()
assert(not c.dungeonPins)
shift=true;f.surface:OnClick();shift=false
local saved=update()[1].loc
assert(saved.source=="personal" and saved.x==50 and saved.y==50)
D.open(alt,g,g.bosses[1])
assert(update(alt)[1].loc.source=="journal" and not alt.dungeonPins)
update()
shift=true;f.entries[1]:OnClick("RightButton");shift=false
assert(update()[1].loc.source=="journal")
f.entry:OnClick();mapID=1426;update();assert(f.marker.visible and f.portal.visible)
f.portal:OnClick();assert(c.fabPoint.map==1426 and c.fabPoint.x==g.x)
combat=true;f:OnUpdate(1);assert(not f.marker.visible);combat=false
D.open(c,data["Ragefire Chasm"])
local q=D.rows(c,4)[1];q.action("RightButton")
assert(tab==40 and mode==2 and ns.Guide.selected[c]==q.questKey)
assert(#D.rows(alt,4)<=#g.quests)
local d=data["The Hall of Thanes"]
D.open(c,d,d.bosses[1]);update()
assert(f.portal.visible and not f.entries[1].pin.visible)
mapID=5555;instanceID=389
f.save:OnClick();assert(not c.dungeonPins[d.name])
mapID=1455;instanceID=3065
f.save:OnClick();assert(not c.dungeonPins[d.name])
mapID=5555;combat=true
f.save:OnClick();assert(not c.dungeonPins[d.name])
combat=false;f.save:OnClick()
local p=update()[1].loc
assert(p.source=="personal" and p.floor==5555 and p.x==13 and p.y==45)
assert(f.marker.visible and f.entries[1].pin.visible)
function issecretvalue(value) return value==5555 end
f:OnUpdate(1);assert(not f.marker.visible)
issecretvalue=nil
D.open(alt,d,d.bosses[1]);update(alt);f.save:OnClick()
assert(not alt.dungeonPins and not f.marker.visible)
assert(#D.rows(alt,4)>0 and #D.rows(c,4)==0)
assert(D.selection(alt)==d)
f.entry:OnClick()
C_Map.GetMapArtID=function() return 17 end
C_Map.GetMapArtLayers=function() return {{tileWidth=1,tileHeight=1,layerWidth=900,layerHeight=900}} end
update(alt)
assert(not f.key and f.portal.visible and #f.tiles==12)
instanceID=nil;mapID=nil;C_Map=nil;update()
assert(f.key==nil and not f.marker.visible and f.entries[1].pin.visible)
f.entry:OnClick();update()
assert(f.portal.visible and not f.entries[1].pin.visible)
D.open(c,g,g.bosses[1])
missingFile=M.floors["226"].files[5]
update()
assert(not f.key and f.entries[1].pin.visible)
for _,t in ipairs(f.tiles) do assert(not t.visible) end
missingFile=nil;update();assert(f.key=="226")
local brd=data["Blackrock Depths"]
D.open(c,brd)
local page=update(c,6)
assert(f.entries[1].record==page[7])
f:update(c,{},0,"Search again")
assert(f.empty.text=="Search again" and not f.entries[1].pin.visible)
""")
print("Dungeon maps OK. 37 approaches, 26 interiors, 53 floors, 190 boss references and 562 quest links.")

"""Exercise leveling bands with synthetic characters and the bundled Lua 5.1 catalogs."""
from pathlib import Path
from lupa.lua51 import LuaRuntime

src=Path(__file__).resolve().parents[1]/"ForeverAccountBook"
lua=LuaRuntime(unpack_returned_tuples=True)
lua.execute("""
ns={key="self"};date=os.date
function time() return 1797183546 end
function ns.CurrentLanguage() return "enUS" end
function ns.Navigate(t,m) target={t,m} end
function ns.Changed() end
function CreateFrame() return {SetScript=function() end, RegisterEvent=function() end} end
function IsShiftKeyDown() return shifted end
""")
for name in ("LootData","BisData","Rewards","Access","Goals","Gear","Catalog","Enchants","Sources","Upgrades",
             "Planner","Journey","Insights","QuestData","Navigation","Guide","GuidePages","QuestPaths",
             "Expeditions","Hunts","DungeonPrep","LevelRoad"):
    lua.execute((src/(name+".lua")).read_text(encoding="utf8"),"ForeverAccountBook",lua.globals().ns)
lua.execute("""
local L,Q=ns.LevelRoad,ns.Guide
local c={name="Test",class="PRIEST",faction="Alliance",raceToken="Human",level=29,bookProfile="Shadow|Pre-raid",
    zone="Duskwood",gear={},bags={},bank={},completed={},active={}}
local alt={name="Alt",class="MAGE",faction="Horde",raceToken="Troll",level=60}
ForeverAccountBookDB={characters={self=c,alt=alt},ui={}}
local function eq(a,b) assert(a==b,tostring(a).." versus "..tostring(b)) end
local function find(rows,key,value)
    for _,r in ipairs(rows) do if r[key]==value then return r end end
end
local function band() return L.summary(c) end
local function click(r,mouse) assert(r and r.action);r.action(mouse or "LeftButton") end
local function unlocked()
    local n=0
    for _,q in pairs(ns.QuestIndex) do if rawget(q,"_at")==nil then n=n+1 end end
    return n
end
local fn,calls=ns.UpgradeRows,0
ns.UpgradeRows=function(a,mode,slot,source,cap)
    calls=calls+1
    assert(mode==5 and not slot and (source=="Quest" or source=="Dungeon") and cap==60)
    return fn(a,mode,slot,source,cap)
end
local lazy=unlocked()
local bands=L.rows(c,1)
eq(#bands,8);eq(calls,2)
eq(band().current,6);eq(band().index,6);eq(band().lo,26);eq(band().hi,30)
eq(band().level,29);eq(band().progress,.6)
assert(bands[1].current and bands[1].selected and not bands[2].current)
eq(bands[7].hi,59);eq(bands[8].lo,60);assert(bands[8].endgame)
assert(not L.step(c,-1))
for i,r in ipairs(bands) do
    eq(r.index,i+5)
    assert(r.name and r.note and r.kind and r.value and r.action and r.extra)
    assert(r.zone and r.highlight and r.quests<=12 and r.progress>=0 and r.progress<=1)
    if i>1 then eq(r.lo,bands[i-1].hi+1) end
end
c.xp=500;c.xpMax=1000
assert(math.abs(band().progress-.7)<.001)
c.xp=0
assert(band().gains>0)
local gear
for _,r in ipairs(L.rows(c,3)) do
    assert(not r.dungeon.raid and r.dungeon.min<=30 and r.dungeon.max>=29)
    if r.gear then
        assert(r.gear.level<=30 and r.gear.gain>0 and r.gear.location:find(r.name,1,true)==1)
        gear=r
    end
end
assert(gear)
shifted=true;click(gear);shifted=false;eq(target[1],35);eq(ns.Insights.detail.id,gear.gear.id)
click(gear);eq(target[1],108);eq(target[2],2);eq(c.dungeonChoice,gear.name)
local stock=find(L.rows(c,3),"name","The Stockade")
assert(stock)
click(stock,"RightButton")
assert(c.dungeonShortlist[stock.name]);eq(band().pins,1);eq(band().done,0)
local sm=find(L.rows(c,3),"name","Scarlet Monastery: Graveyard")
click(sm,"RightButton");eq(band().pins,2)
c.visits={{name="Scarlet Monastery",kills=1,bosses={Unknown=100}}}
eq(band().done,0)
c.visits={{name=sm.name,kills=0}}
eq(band().done,0)
c.visits={{name=sm.name,kills=1}}
eq(band().done,1)
click(find(L.rows(c,4),"name",sm.name),"RightButton");eq(band().pins,1)
click(find(L.rows(c,4),"name",stock.name),"RightButton");eq(band().pins,0)
for i=1,8 do
    local r=L.rows(c,2)
    eq(#r,band().quests)
    local ids={}
    for _,v in ipairs(r) do
        local q=ns.QuestIndex[v.questKey]
        assert(q.observed and not q.event and not q.repeatable and Q.allowed(c,q))
        assert(not ids[v.questKey]);ids[v.questKey]=true
    end
end
assert(unlocked()-lazy<300)
eq(calls,2)
click(bands[2]);eq(target[1],109);eq(target[2],2);eq(band().index,7)
click(bands[3],"RightButton");eq(target[2],3);eq(band().index,8)
local gain
for _,v in ipairs(L.rows(c,2)) do if v.gear then gain=v;break end end
assert(gain and gain.gear.gain>0 and gain.gear.questID==gain.questKey and gain.gear.level<=40)
click(gain);eq(target[1],105);eq(target[2],2);eq(c.pathQuest,gain.questKey)
click(gain,"RightButton");eq(c.pathPins[1],gain.questKey);eq(band().pins,1)
eq(calls,2)
c.active={{id=990000,title="Uncataloged",level=48,done=true},{id=7,title="Older log quest"}}
L.reset(c);eq(band().live,2);eq(band().ready,1)
local q=L.rows(c,2)
eq(q[1].questKey,990000);eq(q[1].value,"Turn in");eq(q[2].questKey,7)
eq(calls,2)
click(q[1],"RightButton");eq(band().pins,2);eq(band().done,0)
c.completed={990000,gain.questKey};c.active={}
eq(band().done,2);eq(band().ready,0)
local goals=L.rows(c,4)
eq(find(goals,"questKey",990000).value,"Turned in")
click(find(goals,"questKey",990000),"RightButton");eq(band().done,1)
assert(L.step(c,1));assert(L.step(c,1));assert(not find(L.rows(c,2),"questKey",gain.questKey))
click(find(L.rows(c,4),"questKey",gain.questKey),"RightButton")
eq(band().pins,0)
local before=calls
c.talents={points={0,0,22}};band();eq(calls,before+2)
c.gear={};band();eq(calls,before+4)
L.reset(c);c.level=31
eq(band().index,7);eq(band().lo,31);eq(band().progress,0)
eq(#L.rows(c,1),7)
assert(not L.step(c,-1))
local endgame=L.summary(alt)
eq(endgame.level,60);eq(endgame.current,13);eq(endgame.index,13)
eq(#L.rows(alt,1),1);eq(endgame.progress,1);eq(endgame.gains,0)
assert(endgame.endgame and endgame.dungeons>0 and endgame.quests>0 and not L.step(alt,1))
assert(find(L.rows(alt,4),"name","Boss hunts") and find(L.rows(alt,4),"name","BiS plans"))
assert(not alt.levelBand and not alt.dungeonShortlist and not alt.pathPins and not c.goals)
alt.level=16
assert(find(L.rows(alt,3),"name","Ragefire Chasm"))
assert(not find(L.rows(alt,3),"name","The Hall of Thanes"))
alt.level=29
assert(not find(L.rows(alt,3),"name","The Stockade"))
alt.level=1
eq(#L.rows(alt,1),13);eq(#L.rows(alt,3),0)
assert(L.step(alt,1));eq(L.summary(alt).index,2);eq(band().index,7)
alt.level=nil;L.reset(alt)
eq(L.summary(alt).level,0);eq(#L.rows(alt,2),0);assert(not L.step(alt,1))
eq(L.summary(nil).level,0)
-- High-ranking class leads, opposite-faction, event and expired quests.
alt.level=29;alt.zone="Trial"
for i,fields in ipairs({{class="MAGE"},{class="PRIEST"},{faction="Alliance"},
        {event=true},{repeatable=true},{max=25},{race="Human"},{observed=false}}) do
    local id=991000+i
    local q={id=id,name="Trial "..i,level=29,min=20,zone="Trial",kind="normal",observed=true}
    for k,v in pairs(fields) do q[k]=v end
    ns.QuestIndex[id]=q;table.insert(ns.QuestIDs,id)
end
Q.revision=Q.revision+1
local leads=L.rows(alt,2)
assert(find(leads,"questKey",991001))
for id=991002,991008 do assert(not find(leads,"questKey",id)) end
alt.completed={991001}
assert(not find(L.rows(alt,2),"questKey",991001))
assert(#ns.issues==0)
""")
print("Leveling path passed under Lua 5.1 with production quest, gear, dungeon and visit modules.")

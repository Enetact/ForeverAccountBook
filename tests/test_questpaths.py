"""Quest paths using production Lua 5.1 modules and synthetic character snapshots."""
from pathlib import Path
from lupa.lua51 import LuaRuntime

src=Path(__file__).resolve().parents[1]/"ForeverAccountBook"
lua=LuaRuntime(unpack_returned_tuples=True)
lua.execute(r"""
ns={key="self"};date=os.date
function time() return 1797183546 end
function ns.CurrentLanguage() return "enUS" end
function ns.Navigate(t,m) target={t,m} end
function ns.Changed() refresh=true end
function CreateFrame() return {SetScript=function()end, RegisterEvent=function()end} end
""")
for name in ("LootData","BisData","Rewards","Access","Goals","Gear","Catalog","Enchants","Sources","Upgrades",
             "Planner","Journey","Insights","QuestData","Navigation","Guide","GuidePages","QuestPaths"):
    lua.execute((src/(name+".lua")).read_text(encoding="utf8"),"ForeverAccountBook",lua.globals().ns)
lua.execute(r"""
local H,Q,P=ns.QuestPaths,ns.Guide,ns.Planner
local c={name="Player",class="PRIEST",faction="Alliance",raceToken="Human",level=30,bookProfile="Shadow|Pre-raid",
    zone="Elwynn Forest",gear={},bags={},bank={},completed={},active={}}
local alt={name="Alt",class="MAGE",raceToken="Troll",faction="Horde",level=60}
ForeverAccountBookDB={characters={self=c,alt=alt},ui={}}
local function find(list,id,key)
    for _,r in ipairs(list) do if r[key or "questKey"]==id then return r end end
end
local function check(list)
    local seen={}
    for i,r in ipairs(list) do
        assert(r.questKey and r.name and r.kind and r.note and r.value and r.action)
        assert(not seen[r.questKey],"duplicate quest")
        seen[r.questKey]=true
        if r.number then assert(r.number==i) end
    end
    return list
end
local function reward(id)
    return assert(find(H.rows(c,3),id,"id"),"missing reward")
end
-- First visit, no live API or tracked quest. Search overrides the target filter.
assert(not H.summary(c).id and #H.rows(c,2)==0 and #H.rows(c,3)==0)
assert(#check(H.rows(c,1))==12)
c.pathMode=4
assert(#check(H.rows(c,1))==80)
assert(#check(H.rows(c,1,"a"))==120)
assert(#H.rows(c,1,"[")<120) -- literal search, never a Lua pattern
assert(#H.rows(c,1,"4903")==0) -- Horde-only reference
assert(find(H.rows(c,1,"  #6502 "),6502))
assert(find(H.rows(c,1,"Drakefire amuLET"),6502))
assert(find(H.rows(c,1,"northshire valley"),7))
H.open(c,991002)
assert(target[1]==105 and target[2]==1 and refresh and not c.pathQuest)
H.pin(c,991002);assert(not c.pathPins)
-- An uncataloged quest needs no goal, map, coordinates or known reward to work.
local live={id=991001,title="Test [log only]",level=30,done=true}
c.active={{id=7,title="Kobold Camp Cleanup"},live}
c.pathMode=1
local targets=check(H.rows(c,1))
assert(#targets==2 and targets[1].questKey==live.id and targets[1].kind=="Turn in")
assert(#H.rows(c,1,"Kobold Camp Cleanup")==1)
assert(find(H.rows(c,1,"[log only]"),live.id))
targets[1].action("LeftButton")
local a=H.summary(c)
assert(target[1]==105 and target[2]==2 and a.id==live.id and a.title==live.title)
assert(a.total==1 and a.done==0 and a.live==1 and #H.rows(c,3)==0)
local line=check(H.rows(c,2))[1]
line.action("RightButton");assert(c.routeQuests[1]==live.id and H.rows(c,2)[1].inRoute)
line.action("RightButton");assert(#c.routeQuests==0)
line.action("LeftButton");assert(target[1]==40 and target[2]==1 and Q.selected[c]==live.id)
function IsShiftKeyDown() return true end
line.action("LeftButton");assert(P.message:find("No known position") and not c.fabPoint)
targets[1].action("RightButton")
assert(H.summary(c).pinned and #H.rows(c,4)==1 and #H.rows(alt,4)==0)
assert(not alt.pathQuest and not alt.pathPins and not alt.routeQuests)
H.rows(c,4)[1].action("RightButton");assert(#H.rows(c,4)==0)
-- A new quest can leave the log before the next reference update.
H.pin(c,live.id);c.active={}
local lost=assert(find(H.rows(c,4),live.id))
assert(lost.value=="Unavailable" and not H.summary(c).id)
lost.action("RightButton");assert(#H.rows(c,4)==0 and #c.pathPins==0)
-- Faction-specific access chains follow the recorded sequence even from midway.
c.pathMode=3;alt.pathMode=3
c.active={{id=4183,title="The True Masters",done=true}}
c.completed={4182}
local access=check(H.rows(c,1))
assert(find(access,6502) and not find(access,6602))
assert(find(H.rows(alt,1),6602) and not find(H.rows(alt,1),6502))
H.open(c,4241)
local steps,hint=H.rows(c,2)
check(steps)
a=H.summary(c)
assert(a.total==16 and a.done==1 and a.live==1 and not a.branches)
assert(hint:find("Onyxia") and steps[1].questKey==4182 and steps[16].questKey==6502)
assert(steps[1].state=="Turned in" and steps[2].state=="Turn in" and steps[8].active)
steps[1].action("LeftButton");assert(P.message:find("Inspect") and not c.fabPoint)
H.open(alt,6602)
local horde=check(H.rows(alt,2))
assert(#horde==15 and horde[1].questKey==98325 and horde[15].active)
assert(H.summary(c).id==4241 and H.summary(alt).id==6602)
-- Parallel incoming links remain ambiguous. Shift-click must not pick one.
c.level=60;c.active={};c.completed={};H.open(c,9033)
steps=check(H.rows(c,2))
assert(H.summary(c).branches and find(steps,9033).state=="Check branches")
for _,id in ipairs({9121,9122,9123}) do assert(find(steps,id).branch) end
P.message=nil;find(steps,9033).action("LeftButton")
assert(P.message:find("Inspect") and not c.fabPoint)
IsShiftKeyDown=nil
-- Actual reference rewards. Use real class scoring against empty equipment.
c.level=30;c.pathMode=2
local gains=check(H.rows(c,1))
assert(find(gains,98297) and not find(gains,4771))
for k=2,#gains do assert(gains[k-1].rank>=gains[k].rank) end
find(gains,98297).action("LeftButton")
assert(H.summary(c).count==1 and #H.rows(c,3)==3)
assert(find(H.rows(c,2),98297).gain)
assert(reward(281312).kind=="Choice" and reward(281312).verdict=="Upgrade")
assert(reward(281312).raw.questID==98297 and reward(281312).raw.gain>0)
assert(not reward(281313).verdict and not reward(281314).verdict)
reward(281313).action("LeftButton");assert(target[1]==40 and target[2]==3)
H.open(c,4771)
assert(not H.summary(c).limit and H.summary(c).count==0 and not reward(15854).verdict)
assert(reward(12144).kind=="Reward")
c.pathAhead=true
assert(H.summary(c).limit==60 and H.summary(c).count==2 and find(H.rows(c,1),4771))
assert(reward(15854).verdict=="Upgrade" and reward(15854).raw.level==57)
assert(reward(15863).raw.questID==4810 and reward(15863).raw.level==50)
reward(15863).action("RightButton");assert(H.summary(c).id==4810)
H.open(c,4771)
c.completed={4771}
assert(H.summary(c).count==1 and not find(H.rows(c,1),4771))
assert(not reward(15854).verdict and reward(15854).note:find("Turned in"))
c.level=60;assert(not H.summary(c).limit)
-- Saved paths preserve insertion order, enforce capacity and isolate characters.
local pool=H.rows(c,1,"a")
for i=1,25 do H.pin(c,pool[i].questKey) end
local pins=check(H.rows(c,4))
assert(#pins==24 and pins[1].questKey==pool[24].questKey and not find(pins,pool[25].questKey))
assert(#H.rows(alt,4)==0)
pins[1].action("RightButton");H.pin(c,pool[25].questKey)
assert(#H.rows(c,4)==24 and H.rows(c,4)[1].questKey==pool[25].questKey)
-- A malformed cycle in a future reference cannot grow the traversal forever.
for k=1,55 do
    local id=995000+k
    ns.QuestIndex[id]={id=id,name="Synthetic "..k,children={k<55 and id+1 or 995001}}
end
H.open(c,995001)
local clipped,reason=H.rows(c,2)
assert(#check(clipped)==49 and reason:find("trimmed"))
ns.QuestIndex[995003].children={995001}
H.open(c,995002);assert(#check(H.rows(c,2))==3)
print("PASS - quest paths, branches, faction access, searches, routes, saved alts, rewards and forecast limits")
""")

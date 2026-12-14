"""Dungeon board using production Lua 5.1 modules and synthetic character snapshots."""
from pathlib import Path
from lupa.lua51 import LuaRuntime

src=Path(__file__).resolve().parents[1]/"ForeverAccountBook"
lua=LuaRuntime(unpack_returned_tuples=True)
lua.execute(r"""
ns={key="self"};date=os.date
function time() return 1797183546 end
function ns.CurrentLanguage() return "enUS" end
function ns.Navigate(t,m,d) target={t,m,d} end
function ns.Changed() refresh=true end
function CreateFrame() return {SetScript=function()end, RegisterEvent=function()end} end
""")
for name in ("LootData","BisData","Rewards","Access","Goals","Gear","Catalog","Enchants","Sources","Upgrades",
             "Planner","Journey","Insights","QuestData","Navigation","Guide","GuidePages","QuestPaths","Pack","Expeditions","DungeonPrep"):
    lua.execute((src/(name+".lua")).read_text(encoding="utf8"),"ForeverAccountBook",lua.globals().ns)
lua.execute(r"""
local D,Q,P=ns.DungeonPrep,ns.Guide,ns.Planner
local c={name="Player",class="PRIEST",faction="Alliance",raceToken="Human",level=30,bookProfile="Shadow|Pre-raid",
    zone="Elwynn Forest",gear={},bags={},bank={},completed={},active={}}
local alt={name="Alt",class="MAGE",raceToken="Troll",faction="Horde",level=60}
ForeverAccountBookDB={characters={self=c,alt=alt},ui={}}
local function find(rows,k,field)
    for _,r in ipairs(rows) do if r[field or "name"]==k then return r end end
end
local function check(c,name)
    local r=assert(find(D.rows(c,2),name),name)
    assert(r.section and r.status and r.value and r.note and r.action)
    return r
end
assert(not D.summary(nil) and #D.rows(nil,1)==0)
local cards=D.rows(c,1)
assert(#cards==#ns.LootData and #cards==37 and D.summary(c).name==cards[1].name)
local seen={}
for _,r in ipairs(cards) do
    assert(not seen[r.name] and r.name==r.dungeon.name and r.quests>=r.logged and r.picks>=r.gains)
    seen[r.name]=true
    r.action("LeftButton")
    local s=D.summary(c)
    assert(target[1]==108 and target[2]==2 and s.name==r.name and s.total==#cards)
    assert(s.saved==0 and not s.pinned and s.fit==r.fit and s.gains==r.gains)
    local steps,quests,loot=D.rows(c,2),D.rows(c,3),D.rows(c,4)
    assert(#steps>=9 and #quests==s.quests and #loot==s.picks+1)
    local items,linked,count={}, {},0
    for _,v in ipairs(loot) do
        if v.id then assert(not items[v.id]);items[v.id]=true end
        if v.gain then count=count+1;assert(v.gain>0) end
    end
    assert(count==s.gains)
    for _,q in ipairs(quests) do
        assert(q.questKey and not linked[q.questKey]);linked[q.questKey]=true
    end
end
assert(find(cards,"Ragefire Chasm").fit=="Opposing city")
assert(find(cards,"Scarlet Monastery: Library").fit=="Later")
-- Ambiguous shared entrances cannot silently select a wing.
D.open(c,"Scarlet Monastery");assert(target[1]==108 and target[2]==1)
D.pin(c,"Scarlet Monastery");assert(D.summary(c).saved==0)
local library=find(cards,"Scarlet Monastery: Library")
library.action("RightButton");assert(D.rows(c,1)[1].name==library.name)
assert(D.summary(alt).saved==0)
D.cycle(c);assert(D.summary(c).filter=="Level fit")
for _,r in ipairs(D.rows(c,1)) do assert(r.fit=="Level fit") end
D.cycle(c);assert(D.summary(c).filter=="Shortlist")
assert(#D.rows(c,1)==1 and D.rows(c,1)[1].saved)
D.open(c,library.dungeon)
assert(D.summary(c).pinned)
D.pin(c);assert(#D.rows(c,1)==0 and not c.dungeonShortlist)
D.cycle(c);assert(D.summary(c).filter=="All")
ns.Journey.sessions[c]={run={name="Scarlet Monastery"}}
for _,r in ipairs(D.rows(c,1)) do assert(not r.here) end
ns.Journey.sessions[c].run.name="Gnomeregan"
assert(D.rows(c,1)[1].here and D.rows(c,1)[1].name=="Gnomeregan")
ns.Journey.sessions[c]=nil
-- Shared and exact lockouts, gates and quest paths follow faction and saved state.
local now=time()
c.lockouts={{name="Scarlet Monastery",reset=now+1800},{name="Gnomeregan",reset=now-30}}
c.lockoutAt=now
c.bank={{id=7146,count=1}}
c.access=ns.Access(c)
local a=D.summary(c)
assert(a.locked and a.first=="Check saved instance")
assert(check(c,"Saved instance").status=="Alert")
assert(check(c,"Wing key").value=="Bank record")
check(c,"Wing key").action();assert(target[1]==6)
c.lockouts[1].reset=now;assert(not D.summary(c).locked)
c.bags={{id=7146,count=1}};c.access=ns.Access(c)
assert(check(c,"Wing key").status=="Ready")
D.open(c,"Onyxia's Lair");D.open(alt,"Onyxia's Lair")
assert(find(D.rows(c,3),6502,"questKey") and not find(D.rows(c,3),6602,"questKey"))
assert(find(D.rows(alt,3),6602,"questKey") and not find(D.rows(alt,3),6502,"questKey"))
D.open(c," gnomeregan ",3)
assert(target[2]==3 and D.summary(c).name=="Gnomeregan")
c.active={{id=2929,title="The Grand Betrayal",objectives={"[-] Test"}}}
local quests=D.rows(c,3)
assert(quests[1].questKey==2929 and quests[1].value=="In log" and quests[1].gain>0)
assert(D.summary(c).logged==1 and D.summary(c).rewardGains>0)
quests[1].action("LeftButton");assert(target[1]==105 and c.pathQuest==2929)
quests[1].action("RightButton");assert(target[1]==40 and target[2]==3 and Q.selected[c]==2929)
c.active={};c.completed={2929}
assert(not find(D.rows(c,3),2929,"questKey").gain)
-- Highest gain first, owned drops excluded, and details point to the same wing.
local loot=D.rows(c,4)
local id=loot[1].id
assert(id and loot[1].gain==D.summary(c).gain)
loot[1].action("LeftButton");assert(target[1]==35)
loot[1].action("RightButton");assert(c.goals[1].id==id)
loot[#loot].action();assert(target[1]==16 and target[3].name=="Gnomeregan")
c.bank={{id=id,count=1}}
assert(not find(D.rows(c,4),id,"id"))
check(c,"Dungeon prep").action();assert(target[1]==55 and ns.Expeditions.prep.selected(c).name=="Gnomeregan")
check(c,"Boss loot").action();assert(target[1]==108 and target[2]==4)
check(c,"Quest paths").action();assert(target[1]==108 and target[2]==3)
-- A dungeon and raid use separate kits without selecting a different list on render.
c.bags={{id=123456,count=2}};c.bank={{id=123456,count=10}}
c.packingLists={{{id=123456,name="Test item",qty=5}},{{id=123456,qty=1}}}
c.bagAt=now;c.packIndex=4
c.bagFree=3;c.keySlots=4;c.keysUsed=1;c.durability=.20
assert(D.summary(c).short==3 and D.summary(c).free==0 and c.packIndex==4)
assert(check(c,"Bag space").status=="Alert" and check(c,"Lowest durability").status=="Alert")
assert(check(c,"Dungeon supplies").note:find("Bank 10"))
check(c,"Dungeon supplies").action();assert(c.packIndex==1 and target[1]==70)
D.open(c,"Onyxia's Lair");assert(D.summary(c).short==0 and check(c,"Raid supplies").value=="Packed")
assert(c.packIndex==1 and not D.summary(alt).short)
-- Party and compass remain current-character-only. Missing APIs and combat are safe.
D.open(c,"Gnomeregan");assert(check(c,"Party roles").status=="Unknown")
function GetNumGroupMembers() return 6 end
function IsInRaid() return false end
assert(check(c,"Party roles").status=="Alert")
function GetNumGroupMembers() return 2 end
assert(check(c,"Group size").note:find("3 open"))
check(c,"Party roles").action();assert(target[1]==45 and target[2]==3)
local destination
ns.DungeonMap={open=function(who,d) destination={who,d} end}
function InCombatLockdown() return true end
check(c,"Entrance").action("LeftButton");assert(not c.fabPoint)
InCombatLockdown=nil
check(c,"Entrance").action("LeftButton");assert(c.fabPoint.map==1426)
check(c,"Entrance").action("RightButton");assert(destination[2].name=="Gnomeregan")
function GetNumGroupMembers() error("alt must not query the live party") end
check(alt,"Entrance").action("LeftButton")
assert(destination[1]==alt and not alt.fabPoint and check(alt,"Group roster").value=="Offline")
assert(not D.summary(alt).logged and D.summary(alt).gains==0 and D.summary(alt).rewardGains==0)
assert(check(alt,"Saved instance").status=="Unknown")
assert(check(alt,"Bag space").status=="Unknown")
print("PASS - dungeon board across all 37 wings, access, quests, gains, kits, lockouts, groups, filters and alt isolation")
""")

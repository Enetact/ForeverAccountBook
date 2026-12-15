"""Upgrade details using production Lua 5.1 modules and synthetic character snapshots."""
from pathlib import Path
from lupa.lua51 import LuaRuntime

src=Path(__file__).resolve().parents[1]/"ForeverAccountBook"
lua=LuaRuntime(unpack_returned_tuples=True)
lua.execute(r"""
C_Item={}

ns={key="self"};date=os.date
function time() return 1797183546 end
function ns.ItemMenu(c,v) menu=v end
function ns.CurrentLanguage() return "enUS" end
function ns.Navigate(t,m) target={t,m} end
function ns.Changed() refresh=true end
function CreateFrame() return {SetScript=function()end, RegisterEvent=function()end} end
""")
for name in ("LootData","BisData","Rewards","Access","Goals","Gear","Catalog","Enchants","Sources","Upgrades",
             "Planner","Journey","Insights","QuestData","Navigation","Guide","GuidePages","QuestPaths","GearCompare","GearReasons"):
    lua.execute((src/(name+".lua")).read_text(encoding="utf8"),"ForeverAccountBook",lua.globals().ns)
lua.execute(r"""
local R,Q,P=ns.GearReasons,ns.Guide,ns.Planner
local c={name="Player",class="PRIEST",faction="Alliance",raceToken="Human",level=30,bookProfile="Shadow|Pre-raid",
    zone="Elwynn Forest",gear={},bags={},bank={},completed={},active={}}
local alt={name="Alt",class="MAGE",raceToken="Troll",faction="Horde",level=60}
ForeverAccountBookDB={characters={self=c,alt=alt},ui={}}
local function item(id,slot,loc,cl,sub,stats,level)
    local i=991000+id
    return {id=i,name="Test "..id,slot=slot,invType="INVTYPE_"..loc,classID=cl,subClassID=sub,
        stats=stats,level=level or 20,link="item:"..i..":0",count=1}
end
local function find(list,key,field)
    for _,x in ipairs(list) do if x[field or "id"]==key then return x end end
end
local function stat(c,key)
    return assert(find(R.rows(c,2),key,"key"),"missing "..key)
end
local function near(x,y)
    assert(x and y and math.abs(x-y)<1e-8,tostring(x).." differs from "..tostring(y))
end
local function pick(c,id)
    local r=assert(find(R.rows(c,1),991000+id),"item "..id.." missing")
    r.action("LeftButton")
    assert(target[1]==113 and target[2]==2)
    return R.summary(c)
end
c.bookProfile="Holy|Pre-raid";c.talents={tree=3,points={0,0,21},group=1}
c.gear={item(1,1,"HEAD",4,1,{int=10,sta=4,spi=5}),item(2,11,"FINGER",4,0,{int=9}),
        item(3,12,"FINGER",4,0,{int=2})}
c.bags={item(4,1,"HEAD",4,1,{int=15,sta=2,shadow=6,heal=2,spellHit=2,meleeHit=4}),
        item(5,2,"FINGER",4,0,{int=7}),item(6,3,"HEAD",4,1,{sp=44},42)}
local rogue={class="ROGUE",level=45,gear={item(10,16,"WEAPON",2,7,{dps=10,agi=3}),item(11,17,"WEAPON",2,7,{dps=12,agi=2})},
    bags={item(12,1,"WEAPON",2,7,{dps=15,agi=1})}}
local warrior={class="WARRIOR",level=45,gear={item(21,16,"WEAPON",2,7,{dps=10,agi=3}),item(22,17,"WEAPON",2,7,{dps=12,agi=2})},
    bags={item(23,1,"2HWEAPON",2,8,{dps=19,agi=1}),item(24,2,"2HWEAPON",2,8,{agi=12})}}

-- The selected position, roll and source must match the production comparison.
local function reconcile(c,r)
    local sum=0
    local peak=math.huge
    for _,line in ipairs(R.rows(c,2)) do
        assert(line.key and line.name and line.kind and line.value and line.extra and line.action)
        if r.available then
            near(line.points,line.after-line.before)
            near(line.ratio,line.points/r.max)
            assert(math.abs(line.ratio)<=1 and math.abs(line.ratio)<=peak)
            peak=math.abs(line.ratio)
            sum=sum+line.points
        else assert(line.points==nil and line.ratio==0) end
    end
    if r.available then
        near(sum,r.new-r.old);near(sum,r.sum)
        near(r.gain,math.abs(sum)<.005 and 0 or sum)
    else assert(not r.sum and not r.gain and r.warning) end
end
assert(#R.rows(nil,1)==0 and not R.summary(nil))
R.source(c,"Owned")
local candidates=R.rows(c,1)
assert(#candidates==2 and not find(candidates,991006))
assert(not ns.UpgradeRows(c,5,nil,"Owned")[1].explanation)
candidates[1].action("RightButton");assert(menu.id==991004)
local s=pick(c,4)
assert(s.automatic and s.profile=="Shadow" and s.item.slot==1 and s.mode=="Active")
near(s.gain,8.95);near(stat(c,"shadow").weight,.95);near(stat(c,"hit").new,2)
near(stat(c,"int").points,3);near(stat(c,"spi").points,-1.25)
near(stat(c,"heal").weight,0);reconcile(c,s)
R.toggle(c);s=R.summary(c)
assert(s.saved and s.profile=="Holy" and s.item.id==991004 and s.mode=="Saved plan")
assert(c.bookProfile=="Holy|Pre-raid" and c.talents.tree==3 and not c.follow)
near(s.gain,2.72);near(stat(c,"heal").weight,.76);reconcile(c,s)
R.toggle(c)
c.bookWeights={int=0,spi=1}
near(stat(c,"int").points,0);assert(stat(c,"int").kind=="Custom")
c.bookWeights.int=2;near(stat(c,"int").points,10)
c.bookWeights=nil
c.talents={tree=2,points={0,21,0}};near(R.summary(c).gain,2.72)
c.talents={tree=3,points={0,0,21}};near(R.summary(c).gain,8.95)
for _,style in ipairs(ns.Insights.styles) do
    c.bookStyle=style
    local actual=find(ns.UpgradeRows(c,5,1,"Owned"),991004)
    near(R.summary(c).gain,actual.gain)
    reconcile(c,R.summary(c))
end
c.bookStyle=nil
-- Replace a weaker second ring by default and explain a forced stronger ring.
R.open(c,c.bags[2]);s=R.summary(c);assert(s.item.slot==12);near(s.gain,3)
local other=assert(find(R.rows(c,3),11,"slot"))
near(other.gain,-1.2);other.action()
assert(R.summary(c).slot==11 and R.summary(c).verdict=="Downgrade")
near(R.summary(c).gain,-1.2)
C_Item.GetItemUniquenessByID=function(id)
    if id==991002 or id==991005 then return nil,nil,1,91 end
end
ns.Insights.invalidate()
assert(not find(R.rows(c,3),12,"slot"))
R.slot(c,12);assert(not find(R.rows(c,1),991005))
C_Item.GetItemUniquenessByID=nil
-- A disappearing item must never resolve to another candidate or suffix.
R.open(c,{raw=candidates[1].raw});assert(R.summary(c).item.id==991004)
c.bags={item(4,1,"HEAD",4,1,{int=18})};c.bags[1].link="item:991004:123"
assert(not R.summary(c).item and R.summary(c).warning and #R.rows(c,2)==0)
-- Off-hand DPS is weighted once at half the main hand rate.
R.source(rogue,"Owned");R.slot(rogue,17)
s=pick(rogue,12);near(s.gain,2);near(stat(rogue,"dps").weight,1)
near(stat(rogue,"dps").points,3);reconcile(rogue,s)
-- Two hands have distinct multipliers, so (19-10-12)*2 is incorrect.
R.source(warrior,"Owned");R.slot(warrior,16)
s=pick(warrior,23)
local dmg=stat(warrior,"dps")
near(dmg.old,22);near(dmg.before,32);near(dmg.after,38);near(dmg.points,6)
assert(dmg.extra:find("Old off hand") and s.replaces:find("Test 22"))
near(s.gain,2.8);reconcile(warrior,s)
s=pick(warrior,24);assert(s.verdict=="Compare" and s.warning:find("DPS"));reconcile(warrior,s)
warrior.gear={item(25,16,"2HWEAPON",2,8,{dps=10})}
warrior.bags={item(26,1,"WEAPON",2,7,{dps=16})}
s=pick(warrior,26)
assert(not s.gain and s.warning:find("pair"));reconcile(warrior,s)
-- Unknown gear, roll-dependent stats and the exact production tie threshold.
c.gear={item(1,1,"HEAD",4,1,{int=10})}
c.bags={item(99,2,"HEAD",4,1,{int=10.003}),item(89,3,"HEAD",4,1,{sp=33})}
c.bags[2].random=true
R.source(c,"Owned");R.slot(c,1)
s=pick(c,99);near(s.gain,0);near(s.sum,.0018)
assert(s.warning:find("0.005"));reconcile(c,s)
s=pick(c,89);assert(s.warning and not s.available);reconcile(c,s)
assert(R.summary(alt).warning and not R.summary(alt).saved)
assert(not R.summary({}).item)
-- Source links open the correct quest and dungeon. Current vs projected rows.
R.open(c,{id=281312,questID=98297})
s=R.summary(c);assert(s.item.questID==98297 and not s.ahead)
local path=assert(find(R.rows(c,3),"Quest path","kind"))
path.action();assert(target[1]==105 and c.pathQuest==98297)
ns.DungeonPrep={open=function(who,d) planned={who,d} end}
R.open(c,{id=273043})
find(R.rows(c,3),"Dungeon board","kind").action()
assert(planned[1]==c and planned[2].name=="City of Dalaran")
assert(stat(c,"dps").weight==.5)
R.source(c,"Quest");R.slot(c,16)
assert(not find(R.rows(c,1),15854));R.future(c)
find(R.rows(c,1),15854).action("LeftButton")
s=R.summary(c)
assert(s.ahead and s.verdict=="Future" and s.item.level==57 and s.warning)
reconcile(c,s)
R.future(c);assert(not R.summary(c).ahead and not find(R.rows(c,1),15854))
assert(#R.rows(c,4)>=8 and not alt.pathQuest)
-- A catalog stat gain cannot establish that an unverified quest is available.
local priest={class="PRIEST",faction="Horde",level=31,talents={tree=1,points={22,0,0}},
    bookProfile="Shadow|Phase 1",gear={item(7,5,"CHEST",4,1,{int=1})},active={}}
R.open(priest,{id=19129,slot=5,source="Quest",questID=7702})
local robe=R.summary(priest)
assert(robe.profile=="Discipline" and robe.item.id==19129 and robe.gain>0)
assert(robe.verdict=="Potential" and robe.warning:find("Quest level unknown"))
priest.active={{id=7702}}
local logged=R.summary(priest)
assert(logged.verdict=="Upgrade" and logged.gain==robe.gain and not logged.warning)
-- Exercise every saved role and phase with identical linear inputs. Include
-- zero-weight and negative contributions. No trace on ordinary rows.
local profiles=0
for class,entries in pairs(ns.BisData) do
    for _,p in ipairs(entries) do
        local who={level=60,class=class,bookProfile=p.name.."|"..p.phase,gear={item(80,1,"HEAD",4,1,{sta=4,int=2,agi=7})},
            bags={item(81,2,"HEAD",4,1,{int=7,str=1,heal=4,agi=3,sta=6,crit=1,armor=15})}}
        R.source(who,"Owned");R.slot(who,1)
        local raw=assert(ns.UpgradeRows(who,5,1,"Owned")[1])
        local m=R.summary(who)
        assert(not raw.explanation and m.profile==p.name)
        near(m.gain,raw.gain);near(m.old,raw.oldScore);near(m.new,raw.score)
        reconcile(who,m);profiles=profiles+1
    end
end
assert(profiles==72)
print("PASS - gear explanations, 72 profiles, 8 styles, forced slots, uniqueness, hand weights, forecasts and source paths")
""")

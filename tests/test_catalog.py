"""Run offline against Lua 5.1, including the real class plans and enchant reader."""
from collections import Counter
from pathlib import Path
import re

from lupa.lua51 import LuaRuntime

src = Path(__file__).resolve().parents[1] / "ForeverAccountBook"
lua = LuaRuntime(unpack_returned_tuples=True)
ns = lua.table()
for filename in ("BisData.lua", "Gear.lua", "Catalog.lua", "Enchants.lua"):
    lua.execute((src / filename).read_text(encoding="utf8"), "ForeverAccountBook", ns)
lua.globals().ns = ns

packed = (src / "Catalog.lua").read_text(encoding="utf8").splitlines()
records = [s.split("|") for s in packed if re.match(r"^\d+\|", s)]
assert all(len(row) == 23 and row[5] and row[12] for row in records)
assert {int(r[1]) for r in records} == set(range(1, 61))
counts = Counter(r[4] for r in records)
assert counts == dict(World=3406, Quest=2312, Dungeon=1297, Craft=1262, PvP=814,
                      Vendor=486, Reputation=405, Raid=244), counts
ids = {int(r[0]) for r in records}
assert len(ids) == 9931
for item_id in ids:
    item = ns.CatalogByID(item_id)
    assert item.id == item_id and item.name and item.where and 1 <= item.level <= 60
    assert item.classID in (2, 4) and item.invType.startswith("INVTYPE_")
    assert 0 <= item.requiredLevel <= item.level and item.ilvl >= 1, item_id

lua.execute(r"""
assert(ns.ClientBuild():find("Target interface 16001"))
GetBuildInfo=function() return "1.60.1","71427","Dec 14 2026",16001 end
assert(ns.ClientBuild()=="WoW 1.60.1.71427   •   Interface 16001")
GetBuildInfo=function() return "1.60.2",72000,"",16002 end
assert(ns.ClientBuild():find("16002   •   Targets 16001"))
GetBuildInfo=function() error("Game metadata unavailable") end
assert(ns.ClientBuild():find("Target interface 16001"))
GetBuildInfo=nil
local get,find=ns.CatalogByID,ns.CatalogItems
local function has(t,id)
    for _,v in ipairs(t) do if v.id==id then return v end end
end
assert(not get(nil) and not get(99999999))
assert(get(14136).stats.shadow==40 and get(14136).stats.frost==40 and get(14136).profession=="Tailoring")
assert(get(14152).requiresProfession=="Tailoring" and get(14152).class=="MAGE")
assert(get(15411).questID==5944 and get(15411).level==52 and get(15411).requiredLevel==0)
assert(get(19309).stats.shadow==31 and get(19309).source=="Reputation" and not get(19309).side)
assert(get(274749).source=="Reputation" and get(274749).extra:find("Honored"))
assert(get(272406).cost==75 and not get(272406).price)
assert(get(851).price==2023 and not get(851).cost)
assert(not get(226775).side)
-- Forever 71427. Test changed base stats, removed bonuses, unique and class gates.
local plate=get(278296)
assert(plate.ilvl==70 and plate.stats.armor==792 and plate.stats.int==32)
assert(plate.stats.sd==17 and plate.stats.heal==51 and not plate.stats.sp)
assert(get(278317).stats.heal==37 and get(278317).stats.sd==12)
assert(get(17067).stats.sp==21 and get(280206).stats.dps==67.1)
assert(get(278657).stats.haste==10 and not get(278657).stats.mp5)
assert(get(278297).stats.expertise==11 and not get(278297).stats.hitPct)
assert(get(278450).stats.sd==12 and get(278450).stats.heal==35)
assert(get(278475).stats.spi==-5 and get(278312).stats.int==23)
assert(get(22268).unique and get(273902).stats.agi==22 and get(273933).stats.hitPct==0.9)
assert(get(280918).class=="PRIEST" and get(280924).class=="PRIEST")
assert(not has(find({class="ROGUE",level=60},60,1,"Quest"),280924))
assert(get(9824).random and get(278206).source=="Raid" and get(273043).source=="Dungeon")
local priest={class="PRIEST",level=60,faction="Horde"}
assert(not has(find(priest,51,5,"Craft"),14136))
assert(has(find(priest,52,5,"Craft"),14136))
assert(not has(find(priest,60,5,"Craft"),14152))
assert(not has(find(priest,60,16,"PvP"),18873))
assert(has(find({class="PRIEST",faction="Alliance"},60,16,"PvP"),18873))
assert(has(find(priest,60,2,"Quest"),15411))
priest.completed={5944}
assert(not has(find(priest,60,2,"Quest"),15411))
assert(not has(find(priest,60,18),273043))
assert(has(find({class="DRUID",faction="Horde"},20,6),16608).questID==31)
assert(has(find({class="DRUID",faction="Alliance"},20,6),16608).questID==5061)
assert(not has(find(priest,60,6),16608))
for _,v in ipairs(find(priest,60,12,"All",52)) do
    assert(v.slot==11 and v.level>=52 and v.level<=60 and v.source~="Dungeon")
end
for _,v in ipairs(find({class="WARRIOR"},39,5)) do assert(v.subClassID~=4) end
for _,v in ipairs(find(priest,60,5)) do assert(v.subClassID==1) end

local function sample(slot,loc,sub,ilvl)
    return {id=987654,slot=slot,invType=loc,subClassID=sub,ilvl=ilvl,name="Sample"}
end
local chest=sample(5,"INVTYPE_ROBE",1,14)
priest.gear={chest}
priest.bookProfile="Shadow|Pre-raid"
priest.level=30
local pinned
ns.Planner={pin=function(c,item) assert(c==priest);pinned=item.id end}
local rows=ns.EnchantRows(priest,5)
assert(has(rows,252436) and not has(rows,252452))
chest.ilvl=15
rows=ns.EnchantRows(priest,5)
local kit=has(rows,252452)
assert(kit and kit.kind=="Check link" and kit.extra:find("item level 15"))
assert(not pinned);kit.action();assert(pinned==252452)
chest.link="item:987654:8485:0:0"
kit=has(ns.EnchantRows(priest),252452)
assert(kit and kit.kind=="Applied" and not kit.action)
chest.ilvl=nil
assert(not has(ns.EnchantRows(priest),252452))
assert(#ns.EnchantRows(priest,11)==0)
priest.level=60
priest.gear={{slot=16,id=18873},sample(18,"INVTYPE_RANGEDRIGHT",19,51)}
assert(ns.EnchantRows(priest,16)[1].enchantID==8211)
assert(#ns.EnchantRows(priest,18)==0)
priest.bookProfile="Holy|Pre-raid"
assert(ns.EnchantRows(priest,16)[1].enchantID==8212)
local bow={level=40,class="HUNTER",gear={sample(18,"INVTYPE_RANGED",2,42)}}
assert(has(ns.EnchantRows(bow),10548))
bow.gear[1].subClassID=18
assert(#ns.EnchantRows(bow)==0)
bow.level=60
assert(has(ns.EnchantRows(bow),279272))
bow.gear[1].subClassID=nil
C_Item={GetItemInfoInstant=function()return 987654,"","", "INVTYPE_RANGED",1,2,3 end}
assert(has(ns.EnchantRows(bow),279272))
C_Item=nil
local total=0
for class,plans in pairs(ns.BisData) do
    for _,profile in ipairs(plans) do
        total=total+1
        local c={class=class,bookProfile=profile.name.."|"..profile.phase,gear={}}
        for _,slot in ipairs(ns.Gear.slots) do c.gear[#c.gear+1]=sample(slot,"INVTYPE_WEAPON",1,60) end
        for _,level in ipairs({1,12,22,35,47,55,60}) do
            c.level=level
            local list,summary=ns.EnchantRows(c)
            assert(#list>=3 and summary:find(profile.name,1,true))
            for _,row in ipairs(list) do
                assert(row.note and row.name and row.extra and row.value and row.kind and row.enchantID)
                assert(row.slot~=6 and row.slot~=11 and row.slot~=13 and row.slot~=18)
            end
        end
    end
end
assert(total>=54)
""")
# Use the real source merge and scoring pipeline with a passive event frame.
lua.execute("""
function CreateFrame() return {RegisterEvent=function() end,SetScript=function() end} end
ns.key="fixture"
ForeverAccountBookDB={characters={}}
""")
for filename in ("LootData.lua", "Rewards.lua", "Goals.lua", "Sources.lua", "Upgrades.lua"):
    lua.execute((src / filename).read_text(encoding="utf8"), "ForeverAccountBook", ns)
lua.execute("""
local c={level=60,class="PRIEST",faction="Horde",bookProfile="Shadow|Pre-raid",gear={},bags={},bank={}}
ForeverAccountBookDB.characters.fixture=c
for _,route in ipairs({"Quest","Craft","World","Vendor","Reputation","PvP","Raid","Dungeon"}) do
    local rows=ns.UpgradeRows(c,5,nil,route)
    assert(#rows>0,route)
    for _,row in ipairs(rows) do assert(row.source==route,route) end
end
c.level=29
local rows=ns.UpgradeRows(c,5,nil,"All")
assert(#rows>0)
for _,row in ipairs(rows) do assert(row.source~="Raid") end
""")
print(f"Catalog OK, {len(records)} associations across {len(ids)} items. All class profiles exercised.")


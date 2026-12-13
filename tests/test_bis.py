"""Check class coverage, slot integrity, phases, vendor costs and paired weapons."""
from pathlib import Path
from lupa.lua51 import LuaRuntime

runtime = LuaRuntime(unpack_returned_tuples=True)
base = Path(__file__).resolve().parent.parent / "ForeverAccountBook"
ns = runtime.table()
runtime.execute((base / "BisData.lua").read_text(encoding="utf8"), base.name, ns)
runtime.globals().catalog = ns.BisData
runtime.execute("""
local expected = {
    DRUID={"Balance","Feral DPS","Feral Tank","Restoration"},
    HUNTER={"Beast Mastery","Marksmanship","Survival","Survival Melee","Survival Weave"},
    MAGE={"Arcane","Fire","Frost","Arcane Fire","Frostfire"},
    PALADIN={"Holy","Protection","Retribution","Holy Shock"},
    PRIEST={"Discipline","Holy","Shadow"},
    ROGUE={"Assassination","Combat","Subtlety","Combat Daggers"},
    SHAMAN={"Elemental","Enhancement","Restoration"},
    WARLOCK={"Affliction","Demonology","Destruction","Demonology Shadow","SM / Ruin"},
    WARRIOR={"Arms","Fury","Protection"}
}
local roles={Tank=true, Healer=true, Melee=true, Ranged=true, Caster=true}
local profiles, targets, alternates, known = 0, 0, 0, {}
local function check(x,p)
    assert(type(x.id)=="number" and x.id>0 and x.id==math.floor(x.id))
    assert(type(x.name)=="string" and #x.name>0 and type(x.source)=="string" and #x.source>0)
    assert(not known[x.id] or known[x.id]==x.name)
    known[x.id]=x.name
    if x.cost then assert(x.cost>0 and x.source:find(x.cost.." Reals",1,true)) end
    if p.phase=="Pre-raid" then
        assert(not x.source:match("Tier 1 ") and not x.source:match("Hyjal Summit")
            and not x.source:match("Barrow Deeps") and not x.source:match("Onyxia"),x.name)
    end
end
for cls,names in pairs(expected) do
    local list=assert(catalog[cls])
    assert(#list==#names*2)
    local visited={}
    for i,p in ipairs(list) do
        assert(p.phase==(i<=#names and "Pre-raid" or "Phase 1"))
        assert(roles[p.role] and p.source=="Curated")
        local key=p.phase..p.name
        assert(not visited[key])
        visited[key]=true
        profiles=profiles+1
        local ids,spent={},0
        local items=p.items
        assert(not items[4] and not items[19])
        for slot=1,18 do
            if slot==4 or (slot==17 and items[16].twoHand) then
                assert(not items[slot])
            else
                local x=assert(items[slot],key.." missing "..slot)
                check(x,p)
                assert(not x.twoHand or slot==16)
                assert(not ids[x.id],key.." duplicate equipment")
                ids[x.id]=true
                spent=spent+(x.cost or 0)
                targets=targets+1
                if x.enchant then assert(#x.enchant>0) end
            end
        end
        for slot,x in pairs(items) do
            local seen={}
            for _,a in ipairs(x.alternates) do
                check(a,p)
                assert(not ids[a.id] and not seen[a.id] and a.twoHand==x.twoHand)
                seen[a.id]=true
                alternates=alternates+1
            end
        end
        if key=="Pre-raidShadow" then
            assert(spent==275 and items[9].alternates[1].id==18497)
            assert(items[16].id==18372 and items[17].id==19309)
        end
    end
    for _,name in ipairs(names) do
        assert(visited["Pre-raid"..name] and visited["Phase 1"..name],name)
    end
end
assert(profiles==72 and targets>=1152 and alternates>=1500)
print("PASS - "..profiles.." profiles, "..targets.." slots and "..alternates.." alternatives validated")
""")


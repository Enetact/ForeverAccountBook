"""Read active Forever trait nodes through real collector events in Lua 5.1."""
from pathlib import Path
from lupa.lua51 import LuaRuntime

src = Path(__file__).resolve().parent.parent / "ForeverAccountBook"
lua = LuaRuntime(unpack_returned_tuples=True)
lua.execute(r"""
ns={}
local frame={registered={}}
function CreateFrame()
    function frame:RegisterEvent(k) self.registered[k]=true end
    function frame:SetScript(k,f) if k=="OnEvent" then self.receive=f end end
    return frame
end
local waiting={}
C_Timer={After=function(_,fn) waiting[#waiting+1]=fn end}
function emit(k,...)
    assert(frame.registered[k],"missing event "..k)
    frame:receive(k,...)
    local work=waiting
    waiting={}
    for _,fn in ipairs(work) do fn() end
    if ns.issues[1] then error(ns.issues[1].section.." / "..ns.issues[1].message) end
end
now=1797183546
level=30
group=1
function GetServerTime() return now end
function UnitGUID() return "Player-91-Demo" end
function UnitNameUnmodified() return "Forest","Dew" end
function UnitClass() return "Priest","PRIEST" end
function UnitFactionGroup() return "Horde" end
function GetRealmName() return "Normal" end
function UnitLevel() return level end
function InCombatLockdown() return false end
function issecretvalue() return false end

-- The real client has changing config IDs and one multi-pane tree.  Neither
-- the group IDs, the order the API returns them in, nor node IDs define tabs.
-- Keep old Classic globals and the retail class config fallback absent.
local configs={[1]=405,[2]=966}
local idByGroup={907,112,510}
local titles={"Discipline","Holy","Shadow Magic"}
totals={[1]={7,4,10}, [2]={1,18,2}}
local entryIDs={1081,1073,1048,1092,1065,1015,1004,1033,1022,1070,1040,1011,1058,1076,1009}
local treeID=779
C_SpecializationInfo={
    GetActiveSpecGroup=function() return group end,
    GetCombatConfigIDForSpecGroup=function(g) return configs[g] end,
}
C_Traits={
    ConfigHasStagedChanges=function(cfg) return cfg==405 end,
    GetConfigInfo=function(cfg)
        if cfg==configs[group] then return {ID=cfg,treeIDs={treeID}} end
    end,
    GetGroupDisplayInfoByTreeID=function(id)
        if id~=treeID then return end
        local entries={}
        for _,i in ipairs({3,1,2}) do
            entries[#entries+1]={treeID=id,groupID=idByGroup[i],skillLineID=40+i,
                orderIndex=i-1,displayName=titles[i]}
        end
        return entries
    end,
    GetTreeNodes=function(id)
        if id==treeID then return entryIDs end
    end,
    GetNodeInfo=function(cfg,id)
        if cfg~=configs[group] then return end
        for index,n in ipairs(entryIDs) do
            if n==id then
                local tree=(index-1)%3+1
                local offset=math.floor((index-1)/3)
                local function ranks(total) return math.max(0,math.min(5,total-5*offset)) end
                local active=ranks(totals[group][tree])
                -- In group 1, an unapplied change would make Holy lead.
                local staged=group==1 and ranks(({0,21,0})[tree]) or active
                -- Force metadata matching even if a node has a malformed X position.
                return {ID=id,groupIDs={4010,idByGroup[tree]},posX=index==3 and 1020 or ({1020,5020,9080})[tree],
                    posY=2120+offset*600,maxRanks=5,isVisible=true,
                    activeRank=active,currentRank=staged,ranksPurchased=staged}
            end
        end
    end,
}
""")
for module in ("BisData","Gear","Collector"):
    lua.execute((src/(module+".lua")).read_text(encoding="utf8"),"ForeverAccountBook",lua.globals().ns)
lua.execute(r"""
assert(type(ns.ScanTalents)=="function" and type(ns.Gear.upgradeProfile)=="function")
emit("ADDON_LOADED","ForeverAccountBook")
local key=UnitGUID()
local c={class="PRIEST",level=29,bookProfile="Discipline|Pre-raid"}
ForeverAccountBookDB.characters[key]=c
local other={class="PRIEST",bookProfile="Holy|Pre-raid"}
ForeverAccountBookDB.characters.alt=other
local function check(tree,profile)
    local t=assert(c.talents,"no talent snapshot")
    assert(t.group==group,"wrong active group")
    assert((not not t.staged)==(group==1),"staged edits attributed to the wrong config")
    for i=1,3 do
        assert(t.points[i]==totals[group][i],"tree "..i.." received "..tostring(t.points[i]).." points")
    end
    assert(t.tree==tree,"expected dominant tree "..tostring(tree)..", got "..tostring(t.tree))
    if profile then
        local p=assert(ns.Gear.upgradeProfile(c),"missing profile")
        assert(p.name==profile,"expected "..profile..", got "..tostring(p.name))
    else
        -- Fallback for ties can use a profile or return no recommendation.
        local p=ns.Gear.upgradeProfile(c)
        assert(p==nil or type(p.name)=="string")
    end
    assert(c.bookProfile=="Discipline|Pre-raid","automatic recommendation changed a manual plan")
    assert(other.bookProfile=="Holy|Pre-raid" and not other.talents,"leaked talent updates to an alt")
end

emit("PLAYER_LOGIN")
check(3,"Shadow")
assert(ns.Gear.plan(c).name=="Discipline")
now,level=now+7,31
totals[1]={7,4,11}
emit("PLAYER_LEVEL_UP",31)
assert(c.level==31)
check(3,"Shadow")
now,group=now+5,2
totals[2]={1,19,2}
emit("ACTIVE_TALENT_GROUP_CHANGED",2,1)
check(2,"Holy")
now=now+3
totals[2]={10,10,2}
emit("TRAIT_CONFIG_UPDATED",966)
check(nil,nil)
now=now+3
totals[2]={0,0,0}
emit("PLAYER_TALENT_UPDATE")
check(nil,nil)
now,group=now+3,1
emit("ACTIVE_TALENT_GROUP_CHANGED",1,2)
check(3,"Shadow")
-- Missing APIs are distinct from a successful, all-zero respec.
local fresh={class="PRIEST",bookProfile="Holy|Pre-raid",level=23}
C_Traits,C_SpecializationInfo=nil,nil
ns.ScanTalents(fresh,now+1)
assert(not fresh.talents or not fresh.talents.tree)
local p=ns.Gear.upgradeProfile(fresh)
assert(p==nil or p.name=="Holy")
assert(fresh.bookProfile=="Holy|Pre-raid")
""")
print("PASS - Forever active traits, shuffled groups, staging, level/group events, tie, reset, saved plans")


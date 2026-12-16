-- Saved sets and goal comparisons. This module never equips or destroys anything.
local _,ns=...
-- A bounded per-session diagnostic log. Do not hook Blizzard's global handler.
ns.build="3.6.0-beta.1"
ns.issues={}
function ns.Trap(section,fn,...)
    local ok,value=pcall(fn,...)
    if ok then return true,value end
    local issues=ns.issues
    local text="Protected or unavailable value"
    if not (issecretvalue and issecretvalue(value)) and type(value)=="string" then
        text=value:gsub("|",""):gsub("%c"," "):sub(1,220)
    end
    for _,r in ipairs(issues) do
        if r.section==section and r.message==text then r.n=r.n+1;return false,text end
    end
    if #issues>=18 then table.remove(issues,1) end
    issues[#issues+1]={section=section,message=text,n=1}
    return false,text
end
function ns.Guard(section,fn)
    return function(...)
        local ok,result=ns.Trap(section,fn,...)
        if not ok then error(result,0) end
        return result
    end
end
-- Report the installed client separately from the interface this package targets.
function ns.ClientBuild()
    local version,build,_,interface=ns.Gear.read(GetBuildInfo)
    if type(version)~="string" or not tonumber(build) or not tonumber(interface) then
        return "WoW Forever   •   Target interface 16001"
    end
    local label="WoW "..version.."."..build.."   •   Interface "..interface
    if tonumber(interface)~=16001 then label=label.."   •   Targets 16001" end
    return label
end
function ns.Health(c)
    local rows={}
    local function line(name,note,kind,value)
        rows[#rows+1]={name=name,note=note,kind=kind,value=value}
    end
    local d=ns.check
    local total=0
    for _,r in ipairs(ns.issues) do total=total+r.n end
    line("Forever AccountBook  "..ns.build,ns.ClientBuild(),"Caught errors",total)
    if d then
        line("Interface checks",d.note or "Rendered pages and filters without triggering row actions.","Page views",d.passed.." / "..d.total)
    end
    for i=#ns.issues,1,-1 do
        local v=ns.issues[i];line(v.section,v.message,"Lua error",v.n.." times")
    end
    local function scan(title,t,items)
        line(title,t and date("%d %b %H:%M",t) or "Waiting for game data","Records",items and #items or "Unscanned")
    end
    line("Talent scan",ns.Gear.talentDetails(c),"Saved at",c.talents and date("%H:%M:%S",c.talents.at) or "Unavailable")
    scan("Equipment",c.gearAt,c.gear)
    scan("Bags, including key items",c.bagAt,c.bags)
    scan("Personal bank",c.bankAt,c.bank)
    scan("Active quests",c.questAt,c.active)
    scan("Quest turn-ins",c.completedAt,c.completed)
    scan("Reputation",c.repAt,c.reps)
    scan("Professions",c.skillAt,c.skills)
    scan("Saved instances",c.lockoutAt,c.lockouts)
    line("Upgrade engine",ns.UpgradeRows and "Loaded" or "Restart the game to load the new files.","Module",ns.UpgradeRows and "Available" or "Missing")
    line("Quest guide","Reference entries, including quests outside this character’s level range.","Quests",ns.QuestIDs and #ns.QuestIDs or "Missing")
    line("3D model",ns.modelStatus or "Open Equipment while outside combat.","Client","PlayerModel")
    return rows,"This session only. Check the game error window for issues outside these tests."
end
-- This command remains available even if a later module fails to load.
if SlashCmdList then
    SLASH_FOREVERACCOUNTBOOKERRORS1="/faberrors"
    SlashCmdList.FOREVERACCOUNTBOOKERRORS=function()
        print("Forever AccountBook  "..ns.build.."   •   "..#ns.issues.." distinct issues this session")
        for _,r in ipairs(ns.issues) do print(r.section.." ("..r.n..")  "..r.message) end
    end
end
ns.Timing={}
function ns.StartTimer()
    if debugprofilestop then return debugprofilestop() end
    if GetTimePreciseSec then return GetTimePreciseSec()*1000 end
end
function ns.EndTimer(k,start)
    if not start then return end
    local n=math.max(0,ns.StartTimer()-start)
    local t=ns.Timing[k] or {n=0,max=0}
    t.n=t.n+1;t.last=n;t.max=math.max(n,t.max)
    ns.Timing[k]=t
end
local G={}
ns.Gear=G
G.slots={1,2,3,15,5,9,10,6,7,8,11,12,13,14,16,17,18}
G.labels={[1]="Head",[2]="Neck",[3]="Shoulders",[5]="Chest",[6]="Waist",[7]="Legs",[8]="Feet",[9]="Wrists",[10]="Hands",[11]="Ring 1",[12]="Ring 2",[13]="Trinket 1",[14]="Trinket 2",[15]="Back",[16]="Main hand",[17]="Off hand",[18]="Ranged / relic"}
local other={[11]=12,[12]=11,[13]=14,[14]=13}
function G.read(fn,...)
    if not fn then return end
    local ok,a,b,c,d,e=pcall(fn,...)
    if not ok then return end
    if issecretvalue then
        if issecretvalue(a) or issecretvalue(b) or issecretvalue(c) or issecretvalue(d) or issecretvalue(e) then return end
    end
    return a,b,c,d,e
end
local item=C_Item or {}
function G.icon(id)
    if not id then return 134400 end
    return G.read(item.GetItemIconByID or GetItemIcon,id) or 134400
end
function G.title(v)
    if not v then return "—" end
    local n=G.read(item.GetItemNameByID or GetItemInfo,v.id)
    return n or v.name or ("Item #"..v.id)
end
function G.enchant(v)
    if not v or not v.link then return nil end
    local e=v.link:match("item:%d+:(%d*):")
    if e=="" then return 0 end
    return tonumber(e or v.link:match("item:%d+:(%d+)"))
end
function G.formatGain(n)
    return string.format(n~=0 and math.abs(n)<0.1 and "%+.2f" or "%+.1f",n)
end

-- Forever can return both item-mod and school resistance keys for the same
-- bonus. Resolve the aliases once per item, before comparing two items.
local resistanceKeys,resistanceNames={},{}
for index,school in ipairs({"Holy","Fire","Nature","Frost","Shadow","Arcane"}) do
    local stat=school:upper().."_RESISTANCE"
    local mod="ITEM_MOD_"..stat
    local keys={mod.."_SHORT",mod,stat,"RESISTANCE"..index.."_NAME"}
    resistanceNames[stat]={name=school.." Resistance",schoolKey=keys[4]}
    for rank,key in ipairs(keys) do
        resistanceKeys[key]={stat=stat,rank=rank}
    end
end
local function statMap(v)
    if not v then return end
    local res=G.read(item.GetItemStats or GetItemStats,v.link or "item:"..v.id)
    if type(res)~="table" then return end
    local stats,priority={},{}
    for key,value in pairs(res) do
        if type(key)=="string" and type(value)=="number" then
            local alias=resistanceKeys[key]
            if not alias then
                stats[key]=value
            elseif not priority[alias.stat] or priority[alias.stat]>alias.rank then
                stats[alias.stat]=value
                priority[alias.stat]=alias.rank
            end
        end
    end
    return stats
end
local function statName(k)
    local res=resistanceNames[k]
    if res then
        return _G["ITEM_MOD_"..k.."_SHORT"] or _G[k] or _G[res.schoolKey] or res.name
    end
    return _G[k] or k:gsub("^ITEM_MOD_",""):gsub("_SHORT$",""):gsub("_"," ")
end
function G.delta(a,b,compact)
    if not b then return "No comparison selected" end
    if a and a.id==b.id then return "Same item" end
    local old,new=statMap(a),statMap(b)
    if not new or (a and not old) then return "Inspect item tooltips for stats" end
    local diff,lines={},{}
    for k,n in pairs(old or {}) do diff[k]=-n end
    for k,n in pairs(new) do diff[k]=(diff[k] or 0)+n end
    for k,n in pairs(diff) do
        if n~=0 then
            lines[#lines+1]=(n>0 and "+" or "")..n.." "..statName(k)
        end
    end
    table.sort(lines)
    if compact and #lines>0 then
        local text=lines[1]
        for i=2,#lines do
            if #text+#lines[i]>76 then return text.."   (+"..(#lines-i+1)..", hover slot)" end
            text=text.."    "..lines[i]
        end
        return text
    end
    return #lines>0 and table.concat(lines,"    ") or "No comparable stat changes"
end
local pool=setmetatable({},{__mode="k"})
function G.inventory(c)
    local a=pool[c]
    if a and a.bags==c.bags and a.bank==c.bank and a.gear==c.gear then return a end
    a={bags=c.bags,bank=c.bank,gear=c.gear,worn={},quantities={}}
    for _,key in ipairs({"gear","bags","bank"}) do
        for _,v in ipairs(c[key] or {}) do
            if key=="gear" then a.worn[v.slot]=v end
            local q=a.quantities[v.id] or {gear=0,bags=0,bank=0}
            q[key]=q[key]+(v.count or 1)
            a.quantities[v.id]=q
        end
    end
    pool[c]=a
    return a
end
function G.location(c,id)
    local q=G.inventory(c).quantities[id]
    if q then
        if q.gear>0 then return "Equipped" end
        if q.bags>0 then return "In bags" end
        if q.bank>0 then return "In bank" end
    end
    return c.bank and c.bags and c.gear and "Missing" or "Unseen"
end
-- Pane order in Forever. The names here are stable plan keys, independent of locale.
local panes={
    WARRIOR={"Arms","Fury","Protection"},
    PALADIN={"Holy","Protection","Retribution"},
    HUNTER={"Beast Mastery","Marksmanship","Survival"},
    ROGUE={"Assassination","Combat","Subtlety"},
    PRIEST={"Discipline","Holy","Shadow"},
    SHAMAN={"Elemental","Enhancement","Restoration"},
    MAGE={"Arcane","Fire","Frost"},
    WARLOCK={"Affliction","Demonology","Destruction"},
    DRUID={"Balance","Feral","Restoration"}
}
local function dominant(c)
    local p=panes[c.class]
    return p and c.talents and c.talents.points and p[c.talents.tree]
end
local function matching(c,list)
    local name=dominant(c)
    if not name then return end
    local phase=c.bookProfile and c.bookProfile:match("|(.+)$") or "Pre-raid"
    local first
    for i,v in ipairs(list) do
        if v.name==name or (name=="Feral" and v.name=="Feral DPS") then
            first=first or i
            if v.phase==phase then return i end
        end
    end
    return first
end
function G.profile(c)
    local list=(ns.BisData or {})[c.class] or {}
    if c.bookProfile then
        for i,v in ipairs(list) do
            if c.bookProfile==v.name.."|"..v.phase then return v,i,list end
        end
    end
    local index=matching(c,list) or 1
    return list[index],index,list
end
-- Planning can target a different role. Live comparisons follow the committed
-- talent split, retaining a compatible build variant and the selected phase.
function G.upgradeProfile(c)
    local manual,_,list=G.profile(c)
    local name=dominant(c)
    local index=matching(c,list)
    if not index then return manual,false end
    if manual and (manual.name==name or manual.name:find(name.." ",1,true)==1) then
        return manual,true
    end
    return list[index],true
end
function G.talentLabel(c,live)
    local t=c.talents
    local profile=G.upgradeProfile(c)
    local name=dominant(c)
    local status,split="Talents unavailable",""
    if t and t.points then
        split="  "..table.concat(t.points,"/")
        status=name or (math.max(t.points[1],t.points[2],t.points[3])==0 and "No points" or "Tied trees")
        status=(live and "Active  " or "Saved  ")..status
    end
    local group=t and t.group and "   •   Group "..t.group or ""
    local context=""
    if profile and not name then context="   •   Plan only  "..profile.name
    elseif profile and profile.name~=name then context="   •   "..profile.name.." plan" end
    return status..split..group..context..(t and t.staged and "   •   Unapplied edits" or "")
end
function G.talentDetails(c)
    local t,p=c.talents,panes[c.class]
    if not p or not t or not t.points then return "Waiting for committed talent data. Scan again outside combat." end
    local a={}
    for i,v in ipairs(p) do a[i]=v.."  "..t.points[i] end
    return table.concat(a,"    /    ")
end
function G.select(c,v)
    if v then c.bookProfile=v.name.."|"..v.phase end
    c.follow=false
    c.bookSet=nil
end
function G.plan(c)
    local set=c.bookSet and c.bookSets and c.bookSets[c.bookSet]
    if set then return set end
    local p
    if c.follow then p=G.upgradeProfile(c) else p=G.profile(c) end
    return p or {name="No profile",phase="Custom",items={}}
end
local function copyItem(v)
    return {id=v.id,name=v.name,source=v.source or "Saved gear",link=v.link,icon=v.icon,
        quality=v.quality,twoHand=v.twoHand,enchant=v.enchant,cost=v.cost}
end
function G.save(c,name,worn)
    name=(name or ""):gsub("|",""):gsub("[%c]",""):gsub("^%s+",""):gsub("%s+$","")
    if #name==0 or #name>36 then return nil,"Enter a set name of 1 to 36 bytes." end
    if worn and not c.gear then return nil,"Equipment is still loading." end
    c.bookSets=c.bookSets or {}
    local set={name=name,phase="Custom",items={},source=worn and "Saved gear" or "Custom plan"}
    if c.bookSets[name] then return nil,"This set name already exists." end
    local count=0
    for _ in pairs(c.bookSets) do count=count+1 end
    if count>=20 then return nil,"This character already has 20 saved sets." end
    local items=worn and G.inventory(c).worn or G.plan(c).items
    for _,slot in ipairs(G.slots) do
        local v=items[slot]
        if v then
            local row=copyItem(v)
            if v.alternates then
                row.alternates={}
                for i,a in ipairs(v.alternates) do row.alternates[i]=copyItem(a) end
            end
            set.items[slot]=row
        end
    end
    c.bookSets[name]=set
    c.bookSet=name;c.follow=false
    return true
end
function G.edit(c,s)
    local set=c.bookSet and c.bookSets and c.bookSets[c.bookSet]
    if not set then return nil,"Select a custom set first." end
    local i,id=s:match("^%s*(%d+)%s+(%d+)%s*$")
    if not i then i,id=s:match("^%s*(%d+)%s+.-|Hitem:(%d+)") end
    local slot=tonumber(i)
    id=tonumber(id)
    if not G.labels[slot] or not id or id>2147483647 then return nil,"Use slot number and item ID, for example 1 12345. Zero clears the slot." end
    if id==0 then set.items[slot]=nil;return true end
    local _,_,_,loc=G.read(item.GetItemInfoInstant or GetItemInfoInstant,id)
    local requirements={INVTYPE_HEAD=1,INVTYPE_NECK=2,INVTYPE_SHOULDER=3,INVTYPE_CHEST=5,INVTYPE_ROBE=5,INVTYPE_WAIST=6,INVTYPE_LEGS=7,INVTYPE_FEET=8,INVTYPE_WRIST=9,INVTYPE_HAND=10,INVTYPE_FINGER=11,INVTYPE_TRINKET=13,INVTYPE_CLOAK=15,INVTYPE_WEAPONMAINHAND=16,INVTYPE_WEAPONOFFHAND=17,INVTYPE_HOLDABLE=17,INVTYPE_SHIELD=17,INVTYPE_2HWEAPON=16,INVTYPE_RANGED=18,INVTYPE_RANGEDRIGHT=18,INVTYPE_RELIC=18,INVTYPE_THROWN=18}
    local r=requirements[loc]
    if (r and slot~=r and other[slot]~=r) or (loc=="INVTYPE_WEAPON" and slot~=16 and slot~=17) or loc=="" or loc=="INVTYPE_NON_EQUIP_IGNORE" then return nil,"That item belongs in a different slot." end
    local prior=set.items[slot]
    if prior and prior.id==id then return true end
    local chosen
    for _,a in ipairs(prior and prior.alternates or {}) do
        if a.id==id then chosen=copyItem(a);break end
    end
    if slot==17 and set.items[16] then
        local _,_,_,main=G.read(item.GetItemInfoInstant or GetItemInfoInstant,set.items[16].id)
        if main=="INVTYPE_2HWEAPON" or set.items[16].twoHand then return nil,"Change the two-handed weapon first." end
    end
    chosen=chosen or {id=id,name=G.title({id=id}),source="Custom",twoHand=loc=="INVTYPE_2HWEAPON"}
    if chosen.twoHand then set.items[17]=nil end
    if prior then
        chosen.alternates={copyItem(prior)}
        for _,a in ipairs(prior.alternates or {}) do
            if a.id~=id and #chosen.alternates<6 then table.insert(chosen.alternates,copyItem(a)) end
        end
    end
    set.items[slot]=chosen
    return true
end
-- Match paired slots by item ID, with a physical copy reserved per target.
function G.compare(c,plan)
    local inv=G.inventory(c)
    local m={total=0,equipped=0,owned=0,slots={},targets={},used={}}
    for _,slot in ipairs(G.slots) do
        local v=plan.items[slot]
        local r={slot=slot,worn=inv.worn[slot],target=v}
        m.slots[slot]=r
        if v then
            m.total=m.total+1
            m.targets[v.id]=true
            for _,a in ipairs(v.alternates or {}) do if not m.targets[a.id] then m.targets[a.id]="alt" end end
            if r.worn and r.worn.id==v.id then m.used[slot]=true;r.state="Equipped" end
        end
    end
    local stored={}
    for _,slot in ipairs(G.slots) do
        local r=m.slots[slot]
        local v=r.target
        if v then
            local pair=other[slot]
            if not r.state and pair and not m.used[pair] and inv.worn[pair] and inv.worn[pair].id==v.id then
                r.state="Equipped";m.used[pair]=true
            end
            if r.state then m.equipped=m.equipped+1
            else
                local q=inv.quantities[v.id]
                local used=stored[v.id] or 0
                if q and used<q.bags then r.state="In bags"
                elseif q and used<q.bags+q.bank then r.state="In bank" end
                if r.state then stored[v.id]=used+1 end
            end
            if r.state then m.owned=m.owned+1;r.owned=true
            else r.state=c.gear and c.bank and c.bags and "Missing" or "Unseen" end
        end
    end
    return m
end
function G.pin(c,id,qty)
    if not id then return end
    for _,v in ipairs(c.goals or {}) do
        if v.kind=="item" and v.id==id then
            v.qty=math.max(v.qty,qty or 1)
            return true
        end
    end
    return ns.AddGoal(c,"item:"..id.." "..(qty or 1))
end
function G.sources()
    if G.locations then return G.locations end
    G.locations={}
    for _,d in ipairs(ns.LootData or {}) do
        for _,b in ipairs(d.bosses) do
            for _,v in ipairs(b.items) do
                if not G.locations[v.id] or (G.locations[v.id].boss.extra and not b.extra) then G.locations[v.id]={dungeon=d,boss=b,item=v} end
            end
        end
    end
    return G.locations
end
function G.source(v)
    local a=G.sources()[v.id]
    return a and (a.dungeon.name.."  /  "..a.boss.name) or v.source or "Check item source"
end

-- Raid Night only links observations after the player explicitly starts or
-- resumes a night. The session key is the in-memory visit, never a name alone.
local _,ns=...
local J,G=ns.Journey,ns.Gear
local R={};ns.RaidNight=R
local linked=setmetatable({},{__mode="k"})
local visitOwner=setmetatable({},{__mode="k"})
local roster=setmetatable({},{__mode="k"})
local function safe(v) return not issecretvalue or not issecretvalue(v) end
function R.paused()
    if not InCombatLockdown then return false end
    local ok,locked=pcall(InCombatLockdown)
    return not ok or not safe(locked) or locked
end
function R.clean(s,limit)
    if not safe(s) or type(s)~="string" then return "" end
    local v=s:gsub("|H.-|h(.-)|h","%1"):gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r","")
    -- Locale-dependent %s and %c may classify UTF-8 continuation bytes as whitespace.
    v=v:gsub("|T.-|t",""):gsub("|A.-|a",""):gsub("[%z\1-\31\127|]"," "):gsub(" +"," "):match("^ *(.-) *$")
    local len=limit or 120
    if #v>len then
        while len>0 and v:byte(len+1)>=128 and v:byte(len+1)<192 do len=len-1 end
        v=v:sub(1,len)
    end
    return v
end
function R.row(name,note,kind,value,action,icon,extra)
    return {name=name,note=note,kind=kind,value=value,action=action,icon=icon or 133739,extra=extra or note}
end
function R.book(c)
    if not c.raidNight then c.raidNight={schema=1,history={},calendar={},serial=0} end
    return c.raidNight
end
function R.active(c) return c and c.raidNight and c.raidNight.active end
local atlas,preference={},setmetatable({},{__mode="k"})
local aliases={["the barrow deeps"]="Barrow Deeps",deadmines="The Deadmines",
    ["the stockades"]="The Stockade",["sunken temple"]="The Temple of Atal'Hakkar"}
for _,d in ipairs(ns.LootData or {}) do
    atlas[d.name]=d;aliases[d.name:lower()]=d.name
end
local function canon(zone)
    return type(zone)=="string" and aliases[zone:lower()] or zone
end
function R.wing(n)
    if n and not n.openGroup then return atlas[canon(n.zone)] end
end
-- A party or raid roster can exist anywhere. Group membership alone is
-- never evidence for assigning kills, loot or lockouts to this journal.
function R.group()
    local count=G.read(GetNumGroupMembers)
    if type(count)~="number" or count<2 or count>40 or count%1~=0 then count=nil end
    if G.read(IsInRaid) or (count and count>5) then return "raid",count end
    if count or G.read(IsInGroup) then return "party",count end
end
function R.prefer(c,party) preference[c]=party or nil end
function R.party(c)
    local n=R.active(c)
    if n then return n.kind=="party" end
    local inside,kind=G.read(IsInInstance)
    if inside and (kind=="party" or kind=="raid") then return kind=="party" end
    return preference[c] or R.group()=="party"
end
function R.title(c)
    return R.party(c) and "Party Night" or "Raid Night"
end
function R.status(c,n,boss)
    return n.kills[boss] and "Seen" or n.reported[boss] and "Reported" or "Unknown"
end
function R.receipts(c,n) return n and n.receipts or {} end
function R.task(n,key,title,detail,phase)
    for _,v in ipairs(n.tasks) do
        if v.key==key then
            if not v.edited then v.title=title;v.detail=detail;v.phase=phase end
            return v
        end
    end
    if #n.tasks>=24 then return end
    local t={key=key,title=title,detail=detail,phase=phase or "Raid"}
    table.insert(n.tasks,t)
    return t
end
function R.removeSuggestion(n,key)
    for i,v in ipairs(n.tasks) do
        if v.key==key and not v.done and not v.later and not v.edited then table.remove(n.tasks,i);return end
    end
end
function R.openTasks(n)
    local count=0
    for _,v in ipairs(n.tasks) do if not v.done then count=count+1 end end
    return count
end
function R.live(c)
    if c~=J.player() then return end
    local inside,kind=G.read(IsInInstance)
    local t=J.sessions[c] and J.sessions[c].run
    if inside and (kind=="raid" or kind=="party") and t and t.name==G.read(GetInstanceInfo) then return t,kind end
end
function R.linked(c,n)
    local a=linked[c]
    return a and a.night==n and a.visit==R.live(c) or false
end
local function resetAt(c,zone)
    for _,l in ipairs(c.lockouts or {}) do
        if canon(l.name)==zone and type(l.reset)=="number" and l.reset>J.clock() then return l.reset end
    end
end
local function lockKey(zone)
    local count=G.read(GetNumSavedInstances)
    if type(count)~="number" or count<1 or count>256 then return end
    for i=1,count do
        local label,id,seconds,_,locked=G.read(GetSavedInstanceInfo,i)
        if locked and canon(label)==zone and type(seconds)=="number" and seconds>0 and
            type(id)=="number" and id>0 then return id end
    end
end
local function conflict(c,n)
    if n.kind=="party" then return false end
    local now=J.clock()
    if n.reset and n.reset<=now then return true end
    local reset=resetAt(c,n.zone)
    if reset and n.reset and math.abs(reset-n.reset)>120 then return true end
    return false
end
function R.seats(c) return roster[c] end
function R.scanGroup(c)
    roster[c]=nil
    local n=R.active(c)
    if not n or R.paused() or c~=J.player() then return end
    local kind,total=R.group()
    if not total then return end
    if kind=="party" then
        roster[c]={[1]=total,mine=1,party=true}
        if n.group~=1 then n.previous=n.group;n.group=1 end
        n.manual=nil
        return
    end
    local mine=G.read(UnitInRaid,"player")
    local seats={}
    for i=1,total do
        -- The only roster field used here is a number. Never save names.
        local _,_,group=G.read(GetRaidRosterInfo,i)
        if type(group)~="number" or group<1 or group>8 or group%1~=0 then return end
        seats[group]=(seats[group] or 0)+1
        if seats[group]>5 then return end
        if i==mine or (not mine and G.read(UnitIsUnit,"player","raid"..i)) then seats.mine=group end
    end
    if not seats.mine then return end
    roster[c]=seats
    if n.group~=seats.mine then
        n.previous=n.group;n.group=seats.mine
    end
    n.manual=nil
end
local function capture(n,a)
    local t=a.visit
    local matches={}
    for _,e in ipairs(t.encounters or {}) do
        if e.id and e.result=="Kill" and e.name then
            if matches[e.id]==nil then matches[e.id]=e.name
            elseif matches[e.id]~=e.name then matches[e.id]=false end
        end
    end
    for name,seconds in pairs(t.bosses or {}) do
        if type(seconds)=="number" and seconds>=0 then n.kills[name]=n.kills[name] or t.start+seconds end
    end
    for i,v in ipairs(t.receipts or {}) do
        local slot=a.offset+i
        if slot>120 then n.limited=true;break end
        -- Re-evaluate boss identity if a later event disambiguates the receipt.
        n.receipts[slot]={id=v.id,qty=v.quantity,at=v.at,boss=matches[v.encounter] or nil}
    end
    if t.receiptsLimited or t.encountersLimited then n.limited=true end
end
function R.observe(c,flags)
    local a=linked[c]
    if not a then
        local n=R.active(c)
        if n and n.openGroup and c==J.player() and not R.paused() and R.group() and not R.live(c)
            and (not flags or flags.all or flags.gear or flags.bags or flags.wallet or flags.player) then R.packUpdate(c,n) end
        return
    end
    local n=a.night
    if R.active(c)~=n or conflict(c,n) then linked[c]=nil;roster[c]=nil;return end
    if not R.linked(c,n) then
        if not J.sessions[c] or J.sessions[c].run~=a.visit then linked[c]=nil end
        roster[c]=nil
        return
    end
    if n.kind~="party" and not R.paused() and (not flags or flags.lockouts or flags.all) then
        local lock=lockKey(n.zone)
        if lock and n.lock and lock~=n.lock then linked[c]=nil;roster[c]=nil;return end
        n.lock=n.lock or lock
        n.reset=n.reset or resetAt(c,n.zone)
    end
    if not flags or flags.event or flags.all then capture(n,a) end
    if R.paused() then return end
    if not flags or flags.all or flags.gear or flags.bags or flags.wallet or flags.player then R.packUpdate(c,n) end
end
local function matches(zone,name)
    local area=canon(name)
    if zone==area then return true end
    -- Some instance APIs report only the complex. A selected wing still
    -- needs a deliberate confirmation in the journal.
    return atlas[zone] and ((area=="Scarlet Monastery" or area=="Dire Maul") and zone:find(area..":",1,true)==1
        or area=="Blackrock Spire" and (zone=="Lower Blackrock Spire" or zone=="Upper Blackrock Spire"))
end
function R.matches(c,n)
    local t,kind=R.live(c)
    return t and n and (n.openGroup or ((n.kind or "raid")==kind and matches(n.zone,t.name))) or false
end
function R.attach(c,n)
    local t,kind=R.live(c)
    if not n or not t or R.active(c)~=n or not R.matches(c,n) or R.paused() then
        return false,"Enter the matching instance on this character first."
    end
    if R.linked(c,n) then return true,"Visit already linked." end
    if visitOwner[t] then return false,"This visit has already been recorded. Start with a fresh visit." end
    local zone=n.openGroup and canon(t.name) or n.zone
    local lock=kind=="raid" and lockKey(zone) or nil
    if conflict(c,n) or (lock and n.lock and lock~=n.lock) or (n.liveStart and J.clock()-n.liveStart>43200) then
        return false,"Different lockout or night. Archive this night and start a new one."
    end
    if n.liveStart then
        if kind=="raid" and (not lock or not n.lock) and (not n.reset or not resetAt(c,zone)) then
            return false,"Cannot verify this revisit. Keep it separate and start another night."
        end
        n.gap=true;n.partial=true
    end
    if n.openGroup then
        n.origin=n.zone;n.zone=zone;n.openGroup=nil;n.kind=kind
    end
    n.liveStart=t.start;n.lock=n.lock or lock
    if kind=="raid" then n.reset=n.reset or resetAt(c,n.zone) end
    local a={night=n,visit=t,offset=#n.receipts}
    linked[c]=a
    visitOwner[t]=n.id
    capture(n,a);R.scanGroup(c);R.packUpdate(c,n)
    return true,kind=="party" and "Linked this dungeon visit." or "Linked this raid visit."
end
function R.start(c,zone,late)
    if not c or c~=J.player() or R.paused() then return false,"Choose your current character outside combat." end
    local b=R.book(c)
    if b.active then return false,"Archive your current night before starting another." end
    local t,liveKind=R.live(c)
    local openGroup=not zone and not t and R.group()
    if openGroup then zone=(openGroup=="party" and "Party" or "Raid").." in "..(G.read(GetRealZoneText) or c.zone or "the world") end
    zone=canon(R.clean(zone or (t and t.name),100))
    if zone=="" then return false,"Join a group, choose an instance or enter a name." end
    if t and zone==canon(t.name) and visitOwner[t] then
        return false,"This visit was archived. Leave and re-enter before linking another."
    end
    b.serial=b.serial+1
    local kind=openGroup or (t and canon(t.name)==zone and liveKind) or
        (atlas[zone] and (atlas[zone].raid and "raid" or "party")) or (R.party(c) and "party" or "raid")
    local n={id=b.serial,zone=zone,kind=kind,openGroup=openGroup and true or nil,started=J.clock(),partial=late or false,
        reported={},kills={},tasks={},receipts={},marks={}}
    b.active=n
    R.packStart(c,n)
    if t and canon(t.name)==zone then R.attach(c,n) else R.scanGroup(c) end
    return true,"Started "..zone.."."
end
local function snapshot(c,n)
    local d=R.wing(n)
    n.objectives={}
    if not d then return end
    for _,v in ipairs(ns.Expeditions.prep.quests(c,d)) do
        if #n.objectives<20 then table.insert(n.objectives,{name=v.name,state=v.value,id=v.questKey}) end
    end
end
function R.finish(c)
    local b=R.book(c)
    local n=b.active
    if not n or c~=J.player() or R.paused() then return false,"Choose the current player outside combat." end
    if #b.history>=20 and R.openTasks(b.history[#b.history])>0 then
        return false,"Finish or move the oldest night's open errands first."
    end
    R.observe(c)
    if not n.liveStart then n.partial=true end
    snapshot(c,n)
    R.packEnd(c,n)
    n.closed=J.clock()
    table.insert(b.history,1,n)
    if #b.history>20 then table.remove(b.history) end
    b.active=nil;linked[c]=nil;roster[c]=nil
    return true,"Archived "..n.zone.."."
end
function R.hud(c)
    local n=R.active(c)
    if not n or not R.linked(c,n) then return end
    local left=R.allowance(n)
    return R.title(c)..(n.group and ("   •   G"..n.group) or "")..
        (left and ("   •   "..left.." left") or "").."   •   "..R.openTasks(n).." open"
end

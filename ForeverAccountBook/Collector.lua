-- ForeverAccountBook · Interface 16001. Observe the logged-in character only.
local addon, ns = ...
local trap=ns.Trap or function(_,fn,...) return pcall(fn,...) end
local events = CreateFrame("Frame")
local inBank, loggedIn, scheduled = false, false, false
local dirty = {}
local recent={} -- This scan only, separate from saved observations.
local CC, CI, Q, R, CU = C_Container or {}, C_Item or {}, C_QuestLog or {}, C_Reputation or {}, C_CurrencyInfo or {}
local B = C_Bank or {}
local bagEnum = Enum and Enum.BagIndex or {}
local bankType = Enum and Enum.BankType and Enum.BankType.Character or 0
local REAL_CURRENCY, REAL_ITEM = 3469, 226404

-- Never compare, format, or persist a secret value. Missing APIs leave the
-- corresponding observation absent. Each section commits only after a scan.
local function public(v)
    if issecretvalue and issecretvalue(v) then return nil end
    return v
end
local function get(fn, ...)
    if type(fn) ~= "function" then return nil end
    local ok,a,b,c,d,e,f,g,h,i,j,k,l,m,n = pcall(fn, ...)
    if not ok then return nil end
    return public(a),public(b),public(c),public(d),public(e),public(f),public(g),
           public(h),public(i),public(j),public(k),public(l),public(m),public(n)
end
local function number(v)
    if type(public(v)) == "number" and v == v and v > -1e30 and v < 1e30 then return v end
end
local function text(v)
    if type(public(v)) == "string" and v ~= "" then return v end
end
local function init()
    if ForeverAccountBookDB == nil then ForeverAccountBookDB = {schema=1, characters={}, ui={}} end
    local db = ForeverAccountBookDB
    if type(db) ~= "table" or db.schema ~= 1 or type(db.characters) ~= "table" then return end
    if type(db.ui) ~= "table" then db.ui = {} end
    return db
end

local function identity()
    local db = init()
    local guid = text(get(UnitGUID, "player"))
    if not db or not guid then return end
    local first, last = get(UnitNameUnmodified, "player")
    if not text(first) then first, last = get(UnitName, "player") end
    if not text(first) then return end
    -- Forever's second UnitNameUnmodified result is the surname.
    local name = text(last) and (first .. " " .. last) or first
    local _, class = get(UnitClass, "player")
    local c = db.characters[guid] or {}
    if type(c) ~= "table" then return end
    c.name, c.realm = name, text(get(GetRealmName)) or text(get(GetNormalizedRealmName)) or c.realm
    if c.follow==nil then c.follow=not (c.bookProfile or c.bookSet) end
    c.class, c.race = text(class) or c.class, text(get(UnitRace,"player")) or c.race
    local _,raceToken=get(UnitRace,"player")
    c.raceToken=text(raceToken) or c.raceToken
    local variant=number(get(UnitSex,"player"))
    if variant==2 or variant==3 then c.sex=variant end
    c.faction = text(get(UnitFactionGroup,"player")) or c.faction
    local level = number(get(UnitLevel,"player"))
    if level and level > 0 then c.level = level end
    local xp,cap=number(get(UnitXP,"player")),number(get(UnitXPMax,"player"))
    recent.levelMissing=not level or level<=0
    recent.xpMissing=not xp or not cap
    if xp and cap and not recent.levelMissing then c.xp,c.xpMax=xp,cap end
    c.rested = number(get(GetXPExhaustion))
    c.zone = text(get(GetRealZoneText)) or text(get(GetZoneText)) or c.zone
    recent.money=number(get(GetMoney))
    c.money = recent.money or c.money
    db.characters[guid], ns.key = c, guid
    return c
end

local function itemRow(bag, slot, id, link, count, quality, icon, name)
    if not number(id) or id <= 0 or not number(count) or count < 1 then return end
    link = text(link)
    name = text(name) or (link and link:match("%[(.-)%]"))
    if not name then name = text(get(CI.GetItemNameByID, id)) end
    return {id=id, bag=bag, slot=slot, count=count, link=link,
            name=name or ("Item #" .. id), quality=number(quality), icon=number(icon) or text(icon)}
end

local function equipment(c, now)
    if not GetInventoryItemID then return end
    local rows,durability = {},nil
    for slot=1,19 do
        local id = GetInventoryItemID("player", slot)
        if issecretvalue and issecretvalue(id) then return end
        if id and id > 0 then
            local current,maximum=get(GetInventoryItemDurability,slot)
            if number(current) and number(maximum) and maximum>0 then
                durability=math.min(durability or 1,current/maximum)
            end
            local qty = number(get(GetInventoryItemCount, "player", slot)) or 1
            rows[#rows+1] = itemRow(0, slot, id, get(GetInventoryItemLink, "player", slot),
                math.max(1,qty), get(GetInventoryItemQuality, "player", slot), get(GetInventoryItemTexture,"player",slot))
        end
    end
    c.gear,c.gearAt,c.durability=rows,now,durability
    if get(CanMerchantRepair) then
        c.repair=number(get(GetRepairAllCost))
        c.repairAt=now
    end
end

local function containerIDs(bank)
    if bank then
        if not inBank or get(B.CanViewBank,bankType) == false then return end
        local ids = get(B.FetchPurchasedBankTabIDs, bankType)
        if type(ids) == "table" and #ids > 0 then return ids, true end
        -- Fallback for builds exposing bag indexes but no purchased-tab API.
        ids = {}
        for i=1,9 do
            local id = bagEnum["CharacterBankTab_"..i]
            if id then ids[#ids+1] = id end
        end
        return ids, false
    end
    local ids = {0,1,2,3,4}
    if bagEnum.ReagentBag then ids[#ids+1] = bagEnum.ReagentBag end
    if bagEnum.Keyring then ids[#ids+1] = bagEnum.Keyring end
    return ids, false
end

local function bags(c, now, bank)
    if not CC.GetContainerItemInfo or not CC.GetContainerNumSlots then return end
    local ids, purchased = containerIDs(bank)
    if not ids then return end
    local rows, seen, total, special, specialUsed = {}, {}, 0, 0, 0
    local metadata,layout={},{}
    for _, bag in ipairs(ids) do
        if not number(bag) or seen[bag] then return end
        seen[bag] = true
        local slots = number(get(CC.GetContainerNumSlots, bag))
        if (purchased or bag == 0) and (not slots or slots <= 0) then return end
        if slots and slots > 0 then
            local used = 0
            for slot=1,slots do
                local v = CC.GetContainerItemInfo(bag, slot)
                if issecretvalue and issecretvalue(v) then return end
                if v then
                    local row = itemRow(bag, slot, v.itemID, v.hyperlink, v.stackCount, v.quality, v.iconFileID, v.itemName)
                    if not row then return end
                    local meta=metadata[row.id]
                    if not meta then
                        local _,_,_,loc,_,kind=get(CI.GetItemInfoInstant or GetItemInfoInstant,row.id)
                        meta={class=number(kind),loc=text(loc)}
                        metadata[row.id]=meta
                    end
                    row.itemClass,row.equipLoc=meta.class,meta.loc
                    local bound=public(v.isBound)
                    if type(bound)=="boolean" then row.isBound=bound end
                    if not bank and ns.BagReview then trap("Bag review",ns.BagReview.observe,row,v) end
                    rows[#rows+1], used = row, used+1
                end
            end
            local free = number(get(CC.GetContainerNumFreeSlots, bag))
            if free and free ~= slots-used then return end  -- still loading
            if not bank and bag==bagEnum.Keyring then
                special,specialUsed=slots,used
            end
            layout[#layout+1]={id=bag,size=slots,used=used,keyring=not bank and bag==bagEnum.Keyring or nil}
            total = total + slots
        end
    end
    if total <= 0 then return end
    if bank then
        c.bankLayout=layout
        c.bank, c.bankFree, c.bankTotal, c.bankAt = rows, total-#rows, total, now
    else
        c.bagLayout=layout
        c.bags, c.bagFree, c.bagTotal, c.bagAt = rows, total-#rows, total, now
        c.keySlots,c.keysUsed=special,specialUsed
    end
end

local function wallet(c, now)
    local rows, byID, namedReal = {}, {}, nil
    local function add(info, id)
        if type(info) ~= "table" or public(info.isHeader) then return end
        id = number(id) or number(info.currencyID)
        local qty, name = number(info.quantity), text(info.name)
        if not id or id <= 0 or not name or not qty or qty < 0 or byID[id] then return end
        local cap = number(info.maxQuantity)
        local row = {id=id,name=name,count=qty,max=cap and cap>0 and cap or nil,icon=number(info.iconFileID)}
        rows[#rows+1], byID[id] = row, row
        if name=="Tarnished Undermine Real" or name=="Tarnished Undermine Reals" then namedReal = row end
    end
    add(get(CU.GetCurrencyInfo, REAL_CURRENCY), REAL_CURRENCY)
    local size = number(get(CU.GetCurrencyListSize))
    for i=1,size or 0 do add(get(CU.GetCurrencyListInfo,i)) end
    local real = byID[REAL_CURRENCY] or namedReal
    local count, source
    if real then count, source = real.count, "Currency "..real.id end
    -- Some builds expose the token as an item. Never add a currency and
    -- its associated item together, or include a stale bank observation.
    if not count or count == 0 then
        local physical = number(get(CI.GetItemCount or GetItemCount, REAL_ITEM, false))
        if (not physical or physical == 0) and c.bagAt == now then
            for _, item in ipairs(c.bags) do
                if item.id == REAL_ITEM then physical = (physical or 0) + item.count end
            end
        end
        if physical and physical > 0 then
            count, source = physical, "Bag item 226404"
            if real then real.count = count end
        end
    end
    if size or next(rows) then c.currencies = rows end
    c.reals, c.realSource = count, source
    recent.wallet=true;recent.reals=count
end

local function quests(c, now)
    c.questRead="unavailable"
    local size,occupied=get(Q.GetNumQuestLogEntries)
    size=number(size)
    if not size or size<0 or size>2000 or not Q.GetInfo then return end
    -- Do not replace a usable log with a blank shutdown sample. A genuine
    -- removal to zero while playing still clears the route immediately.
    if size==0 and ((number(occupied) or 0)>0 or not loggedIn and c.active and #c.active>0) then return end
    local rows,old,partial={},{},false
    for _,a in ipairs(c.active or {}) do old[a.id]=a end
    for i=1,size do
        local info = get(Q.GetInfo,i)
        if type(info)~="table" then return end
        local id = number(info.questID)
        if issecretvalue and (issecretvalue(info.questID) or issecretvalue(info.isHeader) or issecretvalue(info.isHidden)) then return end
        if not public(info.isHeader) and not public(info.isHidden) and (not id or id<=0) then return end
        if id and id > 0 and not public(info.isHeader) and not public(info.isHidden) then
            local done = get(Q.IsComplete,id)
            local objectives, counts = {}, {}
            local steps = get(Q.GetQuestObjectives,id)
            local unreadable=false
            if type(steps)=="table" then
                for _,step in ipairs(steps) do
                    -- Do not shift the line indices of subsequent objectives.
                    if type(public(step))~="table" or not text(step.text) or
                        (issecretvalue and issecretvalue(step.finished)) then
                        unreadable=true;objectives={};counts={};break
                    end
                    local label=text(step.text)
                    if label and #objectives<12 then
                        objectives[#objectives+1]=(public(step.finished) and "[+] " or "[-] ")..label
                        local have,need=number(step.numFulfilled),number(step.numRequired)
                        if have and need and have>=0 and need>0 and need<10000000 then
                            counts[#objectives]={have=have,need=need}
                        end
                    end
                end
            end
            local before=old[id]
            local level=number(info.level)
            local title=text(info.title)
            local blank=#objectives==0 and done~=true
            local uncertain=unreadable or (blank and (not level or level==0 or
                (Q.GetQuestObjectives and type(steps)~="table") or
                before and (before.previousHint or #(before.objectives or {})>0)))
            local row={id=id,title=title or (before and before.title) or ("Quest #"..id),level=level,
                frequency=number(info.frequency), done=done, objectives=objectives, counts=next(counts) and counts or nil}
            if uncertain then
                row.partial=true;partial=true
                -- Historical text belongs only to an explicitly dated clue.
                -- No live progress or completion check reads this field.
                if before and before.title==row.title then
                    row.previousHint=before.previousHint or (before.objectives and before.objectives[1]
                        and {at=c.questAt,text=before.objectives[1]})
                end
            end
            rows[#rows+1]=row
        end
    end
    c.active, c.questAt = rows, now
    c.questRead=partial and "partial" or "complete"
    -- Keep discovered quest chains on the alt that discovered them.
    local api=C_QuestLine
    if api and api.GetQuestLineInfo and api.GetQuestLineQuests then
        c.story=c.story or {}
        for _,q in ipairs(rows) do
            local info=get(api.GetQuestLineInfo,q.id)
            local id=info and number(info.questLineID)
            if id and id>0 and not c.story[id] then
                local steps=get(api.GetQuestLineQuests,id)
                if type(steps)=="table" and #steps>1 then
                    local data={name=text(info.questLineName) or q.title,steps={}}
                    for _,qid in ipairs(steps) do
                        if number(qid) and qid>0 then data.steps[#data.steps+1]={qid,text(get(Q.GetTitleForQuestID,qid)) or ("Quest #"..qid)} end
                    end
                    if #data.steps>1 then c.story[id]=data end
                end
            end
        end
    end
end

local function completion(c, now)
    local ids = get(Q.GetAllCompletedQuestIDs)
    if type(ids) ~= "table" then return end
    local sorted, seen = {}, {}
    for _, id in ipairs(ids) do
        if not number(id) or id <= 0 then return end
        if not seen[id] then sorted[#sorted+1], seen[id] = id, true end
    end
    if #sorted==0 and c.completed and #c.completed>0 then return end
    table.sort(sorted)
    c.completed, c.completedAt = sorted, now
end

local function reputations(c, now)
    local size = number(get(R.GetNumFactions))
    if not size or not R.GetFactionDataByIndex then return end
    local rows = {}
    for i=1,size do
        local v = public(R.GetFactionDataByIndex(i))
        if v and (not public(v.isHeader) or public(v.isHeaderWithRep)) and text(v.name) then
            local start, finish, progress = number(v.currentReactionThreshold),number(v.nextReactionThreshold),number(v.currentStanding)
            local reaction = number(v.reaction)
            rows[#rows+1] = {name=v.name, id=number(v.factionID), reaction=reaction, standing=reaction and text(_G["FACTION_STANDING_LABEL"..reaction]),
                value=start and progress and progress-start, max=start and finish and finish-start,absolute=progress}
        end
    end
    if #rows > 0 or not c.reps then
        c.reps, c.repAt = rows, now
        if ns.Renown and #rows>0 then trap("Faction history",ns.Renown.capture,c,now) end
    end
end

local function professions(c, now)
    if not GetProfessions or not GetProfessionInfo then return end
    local rows, ids = {}, {GetProfessions()}
    for i=1,6 do
        local id = number(ids[i])
        if id then
            local name, _, skill, max, _, _, line = get(GetProfessionInfo, id)
            if text(name) and number(skill) and number(max) then
                rows[#rows+1] = {name=name, rank=skill, max=max, line=number(line)}
            end
        end
    end
    c.skills, c.skillAt = rows, now
end

local function stats(c)
    local s = {}
    local function set(key, value)
        if number(value) then s[key] = value end
    end
    set("Health", get(UnitHealthMax, "player"))
    set("Mana", get(UnitPowerMax, "player", 0))
    local _, armor = get(UnitArmor,"player")
    set("Armor", armor)
    for i,label in ipairs({"Strength","Agility","Stamina","Intellect","Spirit"}) do
        local _, effective = get(UnitStat, "player", i)
        set(label, effective)
    end
    set("Rested XP", get(GetXPExhaustion))
    set("Healing", get(GetSpellBonusHealing))
    set("Shadow damage", get(GetSpellBonusDamage,6))
    set("Shadow crit %", get(GetSpellCritChance,6))
    set("Holy damage", get(GetSpellBonusDamage,2))
    set("Melee crit %", get(GetCritChance))
    set("Dodge %", get(GetDodgeChance))
    for i,name in ipairs({"Holy","Fire","Nature","Frost","Shadow","Arcane"}) do
        local _,effective=get(UnitResistance,"player",i)
        set(name.." resistance",effective)
    end
    if next(s) then c.stats = s end
end

-- Forever renders three talent panels from the active combat trait config.
-- Count only committed ranks. Never read an inspected unit, preview or pet.
local function paneMap(T,id)
    local map,panels={},{}
    local info=get(T.GetGroupDisplayInfoByTreeID,id)
    if type(info)=="table" then
        for _,p in pairs(info) do
            if number(p.groupID) and number(p.orderIndex) then panels[#panels+1]=p end
        end
    end
    if #panels==3 then
        table.sort(panels,function(a,b) return a.orderIndex<b.orderIndex end)
        for i,p in ipairs(panels) do map[p.groupID]=i end
    end
    return map
end
local function pane(n,map)
    for _,group in ipairs(n.groupIDs or {}) do
        if map[group] then return map[group] end
    end
    -- Older client data sometimes lacks the group association. Reject outliers.
    local x,y=number(n.posX),number(n.posY)
    if x and x>=0 and x<12500 and (not y or (y>=0 and y<11500)) then
        return x<4000 and 1 or x<8000 and 2 or 3
    end
end
local function activePoints(t)
    local S,T=C_SpecializationInfo or {},C_Traits or {}
    local group=number(get(S.GetActiveSpecGroup,false,false)) or number(get(S.GetActiveSpecGroup))
    local cfg=group and number(get(S.GetCombatConfigIDForSpecGroup,group))
    if not cfg or cfg<=0 then cfg=number(get(C_ClassTalents and C_ClassTalents.GetActiveConfigID)) end
    if not cfg or cfg<=0 then return end
    local info=get(T.GetConfigInfo,cfg)
    if type(info)~="table" or type(info.treeIDs)~="table" then return end
    t.group=group
    t.staged=get(T.ConfigHasStagedChanges,cfg)==true or nil
    local found,seen,points=0,{},{0,0,0}
    for _,id in ipairs(info.treeIDs) do
        local map=paneMap(T,id)
        local nodes=get(T.GetTreeNodes,id)
        if type(nodes)~="table" or not next(nodes) then return end
        for _,nodeID in ipairs(nodes) do
            if not seen[nodeID] then
                seen[nodeID]=true
                local n=get(T.GetNodeInfo,cfg,nodeID)
                if type(n)~="table" then return end
                if public(n.isVisible)~=false and (number(n.maxRanks) or 1)>0 then
                    local rank=number(n.activeRank)
                    if not rank and not t.staged then rank=number(n.currentRank) or number(n.ranksPurchased) end
                    if not rank or rank<0 then return end
                    if rank>0 then
                        local index=pane(n,map)
                        if not index then return end
                        points[index]=points[index]+rank
                    end
                    found=found+1
                end
            end
        end
    end
    if found>0 then return points end
end
function ns.ScanTalents(c,now)
    local t={at=now}
    c.talents=t
    c.bookTree=nil
    local points=activePoints(t)
    if not points then return end
    t.points=points
    local max=math.max(points[1],points[2],points[3])
    if max==0 then return end
    for i,n in ipairs(points) do
        if n==max then
            if t.tree then t.tree=nil;return end
            t.tree=i
        end
    end
end

local function lockouts(c, now)
    local size = number(get(GetNumSavedInstances))
    if not size or not GetSavedInstanceInfo then return end
    local rows = {}
    for i=1,size do
        local name, _, reset, _, locked, extended, _, _, _, _, total, progress = get(GetSavedInstanceInfo,i)
        if not text(name) or not number(reset) then return end
        if (locked or extended) and reset > 0 then
            rows[#rows+1] = {name=name, reset=now+reset, progress=number(progress), total=number(total)}
        end
    end
    c.lockouts, c.lockoutAt = rows, now
end

-- Event bursts coalesce once per quarter-second. A bag change need not
-- rescan every completed quest. Never touch the bank cache after closing.
local retryQuest
local function capture(flags)
    if get(InCombatLockdown) then return end
    local started=ns.StartTimer and ns.StartTimer()
    recent.money,recent.wallet,recent.reals=nil,nil,nil
    local valid,c=trap("Character",identity)
    if not valid then return end
    local now = number(get(GetServerTime)) or number(get(time))
    if not c or not now then return end
    local all = not flags or flags.all
    if all or flags.gear then trap("equipment",equipment,c,now) end
    if all or flags.bags then trap("Bag scan",bags,c,now,false) end
    if inBank and (all or flags.bags or flags.bank) then trap("Bank scan",bags,c,now,true) end
    if all or flags.bags or flags.wallet then trap("wallet",wallet,c,now) end
    if all or flags.quests then
        trap("quests",quests,c,now)
        retryQuest(c)
    end
    if all or flags.completed or (flags.quests and not c.completedAt) then trap("completion",completion,c,now) end
    if all or flags.rep then trap("reputations",reputations,c,now) end
    if all or flags.skills then trap("professions",professions,c,now) end
    if all or flags.gear or flags.stats then trap("stats",stats,c) end
    if all or flags.talents then trap("Active talents",ns.ScanTalents,c,now) end
    if all or flags.lockouts then trap("lockouts",lockouts,c,now) end
    if ns.Access and (all or flags.bags or flags.bank or flags.gear or flags.quests or flags.completed) then
        local ok, access = trap("Access",ns.Access,c)
        if ok and type(access) == "table" then c.access = access end
    end
    c.updated = now
    if ns.Journey then trap("Progress",ns.Journey.observe,c,now,flags,recent) end
    if ns.Cashflow then trap("Gold ledger",ns.Cashflow.capture,c,now,flags,recent) end
    if ns.RaidNight and ns.RaidNight.active(c) then trap("Raid observations",ns.RaidNight.observe,c,flags) end
    if ns.Activity then trap("Leveling",ns.Activity.capture,c,now) end
    if ns.Play then trap("Session baseline",ns.Play.capture,c,now,flags) end
    if ns.LevelRoute and ns.LevelRoute.invalidate then
        local scan=all or flags.quests or flags.completed or flags.player or flags.bags or
            flags.gear or flags.bank or flags.rep or flags.skills or flags.lockouts
        local facts=not all and (flags.bags or flags.gear or flags.bank or flags.rep or flags.skills or flags.lockouts)
        if scan or flags.stats then trap("Route refresh",ns.LevelRoute.invalidate,facts and "facts" or scan and "scan" or "tick") end
    end
    if ns.Guide and c.guideWatch and (all or flags.quests or flags.completed or flags.player) then trap("Quest directions",ns.Guide.update,c) end
    if ns.QuestMap and (all or flags.quests or flags.completed or flags.player) then trap("Quest map",ns.QuestMap.refresh,c) end
    if ns.QuestTracker and ns.QuestTracker.refresh then trap("Quest tracker",ns.QuestTracker.refresh) end
    if ns.Record then trap("Record",ns.Record,c,now) end
    if ns.Progress then trap("Personal progress",ns.Progress.capture,c,now,flags,recent) end
    if ns.Deadlines and ns.Deadlines.sync then trap("Calendar timers",ns.Deadlines.sync,c) end
    if ns.FieldBar and ns.FieldBar.refresh then trap("Field bar",ns.FieldBar.refresh) end
    if started then ns.EndTimer("collect",started) end
    if ns.Changed then trap("Screen refresh",ns.Changed) end
    return c
end

function ns.Capture()
    return capture()
end

local function flush()
    scheduled = false
    if not loggedIn or not next(dirty) then return end
    local flags = dirty
    dirty = {}
    capture(flags)
end

local function queue(section)
    dirty[section] = true
    if not loggedIn or scheduled then return end
    scheduled = true
    if C_Timer and C_Timer.After then C_Timer.After(0.25, flush) else flush() end
end

-- Two bounded retries at most for a sparse or interrupted log. Avoid
-- recursive scans and cancel work for another character or a newer read.
local attempts,waiting,owner=0,nil,nil
retryQuest=function(c)
    if owner~=c or c.questRead=="complete" or not loggedIn then
        owner,waiting,attempts=c,nil,0
    end
    if c.questRead=="complete" or not loggedIn or waiting or attempts>=2 or
        not (C_Timer and C_Timer.After and Q.GetInfo and Q.GetNumQuestLogEntries) then return end
    attempts=attempts+1
    local token={}
    waiting=token
    C_Timer.After(attempts==1 and .5 or 2,function()
        if waiting~=token then return end
        waiting=nil
        if loggedIn and owner==c and ns.key==get(UnitGUID,"player") and not get(InCombatLockdown) then
            queue("quests")
        end
    end)
end
function ns.RetryQuestScan()
    if not loggedIn or get(InCombatLockdown) then return end
    attempts=0;waiting=nil
    dirty.completed=true
    queue("quests")
end

local sections = {
    ADDON_LOADED="all", PLAYER_LOGIN="all", PLAYER_ENTERING_WORLD="all",
    PLAYER_REGEN_ENABLED="all", PLAYER_LOGOUT="all", PLAYER_LEVEL_UP="all",
    UPDATE_INVENTORY_DURABILITY="gear", MERCHANT_SHOW="gear", PLAYER_DIFFICULTY_CHANGED="player",
    PLAYER_MONEY="player", PLAYER_XP_UPDATE="stats", UPDATE_EXHAUSTION="stats",
    ZONE_CHANGED_NEW_AREA="player", PLAYER_EQUIPMENT_CHANGED="gear",
    UNIT_STATS="stats", UNIT_RESISTANCES="stats", PLAYER_TALENT_UPDATE="talents",
    ACTIVE_TALENT_GROUP_CHANGED="talents", PLAYER_SPECIALIZATION_CHANGED="talents",
    TRAIT_CONFIG_UPDATED="talents", TRAIT_CONFIG_LIST_UPDATED="talents",
    TRAIT_NODE_CHANGED="talents", TRAIT_TREE_CHANGED="talents",
    SKILL_LINES_CHANGED="skills", TRADE_SKILL_SHOW="skills",
    BANKFRAME_OPENED="bank", BANKFRAME_CLOSED="bank", BANK_TABS_CHANGED="bank",
    PLAYERBANKSLOTS_CHANGED="bank", BAG_UPDATE_DELAYED="bags",
    QUEST_LOG_UPDATE="quests", QUEST_TURNED_IN="completed", QUEST_ACCEPTED="quests",
    QUEST_REMOVED="quests", UPDATE_FACTION="rep", UPDATE_INSTANCE_INFO="lockouts",
    CURRENCY_DISPLAY_UPDATE="wallet"
}
for event in pairs(sections) do pcall(events.RegisterEvent, events, event) end
events:SetScript("OnEvent", function(_, event, arg, rewardXP)
    if event=="ADDON_LOADED" then
        if arg==addon then init() end
        return
    elseif event=="PLAYER_LOGIN" or event=="PLAYER_ENTERING_WORLD" then
        loggedIn = true
        if event=="PLAYER_LOGIN" then
            get(RequestRaidInfo)
            ns.Capture()
        end
    elseif event=="PLAYER_LOGOUT" then
        loggedIn = false
        capture()
        if ns.Activity and ns.Activity.route then trap("Route checkpoint",ns.Activity.route,ns.Journey.player(),"pause") end
        return
    elseif event=="BANKFRAME_OPENED" then
        inBank = true
    elseif event=="BANKFRAME_CLOSED" then
        inBank = false
        return
    elseif event=="QUEST_TURNED_IN" then
        dirty.quests = true
        if ns.Activity and number(arg) then trap("Turn-in",ns.Activity.turnin,ns.Journey.player(),arg,ns.Journey.clock(),number(rewardXP)) end
    elseif (event=="UNIT_STATS" or event=="UNIT_RESISTANCES") and public(arg)~="player" then
        return
    end
    if sections[event]=="talents" then dirty.stats=true end
    queue(sections[event])
    if (event=="PLAYER_ENTERING_WORLD" or event=="ACTIVE_TALENT_GROUP_CHANGED" or event=="PLAYER_LEVEL_UP"
        or event=="PLAYER_SPECIALIZATION_CHANGED") and C_Traits and C_Timer and C_Timer.After then
        C_Timer.After(1,function() if loggedIn then queue("talents") end end)
    end
end)

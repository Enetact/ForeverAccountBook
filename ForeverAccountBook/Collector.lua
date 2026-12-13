-- ForeverAccountBook · Interface 16001. Observe the logged-in character only.
local addon, ns = ...
local events = CreateFrame("Frame")
local inBank, loggedIn, scheduled = false, false, false
local dirty = {}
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
    c.name, c.realm = name, text(get(GetRealmName)) or c.realm
    c.class, c.race = text(class) or c.class, text(get(UnitRace,"player")) or c.race
    c.faction = text(get(UnitFactionGroup,"player")) or c.faction
    local level = number(get(UnitLevel,"player"))
    if level and level > 0 then c.level = level end
    c.xp = number(get(UnitXP, "player")) or c.xp
    c.xpMax = number(get(UnitXPMax, "player")) or c.xpMax
    c.zone = text(get(GetRealZoneText)) or text(get(GetZoneText)) or c.zone
    c.money = number(get(GetMoney)) or c.money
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
    local rows = {}
    for slot=1,19 do
        local id = GetInventoryItemID("player", slot)
        if issecretvalue and issecretvalue(id) then return end
        if id and id > 0 then
            local qty = number(get(GetInventoryItemCount, "player", slot)) or 1
            rows[#rows+1] = itemRow(0, slot, id, get(GetInventoryItemLink, "player", slot),
                math.max(1,qty), get(GetInventoryItemQuality, "player", slot), get(GetInventoryItemTexture,"player",slot))
        end
    end
    c.gear, c.gearAt = rows, now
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
    local rows, seen, total = {}, {}, 0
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
                    rows[#rows+1], used = row, used+1
                end
            end
            local free = number(get(CC.GetContainerNumFreeSlots, bag))
            if free and free ~= slots-used then return end  -- still loading
            total = total + slots
        end
    end
    if total <= 0 then return end
    if bank then
        c.bank, c.bankFree, c.bankTotal, c.bankAt = rows, total-#rows, total, now
    else
        c.bags, c.bagFree, c.bagTotal, c.bagAt = rows, total-#rows, total, now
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
end

local function quests(c, now)
    local size = number(get(Q.GetNumQuestLogEntries))
    if not size or not Q.GetInfo then return end
    local rows = {}
    for i=1,size do
        local info = Q.GetInfo(i)
        if not public(info) then return end
        local id = number(info.questID)
        if id and id > 0 and not public(info.isHeader) and not public(info.isHidden) then
            local done = get(Q.IsComplete,id)
            local objectives = {}
            local steps = get(Q.GetQuestObjectives,id)
            if type(steps)=="table" then
                for _,step in ipairs(steps) do
                    local label=text(step.text)
                    if label and #objectives<12 then
                        objectives[#objectives+1]=(public(step.finished) and "[+] " or "[-] ")..label
                    end
                end
            end
            rows[#rows+1] = {id=id, title=text(info.title) or ("Quest #" .. id), level=number(info.level),
                            done=done, objectives=objectives}
        end
    end
    c.active, c.questAt = rows, now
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
            rows[#rows+1] = {name=v.name, standing=reaction and text(_G["FACTION_STANDING_LABEL"..reaction]),
                value=start and progress and progress-start, max=start and finish and finish-start}
        end
    end
    if #rows > 0 or not c.reps then c.reps, c.repAt = rows, now end
end

local function professions(c, now)
    if not GetProfessions or not GetProfessionInfo then return end
    local rows, ids = {}, {GetProfessions()}
    for i=1,6 do
        local id = number(ids[i])
        if id then
            local name, _, skill, max = get(GetProfessionInfo, id)
            if text(name) and number(skill) and number(max) then
                rows[#rows+1] = {name=name, rank=skill, max=max}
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
    if next(s) then c.stats = s end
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
local function capture(flags)
    if get(InCombatLockdown) then return end
    local c = identity()
    local now = number(get(GetServerTime)) or number(get(time))
    if not c or not now then return end
    local all = not flags or flags.all
    if all or flags.gear then pcall(equipment,c,now) end
    if all or flags.bags then pcall(bags,c,now,false) end
    if inBank and (all or flags.bags or flags.bank) then pcall(bags,c,now,true) end
    if all or flags.bags or flags.wallet then pcall(wallet,c,now) end
    if all or flags.quests then pcall(quests,c,now) end
    if all or flags.completed or (flags.quests and not c.completedAt) then pcall(completion,c,now) end
    if all or flags.rep then pcall(reputations,c,now) end
    if all or flags.skills then pcall(professions,c,now) end
    if all or flags.gear or flags.stats then pcall(stats,c) end
    if all or flags.lockouts then pcall(lockouts,c,now) end
    if ns.Access and (all or flags.bags or flags.bank or flags.gear or flags.quests or flags.completed) then
        local ok, access = pcall(ns.Access,c)
        if ok and type(access) == "table" then c.access = access end
    end
    c.updated = now
    if ns.Record then pcall(ns.Record,c,now) end
    if ns.Changed then ns.Changed() end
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

local sections = {
    ADDON_LOADED="all", PLAYER_LOGIN="all", PLAYER_ENTERING_WORLD="all",
    PLAYER_REGEN_ENABLED="all", PLAYER_LOGOUT="all", PLAYER_LEVEL_UP="all",
    PLAYER_MONEY="player", PLAYER_XP_UPDATE="stats", UPDATE_EXHAUSTION="stats",
    ZONE_CHANGED_NEW_AREA="player", PLAYER_EQUIPMENT_CHANGED="gear",
    UNIT_STATS="stats", SKILL_LINES_CHANGED="skills", TRADE_SKILL_SHOW="skills",
    BANKFRAME_OPENED="bank", BANKFRAME_CLOSED="bank", BANK_TABS_CHANGED="bank",
    PLAYERBANKSLOTS_CHANGED="bank", BAG_UPDATE_DELAYED="bags",
    QUEST_LOG_UPDATE="quests", QUEST_TURNED_IN="completed", QUEST_ACCEPTED="quests",
    QUEST_REMOVED="quests", UPDATE_FACTION="rep", UPDATE_INSTANCE_INFO="lockouts",
    CURRENCY_DISPLAY_UPDATE="wallet"
}
for event in pairs(sections) do pcall(events.RegisterEvent, events, event) end
events:SetScript("OnEvent", function(_, event, arg)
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
        return
    elseif event=="BANKFRAME_OPENED" then
        inBank = true
    elseif event=="BANKFRAME_CLOSED" then
        inBank = false
        return
    elseif event=="QUEST_TURNED_IN" then
        dirty.quests = true
    elseif event=="UNIT_STATS" and public(arg)~="player" then
        return
    end
    queue(sections[event])
end)

-- Account-wide storage, one small journal per character. Day boundaries use
-- the client's calendar. A day starts at the previous observation's close.
local _, ns = ...
local DAYS, EVENTS = 30, 60
local function stamp(now)
    return date and date("%Y-%m-%d", now) or tostring(math.floor(now/86400))
end

local function bounded(list, row, limit)
    list[#list+1] = row
    if #list > limit then table.remove(list,1) end
end

local function daySnapshot(h, c, now)
    local today = stamp(now)
    local day = h.days[#h.days]
    if not day or day.date ~= today then
        local opening = {}
        if day then
            for k,v in pairs(day.last) do opening[k] = v end
        end
        day = {date=today, at=now, opening=opening, last={}}
        bounded(h.days, day, DAYS)
    end
    local observed = {money=c.money, reals=c.reals, level=c.level, quests=c.completed and #c.completed}
    for k,v in pairs(observed) do
        if type(v) == "number" then
            if day.opening[k] == nil then day.opening[k] = v end
            if day.last[k] ~= v then day.last[k], day.at = v, now end
        end
    end
    return today
end

-- Combine a day's repeated gains for one skill/faction/slot into one entry.
-- Swapping gear back, or reversing an observed change, clears the entry.
local function changed(h, now, today, kind, key, name, before, after, oldTag, newTag)
    if before == after and oldTag == newTag then return end
    local list = h.events
    for i=#list,1,-1 do
        local item = list[i]
        if item.day ~= today then break end
        if item.kind == kind and item.key == key then
            before, oldTag = item.before, item.oldTag
            table.remove(list, i)
            break
        end
    end
    if before == after and oldTag == newTag then return end
    bounded(list,{day=today,at=now,kind=kind,key=key,name=name,before=before,
                  after=after,oldTag=oldTag,newTag=newTag},EVENTS)
end

local function gear(h, c, now, today)
    if not c.gear or #c.gear == 0 then return end
    local seen = h.gear or {}
    for _, item in ipairs(c.gear) do
        local slot = item.slot
        if slot and slot >= 1 and slot <= 18 and slot ~= 4 and item.id then
            -- Ignore temporarily empty slots. Re-equipping the same item
            -- after a profession swap need not consume a journal entry.
            if h.gear then
                changed(h, now, today, "Gear", slot, item.name or ("Item #"..item.id),
                        seen[slot] or 0, item.id)
            end
            seen[slot] = item.id
        end
    end
    h.gear = seen
end

local function ranks(h, data, now, today, kind, valueKey, tagKey)
    if not data or #data == 0 then return end
    -- Use only the current visible list as the comparison baseline. A
    -- collapsed reputation section must not produce a list of losses.
    local baseline, nextRanks = h[kind] or {}, {}
    for _,r in ipairs(data) do
        local name, value, tag = r.name, r[valueKey], r[tagKey]
        if name and type(value) == "number" then
            local prior = baseline[name]
            if prior then
                changed(h,now,today,kind,name,name,prior.value,value,prior.tag,tag)
            end
            nextRanks[name] = {value=value,tag=tag}
        end
    end
    if next(nextRanks) then h[kind] = nextRanks end
end

function ns.Record(c, now)
    if not c or type(now) ~= "number" then return end
    if not c.history then c.history = {version=1,days={},events={}} end
    local h = c.history
    if h.version ~= 1 then return end
    local today = daySnapshot(h,c,now)
    if c.level and c.level > 0 then
        if h.level and c.level > h.level then
            changed(h,now,today,"Level",c.level,"Reached level "..c.level,h.level,c.level)
        end
        h.level = math.max(h.level or 0, c.level)
    end
    gear(h,c,now,today)
    ranks(h,c.skills,now,today,"Skill","rank","max")
    ranks(h,c.reps,now,today,"Reputation","value","standing")
end

-- Keep names valid UTF-8 even on clients without Lua's utf8 library.
local function clip(value, limit)
    local s = tostring(value or "?"):gsub("[%z\1-\31\127|]", " ")
    if #s <= limit then return s end
    local pos = limit-2
    while pos > 1 and s:byte(pos) >= 128 and s:byte(pos) < 192 do pos = pos-1 end
    return s:sub(1,pos-1).."..."
end

local function signed(n)
    if n == nil then return "?" end
    return (n > 0 and "+" or "")..n
end

local function cash(copper, delta)
    if copper == nil then return "?" end
    local sign = copper < 0 and "-" or (delta and copper > 0 and "+" or "")
    local n = math.abs(copper)
    local g, s = math.floor(n/10000), math.floor(n/100)%100
    return sign..(g>0 and g.."g " or "")..((s>0 or g>0) and s.."s " or "")..(n%100).."c"
end

local function daily(day)
    local last = day.last
    local function diff(k)
        if day.opening[k] and last[k] then return last[k]-day.opening[k] end
    end
    local name = day.date.."   Lv "..(last.level or "?").."   "..(last.reals or "?").." Reals"
    local note = cash(diff("money"),true).."   Reals "..signed(diff("reals"))..
                 "   Levels "..signed(diff("level")).."   Quests "..signed(diff("quests"))
    return name, note, cash(last.money)
end

local function detail(e)
    local value, note
    if e.kind == "Gear" then
        value = "Slot "..e.key
        note = e.before == 0 and "Equipped" or "Replaced item #"..e.before
    elseif e.kind == "Level" then
        value, note = signed(e.after-e.before), "Up from level "..e.before
    elseif e.kind == "Reputation" and e.oldTag ~= e.newTag then
        value = e.newTag or "?"
        note = (e.oldTag or "?").." to "..(e.newTag or "?")
    else
        value = signed(e.after-e.before)
        note = e.before.." to "..e.after
        if e.kind == "Reputation" then note = note.."  "..(e.newTag or "") end
        if e.kind == "Skill" and e.newTag then
            note = note.."  Cap "..(e.oldTag ~= e.newTag and e.oldTag and e.oldTag.." to " or "")..e.newTag
        end
    end
    local when = date and date("%Y-%m-%d %H:%M",e.at) or e.day
    return e.name, when.."   "..note, value
end

function ns.History(c)
    local h, rows = c and c.history, {}
    if not h or h.version ~= 1 then return rows end
    local function append(kind, name, note, value)
        rows[#rows+1] = {name=clip(name,41),note=clip(note,84),kind=kind,value=clip(value,17)}
    end
    -- The two persisted lists are chronological. Merge them without
    -- mutating SavedVariables or allocating another copy of the journal.
    local i, j = #h.days, #h.events
    while i > 0 or j > 0 do
        local d, e = h.days[i], h.events[j]
        if d and (not e or d.at >= e.at) then
            append("Daily",daily(d))
            i = i-1
        else
            append(e.kind,detail(e))
            j = j-1
        end
    end
    return rows
end

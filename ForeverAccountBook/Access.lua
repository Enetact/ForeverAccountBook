-- Forever 1.60.1, December 2026. Track this character's evidence, not party access.
-- https://news.blizzard.com/en-us/article/24303009/world-of-warcraft-forever-raid-overviewlocations-raid-sizes-and-attunement
-- https://www.wowhead.com/forever/guide/raids/onyxias-lair-attunement-guide
-- https://www.wowhead.com/forever/quest=98325/blood-and-thunder
-- https://www.wowhead.com/forever/guide/raids/barrow-deeps-overview
-- https://www.wowhead.com/forever/quest=96266/secret-of-the-barrow-deeps
-- https://www.wowhead.com/forever/item=277507/dalaran-sewer-key
-- https://kovarel.com/wow-forever/guides/attunements
-- https://wowforever.fit/attunements/
local _, ns = ...

-- Each row is a quest ID followed by the short next action. Progress counts
-- observed turn-ins only. Objective completion and owning the key are separate.
local ony = {
    Horde = {
        {98325, "Blood and Thunder at Kargath"},
        {4903, "Warlord's Command in LBRS"},
        {4941, "Eitrigg's Wisdom in Orgrimmar"},
        {4974, "For the Horde! Defeat Rend"},
        {6566, "What the Wind Carries with Thrall"},
        {6567, "Find Rexxar in Desolace"},
        {6568, "Take Rexxar's testament to Myranda"},
        {6569, "Oculus Illusions in UBRS"},
        {6570, "Visit Emberstrife in Dustwallow"},
        {6582, "Scryer in Winterspring"},
        {6583, "Somnus in Swamp of Sorrows"},
        {6584, "Chronalis in Tanaris"},
        {6585, "Axtroz in Wetlands"},
        {6601, "Ascension... Return to Rexxar"},
        {6602, "Drakkisath's blood for Rexxar"},
    },
    Alliance = {
        {4182, "Dragonkin Menace in Burning Steppes"},
        {4183, "The True Masters 1"}, {4184, "The True Masters 2"},
        {4185, "The True Masters 3"}, {4186, "The True Masters 4"},
        {4223, "The True Masters 5"}, {4224, "The True Masters 6"},
        {4241, "Marshal Windsor in BRD"},
        {4242, "Abandoned Hope at Morgan's Vigil"},
        {4264, "A Crumpled Up Note in BRD"},
        {4282, "A Shred of Hope in BRD"},
        {4322, "Jail Break! Escort Windsor"},
        {6402, "Stormwind Rendezvous"},
        {6403, "The Great Masquerade"},
        {6501, "The Dragon's Eye in Winterspring"},
        {6502, "Drakkisath's blood for Haleh"},
    },
}

-- Heart of Disruption grants the key on acceptance. The quest itself is
-- completed inside the dungeon and therefore is not a required turn-in.
local sewer = {
    Horde = {
        {544, "Prison Break In at Tarren Mill"},
        {93680, "Key to the City at Tarren Mill"},
        {545, "Dalaran Patrols"},
        {92434, "Blood in the Streets at Modera"},
    },
    Alliance = {{92432, "An Alarming Request in Southshore"}},
}
local compound = {
    Horde = {{94973, "Krol'dok Moulding from Tunk"}, {94974, "Key Ingredients"}},
    Alliance = {{94980, "Krol'dok Moulding from Tunk"}, {94981, "Key Ingredients"}},
}
local scholo = {
    Horde = {
        {838, "Scholomance at the Bulwark"}, {964, "Skeletal Fragments"},
        {5514, "Mold Rhymes With..."}, {5802, "Fire Plume Forged"},
        {5804, "Araj's Scarab"}, {5511, "The Key to Scholomance"},
    },
    Alliance = {
        {5533, "Scholomance at Chillwind Camp"}, {5537, "Skeletal Fragments"},
        {5538, "Mold Rhymes With..."}, {5801, "Fire Plume Forged"},
        {5803, "Araj's Scarab"}, {5505, "The Key to Scholomance"},
    },
}

-- Instance, purpose, item ID, item, source or quest markers, optional faction routes.
local catalog = {
    {"Onyxia's Lair", "Attunement", 16309, "Drakefire Amulet", nil, ony},
    {"City of Dalaran", "Sewer gate", 277507, "Dalaran Sewer Key", nil, sewer},
    {"Scarlet Monastery", "Wing key", 7146, "The Scarlet Key", "Doan's Strongbox in Library"},
    {"Gnomeregan", "Shortcut", 6893, "Workshop Key", "Electrocutioner 6000"},
    {"Uldaman", "Inner door", 7733, "Staff of Prehistoria", "Combine the shaft and medallion"},
    {"Krol'dok Stronghold", "Shortcut", 267089, "Krol'dok Compound Key", nil, compound},
    {"Zul'Farrak", "Summon", 9240, "Mallet of Zul'Farrak", "Summon Gahz'rilla at the gong"},
    {"Maraudon", "Shortcut", 17191, "Scepter of Celebras",
        {{7044, "Legends of Maraudon"}, {7046, "The Scepter of Celebras"}}},
    {"Blackrock Depths", "Inner doors", 11000, "Shadowforge Key",
        {{3801, "Talk to Franclorn as a ghost"}, {3802, "Dark Iron Legacy in BRD"}}},
    {"BRD prison", "Cell key", 11140, "Prison Cell Key", "High Interrogator Gerstahn"},
    {"Dire Maul", "Wing key", 18249, "Crescent Key", "Chase Pusillin in Dire Maul East"},
    {"Upper Blackrock Spire", "Wing key", 12344, "Seal of Ascension",
        {{4742, "Vaelan in LBRS for the gems"}, {4743, "Forge the seal with Emberstrife"}}},
    {"Scholomance", "Door key", 13704, "Skeleton Key", nil, scholo},
    {"Stratholme", "Shortcut", 12382, "Key to the City", "Magistrate Barthilas"},
    {"Vord'anaar Prison", "Inner door", 277136, "Brooch of the Wardens",
        {{96265, "Take the gemstone to Thera"}, {96266, "Bring bars, essence and filigree to Thera"}}},
}
local shards = {277172, 277175, 277174, 277178, 277179}

function ns.Chains(c)
    local out={}
    for _,d in ipairs(catalog) do
        local steps=d[6] and d[6][c.faction] or d[5]
        if type(steps)=="table" then
            out[#out+1]={name=d[1],item=d[3],steps=steps,kind=d[2]}
        end
    end
    local found={}
    for _,v in pairs(c.story or {}) do found[#found+1]=v end
    table.sort(found,function(a,b) return a.name<b.name end)
    for _,v in ipairs(found) do out[#out+1]=v end
    return out
end

-- Invoked only by the live collector. Offline alts retain their own saved rows.
local function questState(c)
    local done, live = {}, {}
    for _, id in ipairs(c.completed or {}) do done[id] = true end
    for _, quest in ipairs(c.active or {}) do live[quest.id] = quest end
    local read = C_QuestLog and C_QuestLog.IsQuestFlaggedCompleted
    local function flag(id)
        if done[id] then return true end
        if c.completed then return false end
        if read then
            local ok, value = pcall(read, id)
            if ok and (not issecretvalue or not issecretvalue(value)) and type(value) == "boolean" then
                return value
            end
        end
    end
    return flag, live
end

local function ownership(a, b)
    local items = {}
    for _, entry in ipairs(a or {}) do items[entry.id] = true end
    for _, entry in ipairs(b or {}) do items[entry.id] = true end
    return items
end

local function evaluate(def, c, held, bank, flag, live)
    local id, item = def[3], def[4]
    if held[id] then
        if id == 16309 then return "Attuned", "Carry Drakefire Amulet for entry", 1 end
        return "Carried", item, 1
    end
    if bank[id] then return "Bank record", "Retrieve " .. item end
    local steps = def[5]
    if def[6] then steps = def[6][c.faction] end
    if not steps then return "Check faction", item end
    if type(steps) == "string" then
        return c.bags and "Not seen" or "Unknown", item .. " - " .. steps
    end

    local count, missing, active, unknown = 0, nil, nil, false
    for _, step in ipairs(steps) do
        local finished = flag(step[1])
        if finished then
            count = count + 1
        else
            if finished == nil then unknown = true end
            if not missing then missing = step end
            local current = live[step[1]]
            if current and (not active or current.done) then active = current end
        end
    end
    -- A turned-in quest does not prove the amulet or key is still carried.
    if flag(steps[#steps][1]) then
        if id == 277507 then return "Check key", "Heart of Disruption at Modera" end
        return "Quest done", "Check for " .. item
    end
    if id == 277136 and not active and count == 0 then
        if held[277154] or bank[277154] then return "Gem found", "Take the Corrupted Gemstone to Thera" end
        if not c.bags then return "Unknown", item end
        local seen = 0
        for _, part in ipairs(shards) do
            if held[part] or bank[part] then seen = seen + 1 end
        end
        return seen .. "/5 seen", "Barrow shards in bags and bank records", seen / #shards
    end
    local fraction
    if not unknown then fraction = count / #steps end
    if active then
        return active.done and "Turn in" or "Active", active.title or item, fraction
    end
    if unknown or not missing then return "Unknown", item end
    return count .. "/" .. #steps .. " quests", missing[2], fraction
end

function ns.Access(c)
    local flag, live = questState(c)
    local held, bank = ownership(c.bags, c.gear), ownership(c.bank)
    local rows = {}
    for _, def in ipairs(catalog) do
        local status, detail, progress = evaluate(def, c, held, bank, flag, live)
        rows[#rows+1] = {name=def[1], kind=def[2], status=status, detail=detail, progress=progress}
    end
    rows[#rows+1] = {name="The Barrow Deeps", kind="Raid entry", status="No attune",
        detail="Level 60, 10 players. Inner prison uses a brooch."}
    rows[#rows+1] = {name="Hyjal Summit", kind="Raid entry", status="No attune",
        detail="Level 60, 20 players. No entry quest."}
    return rows
end

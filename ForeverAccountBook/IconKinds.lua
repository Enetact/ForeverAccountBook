-- Icon hints only. Item IDs, links, tooltip data and equipment decisions stay native.
local _,ns=...
local known={}
local function group(kind,ids)
    for _,id in ipairs(ids) do known[id]=kind end
end

-- GatherData, Farming and Fieldwork. Some Classic item records expose only
-- broad trade goods classes, especially for metal, stone and enchanting mats.
group("herb",{765,785,2447,2449,2450,2452,2453,3355,3356,3357,3358,3369,3818,3819,
    3820,3821,4625,8153,8831,8836,8838,8839,8845,8846,13463,13464,13465,13466,13467,13468})
group("ore",{2770,2771,2772,2775,2776,3858,7911,10620,11370})
group("stone",{2835,2836,2838,7912,12365})
group("material",{2840,2841,2842,3575,3576,3577,3685,3859,3860,6037,11371,12359,12360})
group("gem",{3864,7909,12363})
group("cloth",{2589,2592,3182,4306,4338,14047})
group("leather",{2318,2319,4234,4304,8170,15417})
group("fish",{6289,6291,6308,6358,6359,6362,6522,13422,13754,13755,13756,13758,13759,13760,13888})
group("meat",{1081,2672,12208})
group("dust",{10940,11083,11137,11176,16204})
group("shard",{11138,14343,14344})
group("essence",{7076,7078,11174,16202,16203})
group("elemental",{7068,7070})

-- Planner, professions, reputation supplies and dungeon keys.
group("heal",{118,858,929,1710,3928,13446})
group("mana",{2455,3385,3827,6149,13444})
group("potion",{2459,13455,13456,13457,13458,13459,13461,250937,250943})
group("elixir",{2454,2457,2458,3382,3383,3388,3389,3390,3391,3825,3828,5997,
    8949,9155,13445,13447,13452,13453,13454})
group("flask",{13510,13511,13512,13513})
group("vial",{3371,3372,8925})
group("bandage",{1251,2581,3530,3531,6450,6451,8544,8545,14529,14530,20232,20234,20235,20237,20243,20244})
group("food",{4602,13724,13810,20222,20223,20224,20225,20226,20227})
group("drink",{8766,12820,13813,227813})
group("key",{6893,7146,11000,11140,12382,13704,18249,267089,277507})
group("candle",{17028,17029})
known[6948]="hearthstone"

-- Index by an actual equipment slot only. Never pass a container position here.
local slots={"head","neck","shoulder","shirt","chest","belt","legs","feet","wrist","hands",
    "ring","ring","trinket","trinket","back","mainhand","offhand","ranged","tabard"}
local locations={
    INVTYPE_HEAD="head",INVTYPE_NECK="neck",INVTYPE_SHOULDER="shoulder",INVTYPE_BODY="shirt",
    INVTYPE_CHEST="chest",INVTYPE_ROBE="chest",INVTYPE_WAIST="belt",INVTYPE_LEGS="legs",
    INVTYPE_FEET="feet",INVTYPE_WRIST="wrist",INVTYPE_HAND="hands",INVTYPE_FINGER="ring",
    INVTYPE_TRINKET="trinket",INVTYPE_CLOAK="back",INVTYPE_HOLDABLE="offhand",INVTYPE_SHIELD="shield",
    INVTYPE_RANGED="ranged",INVTYPE_RANGEDRIGHT="ranged",INVTYPE_THROWN="ranged",INVTYPE_RELIC="ranged",
    INVTYPE_WEAPON="weapon",INVTYPE_WEAPONMAINHAND="mainhand",INVTYPE_2HWEAPON="weapon",
    INVTYPE_WEAPONOFFHAND="offhand",INVTYPE_TABARD="tabard",INVTYPE_BAG="bag",INVTYPE_QUIVER="bag"
}
local classes={[0]="consumable",[1]="bag",[2]="weapon",[3]="gem",[4]="armor",[5]="reagent",
    [7]="material",[9]="recipe",[10]="currency",[11]="bag",[12]="quest",[13]="key"}
local subtypes={
    [0]={[1]="potion",[2]="elixir",[3]="flask",[4]="scroll",[5]="food",[7]="bandage"},
    [2]={[0]="axe",[1]="axe",[2]="bow",[3]="ranged",[4]="mace",[5]="mace",[7]="sword",
        [8]="sword",[10]="staff",[15]="dagger",[16]="ranged",[18]="ranged",[19]="wand"},
    [4]={[6]="shield"},
    [7]={[5]="cloth",[6]="leather",[9]="herb",[10]="elemental"}
}

local function public(v)
    return not issecretvalue or not issecretvalue(v)
end
local function instant(fn,id)
    if type(fn)~="function" then return end
    local ok,result,_,_,loc,_,class,sub=pcall(fn,id)
    if not ok or not public(result) or result~=id then return end
    -- The second and third return values are localized labels.
    if not public(loc) then loc=nil end
    if not public(class) then class=nil end
    if not public(sub) then sub=nil end
    local types=subtypes[class]
    local kind=types and types[sub] or locations[loc] or classes[class]
    return kind,type(loc)=="string" and type(class)=="number" and type(sub)=="number"
end

-- Bounded session cache. A missing result can become available a frame later.
local ids,kinds={},{}
function ns.IconKind(id,slot)
    local fallback=public(slot) and slots[slot] or nil
    if not public(id) or type(id)~="number" or not (id>0 and id<=2147483647 and id%1==0) then return fallback end
    if known[id] then return known[id] end
    local i=id%512+1
    if ids[i]==id then return kinds[i] end
    local api=type(C_Item)=="table" and C_Item.GetItemInfoInstant
    local kind,complete=instant(api,id)
    if not kind and GetItemInfoInstant~=api then kind,complete=instant(GetItemInfoInstant,id) end
    if complete and kind then ids[i],kinds[i]=id,kind end
    return kind or fallback
end

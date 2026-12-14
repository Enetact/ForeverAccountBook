-- Read only results already exposed by the player's open game windows.
local _,ns=...
local I,A,Q=C_Item or {},C_AuctionHouse or {},C_QuestLog or {}
local time=GetServerTime or time or function() return 0 end
local trap=ns.Trap or function(_,fn,...) return pcall(fn,...) end
local function public(x)
    if issecretvalue and issecretvalue(x) then return nil end
    return x
end
local function read(fn,...)
    if type(fn)~="function" then return end
    local ok,a,b,c,d,e,f,g,h,i,j,k,l,m=pcall(fn,...)
    if not ok then return end
    return public(a),public(b),public(c),public(d),public(e),public(f),public(g),
           public(h),public(i),public(j),public(k),public(l),public(m)
end
local function num(x) if type(public(x))=="number" and x>=0 and x<1e18 then return x end end
local function txt(x) if type(public(x))=="string" and x~="" then return x end end
local function asTable(x) if type(public(x))=="table" then return x end end
local function player()
    local db=ForeverAccountBookDB
    return db and db.characters and db.characters[ns.key]
end
local function age(at)
    if not at then return "never" end
    local s=math.max(0,time()-at)
    if s<60 then return "now" end
    if s<3600 then return math.floor(s/60).."m ago" end
    if s<86400 then return math.floor(s/3600).."h ago" end
    return math.floor(s/86400).."d ago"
end
local function fromLink(link)
    if txt(link) then return tonumber(link:match("item:(%d+)")) end
end

local slots={HEAD=1,NECK=2,SHOULDER=3,CHEST=5,ROBE=5,WAIST=6,LEGS=7,FEET=8,
    WRIST=9,HAND=10,FINGER=11,TRINKET=13,CLOAK=15,WEAPON=16,WEAPONMAINHAND=16,
    ["2HWEAPON"]=16,WEAPONOFFHAND=17,HOLDABLE=17,SHIELD=17,RANGED=18,
    RANGEDRIGHT=18,THROWN=18,RELIC=18}
local function slotID(loc)
    return loc and slots[loc:gsub("^INVTYPE_","")]
end
ns.EquipSlot=slotID
local function base(s) return s==12 and 11 or s==14 and 13 or s end
local function fits(v,s)
    return not s or base(v.slot)==base(s) or (s==17 and v.invType=="INVTYPE_WEAPON")
end
local function equip(v)
    local id=v.id or fromLink(v.link)
    if not id or id<1 then return end
    local item=v.link or id
    local _,_,_,loc,_,cl,sub=read(I.GetItemInfoInstant or GetItemInfoInstant,item)
    if loc=="" then return end
    local ref=ns.CatalogByID and ns.CatalogByID(id)
    local name,link,quality,req
    if read(I.IsItemDataCachedByID,id)~=false then
        local a,b,d,_,e,_,_,_,f,_,_,g,h=read(I.GetItemInfo or GetItemInfo,item)
        name,link,quality,req=txt(a),txt(b),num(d),num(e)
        loc,cl,sub=txt(loc) or txt(f),num(cl) or num(g),num(sub) or num(h)
    end
    loc=txt(loc) or v.invType or (ref and ref.invType)
    v.slot=slotID(loc) or v.slot or (ref and ref.slot)
    if not v.slot then return end
    v.id,v.invType=id,loc
    v.twoHand=loc=="INVTYPE_2HWEAPON" or v.twoHand
    v.classID=num(cl) or v.classID or (ref and ref.classID)
    v.subClassID=num(sub) or v.subClassID or (ref and ref.subClassID)
    v.name=v.name or name or (ref and ref.name)
    v.quality=v.quality or quality or (ref and ref.quality)
    v.level=v.level or req or (ref and ref.level)
    if not v.random then v.link=v.link or link end
    -- Static stats stay in the catalog, never in a character's saved offers.
    if ref and ref.random then v.random=true end
    if v.level and v.name then return v end
end

-- Bound per character and replace older observations of the same offer.
local function merge(c,key,batch,limit,replace)
    local now=time()
    c.offers=c.offers or {}
    local out,seen={},{}
    local function keep(v)
        if not v or #out>=limit or (v.expires and v.expires<=now) then return end
        local k=v.key or (v.id.."@"..v.where)
        if not seen[k] then
            seen[k]=true
            out[#out+1]=v
        end
    end
    for _,v in ipairs(batch) do keep(v) end
    for _,v in ipairs((c.offers[key] or {}).rows or {}) do
        if not replace(v) then keep(v) end
    end
    c.offers[key]={at=now,rows=out}
end

local function keyFields(key)
    if not asTable(key) then return end
    local id=num(key.itemID)
    if id then
        local suffix=public(key.itemSuffix)
        if type(suffix)~="number" then suffix=0 end
        return id,id..":"..suffix..":"..(num(key.itemLevel) or 0),suffix~=0
    end
end
local function auctionRow(key,r,detail)
    local id,k,variant=keyFields(key)
    if not id or public(r.containsOwnerItem)~=false then return end
    if detail and public(r.containsAccountItem)~=false then return end
    local price=detail and num(r.buyoutAmount) or (not detail and num(r.minPrice))
    local quantity=detail and num(r.quantity) or (not detail and num(r.totalQuantity))
    local left=num(r.timeLeftSeconds) or 1800
    if not price or price==0 or not quantity or quantity==0 or left==0 then return end
    local now=time()
    return equip({id=id,key=k,variant=variant,random=variant,link=txt(r.itemLink),price=price,
        level=num(read(A.GetItemKeyRequiredLevel,key)),source="Auction",where="Auction House",
        extra=detail and "Observed buyout" or "Browse minimum, check seller and buyout",
        detail=detail,at=now,expires=now+math.min(left,1800)})
end
local function auction(c,key)
    local batch,refreshed={},{}
    if key then
        local _,k=keyFields(key)
        local n=num(read(A.GetNumItemSearchResults,key))
        if not k or not n then return end
        refreshed[k]=true
        local best
        local quotes=ns.MarketObserve and {}
        for i=1,math.min(n,300) do
            local r=asTable(read(A.GetItemSearchResultInfo,key,i))
            if r then
                if quotes then quotes[#quotes+1]=r end
                local v=auctionRow(key,r,true)
                if v and (not best or v.price<best.price) then best=v end
            end
        end
        if quotes and (#quotes>0 or n==0) then trap("Market item",ns.MarketObserve,c,key,quotes) end
        batch[1]=best
    else
        local list=asTable(read(A.GetBrowseResults))
        if not list then return end
        for i=1,math.min(#list,300) do
            local r=asTable(list[i])
            if r then
                local _,k=keyFields(r.itemKey)
                if k then
                    refreshed[k]=true
                    batch[#batch+1]=auctionRow(r.itemKey,r,false)
                end
            end
        end
    end
    merge(c,"auction",batch,160,function(v) return refreshed[v.key] end)
end

local function merchant(c)
    local n=num(read(GetMerchantNumItems))
    if not n then return end
    local now,batch=time(),{}
    local npc=txt(read(UnitName,"npc")) or "Merchant"
    local where=npc.." • "..(txt(read(GetRealZoneText)) or "location unknown")
    for i=1,math.min(n,250) do
        local link=txt(read(GetMerchantItemLink,i))
        local info=asTable(read((C_MerchantFrame or {}).GetItemInfo,i))
        if not info and GetMerchantItemInfo then
            local name,_,p,_,count,_,extended=read(GetMerchantItemInfo,i)
            if name then info={name=name,price=p,numAvailable=count,hasExtendedCost=extended} end
        end
        if info and public(info.numAvailable)~=0 then
            local special=public(info.hasExtendedCost) or num(info.currencyID) and info.currencyID>0
            local price=num(info.price)
            batch[#batch+1]=equip({id=fromLink(link) or num(read(GetMerchantItemID,i)),link=link,
                name=txt(info.name),price=price and price>0 and price or nil,source="Vendor",where=where,
                extra=special and "Check token or currency cost" or "Verify current stock and requirements",
                at=now,expires=now+604800})
        end
    end
    merge(c,"vendor",batch,120,function(v) return v.where==where end)
end

local dialog,turnedIn=nil,{}
local function reward(out,id,title,kind,count,visible)
    local getter=kind=="choice" and GetQuestLogChoiceInfo or GetQuestLogRewardInfo
    for i=1,math.min(count or 0,20) do
        local name,_,quality,usable,itemID,link
        if visible then
            name,_,_,quality,usable,itemID=read(GetQuestItemInfo,kind,i)
            link=txt(read(GetQuestItemLink,kind,i))
        else
            name,_,_,quality,usable,itemID=read(getter,i,id)
            link=txt(read(GetQuestLogItemLink,kind,i,id))
        end
        if usable~=false then
            out[#out+1]=equip({id=fromLink(link) or num(itemID),link=link,name=txt(name),quality=num(quality),
                source="Quest",questID=id,where=title or ("Quest #"..id),at=time(),
                extra=(visible and "Quest window" or "Quest log")..(kind=="choice" and " • choose one" or " • reward")})
        end
    end
end
local function showQuest(c)
    dialog=nil
    local id=num(read(GetQuestID))
    if not id or id==0 then return end
    local title=txt(read(GetTitleText))
    local out={}
    reward(out,id,title,"choice",num(read(GetNumQuestChoices)),true)
    reward(out,id,title,"reward",num(read(GetNumQuestRewards)),true)
    dialog={owner=c,rows=out}
end
local function logRewards(c)
    if not (GetNumQuestLogRewards or GetNumQuestLogChoices) then return end
    local out={}
    local function collect(id,title)
        if id and id>0 and not turnedIn[id] then
            reward(out,id,title,"reward",num(read(GetNumQuestLogRewards,id)))
            reward(out,id,title,"choice",num(read(GetNumQuestLogChoices,id,false)))
        end
    end
    local n=num(read(Q.GetNumQuestLogEntries))
    if n and Q.GetInfo then
        for i=1,math.min(n,250) do
            local q=asTable(read(Q.GetInfo,i))
            if q and not public(q.isHeader) and not public(q.isHidden) then collect(num(q.questID),txt(q.title)) end
        end
    else
        for _,q in ipairs(c.active or {}) do collect(q.id,q.title) end
    end
    c.offers=c.offers or {}
    c.offers.quest={at=time(),rows=out}
end

-- Preserve useful raid slots when a character has never cached the item.
local locations={Head="HEAD",Neck="NECK",Shoulder="SHOULDER",Chest="CHEST",Waist="WAIST",Legs="LEGS",
    Feet="FEET",Wrist="WRIST",Hands="HAND",Finger="FINGER",Trinket="TRINKET",Back="CLOAK",
    ["Main Hand"]="WEAPONMAINHAND",["Off Hand"]="WEAPONOFFHAND",["One-Hand"]="WEAPON",
    ["Two-Hand"]="2HWEAPON",["Held In Off-hand"]="HOLDABLE",Shield="SHIELD",Ranged="RANGED",
    Thrown="THROWN",Relic="RELIC"}
local armor={Cloth=1,Leather=2,Mail=3,Plate=4,Shield=6,Libram=7,Totem=9}
local weapons={Axe=0,Bow=2,Mace=4,Polearm=6,Sword=7,Staff=10,["Fist Weapon"]=13,Dagger=15,Thrown=16,Wand=19}
local function raidSlot(v,label)
    for key,loc in pairs(locations) do
        if label==key or label:sub(-#key-1)==" "..key then
            v.invType,v.slot="INVTYPE_"..loc,slots[loc]
            local prefix=label==key and key or label:sub(1,-#key-2)
            local sub=weapons[prefix]
            if sub then
                if loc=="2HWEAPON" and (sub==0 or sub==4 or sub==7) then sub=sub+1 end
                v.classID,v.subClassID=2,sub
            elseif armor[prefix] or v.slot<16 or v.slot==17 then
                v.classID,v.subClassID=4,armor[prefix] or 0
            end
            return true
        end
    end
end
local function guideItems(c,ceiling,slot,add,source)
    for _,d in ipairs((not source or source=="Raid") and ns.LootData or {}) do
        if d.raid and (d.min or 0)<=ceiling then
            for _,b in ipairs(d.bosses or {}) do
                for _,item in ipairs(b.items or {}) do
                    local v={id=item.id,name=item.name,quality=item.quality,level=item.level,source="Raid",
                        where=d.name.." • "..b.name,extra="Raid atlas • "..(d.players or "?").." players"}
                    if raidSlot(v,item.slot or "") and fits(v,slot) then add(equip(v)) end
                end
            end
        end
    end
    for _,f in ipairs((not source or source=="Reputation") and ns.Rewards or {}) do
        if f.side=="Neutral" or f.side==c.faction then
            local standing
            for _,r in ipairs(c.reps or {}) do
                if (f.id and r.id==f.id) or r.name==f.name then standing=r.reaction end
            end
            for _,item in ipairs(f.items or {}) do
                local rank=_G["FACTION_STANDING_LABEL"..item.rank] or "Rank "..item.rank
                local state=standing and (standing>=item.rank and "rank met" or "rank needed") or "standing unknown"
                add(equip({id=item.id,name=item.name,source="Reputation",where=f.name,
                    extra=rank.." • "..state..", verify vendor availability"}))
            end
        end
    end
end

local craftCache={}
local function crafts(c)
    local book=c.trade and c.trade.book
    if not book then return {} end
    local at=math.floor(time()/60)
    if craftCache.owner~=c or craftCache.at~=at then craftCache={owner=c,at=at,professions={}} end
    local rows={}
    for name,p in pairs(book) do
        local cache=craftCache.professions[name]
        if not cache or cache.snapshot~=p then
            cache={snapshot=p,items={}}
            for _,r in ipairs(p.rows or {}) do
                if r.output then
                    local v=equip({id=r.output,source="Craft",where=name,at=p.at,extra="Observed recipe • "..r.name})
                    if v then cache.items[#cache.items+1]=v end
                end
            end
            craftCache.professions[name]=cache
        end
        for _,v in ipairs(cache.items) do rows[#rows+1]=v end
    end
    return rows
end
local function doneQuests(c)
    local done={}
    for _,id in ipairs(c.completed or {}) do done[id]=true end
    if c==player() then for id in pairs(turnedIn) do done[id]=true end end
    return done
end
local function observed(c,add,source)
    if dialog and dialog.owner==c and (not source or source=="Quest") then
        for _,v in ipairs(dialog.rows) do add(v) end
    end
    for _,k in ipairs({"quest","auction","vendor"}) do
        local snapshot=c.offers and (not source or source:lower()==k) and c.offers[k]
        for _,v in ipairs(snapshot and snapshot.rows or {}) do add(v) end
    end
    if not source or source=="Craft" then
        for _,v in ipairs(crafts(c)) do add(v) end
    end
end
function ns.SourceItems(c,ceiling,slot,source,floor)
    local rows,seen={},{}
    if not c then return rows end
    ceiling=ceiling or c.level or 60
    local now,done=time(),doneQuests(c)
    local function add(v,shared)
        if not v or (source and v.source~=source) or not v.level or v.level>ceiling or
           (floor and v.level<floor) or not fits(v,slot) then return end
        if (v.expires and v.expires<=now) or (v.questID and done[v.questID]) then return end
        local keys=seen[v.id]
        if keys or not shared then
            local key=v.source.."@"..(v.key or v.id).."@"..(v.questID or v.where or "")
            if keys and keys[key] then return end
            if not shared then
                keys=keys or {}
                keys[key]=true
                seen[v.id]=keys
            end
        end
        -- Catalog entries are immutable and already indexed by class and faction.
        if shared then rows[#rows+1]=v return end
        local row={}
        for k,value in pairs(v) do row[k]=value end
        local ref=ns.CatalogByID and ns.CatalogByID(v.id)
        if ref and not v.random then row.stats=ref.stats end
        if row.at then row.extra=(row.extra or "").." • "..age(row.at) end
        rows[#rows+1]=row
    end
    observed(c,add,source)
    guideItems(c,ceiling,slot,add,source)
    if ns.CatalogItems and source~="Auction" then
        for _,v in ipairs(ns.CatalogItems(c,ceiling,slot,source,floor) or {}) do add(v,true) end
    end
    return rows
end
function ns.SourceStatus(c)
    local rows,counts,latest={}, {}, {}
    local now,done=time(),doneQuests(c)
    observed(c,function(v)
        if (v.expires and v.expires<=now) or (v.questID and done[v.questID]) then return end
        counts[v.source]=(counts[v.source] or 0)+1
        latest[v.source]=math.max(latest[v.source] or 0,v.at or 0)
    end)
    for _,p in pairs(c.trade and c.trade.book or {}) do
        latest.Craft=math.max(latest.Craft or 0,p.at or 0)
    end
    local function status(name,key,note)
        local t=c.offers and c.offers[key]
        local at=math.max(latest[name] or 0,t and t.at or 0)
        rows[#rows+1]={name=name.." equipment",value=tostring(counts[name] or 0),
            kind=at>0 and age(at) or "Unseen",note=note}
    end
    status("Quest","quest","Active log and open quest window. Choices are alternatives.")
    status("Craft","craft","Open each profession to refresh known equipment recipes.")
    status("Auction","auction","Browse gear at the AH. Prices expire within 30m. Check seller and stock.")
    status("Vendor","vendor","Open a merchant to refresh offers. Observations expire after 7 days.")
    local raids=0
    for _,d in ipairs(ns.LootData or {}) do if d.raid then raids=raids+1 end end
    rows[#rows+1]={name="Raid atlas",kind="Guide",value=tostring(raids),note="Raid locations from the bundled atlas."}
    rows[#rows+1]={name="Faction rewards",kind="Guide",value=tostring(#(ns.Rewards or {})),note="Factions in the guide. Verify rank and vendor stock."}
    rows[#rows+1]={name="Item catalog",kind="Guide",value=ns.CatalogItems and "Loaded" or "Unavailable",note="Bundled equipment sources. Check current requirements in game."}
    return rows,"Observed equipment before class and level filters. Prices may change."
end

local ahOpen,vendorOpen,pending=false,false,false
local function changed()
    if ns.Insights then ns.Insights.invalidate() end
    if ns.Changed then trap("Sources refresh",ns.Changed) end
end
local function updateLog()
    pending=false
    local c=player()
    if c then trap("Quest offers",logRewards,c) changed() end
end
local function event(_,e,arg)
    if e=="AUCTION_HOUSE_SHOW" then ahOpen=true return end
    if e=="AUCTION_HOUSE_CLOSED" then ahOpen=false return end
    if e=="MERCHANT_CLOSED" then vendorOpen=false return end
    if e=="MERCHANT_SHOW" then vendorOpen=true end
    local c=player()
    if not c then return end
    if e=="QUEST_LOG_UPDATE" or e=="PLAYER_ENTERING_WORLD" or e=="PLAYER_LOGIN" then
        if not pending then
            pending=true
            if C_Timer and C_Timer.After then C_Timer.After(.55,updateLog) else updateLog() end
        end
        return
    elseif e=="QUEST_DETAIL" or e=="QUEST_COMPLETE" then trap("Quest choices",showQuest,c)
    elseif e=="QUEST_FINISHED" or e=="QUEST_TURNED_IN" then
        dialog=nil
        if e=="QUEST_TURNED_IN" and num(arg) then turnedIn[arg]=true end
    elseif vendorOpen and (e=="MERCHANT_SHOW" or e=="MERCHANT_UPDATE") then trap("Vendor offers",merchant,c)
    elseif ahOpen and (e=="AUCTION_HOUSE_BROWSE_RESULTS_UPDATED" or e=="AUCTION_HOUSE_BROWSE_RESULTS_ADDED") then
        trap("Auction offers",auction,c)
    elseif ahOpen and (e=="ITEM_SEARCH_RESULTS_UPDATED" or e=="ITEM_SEARCH_RESULTS_ADDED") and asTable(arg) then
        trap("Auction listings",auction,c,arg)
    elseif ahOpen and (e=="COMMODITY_SEARCH_RESULTS_UPDATED" or e=="COMMODITY_SEARCH_RESULTS_ADDED")
       and ns.MarketCommodities and num(arg) then
        trap("Market commodity",ns.MarketCommodities,c,arg)
    else return end
    changed()
end
local listener=CreateFrame("Frame")
listener:SetScript("OnEvent",event)
for _,e in ipairs({"AUCTION_HOUSE_SHOW","AUCTION_HOUSE_CLOSED","AUCTION_HOUSE_BROWSE_RESULTS_UPDATED",
    "COMMODITY_SEARCH_RESULTS_UPDATED","COMMODITY_SEARCH_RESULTS_ADDED",
    "AUCTION_HOUSE_BROWSE_RESULTS_ADDED","ITEM_SEARCH_RESULTS_UPDATED","ITEM_SEARCH_RESULTS_ADDED",
    "MERCHANT_SHOW","MERCHANT_UPDATE","MERCHANT_CLOSED","QUEST_LOG_UPDATE","QUEST_DETAIL","QUEST_COMPLETE",
    "QUEST_FINISHED","QUEST_TURNED_IN","PLAYER_ENTERING_WORLD","PLAYER_LOGIN"}) do
    pcall(listener.RegisterEvent,listener,e)
end

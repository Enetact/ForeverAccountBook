-- Destination-first views of the slot finder. Never mutate its shared rows.
local _,ns=...
local G,I,J,Q,P=ns.Gear,ns.Insights,ns.Journey,ns.Guide,ns.Planner
local T={}
ns.Itinerary=T
local chosen=setmetatable({},{__mode="k"})
local focused=setmetatable({},{__mode="k"})
local cache
local row=Q.row
local function go(t,m,d,b) return function() ns.Navigate(t,m,d,b) end end
local function points(x) return (string.format("+%.2f",x):gsub("0$",""):gsub("%.0$","")) end
local function usable(n) return type(n)=="number" and n==n and math.abs(n)<1e9 end
local function hasText(s) return type(s)=="string" and s~="" and s~="Unassigned" and s~="Unknown" end
local function meta(id) return ns.CatalogByID and ns.CatalogByID(id) end
local function tracked(c,id) return J.tracked(c,id) or (c.bookFav and c.bookFav[id]) end
local function track(c,r)
    I.track(c,r)
    cache=nil
end
local instances,byItem={},{}
for _,d in ipairs(ns.LootData or {}) do
    instances[d.name]=d
    for _,b in ipairs(d.bosses) do
        for _,v in ipairs(b.items) do
            local all=byItem[v.id] or {}
            all[#all+1]={d=d,b=b}
            byItem[v.id]=all
        end
    end
end
-- One ID can be on several loot tables. Only select a specific encounter
-- when it matches the candidate source or is unambiguous within the instance.
local function instance(r,location)
    local source,ref,ambiguous
    for _,entry in ipairs(byItem[r.id] or {}) do
        local d,b=entry.d,entry.b
        if (d.raid and "Raid" or "Dungeon")==r.source then
            if location:find(d.name,1,true)==1 then
                source=d
                if location:find(b.name,1,true) then return d,b end
            end
            if ref then ambiguous=true else ref=entry end
        end
    end
    if source then return source end
    if ref and not ambiguous then return ref.d,ref.b end
    local name=location:match("^(.-)%s+•") or location:match("^(.-) / ") or location
    local exact=instances[name]
    if exact and (exact.raid and "Raid" or "Dungeon")==r.source then return exact end
end
local function hostile(c,d)
    return d and (c.faction=="Alliance" and d.zone=="Orgrimmar"
        or c.faction=="Horde" and (d.zone=="Stormwind City" or d.zone=="Ironforge"))
end
local function allowedDungeon(c,d)
    return d and not hostile(c,d) and (not d.min or c.level>=d.min)
end
local function fits(c,r,filter)
    if not r.id or not G.labels[r.slot] or r.verdict~="Upgrade" or not usable(r.gain) or r.gain<=0
        or not usable(r.score) or not usable(r.oldScore) or not usable(r.level) or r.level<0 or r.level>c.level then return end
    if filter=="Tracked" and not tracked(c,r.id) then return end
    if filter=="Unowned" and (r.source=="Owned" or G.inventory(c).quantities[r.id]) then return end
    return true
end
local function quest(c,ctx,x)
    local id=x.r.questID
    if not id or (ctx.done[id] and not ctx.live[id]) then return end
    local q=Q.quest(ctx,id)
    local live=ctx.live[id]
    if not Q.allowed(c,q) or (q.min or 0)>c.level or (q.max and q.max>0 and q.max<c.level) then return end
    if not live and (q.event or q.observed==false) then return end
    local d=instances[q.zone]
    if d and not allowedDungeon(c,d) or q.kind=="raid" and c.level<60 then return end
    local first=Q.root(ctx,q)
    if not Q.allowed(c,first) or (first.min or 0)>c.level or (first.max and first.max>0 and first.max<c.level) then return end
    local zone=hasText(q.zone) and q.zone or nil
    if not zone and not live then return end
    local state=Q.state(ctx,q)
    local hard=state=="Check branches" or state=="Check rep" or state=="Starts on item" or first.id~=id
        or (q.level or 0)>c.level+3 or q.kind=="raid" or q.kind=="dungeon" or q.kind=="elite"
    x.first=first;x.q=q;x.state=state;x.d=d
    x.tier=live and (live.done and 5 or 4) or hard and 1 or 3
    x.source=(live and live.title) or q.name
    return "Quest",zone or "Active quest log",2
end
local function skill(c,name)
    for _,s in ipairs(c.skills or {}) do if s.name==name then return s.rank end end
end
local function destination(c,ctx,x)
    local r=x.r
    local s,where=r.source,r.location or r.note or ""
    x.source=where
    if s=="Quest" then return quest(c,ctx,x) end
    if s=="Dungeon" or s=="Raid" then
        local d,b=instance(r,where)
        if not allowedDungeon(c,d) then return end
        x.d=d;x.b=b;x.tier=d.raid and 1 or 3
        x.source=b and b.name or where
        return s,d.name,3
    end
    if s=="Owned" then
        local q=G.inventory(c).quantities[r.id]
        if not q then return end
        if q.bags>0 then x.tier=5;return s,"Your bags",4 end
        if q.bank>0 then x.tier=4;return s,"Personal bank",4 end
        return
    end
    if s=="Auction" then
        if not r.price or r.price<=0 then return end
        x.price=r.price;x.tier=c.money and 3 or 1
        return s,"Auction house",4
    end
    if not hasText(where) then return end
    if s=="Craft" then
        local m=meta(r.id)
        local profession=m and m.profession or where:gsub(" %d+$","")
        local rank=skill(c,profession)
        local need=m and m.skillRank or tonumber(where:match(" (%d+)$"))
        if m and m.requiresProfession and c.skills and (not rank or need and rank<need) then return end
        x.tier=rank and (not need or rank>=need) and 2 or 1
        x.need=need
        return s,profession,4
    end
    if s=="Vendor" or s=="Reputation" or s=="PvP" then
        local m=meta(r.id)
        x.price=r.price
        if m and m.source==s then x.cost=m.cost end
        x.tier=s=="Vendor" and ((x.cost and c.reals) or (x.price and c.money)) and 2 or 1
        return s,where,4
    end
    -- A generic world drop with no concrete destination is not a trip.
    if s=="World" and not where:lower():find("world drop",1,true) and where~="World" and where~="Auction House" then
        x.tier=1
        return s,where,4
    end
end
local function better(a,b)
    if a.tier~=b.tier then return a.tier>b.tier end
    if a.r.gain~=b.r.gain then return a.r.gain>b.r.gain end
    if a.r.id~=b.r.id then return a.r.id<b.r.id end
    if a.r.questID~=b.r.questID then return (a.r.questID or 0)<(b.r.questID or 0) end
    return a.source<b.source
end
local function reservesBoth(r)
    if r.slot~=16 then return false end
    if r.twoHand~=nil then return r.twoHand end
    local m=meta(r.id)
    if m and m.twoHand~=nil then return m.twoHand end
    local loc=r.invType or (m and m.invType)
    if not loc and r.source=="Owned" then
        local _,_,_,typeID=G.read((C_Item or {}).GetItemInfoInstant or GetItemInfoInstant,r.id)
        loc=typeID
    end
    -- Without reliable handedness, do not promise an independent off-hand pick.
    return loc~="INVTYPE_WEAPONMAINHAND" and loc~="INVTYPE_WEAPON"
end
local function finalize(c,t)
    table.sort(t.all,better)
    local slots,quests,ids={},{},{}
    local gold,reals=c.money,c.reals
    local goal=0
    for _,x in ipairs(t.all) do
        local r=x.r
        local slot=r.slot
        local two=reservesBoth(r)
        if ids[r.id] then x.alt="Same item"
        elseif slots[slot] or (two and slots[17]) then x.alt="Shared slot"
        elseif quests[r.questID] then x.alt="Quest choice"
        elseif x.price and gold and x.price>gold or x.cost and reals and x.cost>reals then x.alt="Shared budget"
        else
            ids[r.id]=true;slots[slot]=true
            if two then slots[17]=true end
            if r.questID then quests[r.questID]=true end
            if gold and x.price then gold=gold-x.price end
            if reals and x.cost then reals=reals-x.cost end
            if tracked(c,r.id) or r.isTarget==true then goal=1 end
            t.picks[#t.picks+1]=x
        end
    end
    local best=t.picks[1]
    if not best then return end
    t.count=#t.picks;t.gain=best.r.gain
    t.near=c.zone and (c.zone==t.name or t.d and c.zone==t.d.zone)
    t.tier=best.tier
    -- Compare one strongest candidate with small, bounded planning bonuses.
    -- The index is used only for ordering. It is not a combined stat gain.
    t.rank=t.gain*(1+.06*math.min(4,t.count-1)+(t.near and .12 or 0)+.05*goal)
    t.note=best.r.name.."  •  "..points(t.gain).." pts  •  "..t.count..(t.count==1 and " pick" or " picks")
    return t
end
local function tripOrder(a,b)
    if a.tier~=b.tier then return a.tier>b.tier end
    if a.rank~=b.rank then return a.rank>b.rank end
    return a.key<b.key
end
local function filters(c)
    local slot=I.pref(c,"slot")
    local source=I.pref(c,"source")
    local filter=I.pref(c,"filter")
    if not G.labels[slot] then slot=nil end
    if source=="Any source" then source=nil end
    if filter~="Tracked" and filter~="Unowned" then filter=nil end
    return slot,source,filter
end
local function marks(c)
    local ids={}
    for _,v in ipairs(c.goals or {}) do if v.kind=="item" then ids[#ids+1]=v.id end end
    for id in pairs(c.bookFav or {}) do ids[#ids+1]=id end
    return table.concat(ids,",")
end
local function generate(c)
    if not c or not c.gear or not c.level or not G.upgradeProfile(c) then return {list={},map={}} end
    local slot,source,filter
    if focused[c] then slot,source,filter=filters(c) end
    local now=J.clock()
    local saved=marks(c)
    local a=cache
    -- Bound the trip cache to one character and one query. Even if the
    -- slot finder's own eight-entry cache is full, dashboard paints stay cheap.
    if a and a.owner==c and a.finder==I.cache and a.focus==filter and a.slot==slot and a.source==source and
        now>=a.at and now<a.untilTime and a.saved==saved and a.level==c.level and a.gear==c.gear and
        a.bags==c.bags and a.bank==c.bank and a.talents==c.talents and a.style==c.bookStyle and
        a.profile==c.bookProfile and a.plan==G.plan(c) and a.side==c.faction and a.class==c.class and
        a.done==c.completed and a.log==c.active and a.money==c.money and a.reals==c.reals and
        a.skills==c.skills and a.zone==c.zone then return a end
    local raw=I.candidates(c,slot,source)
    local ctx=Q.context(c,false)
    a={owner=c,finder=I.cache,at=now,untilTime=math.min(now+15,(I.cache.untilTime or now+15)+1),
        slot=slot,source=source,list={},map={},focus=filter,done=c.completed,log=c.active,level=c.level,
        gear=c.gear,bags=c.bags,bank=c.bank,talents=c.talents,style=c.bookStyle,profile=c.bookProfile,plan=G.plan(c),
        money=c.money,reals=c.reals,saved=saved,skills=c.skills,zone=c.zone,side=c.faction,class=c.class}
    for _,r in ipairs(raw) do
        if (not slot or slot==r.slot) and (not source or source==r.source) and fits(c,r,filter) then
            local x={r=r}
            local s,name,mode=destination(c,ctx,x)
            if s and (not x.price or not c.money or x.price<=c.money) and
                (not x.cost or not c.reals or x.cost<=c.reals) then
                local key=s.."|"..name
                local t=a.map[key]
                if not t then
                    t={owner=c,key=key,source=s,name=name,mode=mode,d=x.d,all={},picks={}}
                    a.map[key]=t
                end
                t.all[#t.all+1]=x
            end
        end
    end
    for _,t in pairs(a.map) do
        if finalize(c,t) then a.list[#a.list+1]=t else a.map[t.key]=nil end
    end
    table.sort(a.list,tripOrder)
    cache=a
    return a
end
function T.best(c) return generate(c).list[1] end
function T.open(c,trip)
    if not c then return end
    if not trip or trip.owner~=c then chosen[c]=nil;ns.Navigate(62,1);return end
    chosen[c]=trip.key
    ns.Navigate(63,1)
end

local certainty={"Check access","Check cost","Scout","Recorded","On hand"}
local function label(t)
    if t.source=="Quest" then
        local first=t.picks[1]
        if first.first.id~=first.q.id then return "Earlier quest" end
        return first.state
    end
    if t.source=="Owned" then return t.name=="Your bags" and "In bags" or "Bank record" end
    if t.d then return t.d.players and t.d.players.." players" or "Group" end
    if t.source=="Auction" then return "Check listing" end
    if t.source=="Craft" then return "Check recipe" end
    if t.source=="Vendor" then return "Check stock" end
    if t.source=="Reputation" or t.source=="PvP" then return "Check rank" end
    return certainty[t.tier]
end
local function open(c,t) return function() T.open(c,t) end end
local function setFocus(c)
    return function() focused[c]=not focused[c];cache=nil;chosen[c]=nil;return true end
end
local function list(c,m,a)
    local out={}
    local slot,source,filter=filters(c)
    local n=0
    if slot or source or filter or focused[c] then
        out[1]=row("Slot finder filters",(G.labels[slot] or "All slots").."  •  "..(source or "Any source").."  •  "..(filter or "Gains"),
            focused[c] and "Applied" or "Optional",focused[c] and "Clear" or "Apply",setFocus(c),134269)
    end
    for _,t in ipairs(a.list) do
        if m==1 or t.mode==m then
            n=n+1
            local r=row(t.name,t.note,t.source,label(t),open(c,t),t.d and 132620 or t.mode==2 and 134331 or 133784)
            r.extra="Top pick  •  "..t.picks[1].r.name.."  •  "..G.labels[t.picks[1].r.slot].."\n"..
                t.count.." picks and "..(#t.all-t.count).." alternatives. Benefits are individual estimates.\nClick to review the trip."
            local terms={}
            for _,x in ipairs(t.all) do terms[#terms+1]=x.r.name.." "..x.r.id end
            r.keywords=table.concat(terms," ")
            out[#out+1]=r
        end
    end
    local empty=c.gear and "No matching scored gains. Check filters and source scans or explore Slot finder." or
        "No equipment snapshot. Log in on this character to record the worn items."
    if n==0 and #out>0 then out[#out+1]=row("No matching trips",empty,"Slot finder","Browse",go(26,2)) end
    return out,n.." trips  •  Ranked by source readiness and individual gains. Select a trip for details.",empty
end
local function item(c,x)
    local r=x.r
    local pinned=J.tracked(c,r.id)~=nil
    local note=(x.alt and x.alt.."  •  " or "")..x.source..(x.q and ("  •  #"..x.q.id) or "")
    local value=points(r.gain).." pts"
    local function act(mouse)
        if mouse=="RightButton" then track(c,r) else I.open(c,r) end
    end
    local v=row(r.name,note,G.labels[r.slot],value,act,r.icon or G.icon(r.id))
    v.id=r.id;v.link=r.link or "item:"..r.id;v.verdict="Upgrade";v.quality=r.quality
    v.keywords=(r.keywords or "").." "..(r.replaces or "")
    v.extra=(x.alt and ("Alternative  •  "..x.alt.."\n") or "")..(r.extra or r.delta or "Check item stats.")..
        "\nClick to compare. Right-click to "..(pinned and "untrack." or "track.")
    return v
end
local function upgrades(c,t)
    local out={}
    for _,x in ipairs(t.picks) do out[#out+1]=item(c,x) end
    for _,x in ipairs(t.all) do if x.alt then out[#out+1]=item(c,x) end end
    return out,t.name.."  •  Picks first, then alternatives. Click to compare. Right-click toggles tracking."
end
local function dungeon(c,d) return function() ns.Expeditions.open(c,d) end end
local function related(d,s)
    return s and (s==d.name or d.name:find(s..":",1,true)==1
        or d.name=="Blackrock Depths" and s=="BRD prison"
        or d.name=="Barrow Deeps" and (s=="The Barrow Deeps" or s=="Vord'anaar Prison"))
end
local function overview(c,t,a)
    local profile,auto=G.upgradeProfile(c)
    local lead=t.picks[1]
    local out={
        row(t.name,t.source.."  •  "..label(t).."  •  "..(t.source=="Owned" and "Inspect storage" or t.near and "Local area" or "Check travel"),
            "All trips","Browse",go(62,1)),
        item(c,lead),
        row("Gear comparisons",t.count.." picks  •  "..(#t.all-t.count).." alternatives. Each gain compares against current gear.",
            "Upgrades","Open",go(63,2)),
        row("Before going","Check availability, restrictions, price and bag room.","Checklist","Review",go(63,3)),
        row("Route",lead.source,"Next steps","Open",go(63,4)),
        row("Scoring profile",profile.name.."  •  "..(auto and "Talent match" or "Plan fallback").."  •  "..(c.bookStyle or "Auto"),
            "Weights","Inspect",go(28,2))
    }
    out[#out+1]=row("Why this trip",label(t).."  •  "..points(t.gain).." individual points on the lead pick.",
        "Ranking","Hover",nil,134939)
    out[#out].extra="First priority goes to bag items and ready turn-ins, then bank items and active quests. Requirements lower priority. Within a tier, lead gain gets 6% per extra pick up to four, 12% for the local area and 5% for a saved goal or plan target.\nRanking bonuses only. No drop rate or combined stat gain is predicted."
    local added=0
    for _,other in ipairs(a.list) do
        if other~=t and added<3 then
            for _,x in ipairs(other.all) do
                if x.r.id==lead.r.id then
                    out[#out+1]=row("Also at  •  "..other.name,lead.r.name,other.source,"Compare",open(c,other))
                    added=added+1;break
                end
            end
        end
    end
    return out,"The top line shows one item's gain. Compare alternatives before changing a set."
end
local function before(c,t)
    local free=J.free(c)
    local out={
        row("Bag space",c.bank and "Bank quantities reflect your last visit." or "Visit the bank to check stored duplicates.",
            "Inventory",free and free.." free" or "Unknown",go(3,1)),
        row("Current gear",G.talentLabel(c,c==J.player()),"Equipment","Inspect",go(14,1))
    }
    if t.d then
        local d=t.d
        out[#out+1]=row(d.name,d.zone.."  •  Confirm your group, access and lockout status.","Dungeon prep","Open",dungeon(c,d))
        for _,k in ipairs(c.access or {}) do
            if related(d,k.name) then out[#out+1]=row(k.kind,k.detail,k.name,k.status,go(6,1)) end
        end
        for _,v in ipairs(c.lockouts or {}) do
            if related(d,v.name) and v.reset and v.reset>J.clock() then
                out[#out+1]=row("Recorded lockout",v.name,"Reset",date("%d %b %H:%M",v.reset),go(23,1))
            end
        end
    end
    if t.mode==2 then
        local seen={}
        for _,x in ipairs(t.picks) do
            local q,first=x.q,x.first
            if not seen[first.id] then
                seen[first.id]=true
                local l=(first.id~=q.id and "Earlier  •  " or "")..first.name
                local note=first.starter or first.zone or x.source
                local function action(mouse)
                    if mouse=="RightButton" then Q.open(c,q.id,2) else Q.open(c,first.id) end
                end
                local v=row(l,note,first.kind or "Quest",Q.state(Q.context(c),first),action)
                v.extra="Reward from  •  "..q.name.."  •  #"..q.id.."\nClick for this step. Right-click to inspect the chain. Confirm any branch requirements."
                out[#out+1]=v
            end
        end
    elseif t.source=="Owned" then
        out[#out+1]=row(t.name,"Check item restrictions and the saved slot location before equipping.","Inventory","Inspect",go(3,t.name=="Your bags" and 1 or 2))
    elseif t.source=="Craft" then
        out[#out+1]=row("Check training","Confirm the recipe, materials, binding and crafter before purchasing inputs.","Profession","Skills",go(58,1))
    elseif t.source=="Reputation" or t.source=="PvP" then
        out[#out+1]=row("Verify standing","Check faction, current rank, required currency and stock with the named vendor.",
            "Eligibility","Review",go(7,1))
    end
    if t.mode==4 and t.source~="Owned" then
        out[#out+1]=row("Check costs","Purchases share the last recorded wallet. Extra costs and currencies may be missing.","Wallet",J.money(c.money),go(4,1))
        for _,x in ipairs(t.picks) do
            local value=x.cost and x.cost.." Reals" or x.price and J.money(x.price) or x.need and ("Skill "..x.need) or "Verify"
            local v=row(x.r.name,x.source,t.source,value,function() I.open(c,x.r) end)
            v.extra=x.r.extra;out[#out+1]=v
        end
    end
    return out,"Eligibility is provisional. Verify quest branches, gear restrictions and source prices before leaving."
end

local function route(c,t)
    local out={}
    if t.mode==2 then
        local added,queued={},{}
        for _,id in ipairs(c.routeQuests or {}) do queued[id]=true end
        for _,x in ipairs(t.picks) do
            local first=x.first
            if not added[first.id] then
                added[first.id]=true
                local function action(mouse)
                    if mouse=="RightButton" then Q.queue(c,first.id)
                    elseif c==J.player() and IsShiftKeyDown and IsShiftKeyDown() then Q.follow(c,first.id)
                    else Q.open(c,first.id) end
                end
                local r=row(first.name,(first.zone or "Check zone").."  •  "..x.r.name,
                    queued[first.id] and "Queued" or "Quest",Q.state(Q.context(c),first),action)
                r.questKey=first.id
                r.extra="Leads to  •  "..x.q.name.."  •  #"..x.q.id.."\nClick for steps. Right-click toggles My route."..
                    (c==J.player() and " Shift-click for directions when known." or "")
                out[#out+1]=r
            end
        end
        out[#out+1]=row("My route","Review and reorder the stops you selected.","Quest queue","Open",go(47,1))
        if t.d then out[#out+1]=row("Group preparation",t.d.name,"Dungeon prep","Open",dungeon(c,t.d)) end
        return out,"Earlier steps can be in another zone. Right-click a quest to add or remove it from My route."
    end
    if t.d then
        local d=t.d
        out[#out+1]=row("Instance approach",d.zone.."  •  Confirm the entrance and party first.","Dungeon prep","Open",dungeon(c,d))
        local named={}
        for _,x in ipairs(t.picks) do
            if x.b then
                local names=named[x.b] or {}
                names[#names+1]=x.r.name;named[x.b]=names
            else out[#out+1]=item(c,x) end
        end
        for _,b in ipairs(d.bosses) do
            local names=named[b]
            if names then
                local note=table.concat(names,"  •  ")
                local v=row(b.name,note,#names.." picks","Drops",go(16,3,d,b))
                v.extra=note.."\nOpen this source in the atlas. Encounter availability varies."
                out[#out+1]=v
            end
        end
        return out,"Listed in atlas order. Confirm your group's route and check optional encounters."
    end
    if t.source=="Owned" then
        out[#out+1]=row("Inspect storage","Open the latest recorded inventory before changing gear.",t.name,"Open",go(3,t.name=="Your bags" and 1 or 2))
    elseif t.source=="Craft" then
        out[#out+1]=row("Recipes and materials","Confirm the recipe and gather inputs first.",t.name,"Browse",go(21,1))
    end
    for _,x in ipairs(t.picks) do
        local r=item(c,x)
        if t.source=="Auction" then
            r.action=function(mouse)
                if mouse=="RightButton" then track(c,x.r) else ns.MarketOpen(c,x.r.id) end
            end
            r.extra=(x.r.extra or "").."\nClick for recorded prices. Right-click toggles tracking."
        end
        out[#out+1]=r
    end
    return out,t.source=="Auction" and "Click for price history. Verify seller, quantity and current buyout in game."
        or "Confirm requirements in the source tooltips. Click to compare. Right-click toggles tracking."
end
function ns.ItineraryRows(c,t,m)
    if not c then return {},"Choose a character.","No character available." end
    local a=generate(c)
    if t==62 then return list(c,m or 1,a) end
    local trip=chosen[c] and a.map[chosen[c]] or (not chosen[c] and a.list[1])
    if not trip then
        return {row("Choose an upgrade trip","The current selection has no matching gains.","Trips","Browse",go(62,1))},
            "Choose a destination for this character."
    end
    if m==2 then return upgrades(c,trip) end
    if m==3 then return before(c,trip) end
    if m==4 then return route(c,trip) end
    return overview(c,trip,a)
end

-- A manual, per-piece plan. The enchant catalog owns compatibility and tiers.
-- No spell, item, trade, auction or equipment operation is initiated here.
local _,ns=...
local E={};ns.Enhancements=E
local G,J=ns.Gear,ns.Journey
local function row(name,note,kind,value,action,icon)
    return {name=name,note=note,kind=kind,value=value,action=action,icon=icon or 136244}
end
local function go(t,m) return function() ns.Navigate(t,m) end end
local function stamp(t) return t and date("%d %b %H:%M",t) or "Unknown" end
local function target(c,n)
    return function() E.pick(c,n) end
end
function E.pick(c,n)
    if not G.labels[n] then return end
    c.enhanceSlot=n;ns.Navigate(103,2)
end
function E.toggle(c)
    c.enhanceDraft=not c.enhanceDraft
    ns.Navigate(103,1)
end
local function state(c)
    return c.enhanceDraft and "enhanceLab" or "enhanceGear"
end
local function set(c,r,effect,skip)
    local k=state(c)
    local list=c[k] or {}
    if effect or skip then
        list[r.slot]={id=r.item.id,link=r.item.link,profile=r.profile,effect=effect,skip=skip}
    else list[r.slot]=nil end
    c[k]=next(list) and list or nil
end
local function skip(c,r)
    if r.status=="Skipped" then
        set(c,r,r.saved and r.saved.effect,nil)
    elseif r.item and #r.offers>0 then set(c,r,r.saved and r.saved.effect,true) end
end
local function piece(c,s,n,item,lab,offers)
    local name=G.labels[n]
    local title=item and G.title(item) or not c.gear and "No equipment scan" or lab and lab.locked and "Two-handed" or "Empty slot"
    local r=row(name,title,"","",nil,item and (item.icon or G.icon(item.id)) or 132637)
    r.slot=n;r.item=item;r.worn=s.inv.worn[n];r.offers=offers;r.profile=s.profile
    r.selected=n==s.slot
    if item then r.id=item.id;r.link=item.link;r.quality=item.quality end
    local saved=(c[state(c)] or {})[n]
    if saved and item and saved.id==item.id and saved.link==item.link and saved.profile==s.profile then r.saved=saved end
    for _,v in ipairs(offers) do
        if v.kind=="Applied" then r.applied=v end
        if r.saved and r.saved.effect==v.enchantID then r.chosen=v end
    end
    -- Any matching active option is preferable to automatically replacing it.
    r.explicit=r.chosen~=nil
    r.chosen=r.chosen or r.applied or offers[1]
    local v=r.chosen
    r.suggestion=v and v.effect
    local reason
    if not c.gear then r.status="Unscanned";reason="Log in to scan your equipment."
    elseif not item then r.status="Empty";reason=title
    elseif lab and lab.status=="Blocked" then r.status="Blocked";reason=lab.issue or "Review the draft."
    elseif lab and lab.fresh and lab.fresh.future then r.status="Future";reason="Recheck at the planned level."
    elseif lab and lab.changed and lab.fresh and lab.fresh.unknown then r.status="Blocked";reason="Check equipment eligibility first."
    elseif not v then r.status="No match";reason="No supported option at this level and item type. Check the item tooltip."
    elseif r.saved and r.saved.skip then r.status="Skipped";s.skipped=s.skipped+1
    else
        s.possible=s.possible+1
        if v.kind=="Applied" then r.status="Applied";s.applied=s.applied+1
        elseif v.kind=="Empty" then r.status="Missing";s.missing=s.missing+1
        elseif v.kind=="Compare" then r.status="Compare";s.different=s.different+1
        else r.status="Check link";s.unknown=s.unknown+1 end
        r.planned=r.status=="Missing" or r.status=="Compare" and r.explicit
    end
    r.value=r.status;r.kind=name
    r.keywords=name.." "..title.." "..(v and v.keywords or "")
    r.extra=r.status.."   •   "..title.."\n"..(reason or v.extra)..
        (r.applied and r.applied~=v and "\nCurrent   •   "..r.applied.enhancement.."   •   "..r.applied.effect or "")..
        (r.planned and "\nIncluded in Shopping." or "").."\nClick to inspect."..
        (v and " Right-click to "..(r.status=="Skipped" and "restore." or "skip.") or "")
    r.action=function(mouse)
        if mouse=="RightButton" then skip(c,r) else E.pick(c,n) end
    end
    return r
end

local function inputs(c)
    local a
    if c.trade and c.trade.plan and next(c.trade.plan) then a=ns.Training.inputs(c) end
    local stock=a and a.reserved or {}
    local now=J.clock()
    local issue
    if not c.bags or not c.bagAt or c.bagAt>now or now-c.bagAt>=604800 then issue="Refresh bags"
    elseif a and a.uncertain then issue="Check craft plans" end
    for _,v in ipairs(ns.Pack.list(c)) do
        if v.id and type(v.qty)=="number" and v.qty>0 then stock[v.id]=(stock[v.id] or 0)+v.qty
        else issue="Check packing list" end
    end
    return stock,now,issue
end
local function shopping(c,s)
    local map,order={},{}
    for _,r in ipairs(s.rows) do
        if r.planned then
            local v=r.chosen
            local key=v.id or ("spell:"..v.spellID)
            local a=map[key]
            if not a then
                a={v=v,slot=r.slot,names={}}
                map[key]=a;order[#order+1]=a
            end
            a.names[#a.names+1]=r.name
        end
    end
    if #order==0 then return end
    local stock,now,issue
    for _,a in ipairs(order) do
        local v,names,n=a.v,table.concat(a.names,", "),#a.names
        local x=row(v.enhancement.." ×"..n,names.."   •   "..v.provider,"Service","Ask",target(c,a.slot),v.icon)
        x.extra=v.extra.."\nPlanned slots   •   "..names
        x.qty=n;x.slot=a.slot;x.spellID=v.spellID
        if not v.id then
            x.extra=x.extra.."\nAsk a qualified enchanter about materials and fees. Click for slot options."
            s.services=s.services+n;s.gaps=s.gaps+1
        else
            local id=v.id
            if not stock then stock,now,issue=inputs(c) end
            local q=s.inv.quantities[id] or {}
            local held=q.bags or 0
            local reserved=stock[id] or 0
            x.id=id;x.link="item:"..id
            x.kind=issue or "Check price"
            x.value="Unknown"
            x.extra=x.extra.."\nBags   "..held.."   •   Reserved   "..reserved.."   •   Bank   "..(c.bank and (q.bank or 0) or "?")
            if not issue then
                local need=math.max(0,n-math.max(0,held-reserved))
                x.need=need
                x.kind=need>0 and "Need "..need or "In bags"
                if need==0 then x.cost=0;x.value="Ready"
                else
                    local unit,status=ns.MarketQuote(c,id,need,now)
                    if unit then x.cost=unit*need;x.value=J.money(x.cost);s.subtotal=s.subtotal+x.cost
                    else x.value=status or "Unpriced" end
                end
            end
            if not x.cost then s.gaps=s.gaps+1 end
            x.action=function(mouse)
                if mouse=="RightButton" then ns.ItemMenu(c,{name=v.enhancement,id=id,link=x.link,icon=x.icon})
                else ns.MarketOpen(c,id) end
            end
            x.extra=x.extra.."\nClick for market observations. Right-click for item and crafting actions."
        end
        s.list[#s.list+1]=x
    end
    s.shopping=#s.list
    if s.gaps==0 then
        s.cost=s.subtotal
        if s.cost>0 and c==J.player() and not G.read(InCombatLockdown) then
            local wallet=G.read(GetMoney)
            if type(wallet)=="number" and wallet>=0 then
                s.wallet=wallet;s.affordable=wallet>=s.cost
            end
        end
    end
end
local function model(c)
    local p=G.upgradeProfile(c)
    local s={slot=G.labels[c.enhanceSlot] and c.enhanceSlot or nil,draft=c.enhanceDraft==true,
        profile=p and p.name or "No profile",inv=G.inventory(c),applied=0,missing=0,different=0,unknown=0,
        possible=0,skipped=0,shopping=0,services=0,gaps=0,subtotal=0,rows={},bySlot={},list={}}
    local lab=s.draft and ns.Loadouts.summary(c)
    local outfit={}
    for _,n in ipairs(G.slots) do
        local item=s.inv.worn[n]
        if lab then item=lab.bySlot[n].proposed end
        if item then
            local x={slot=n}
            for k,v in pairs(item) do if k~="slot" then x[k]=v end end
            outfit[#outfit+1]=x
        end
    end
    local options={}
    for _,r in ipairs(ns.EnchantRows(c,nil,outfit,true)) do
        local a=options[r.slot] or {}
        options[r.slot]=a;a[#a+1]=r
    end
    local first,missing
    for _,n in ipairs(G.slots) do
        local item=s.inv.worn[n]
        if lab then item=lab.bySlot[n].proposed end
        local r=piece(c,s,n,item,lab and lab.bySlot[n],options[n] or {})
        s.rows[#s.rows+1]=r;s.bySlot[n]=r
        if r.chosen then first=first or n end
        if r.status=="Missing" then missing=missing or n end
    end
    if not s.slot then
        s.slot=missing or first or 5
        s.bySlot[s.slot].selected=true
    end
    shopping(c,s)
    return s
end
function E.summary(c)
    return model(c)
end
local function choices(c,s)
    local r=s.bySlot[s.slot]
    local out={}
    local function add(a) out[#out+1]=a end
    add(row(r.name.."   •   "..r.note,r.suggestion or r.extra:match("^[^\n]+"),r.status,"Change slot",go(103,1),r.icon))
    if not r.chosen or r.status=="Future" or r.status=="Blocked" or r.status=="Unscanned" then
        add(row("Review equipment",r.extra,"Equipment","Open",s.draft and go(92) or go(14),132637))
        return out,"Check level, equipment and eligibility before planning."
    end
    add(row("Follow suggestions","Keep a matching effect or use the primary recommendation.","Selection",r.saved and "Reset" or "Auto",
        function() set(c,r,nil,nil) end))
    add(row("Skip this piece","Omit it from totals and shopping until restored or replaced.","Shopping",
        r.status=="Skipped" and "Restore" or "Skip",function() skip(c,r) end))
    for _,v in ipairs(r.offers) do
        local current=r.chosen==v and r.status~="Skipped"
        local x=row(v.enhancement,v.note,v.kind=="Applied" and "Applied" or v.alternative and "Earlier tier" or v.id and "Item" or "Service",
            current and (v.kind=="Compare" and not r.explicit and "Plan swap" or "Selected") or "Select",function(mouse)
                if mouse=="RightButton" and v.id then
                    ns.ItemMenu(c,{id=v.id,name=v.enhancement,icon=v.icon,link="item:"..v.id})
                else set(c,r,v.enchantID,nil) end
            end,v.icon)
        x.enchantID=v.enchantID;x.spellID=v.spellID;x.id=v.id;x.link=v.id and "item:"..v.id
        x.verdict=current and "Upgrade" or nil
        x.extra=v.extra.."\nClick to select for planning."..(v.id and " Right-click for item actions." or "")
        add(x)
    end
    return out,r.status=="Check link" and "Inspect the item in game. Unreadable links stay out of Shopping." or
        r.name.."   •   Click to plan one effect. Existing effects require a manual swap choice."
end
local function review(c,s)
    local rows={
        row(s.profile.."   •   "..(s.draft and "Draft" or "Worn"),"Uses current level and role. Check the live tooltip.","Scoring","Inspect",go(28)),
        row("Shopping estimate","Excludes unknown links and skipped pieces. Services require a quote.",
            s.gaps.." price gaps",s.cost and J.money(s.cost) or "Unknown",go(103,3),133785),
        row("Inventory","Bags   "..stamp(c.bagAt).."   •   Bank   "..stamp(c.bankAt),"Check stock","Open",go(3),133633),
        row("Protected stock","Planned crafts and your active packing list reduce available bag quantities.","Reserves","Packing",go(70)),
        row("Known item cost","Only priced shortfalls. Bank and alt items are outside the calculation.",
            s.services.." services",J.money(s.subtotal),go(103,3),133785)
    }
    if s.wallet then
        rows[#rows+1]=row("Current wallet",J.money(s.wallet).."   •   Check listings before spending.",
            s.affordable and "After purchase" or "Short by",J.money(math.abs(s.wallet-s.cost)),go(103,3),133785)
    end
    for _,r in ipairs(s.rows) do
        if r.status~="Applied" and r.status~="Missing" and r.status~="Empty" then
            rows[#rows+1]=row(r.name,r.note,r.status,r.planned and "Planned" or "Inspect",target(c,r.slot),r.icon)
        end
    end
    return rows,"Applied, missing, different and unreadable effects count toward eligible slots."
end
function E.rows(c,m)
    if not c then return {},"","Select a character." end
    local s=model(c)
    if m==2 then return choices(c,s) end
    if m==3 then
        return s.list,"Missing effects and chosen swaps. Click for price or service details.",
            "No planned purchases. Select slot options or verify unreadable links."
    end
    if m==4 then return review(c,s) end
    return s.rows,s.profile.."   •   "..s.applied.." / "..s.possible.." applied. Click a slot to plan. Right-click to skip."
end

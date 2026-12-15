-- Suggestions only. Reads real bag snapshots, never invokes a bag or merchant action.
local _,ns=...
local G,J,P=ns.Gear,ns.Journey,ns.Planner
local B={}
ns.BagReview=B
local function available(v) return not issecretvalue or not issecretvalue(v) end
local function flag(v) if available(v) and type(v)=="boolean" then return v end end
local function num(v)
    if available(v) and type(v)=="number" and v>=0 and v<=2147483647 and math.floor(v)==v then return v end
end
local function valid(id) return num(id) and id>0 end
local function clean(v) if available(v) and type(v)=="string" then return v end end
local function noSlot(loc) return loc=="" or loc=="INVTYPE_NON_EQUIP_IGNORE" end
local function ordinary(v) return num(v.bag) and v.bag<=4 and valid(v.slot) end

-- Keep only public safety facts. A hidden field cannot establish a clear result.
local function quest(bag,slot)
    local fn=(C_Container or {}).GetContainerItemQuestInfo or GetContainerItemQuestInfo
    if not fn then return end
    local ok,q,id,active=pcall(fn,bag,slot)
    if not ok or not available(q) then return end
    if type(q)=="table" then id,active,q=q.questID,q.isActive,q.isQuestItem end
    if flag(q) or flag(active) or valid(id) then return true end
    if flag(q)==false and flag(active)==false and available(id) and (id==nil or id==0) then return false end
end
function B.observe(row,v)
    if not ordinary(row) then return end
    local lock,readable,loot=flag(v.isLocked),flag(v.isReadable),flag(v.hasLoot)
    if lock or readable or loot then row.bagHold=lock and "Locked" or readable and "Readable" or "Contains loot";return end
    if lock==false and readable==false and loot==false then row.stackClear=true end
    local q=quest(row.bag,row.slot)
    if q then row.bagHold="Quest item";return end
    if row.quality==0 then
        if flag(v.hasNoValue) then row.bagHold="No vendor value"
        elseif q==false and flag(v.hasNoValue)==false and row.stackClear then row.vendorClear=true end
    end
end

-- Vendor prices and stack limits are requested only on the review page.
local function metadata(v)
    local fn=(C_Item or {}).GetItemInfo or GetItemInfo
    if not fn then return {} end
    local ok,_,_,quality,_,_,_,_,limit,loc,_,price,kind,sub,_,_,_,reagent=pcall(fn,v.link or v.id)
    if not ok then return {} end
    return {quality=num(quality),limit=num(limit),loc=clean(loc),price=num(price),kind=num(kind),
        sub=num(sub),reagent=flag(reagent)}
end
function B.kept(c,id) return c and c.bagKeep and c.bagKeep[id]==true or false end
function B.toggle(c,id)
    if not c or not valid(id) then return false end
    local manual=c.bagKeep or {}
    if manual[id] then
        manual[id]=nil
        if not next(manual) then c.bagKeep=nil end
        P.message="Manual keep removed. Other safeguards still apply."
        return false
    end
    local n=0
    for _ in pairs(manual) do n=n+1 end
    if n>=200 then P.message="Manual keep list full. Remove an entry in Bag review.";return false end
    manual[id]=true;c.bagKeep=manual
    P.message="Keeping all copies on this character."
    return true
end
-- Includes the standalone key drops and the five brooch shards from Access.lua.
local access={}
for _,id in ipairs({16309,277507,7146,6893,7733,267089,9240,17191,11000,11140,18249,12344,
    13704,12382,277136,277154,277172,277175,277174,277178,277179}) do access[id]=true end
local function safeguards(c,items)
    local function protect(id,why)
        local a=items[id]
        if a and not a.reason then a.reason=why end
    end
    local function plans(who,prefix)
        for _,g in ipairs(who.goals or {}) do if g.kind=="item" then protect(g.id,prefix.."Goal") end end
        for _,kit in pairs(who.packingLists or {}) do
            for _,v in ipairs(kit) do protect(v.id,prefix.."Packing list") end
        end
    end
    for id in pairs(items) do
        if id==226404 then protect(id,"Reals")
        elseif access[id] then protect(id,"Access")
        elseif c.bookFav and c.bookFav[id] then protect(id,"Favorite") end
    end
    plans(c,"")
    for _,a in pairs(ForeverAccountBookDB and ForeverAccountBookDB.characters or {}) do
        if a~=c and a.realm and a.realm==c.realm and a.faction and a.faction==c.faction then plans(a,"Alt ") end
    end
    local function protectSet(set,why)
        for _,v in pairs(set and set.items or {}) do
            if v then
                protect(v.id,why)
                for _,a in ipairs(v.alternates or {}) do protect(a.id,why) end
            end
        end
    end
    protectSet(c.labDraft,"Lab draft")
    for _,v in pairs(c.bookSets or {}) do protectSet(v,"Gear set") end
    protectSet(G.plan(c),"Gear plan")
    for _,v in ipairs(c.gear or {}) do protect(v.id,"Equipped") end
    for _,book in pairs(c.trade and c.trade.book or {}) do
        for _,r in ipairs(book.rows or {}) do
            for _,m in ipairs(r.mats or {}) do protect(m.id,"Recipe material") end
        end
    end
end
local function location(v) return tostring(v.bag or "?").."/"..tostring(v.slot or "?") end
local function inspect(c,id,mouse)
    if mouse=="RightButton" then B.toggle(c,id) else ns.Pack.open(c,id,1) end
end
local function item(c,a,v,note,kind,value,extra)
    local r={name=a.name,icon=v.icon or G.icon(a.id),id=a.id,link=v.link or "item:"..a.id,quality=v.quality,
        note=note,kind=kind,value=value,keywords=tostring(a.id),action=function(mouse) inspect(c,a.id,mouse) end}
    r.extra=extra.."\nClick to inspect bags. Right-click to "..(a.manual and "remove manual keep." or "keep this ID.")
    return r
end
local function before(a,b)
    if a.name~=b.name then return a.name<b.name end
    if a.id~=b.id then return a.id<b.id end
    return a.note<b.note
end
local function reason(v,m)
    if v.bagHold then return v.bagHold end
    if not ordinary(v) then return "Special storage" end
    if v.itemClass and m.kind and v.itemClass~=m.kind then return "Check item" end
    local kind=v.itemClass or m.kind
    if kind==12 then return "Quest item" end
    if kind==13 then return "Key" end
    if kind==2 or kind==4 or (v.equipLoc and not noSlot(v.equipLoc)) or (m.loc and not noSlot(m.loc)) then return "Equipment" end
    if kind==5 or kind==7 or m.reagent then return "Material" end
    if v.quality==0 and v.isBound then return "Bound" end
    if v.quality==0 and m.price==0 then return "No vendor value" end
    if v.quality==0 and ((kind and kind~=15) or (m.sub and m.sub~=0)) then return "Other use" end
end

-- Full item string, matching binding and confirmed room in bags 0 to 4 only.
local function group(a,v,m)
    if not ordinary(v) or not v.stackClear or v.bagHold or type(v.isBound)~="boolean" or
       not valid(m.limit) or m.limit<=1 or not valid(v.count) or v.count>m.limit then return end
    local link=v.link and (v.link:match("|H(item:[^|]+)|h") or v.link:match("^(item:[^|]+)$"))
    if not link or tonumber(link:match("^item:(%d+):"))~=a.id then return end
    local key=link.."|"..tostring(v.isBound).."|"..m.limit
    local g=a.groups[key] or {slots={},total=0,limit=m.limit}
    a.groups[key]=g;g.slots[#g.slots+1]=v;g.total=g.total+v.count
end
local function combine(c,a,g,brief)
    local n=#g.slots-math.ceil(g.total/g.limit)
    if n<=0 then return end
    if brief then return {saving=n} end
    local stacks={}
    for _,v in ipairs(g.slots) do stacks[#stacks+1]={v=v,count=v.count} end
    table.sort(stacks,function(x,y)
        if x.count~=y.count then return x.count<y.count end
        return location(x.v)<location(y.v)
    end)
    local j=#stacks
    local steps={}
    for i=1,n do
        local x=stacks[i]
        while x.count>0 do
            while j>i and stacks[j].count==g.limit do j=j-1 end
            if j<=i then return end
            local y=stacks[j];local moved=math.min(x.count,g.limit-y.count)
            x.count=x.count-moved;y.count=y.count+moved
            steps[#steps+1]=location(x.v).."  to  "..location(y.v).."   ×"..moved
        end
    end
    local extra="Bag / slot   •   Example only, check each stack.\n"..table.concat(steps,"\n",1,math.min(10,#steps))
    if #steps>10 then extra=extra.."\n"..(#steps-10).." more moves in this estimate." end
    local r=item(c,a,g.slots[1],steps[1].."   •   "..#stacks.." stacks   •   Limit "..g.limit,
        g.total.." held",n==1 and "1 slot" or n.." slots",extra)
    r.saving=n;r.moves=steps
    return r
end

local function assess(c,a,s)
    local locations,qty={},0
    local poor=false
    local why
    local amount=0
    for _,v in ipairs(a.rows) do
        local key=v.link or v.id
        local m=s.seen[key]
        if not m then
            m=(v.quality==0 or #a.rows>1) and metadata(v) or {}
            s.seen[key]=m
        end
        a.reason=a.reason or reason(v,m)
        if not s.brief then locations[#locations+1]=location(v).."   ×"..(v.count or "?") end
        if valid(v.count) then qty=qty+v.count end
        if v.quality==0 then poor=true end
        if s.stale then why="Refresh bags"
        elseif v.quality~=0 or m.quality~=0 or m.kind~=15 or m.sub~=0 or not noSlot(m.loc) or m.reagent~=false then why="Check type"
        elseif not valid(v.count) or not valid(m.limit) or v.count>m.limit then why="Check count"
        elseif v.isBound~=false then why="Check binding"
        elseif not v.vendorClear then why="Check flags"
        elseif not valid(m.price) then why="Unpriced"
        else amount=amount+m.price*v.count end
        if #a.rows>1 and not s.stale then group(a,v,m) end
    end
    -- Merging ordinary materials preserves quantity. Skip manually kept or reserved stacks.
    if not a.manual and (not a.reason or a.reason=="Material") then
        for _,g in pairs(a.groups) do
            local r=combine(c,a,g,s.brief)
            if r then s.combine=s.combine+r.saving;s.merges[#s.merges+1]=r end
        end
    end
    if a.manual or a.reason then s.keep=s.keep+1
    elseif poor then
        if why then s.uncertain=s.uncertain+1
        else s.review=s.review+1;s.value=(s.value or 0)+amount end
    else return end
    if s.brief then return end
    local v=a.rows[1] or {id=a.id}
    local places=table.concat(locations,"   •   ",1,math.min(#locations,8))..(#locations>8 and "   …" or "")
    if places=="" then places="No recorded bag stack" else places="Bag / slot   •   "..places end
    if a.manual or a.reason then
        local label=a.manual and "Manual" or a.reason
        local note=qty.." in bags   •   "..(a.manual and (a.reason or "All copies") or "Automatic safeguard")
        local r=item(c,a,v,note,label,a.manual and "Release" or "Protected",places.."\nAutomatic safeguards remain active when a manual keep is removed.")
        if a.manual then
            r.action=function() B.toggle(c,a.id) end
            r.extra=places.."\nClick to remove manual keep. Automatic safeguards still apply."
        end
        r.manual=a.manual;s.protected[#s.protected+1]=r
    elseif poor then
        local r=item(c,a,v,qty.." in bags   •   "..(why or "Poor quality   •   Vendor estimate"),
            why and "Unknown" or "Inspect",why and "Verify" or J.money(amount),places.."\nReview only. Verify the tooltip and any current quests first.")
        if not why then r.amount=amount end
        s.candidates[#s.candidates+1]=r
    end
end
local function lower(a,b,key)
    if a[key]~=b[key] then return (a[key] or 0)>(b[key] or 0) end
    return before(a,b)
end
local function model(c,brief)
    local now=J.clock()
    local s={scanned=c.bags~=nil,free=J.free(c),total=c.bagTotal and c.bagTotal-(c.keySlots or 0),
        stale=not c.bags or not c.bagAt or now<c.bagAt or now-c.bagAt>=604800,
        brief=brief,combine=0,review=0,uncertain=0,keep=0,merges={},candidates={},protected={},seen={}}
    local items={}
    for _,v in ipairs(c.bags or {}) do
        if valid(v.id) then
            local a=items[v.id] or {id=v.id,rows={},groups={}}
            a.rows[#a.rows+1]=v;items[v.id]=a
        end
    end
    for id,v in pairs(c.bagKeep or {}) do
        if valid(id) and v then
            local a=items[id] or {id=id,rows={},groups={}}
            a.manual=true;items[id]=a
        end
    end
    safeguards(c,items)
    for _,a in pairs(items) do
        if not brief then a.name=G.title(a.rows[1] or {id=a.id}) end
        assess(c,a,s)
    end
    s.possible=s.free and s.free+s.combine
    if brief then return s end
    table.sort(s.protected,function(a,b)
        if a.manual~=b.manual then return a.manual==true end
        return before(a,b)
    end)
    table.sort(s.candidates,function(a,b) return lower(a,b,"amount") end)
    table.sort(s.merges,function(a,b) return lower(a,b,"saving") end)
    return s
end
function B.summary(c)
    local s=model(c,true)
    return {free=s.free,total=s.total,scanned=s.scanned,stale=s.stale,combine=s.combine,possible=s.possible,
        review=s.review,uncertain=s.uncertain,keep=s.keep,value=s.value}
end
local function go(tab,mode) return function() ns.Navigate(tab,mode) end end
local function overview(c,s)
    local rows={}
    local function add(name,note,kind,value,action,icon)
        local r={name=name,note=note,kind=kind,value=value,action=action,icon=icon or 133633}
        rows[#rows+1]=r;return r
    end
    local when=c.bagAt and date("%d %b %H:%M",c.bagAt) or "Unknown"
    local live=c==J.player()
    if s.stale then
        add("Refresh bag data",live and "Use Scan current outside combat." or "Log in on this character to update the record.",
            "Last scan",when,go(69,1))
    end
    local space=add("Available space","Excludes the keyring. Specialty bags can restrict what fits.","Bag scan",
        s.free and s.total and s.free.." / "..s.total or "Unknown",go(69,1))
    if s.free and s.total and s.total>0 then space.progress=s.free/s.total end
    if not s.stale then
        add("Combine partial stacks",s.combine>0 and s.possible and ("Up to "..s.possible.." free slots after combining. Inspect each move.") or "No compatible stacks confirmed.",
            "Potential","+"..s.combine.." slots",go(100,2),133939)
        if s.merges[1] then rows[#rows+1]=s.merges[1] end
    end
    if #s.candidates>0 then
        add("Review poor items",s.review.." priced   •   "..s.uncertain.." need verification. Excludes protected items.",
            "Vendor total",J.money(s.value),go(100,3),133785)
        if s.review>0 then rows[#rows+1]=s.candidates[1] end
    end
    add("Keep list","View safeguards and remove manual keeps.","Protected",s.keep.." IDs",go(100,4),132625)
    add("Choose what to keep","Open an item menu in Bag browser to protect every copy.","Inventory","Browse",go(69,1))
    return rows,"Scan   •   "..when.."   •   Suggestions only. Check your bags before acting."
end
function B.rows(c,m)
    if not c then return {},"","Choose a character." end
    local s=model(c)
    if m==2 then
        return s.merges,"Possible savings. Hover for moves by bag / slot. Right-click to keep.",
            s.stale and "Refresh this character's bags for estimates." or "No compatible partial stacks confirmed. Check stack and binding data."
    elseif m==3 then
        return s.candidates,s.review.." priced   •   "..s.uncertain.." to verify. Right-click to keep. No automatic sales.",
            s.stale and "Log in and scan this character's bags." or "No unprotected poor items found."
    elseif m==4 then
        return s.protected,"Click a manual entry to release it. Other safeguards remain active.",
            "No protected items. Use an item menu in Bag browser to keep a copy."
    end
    return overview(c,s)
end

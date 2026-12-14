-- Per-slot suggestions are alternatives. Only the lab scores a combined outfit.
local _,ns=...
local G,I,J=ns.Gear,ns.Insights,ns.Journey
local S={};ns.SlotBoard=S
local horizon={0,5,10,60}
local points={0,1,3,5,10,20}
local caps={0,1,5,10,25,50,100,-1}
local function nextValue(a,v)
    for i,x in ipairs(a) do if x==v then return a[i%#a+1] end end
    return a[2]
end
local function goal(c)
    if not c.level or not c.boardSpan or c.boardSpan==0 or c.level>=60 then return end
    return math.min(c.level+c.boardSpan,60)
end
local function cap(c)
    if c.boardGold==-1 then return c.money or -1 end
    if (c.boardGold or 0)>0 then return c.boardGold*10000 end
end
local function source(c,key) return not (c.boardSkip and c.boardSkip[key]) end
local function label(v) return v==-1 and "Wallet" or v==0 and "Any" or v.."g" end
local function pretty(n) return string.format("%+.1f",n) end
local function stamp(t) return date("%d %b %H:%M",t) end
local function eligible(c,r)
    if not r.id or not G.labels[r.slot] or not source(c,r.source) then return false end
    if r.source=="Auction" and cap(c) and (not r.price or r.price>cap(c)) then return false end
    return true
end
local function positive(c,r)
    return r.verdict=="Upgrade" and r.gain and r.gain>0 and r.gain>=(c.boardGain or 0)
end
local function better(c,r,a)
    if not a then return true end
    local function rank(x)
        local tier=c.boardNear and x.level and x.level>(c.level or 0) and 2 or 0
        return tier+(c.boardOwned and x.source~="Owned" and 1 or 0)
    end
    if rank(r)~=rank(a) then return rank(r)<rank(a) end
    if r.gain~=a.gain then return r.gain>a.gain end
    if r.source=="Auction" and a.source=="Auction" and r.price~=a.price then
        return (r.price or math.huge)<(a.price or math.huge)
    end
    if r.level~=a.level then return (r.level or math.huge)<(a.level or math.huge) end
    if r.source=="Owned" and a.source=="Owned" and r.storage~=a.storage then return r.storage=="bags" end
    if r.id~=a.id then return r.id<a.id end
    if r.source~=a.source then return (r.source or "")<(a.source or "") end
    if r.questID~=a.questID then return (r.questID or 0)<(a.questID or 0) end
    return (r.link or "")<(a.link or "")
end
-- Reuse the finder's current candidates. Only one future range is cached at a time.
local cache={}
-- Rings and trinkets can replace either position, and a one-hander can
-- outscore a dedicated off-hand. Project each position independently.
local function collect(c,current,limit)
    local t={common=current}
    if not c.gear or not G.upgradeProfile(c) then return t end
    for _,n in ipairs({11,12,13,14,17}) do
        if n~=17 or c.class=="WARRIOR" or c.class=="ROGUE" or c.class=="HUNTER" then
            t[n]=ns.UpgradeRows(c,5,n,nil,limit)
        end
    end
    return t
end
local function data(c)
    local current=I.candidates(c)
    local limit=goal(c)
    if cache.c~=c or cache.current~=current or cache.limit~=limit or cache.money~=c.money or cache.rev~=c.boardRev then
        local same=cache.c==c and cache.current==current
        local pools={same and cache.pools[1] or collect(c,current)}
        if limit and c.gear then
            pools[2]=same and cache.limit==limit and cache.pools[2] or collect(c,ns.UpgradeRows(c,5,nil,nil,limit),limit)
        end
        local t={c=c,current=current,pools=pools,limit=limit,money=c.money,rev=c.boardRev,best={},counts={},review={},count=0,owned=0}
        cache=t
        if c.gear then
            for _,pool in ipairs(pools) do
                for k,group in pairs(pool) do
                  for _,r in ipairs(group) do
                    if (k==r.slot or k=="common" and not pool[r.slot]) and eligible(c,r) then
                        local n=r.slot
                        if positive(c,r) then
                            t.counts[n]=(t.counts[n] or 0)+1
                            if better(c,r,t.best[n]) then t.best[n]=r end
                        elseif r.verdict=="Compare" or r.verdict=="Target" then
                            t.review[n]=(t.review[n] or 0)+1
                        end
                    end
                  end
                end
            end
        end
        for _,r in pairs(t.best) do t.count=t.count+1;if r.source=="Owned" then t.owned=t.owned+1 end end
    end
    return cache
end
local function context(c)
    local p=G.upgradeProfile(c)
    local t=c.talents or {}
    local keys={}
    for k,v in pairs(c.bookWeights or {}) do keys[#keys+1]=k.."="..v end
    table.sort(keys)
    local a={p and p.name or "",p and p.phase or "",c.bookStyle or "",table.concat(keys,"/"),
        t.group or 0,table.concat(t.points or {},"/"),c.boardGain or 0,c.boardGold or 0,c.boardSpan or 0,
        c.boardOwned and 1 or 0,c.boardNear and 1 or 0}
    for _,k in ipairs(I.sources) do if not source(c,k) then a[#a+1]=k end end
    return table.concat(a,"|")
end
local function record(c,r)
    return {at=J.clock(),id=r and r.id,source=r and r.source,gain=r and r.gain,level=r and r.level,
        questID=r and r.questID,storage=r and r.storage,link=r and r.link,
        name=r and r.name,price=r and r.price,context=context(c),playerLevel=c.level}
end
local function change(old,r,key,level)
    if not old then return end
    if old.context~=key then return "New criteria" end
    if not r then return old.id and "Recheck" or "Watching" end
    if not old.id then return "Found" end
    if r.id~=old.id or r.source~=old.source or r.storage~=old.storage or r.questID~=old.questID or r.link~=old.link then return "Changed" end
    if old.level and old.playerLevel and old.level>old.playerLevel and level and old.level<=level then return "Now in range" end
    if math.abs((old.gain or 0)-r.gain)>.005 then return "New score" end
    if old.price~=r.price then return "New price" end
    return "Watching"
end
function S.watch(c,n)
    if not G.labels[n] then return end
    local w=c.boardWatch or {}
    if w[n] then w[n]=nil else w[n]=record(c,data(c).best[n]) end
    c.boardWatch=w
end
function S.ack(c,n)
    local w=c.boardWatch or {}
    local d=data(c)
    for slot in pairs(w) do
        if not n or slot==n then w[slot]=record(c,d.best[slot]) end
    end
end
function S.summary(c)
    local d=data(c)
    local s={count=d.count,owned=d.owned,limit=d.limit,slot=c.boardSlot,tracking=0,updates=0,active=0,states={}}
    local key=context(c)
    for _,slot in ipairs(G.slots) do
        local v=change(c.boardWatch and c.boardWatch[slot],d.best[slot],key,c.level)
        if v then
            s.tracking=s.tracking+1;s.states[slot]=v
            if v~="Watching" then s.updates=s.updates+1 end
        end
    end
    for i=2,#I.sources do if source(c,I.sources[i]) then s.active=s.active+1 end end
    return s
end
function S.pick(c,n)
    if not G.labels[n] then return end
    c.boardSlot=n;ns.Navigate(101,2)
end
function S.cycle(c)
    c.boardSpan=nextValue(horizon,c.boardSpan or 0);ns.Navigate(101,1)
end
local sibling={[11]=12,[12]=11,[13]=14,[14]=13}
local function board(c,watch)
    local d,s,out=data(c),S.summary(c),{}
    local inv=G.inventory(c)
    for _,n in ipairs(G.slots) do
        local old=c.boardWatch and c.boardWatch[n]
        if not watch or old then
            local v=d.best[n]
            local item=inv.worn[n]
            local name=G.labels[n]
            local level=v and v.level and v.level>(c.level or 0) and "Lv "..v.level or nil
            local status=v and ((level and level.."   " or "")..pretty(v.gain)) or d.review[n] and "Inspect" or "Browse"
            local worn=not c.gear and "Unscanned" or item and G.title(item) or "Empty"
            local action=function(mouse)
                if mouse=="RightButton" then S.watch(c,n) elseif watch then S.ack(c,n) else S.pick(c,n) end
            end
            local r={name=name,slot=n,note=v and v.name or "No scored gain",kind=v and v.source or "Other gear",
                value=status,icon=v and (v.icon or G.icon(v.id)) or item and item.icon or 132637,
                watched=old~=nil,watchState=s.states[n],worn=worn,proposed=v,action=action}
            r.keywords=name.." "..worn.." "..r.kind.." "..(v and v.id or "")
            r.extra="Worn   •   "..worn.."\n"..(d.counts[n] or 0).." qualifying sources   •   "..(d.review[n] or 0).." to check"
            if v then r.extra=r.extra.."\n"..v.name.."\n"..(v.note or "").."\n"..(v.extra or "") end
            local paired=d.best[sibling[n]]
            if v and paired and paired.id==v.id then
                r.either=true
                r.extra=r.extra.."\nThe same item is an option for both slots. Check copies and unique limits in Loadout lab."
            end
            if watch then
                r.name=name.."   •   "..r.note;r.kind=s.states[n];r.note="At "..stamp(old.at).."   •   "..(old.name or "No gain")..(old.gain and "   "..pretty(old.gain) or "")
                r.verdict=s.states[n]~="Watching" and "Upgrade" or nil
                r.extra=r.extra.."\nClick to accept the current comparison. Right-click to unwatch."
            else
                r.extra=r.extra.."\nLeft-click to compare this slot. Right-click to "..(old and "unwatch." or "watch.")
            end
            out[#out+1]=r
        end
    end
    if watch then return out,"Click to update the saved comparison. Right-click to stop watching.","Right-click any board slot to watch its top suggestion." end
    return out,not c.gear and "Log in to scan equipment before comparing." or "Click to compare. Right-click to watch. Slots are independent alternatives."
end
local function candidates(c)
    local n=c.boardSlot
    local rows={}
    if not c.gear then return {},"Inspect your equipment first.","Log in to scan gear." end
    if not G.labels[n] then
        for _,id in ipairs(G.slots) do
            rows[#rows+1]={name=G.labels[id],kind="Slot",value="Choose",note="Compare this slot against available items.",action=function() S.pick(c,id) end}
        end
        return rows,"Select a slot to compare."
    end
    local d=data(c)
    local a=d.details
    if not a or a.slot~=n then
        a={slot=n,rows={}}
        local function append(pool,projected)
            for _,r in ipairs(pool) do
                if eligible(c,r) and r.slot==n and (positive(c,r) or r.verdict=="Compare" or r.verdict=="Target") then
                    local gain=positive(c,r)
                    local x={name=r.name,id=r.id,slot=n,raw=r,link=r.link,icon=r.icon or G.icon(r.id),quality=r.quality,kind=r.source,
                        note=(projected and "Lv "..r.level.."   •   " or "")..(r.note or ""),verdict=r.verdict,
                        value=gain and pretty(r.gain).." pts" or "Check",keywords=r.keywords,extra=r.extra}
                    x.action=function(mouse)
                        if mouse=="RightButton" then ns.ItemMenu(c,r) else I.open(c,r) end
                    end
                    a.rows[#a.rows+1]=x
                end
            end
        end
        append(d.pools[1][n] or I.candidates(c,n),false)
        if d.limit then append(d.pools[2][n] or ns.UpgradeRows(c,5,n,nil,d.limit),true) end
        table.sort(a.rows,function(x,y)
            if x.verdict~=y.verdict then
                if x.verdict=="Upgrade" or y.verdict=="Upgrade" then return x.verdict=="Upgrade" end
                return x.verdict<y.verdict
            end
            if x.verdict~="Upgrade" then return x.name<y.name end
            return better(c,x.raw,y.raw)
        end)
        d.details=a
    end
    return a.rows,G.labels[n].."   •   Click to compare. Right-click for actions. Verify prices and eligibility.",
        "No matches for this slot. Check Filters or use Slot finder for all comparisons."
end
local function filters(c)
    local rows={}
    local function add(name,note,value,action)
        rows[#rows+1]={name=name,note=note,value=value,kind="Slot board",icon=134063,action=function()
            action();c.boardRev=(c.boardRev or 0)+1
        end}
    end
    add("Minimum point gain","Cycle through 0, 1, 3, 5, 10 or 20 points.",tostring(c.boardGain or 0),function() c.boardGain=nextValue(points,c.boardGain or 0) end)
    add("Auction price limit","Per item. Other sources are unaffected. Unknown prices fail a cap.",label(c.boardGold or 0),function() c.boardGold=nextValue(caps,c.boardGold or 0) end)
    add("Prefer current level","Show current gear ahead of future suggestions.",c.boardNear and "On" or "Off",function() c.boardNear=not c.boardNear end)
    add("Prefer owned","Prioritize gear in bags and bank within the level preference.",c.boardOwned and "On" or "Off",function() c.boardOwned=not c.boardOwned end)
    add("Reset filters","Restore all sources and current level. Keep watches.","Reset",function()
        c.boardSkip=nil;c.boardOwned=nil;c.boardGain=nil;c.boardGold=nil;c.boardNear=nil;c.boardSpan=nil
    end)
    for i=2,#I.sources do
        local key=I.sources[i]
        add(key,"Toggle this source for the board and its candidates.",source(c,key) and "Included" or "Hidden",function()
            c.boardSkip=c.boardSkip or {};c.boardSkip[key]=not c.boardSkip[key] or nil
        end)
    end
    return rows,"Use the level card to cycle through current, +5, +10 and through level 60."
end
function S.rows(c,m)
    if m==2 then return candidates(c) elseif m==4 then return filters(c) end
    return board(c,m==3)
end

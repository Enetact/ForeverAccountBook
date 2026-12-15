-- A read-only account allocation. Only explicit checklist clicks write local marks.
local _,ns=...
local X={}
ns.Transfers=X
local G,K,J=ns.Gear,ns.Pack,ns.Journey
local focus=setmetatable({},{__mode="k"})
local WEEK=7*86400
local function pos(n)
    return type(n)=="number" and n>0 and n<=2147483647 and n==math.floor(n)
end
local function scan(rows,at,now)
    if not rows then return "Unscanned" end
    if not at or type(at)~="number" or not (at>0 and at<=now) then return "Unknown age" end
    if now-at>=WEEK then return "Stale" end
end
local function age(a,area)
    local at=a[area.."At"]
    local issue=a[area.."Issue"]
    return issue=="Unknown age" and issue or issue=="Unscanned" and issue
        or (issue and issue.." " or "")..date("%d %b %H:%M",at)
end
local function owner(c,key,now)
    local a={c=c,key=key,name=c.name or "?",needs={},stock={},bagAt=c.bagAt or c.bagsAt,bankAt=c.bankAt}
    a.bagIssue=scan(c.bags,a.bagAt,now)
    a.bankIssue=scan(c.bank,a.bankAt,now)
    return a
end
local function byName(a,b)
    if a.name~=b.name then return a.name<b.name end
    return a.key<b.key
end
local function compatible(a,b)
    if a==b then return true end
    local s,t=a.c,b.c
    return s.realm and s.realm~="" and s.realm==t.realm and
        (s.faction=="Alliance" or s.faction=="Horde") and s.faction==t.faction
end
local function identify(q,v)
    q.wanted[v.id]=true
    if v.name and not q.names[v.id] then q.names[v.id]=v.name end
    if v.icon then q.icons[v.id]=v.icon end
end
local function title(q,id) return q.names[id] or G.title({id=id}) end
local function request(q,a,v,qty,recipe)
    identify(q,v)
    local d=a.needs[v.id]
    if not d then
        d={id=v.id,to=a,pack=0,craft=0,uses={},bank=0,firm=0,check=0}
        a.needs[v.id]=d
    end
    if recipe then
        d.craft=d.craft+qty
        d.uses[#d.uses+1]=recipe.." × "..qty
    else d.pack=d.pack+qty end
end

-- Plan quantities are casts. A missing, optional or partial input can hide
-- other reservations, so withhold this character's outgoing offers entirely.
local function demands(q,a)
    local c=a.c
    for _,v in ipairs(K.list(c)) do
        if pos(v.id) and pos(v.qty) then request(q,a,v,v.qty)
        else a.invalid=true end
    end
    local t=c.trade or {}
    if not t.plan or not next(t.plan) then return end
    local seen={}
    for _,book in pairs(t.book or {}) do
        for _,r in ipairs(book.rows or {}) do
            local n=t.plan[r.key]
            if pos(n) and not seen[r.key] then
                seen[r.key]=true
                local ok=not (r.partial or r.choices) and r.mats and #r.mats>0
                for _,m in ipairs(r.mats or {}) do
                    if not pos(m.id) or not pos(m.count) then ok=false end
                end
                if ok then
                    for _,m in ipairs(r.mats) do request(q,a,m,n*m.count,r.name or "Craft") end
                else a.invalid=true end
            end
        end
    end
    for key,n in pairs(t.plan) do
        if n~=0 and not seen[key] then a.invalid=true end
    end
end
local function restriction(v)
    if v.isBound or v.bound or v.binds=="pickup" then return "Bound" end
    if v.itemClass==12 or v.itemClass==13 or v.id==226404 then return "Restricted" end
    if v.itemClass==2 or v.itemClass==4 or v.equipLoc and v.equipLoc~="" and
        v.equipLoc~="INVTYPE_NON_EQUIP_IGNORE" then return "Equipment" end
    if v.isBound~=false and v.bound~=false then return "Check binding" end
end
local function collect(q,a,area,rows)
    if a[area.."Issue"] then return end
    for i,v in ipairs(rows) do
        local id=v.id
        if q.wanted[id] and pos(v.count) then
            identify(q,v)
            local h=a.stock[id]
            if not h then
                h={who=a,id=id,bag=0,bank=0,stacks={},held=0,blocked=0,spare=0,check=0,out=0,to={},verify={}}
                a.stock[id]=h
            end
            local why=restriction(v)
            h[area]=h[area]+v.count
            local rank=not why and 3 or why=="Check binding" and 2 or 1
            h.stacks[#h.stacks+1]={h=h,area=area,stack=v,rank=rank,index=i,free=v.count}
        end
    end
end
local function keepFirst(x,y)
    if x.area~=y.area then return x.area=="bag" end
    if x.rank~=y.rank then return x.rank<y.rank end
    return x.index<y.index
end
local function giveFirst(x,y)
    if x.rank~=y.rank then return x.rank>y.rank end
    if x.area~=y.area then return x.area=="bag" end
    if x.free~=y.free then return x.free>y.free end
    if x.h.who~=y.h.who then return byName(x.h.who,y.h.who) end
    return x.index<y.index
end
local function assign(q,d,s,n)
    local h=s.h
    local own=h.who==d.to
    local verify=not own and s.rank==2
    if own then d.bank=d.bank+n
    else
        if verify then
            d.check=d.check+n;h.verify[d.to]=(h.verify[d.to] or 0)+n
        else d.firm=d.firm+n end
        h.out=h.out+n
        h.to[d.to]=(h.to[d.to] or 0)+n
    end
    s.free=s.free-n
    if h.who==q.me or d.to==q.me then
        q.steps[#q.steps+1]={from=h.who,to=d.to,d=d,s=s,id=d.id,n=n,verify=verify}
    end
end
local function reserve(q,a,h)
    local d=a.needs[h.id]
    local left=d and d.pack+d.craft or 0
    table.sort(h.stacks,keepFirst)
    for _,s in ipairs(h.stacks) do
        local count=math.min(left,s.free)
        if count>0 then
            left=left-count;h.held=h.held+count
            if s.area=="bank" then assign(q,d,s,count)
            else s.free=s.free-count end
        end
        if s.free>0 then
            if s.rank==1 or a.invalid then h.blocked=h.blocked+s.free
            else
                if s.rank==2 then h.check=h.check+s.free else h.spare=h.spare+s.free end
                local pool=q.pool[h.id] or {}
                q.pool[h.id]=pool;pool[#pool+1]=s
            end
        end
    end
end
local function satisfy(q,d)
    local h=d.to.stock[d.id]
    d.bags=h and h.bag or 0
    d.short=math.max(0,d.pack+d.craft-d.bags)
    local left=d.short-d.bank
    if left>0 then
        for _,s in ipairs(q.pool[d.id] or {}) do
            if s.free>0 and s.h.who~=d.to and compatible(s.h.who,d.to) then
                local n=math.min(s.free,left)
                assign(q,d,s,n);left=left-n
                if left==0 then break end
            end
        end
    end
    d.left=left
end
local function ordered(x,y)
    if x.from~=y.from then return byName(x.from,y.from) end
    if x.to~=y.to then return byName(x.to,y.to) end
    if x.verify~=y.verify then return not x.verify end
    if x.id~=y.id then return x.id<y.id end
    if x.s.area~=y.s.area then return x.s.area=="bag" end
    return x.s.index<y.s.index
end
local function ledger(c,id)
    local now=J.clock()
    local q={now=now,owners={},wanted={},names={},icons={},steps={},pool={}}
    if id then q.wanted[id]=true end
    for key,who in pairs(ForeverAccountBookDB and ForeverAccountBookDB.characters or {}) do
        local a=owner(who,key,now)
        q.owners[#q.owners+1]=a
        if c==who then q.me=a end
    end
    if not q.me then q.me=owner(c,"",now);q.owners[#q.owners+1]=q.me end
    table.sort(q.owners,byName)
    for _,a in ipairs(q.owners) do demands(q,a) end
    for _,a in ipairs(q.owners) do
        if not a.bagIssue then
            collect(q,a,"bag",a.c.bags)
            collect(q,a,"bank",a.c.bank)
            for _,h in pairs(a.stock) do reserve(q,a,h) end
        end
    end
    for _,pool in pairs(q.pool) do table.sort(pool,giveFirst) end
    -- The selected character never jumps this queue. Every view agrees
    -- which character is assigned a particular unit, even when stock runs out.
    for _,a in ipairs(q.owners) do
        if not a.bagIssue then
            for _,d in pairs(a.needs) do satisfy(q,d) end
        end
    end
    table.sort(q.steps,ordered)
    return q
end

-- Persist only a small recipient-side set of snapshot-specific checkmarks.
-- Source identifiers are local integers, allocated on the first manual check.
local function fingerprint(step,create)
    local a,b=step.from,step.to
    local token=0
    if a~=b then
        token=a.c.handoffKey
        if not token and create then
            local db=ForeverAccountBookDB
            db.nextHandoffKey=(db.nextHandoffKey or 0)+1
            token=db.nextHandoffKey;a.c.handoffKey=token
        end
        if not token then return end
    end
    local s,v,d=step.s,step.s.stack,step.d
    return table.concat({token,step.id,s.area,v.bag or "?",v.slot or s.index,v.count,
        step.n,s.rank,d.pack,d.craft,d.bags,s.h.held,a.bagAt,a[s.area.."At"],b.bagAt,b.bankAt or 0},"/")
end
local function checked(step,now)
    local marks=step.to.c.handoffChecks
    if not marks then return end
    local at=marks[fingerprint(step)]
    return type(at)=="number" and at<=now and now-at<WEEK
end
local function toggle(step)
    local c=step.to.c
    local key=fingerprint(step,true)
    local marks=c.handoffChecks or {}
    local now=J.clock()
    if checked(step,now) then marks[key]=nil
    else
        local count,first=0,nil
        for k,at in pairs(marks) do
            if type(at)~="number" or at>now or now-at>=WEEK then marks[k]=nil
            else
                count=count+1
                if not first or at<marks[first] then first=k end
            end
        end
        if count>=120 then marks[first]=nil end
        marks[key]=now
    end
    c.handoffChecks=next(marks) and marks or nil
end
local function totals(q)
    local summary={needed=0,covered=0,providers=0,steps=#q.steps,checked=0,outgoing=0,verify=0}
    local byAlt,most={},0
    for _,d in pairs(q.me.needs) do
        if d.short and d.short>0 then
            summary.needed=summary.needed+1
            if d.left+d.check==0 then summary.covered=summary.covered+1 end
        end
    end
    for _,step in ipairs(q.steps) do
        if checked(step,q.now) then summary.checked=summary.checked+1 end
        if step.verify then summary.verify=summary.verify+1 end
        if step.to~=q.me then summary.outgoing=summary.outgoing+1
        elseif step.from~=q.me then
            local a=step.from
            if not byAlt[a] then summary.providers=summary.providers+1 end
            byAlt[a]=(byAlt[a] or 0)+step.n
            if byAlt[a]>most then summary.best=a.name;most=byAlt[a] end
        end
    end
    return summary
end
function X.summary(c) return totals(ledger(c)) end
function X.open(c,id)
    focus[c]=pos(id) and id or nil
    ns.Navigate(86,focus[c] and 2 or 1)
end

local function row(name,note,kind,value,action,icon)
    return {name=name,note=note,kind=kind,value=value,action=action,icon=icon or 133633}
end
local function item(q,id,note,kind,value,action)
    local r=row(title(q,id),note,kind,value,action,q.icons[id] or G.icon(id))
    r.id=id;r.link="item:"..id;r.keywords=tostring(id)
    return r
end
local function go(n,m) return function() ns.Navigate(n,m) end end
local function browse(a,id)
    K.view(a.c).area=3
    ns.VisitCharacter(a.key,69,1)
    if id and ns.FillInput then ns.FillInput(tostring(id)) end
end
local function needRows(q)
    local a=q.me
    local rows={}
    for id,d in pairs(a.needs) do
        if not d.short or d.short>0 then
            local status=not d.short and "Scan bags" or d.left>0 and "Still short" or d.check>0 and "Check binding" or "Located"
            local amount=d.short and (d.bank+d.firm).." / "..d.short or "Unknown"
            local note="Pack "..d.pack.." + crafts "..d.craft.."   •   Bags "..(d.bags or "?").."   •   Bank "..(a.bankIssue and "?" or d.bank)
            local r=item(q,id,note,status,amount,function(mouse)
                if mouse=="RightButton" then ns.Supplies.open(a.c,id)
                else X.open(a.c,id) end
            end)
            r.extra="Active list  •  "..K.names[K.index(a.c)].."\nBags  •  "..age(a,"bag").."\nBank  •  "..age(a,"bank")
            if d.short then
                r.progress=(d.bank+d.firm)/d.short
                r.extra=r.extra.."\nShort in bags  •  "..d.short.."\nOwn bank  •  "..d.bank.."    Alts  •  "..d.firm..
                    "\nCheck binding  •  "..d.check.."    Still to find  •  "..d.left
            end
            if #d.uses>0 then
                table.sort(d.uses)
                r.extra=r.extra.."\nReagents by recipe\n"..table.concat(d.uses,"\n",1,math.min(#d.uses,10))
            end
            r.extra=r.extra.."\nClick for providers. Right-click for crafting."
            rows[#rows+1]=r
        end
    end
    table.sort(rows,function(x,y)
        if (x.progress or 0)~=(y.progress or 0) then return (x.progress or 0)<(y.progress or 0) end
        if x.name~=y.name then return x.name<y.name end
        return x.id<y.id
    end)
    if a.invalid or a.bagIssue then
        table.insert(rows,1,row("Incomplete needs","Check bag age and any incomplete recipe reservations.","Review","Open",go(86,4)))
    end
    if not next(a.needs) then
        rows[#rows+1]=row("Set packing goals","Choose items and required counts for the active list.","Packing lists","Open",go(70,3))
        rows[#rows+1]=row("Plan crafts","Select learned recipes and the number of casts.","Crafting","Open",go(21,1))
    end
    return rows,"Located / short in bags. Click for sources. Right-click for crafting.",
        "All recorded needs are in your bags. Check Pick list for outgoing items."
end
local function filterRow(q,rows,id)
    if id then
        table.insert(rows,1,row("Show all items","Currently filtering by "..title(q,id),"Item #"..id,"Clear",function() focus[q.me.c]=nil end))
    end
end
local function providerRows(q,id)
    local rows={}
    for _,a in ipairs(q.owners) do
        if a~=q.me then
            for key,h in pairs(a.stock) do
                if id==key or not id and q.me.needs[key] and (q.me.needs[key].short or 0)>0 then
                    local n=h.to[q.me] or 0
                    local free=h.spare+h.check-h.out
                    local status=not compatible(a,q.me) and "Check realm / side" or a.invalid and "Check plans"
                        or h.verify[q.me] and "Check binding" or n>0 and "Assigned" or free>0 and h.check>0 and "Check binding"
                        or free>0 and "Available" or h.out>0 and "Other claims" or "Held"
                    local text=a.name.."   •   Held "..h.held.."   •   Other claims "..(h.out-n).."   •   Spare "..free
                    local r=item(q,key,text,status,n>0 and ("×"..n) or "Inspect",function(mouse)
                        if mouse=="RightButton" or n==0 then browse(a,key)
                        else focus[q.me.c]=key;ns.Navigate(86,3) end
                    end)
                    r.extra=a.name.."  •  "..(a.c.realm or "?").."  •  "..(a.c.faction or "?")..
                        "\nBags  •  "..h.bag.."  •  "..age(a,"bag").."\nBank  •  "..(a.bankIssue and "?" or h.bank).."  •  "..age(a,"bank")..
                        "\nReserved locally  •  "..h.held.."\nExcluded  •  "..h.blocked..
                        "\nUnbound surplus  •  "..h.spare.."   Check binding  •  "..h.check..
                        "\nAssigned to "..q.me.name.."  •  "..n.."\nVerify access before moving anything. Right-click to inspect stock."
                    r.priority=n;r.keywords=key.." "..a.name
                    rows[#rows+1]=r
                end
            end
        end
    end
    table.sort(rows,function(a,b)
        if a.priority~=b.priority then return a.priority>b.priority end
        if a.name~=b.name then return a.name<b.name end
        return a.note<b.note
    end)
    local bank=0
    for key,d in pairs(q.me.needs) do if not id or key==id then bank=bank+d.bank end end
    if bank>0 then
        rows[#rows+1]=row("Your bank","Pull these units before asking an alt. Click for exact stacks.","Own bank","×"..bank,go(86,3))
    elseif #rows==0 and id then rows[1]=row("No alt stock located","See Review for missing scans.","Review","Open",go(86,4)) end
    filterRow(q,rows,id)
    return rows,"After local reserves. Click for picks. Right-click for the alt's bags.",
        "No alt providers found. See Review for stale or missing snapshots."
end
local function pickRows(q,id)
    local rows={}
    for _,step in ipairs(q.steps) do
        if not id or id==step.id then
            local a,b,s=step.from,step.to,step.s
            local own=a==b
            local done=checked(step,q.now)
            local place=(s.area=="bank" and "Bank " or "Bag ")..(s.stack.bag or "?").." / "..(s.stack.slot or "?")
            local direction=own and "Own bank" or b==q.me and "Incoming" or "Outgoing"
            local r=item(q,step.id,a.name.." to "..b.name.."   •   "..place,
                step.verify and "Check binding" or direction,(done and "Checked " or "×")..step.n,function(mouse)
                    if mouse=="RightButton" then browse(a,step.id) else toggle(step) end
                end)
            r.done=done;r.keywords=step.id.." "..a.name.." "..b.name.." "..direction.." "..place
            r.extra=direction.."   •   "..a.name.." to "..b.name.."\n"..place.."   •   "..age(a,s.area)..
                "\nPick "..step.n.." from the recorded stack of "..s.stack.count.."."..
                (step.verify and "\nBinding unknown. Verify this exact stack before moving it." or "")..
                "\nClick toggles a local checkmark only. No inventory changes.\nRight-click to inspect the source."
            rows[#rows+1]=r
        end
    end
    if #rows==0 and id then rows[1]=row("No matching handoffs","Check restrictions and scan age.","Review","Open",go(86,4)) end
    filterRow(q,rows,id)
    return rows,"Manual only. Check binding first. Click to mark. Right-click to inspect.",
        "No pending bank pulls or handoffs. Set packing or crafting targets."
end
local function reviewRows(q)
    local rows={
        row("Stock rules","Only bag and personal bank scans under seven days old count.","Packing lists","Edit",go(70,4)),
        row("Plan reservations","Active kit plus direct reagents. Incomplete plans block outgoing stock.","Crafting","Review",go(21,1)),
        row("Manual checks","Verify binding and access. Marks never count as deliveries.","Pick list","Open",go(86,3))
    }
    rows[1].extra="No mail, guild storage, shared stock, equipped items or auction listings. Refresh both inventories in game."
    rows[2].extra="Each owner keeps their own requirements first. Then matching realm and faction requests are served in character name order.\nUnknown binding is last and excluded from located counts."
    rows[3].extra="A check applies to one allocation and its scans. Recheck after refreshing stock. A changed quantity or scan can clear a mark."
    for _,a in ipairs(q.owners) do
        local tag=a.bagIssue or a.invalid and "Check plans" or not compatible(a,q.me) and "Check realm / side"
            or a.bankIssue and "Bags only" or a==q.me and "Selected" or "Scanned"
        local blocked,verify=0,0
        for _,h in pairs(a.stock) do blocked=blocked+h.blocked;verify=verify+h.check end
        local r=row(a.name,"Bags "..age(a,"bag").."   •   Bank "..age(a,"bank"),tag,
            verify>0 and "Check binding" or "Inspect",function()
                if a.invalid then ns.VisitCharacter(a.key,21,1) else browse(a) end
            end)
        r.extra=(a.c.realm or "Unknown realm").."  •  "..(a.c.faction or "Unknown side")..
            "\nRelevant surplus excluded  •  "..blocked.."\nBinding unknown  •  "..verify..
            (a.invalid and "\nUnresolved plan. Refresh learned recipes and verify the active packing list." or "")..
            (a.bagIssue and "\nScan this character's bags before allocating any stock." or "")..
            (a.bankIssue and "\nReopen this character's bank to refresh it." or "")..
            (not compatible(a,q.me) and "\nCross-realm, cross-faction and unknown routes are excluded." or "")
        rows[#rows+1]=r
    end
    return rows,"Verify item restrictions in game. Select an alt to review their scans."
end
function X.rows(c,m)
    local id=focus[c]
    local q=ledger(c,id)
    if m==2 then return providerRows(q,id) end
    if m==3 then return pickRows(q,id) end
    if m==4 then return reviewRows(q) end
    return needRows(q)
end

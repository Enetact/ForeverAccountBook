-- Account crafting projections. Read snapshots, never move items or queue game actions.
local _,ns=...
local S={}
ns.Supplies=S
local selected,choices={},{}
local pooled=false
local SHARED={}
local function positive(n)
    return type(n)=="number" and n>=1 and n<=1000000000 and n==math.floor(n)
end
local function ownerName(c)
    if c==SHARED then return "Shared vault" end
    return (c.name or "?")..(c.realm and (" ("..c.realm..")") or "")
end
local function stamp(at)
    return at and date("%d %b %H:%M",at) or "unscanned"
end
local function remember(q,id,name,icon)
    if not positive(id) then return end
    if name and name~="" then q.names[id]=name end
    if icon then q.icons[id]=icon end
end
local function itemName(q,id)
    if q.names[id] then return q.names[id] end
    local meta=ns.CatalogByID and ns.CatalogByID(id)
    return meta and meta.name or (ns.Gear and ns.Gear.title({id=id})) or "Item #"..id
end
local function recipeInfo(q,a,prof,book,r)
    if not r.key or a.keys[r.key] then return end
    a.keys[r.key]=true
    local n=a.c.trade.plan and a.c.trade.plan[r.key]
    local v={r=r,who=a,prof=prof,at=book.at,n=positive(n) and n or 0,parts={}}
    local id=positive(r.output) and r.output
    if id then
        remember(q,id,nil,r.icon)
        if not q.makers[id] then
            q.makers[id]={}
            q.stats.products=q.stats.products+1
        end
        table.insert(q.makers[id],v)
    end
    local inputs={}
    for _,mat in ipairs(r.mats or {}) do
        if positive(mat.id) and positive(mat.count) then
            remember(q,mat.id,mat.name,mat.icon)
            local p=inputs[mat.id]
            if not p then
                p={id=mat.id,count=0};inputs[mat.id]=p
                v.parts[#v.parts+1]=p
                q.uses[p.id]=q.uses[p.id] or {}
                table.insert(q.uses[p.id],v)
            end
            p.count=p.count+mat.count
        else v.issue="Invalid input" end
    end
    if r.partial or #v.parts==0 then v.issue="Check inputs"
    elseif r.choices then v.issue="First option"
    elseif not id then v.issue="No item output"
    elseif not positive(r.madeMin) or (r.madeMax and r.madeMax<r.madeMin) then v.issue="Check yield" end
    q.recipes[#q.recipes+1]=v
    if v.n>0 then
        q.plans[#q.plans+1]=v
        q.stats.plans=q.stats.plans+1
        q.stats.casts=q.stats.casts+v.n
        if v.issue then q.stats.warnings=q.stats.warnings+1 end
    end
end
local function byRecipe(a,b)
    if a.who.name~=b.who.name then return a.who.name<b.who.name end
    if a.r.name~=b.r.name then return a.r.name<b.r.name end
    if a.r.key~=b.r.key then return a.r.key<b.r.key end
    return a.who.key<b.who.key
end
local function snapshot(c)
    local db=ForeverAccountBookDB or {}
    local q={c=c,owners={},stock={},names={},icons={},makers={},uses={},recipes={},plans={},lost={},
        stats={plans=0,casts=0,materials=0,shortages=0,crafters=0,products=0,missing=0,warnings=0}}
    local function countStock(who,rows,field,at)
        if not rows then q.stats.missing=q.stats.missing+1;return end
        for _,v in ipairs(rows) do
            if positive(v.id) and positive(v.count) then
                remember(q,v.id,v.name,v.icon)
                local s=q.stock[v.id] or {total=0,holders={}}
                local h=s.holders[who] or {bags=0,bank=0,n=0}
                h[field]=h[field]+v.count;h[field.."At"]=at;h.n=h.n+v.count
                s.holders[who]=h;s.total=s.total+v.count;q.stock[v.id]=s
            end
        end
    end
    for key,who in pairs(db.characters or {}) do
        q.owners[#q.owners+1]={key=key,c=who,name=ownerName(who),keys={}}
    end
    table.sort(q.owners,function(a,b) return a.name<b.name or a.name==b.name and a.key<b.key end)
    for _,a in ipairs(q.owners) do
        local who=a.c
        countStock(who,who.bags,"bags",who.bagsAt or who.bagAt)
        countStock(who,who.bank,"bank",who.bankAt)
        local trade=who.trade or {}
        if trade.book and next(trade.book) then q.stats.crafters=q.stats.crafters+1 end
        for prof,book in pairs(trade.book or {}) do
            for _,r in ipairs(book.rows or {}) do recipeInfo(q,a,prof,book,r) end
        end
        for k,n in pairs(trade.plan or {}) do
            if positive(n) and not a.keys[k] then
                q.lost[#q.lost+1]={owner=a,key=k,n=n}
                q.stats.warnings=q.stats.warnings+1
            end
        end
    end
    if db.sharedStock then countStock(SHARED,db.sharedStock.rows,"bank",db.sharedStock.at) end
    table.sort(q.plans,byRecipe)
    return q
end
local function selectedRecipe(q,id)
    local wanted=choices[id]
    local first
    for _,v in ipairs(q.makers[id] or {}) do
        if wanted and wanted.c==v.who.c and wanted.key==v.r.key then return v end
        if not first or (first.who.c~=q.c and v.who.c==q.c) then first=v end
    end
    return first
end

-- A new ledger per projection. Planned intermediate batches can satisfy another
-- recipe's inputs. Consume each unit just once, including excess from batch yields.
local function ledger(q,expand)
    local d={need={},stock={},steps={},pending={},active={},extra=0,transfers={},unresolved=0}
    local function available(id)
        if not d.stock[id] then
            local pool={}
            for owner,h in pairs(q.stock[id] and q.stock[id].holders or {}) do pool[owner]=h.n end
            d.stock[id]=pool
        end
        return d.stock[id]
    end
    local function take(id,who,n)
        local pool=available(id)
        local function use(from)
            local units=math.min(n,pool[from] or 0)
            if units==0 then return end
            if from~=who then
                d.transfers[#d.transfers+1]={id=id,from=from,to=who,n=units}
            end
            n=n-units;pool[from]=pool[from]-units
        end
        use(who);use(SHARED)
        if n>0 and pooled then
            for _,a in ipairs(q.owners) do if n==0 then break end;use(a.c) end
        end
        return n
    end
    local produce
    local function request(v,p,n,depth)
        local id,who=p.id,v.who.c
        local need=d.need[id] or {id=id,n=0,short=0,uses={}}
        d.need[id]=need;need.n=need.n+n
        need.uses[#need.uses+1]=v.who.name.."  •  "..v.r.name.." × "..n
        n=take(id,who,n)
        if n<=0 then return end
        local reason
        if expand and d.active[id] then reason="Cycle"
        elseif expand and depth>=12 then reason="Depth limit"
        elseif expand then
            local candidate,chosen
            local preferred=choices[id]
            for _,maker in ipairs(q.makers[id] or {}) do
                if not pooled and maker.who.c~=who then reason=reason or "Other crafter"
                elseif maker.issue then reason=maker.issue
                else
                    if d.pending[maker] then
                        produce(maker,maker.n,false,depth+1)
                        n=take(id,who,n)
                        if n<=0 then return end
                    end
                    if not candidate or candidate.who.c~=who and maker.who.c==who then candidate=maker end
                    if preferred and maker.who.c==preferred.c and maker.r.key==preferred.key then
                        candidate=maker
                        -- Other already-planned batches still take priority over new casts.
                        chosen=maker
                    end
                end
            end
            candidate=chosen or candidate
            if candidate then
                local casts=math.ceil(n/candidate.r.madeMin)
                if d.extra>=300 or not positive(casts) then reason="Plan limit"
                else
                    d.extra=d.extra+1
                    produce(candidate,casts,true,depth+1)
                    n=take(id,who,n)
                end
            end
        end
        if n>0 then
            need.short=need.short+n
            need.reason=reason or need.reason
            if reason then d.unresolved=d.unresolved+1 end
        end
    end
    produce=function(v,n,auto,depth)
        if not auto then d.pending[v]=nil end
        local id=v.r.output
        if id then d.active[id]=true end
        for _,p in ipairs(v.parts) do request(v,p,p.count*n,depth) end
        if id then d.active[id]=nil end
        if expand then
            if not v.issue then
                local pool=available(id)
                pool[v.who.c]=(pool[v.who.c] or 0)+n*v.r.madeMin
            end
            d.steps[#d.steps+1]={recipe=v,n=n,auto=auto}
        end
    end
    for _,v in ipairs(q.plans) do d.pending[v]=true end
    for _,v in ipairs(q.plans) do if d.pending[v] then produce(v,v.n,false,0) end end
    return d
end
function S.summary(c)
    local q=snapshot(c)
    local d=ledger(q,false)
    for _,need in pairs(d.need) do
        q.stats.materials=q.stats.materials+1
        if need.short>0 then q.stats.shortages=q.stats.shortages+1 end
    end
    return q.stats
end

local function row(name,note,kind,value,action)
    return {name=name,note=note,kind=kind,value=value,action=action}
end
local function go(t,m) return function() ns.Navigate(t,m) end end
function S.open(c,id)
    if not c or not positive(id) then return end
    selected[c]=id
    ns.Navigate(65,2)
end
local function item(q,id,note,kind,value)
    local r=row(itemName(q,id),note,kind,value,function(button)
        if button=="RightButton" and ns.MarketWatch then ns.MarketWatch(q.c,id,itemName(q,id))
        else S.open(q.c,id) end
    end)
    r.id=id;r.link="item:"..id;r.icon=q.icons[id];r.keywords=tostring(id)
    return r
end
local function poolRow()
    return row("Use other characters’ stock",pooled and "Includes other crafters and their stock. Check binding, realms and transfers."
        or "Uses each crafter's own stock and the shared vault. Verify withdrawals.",
        "Session estimate",pooled and "Pooled" or "Separate",function() pooled=not pooled;return true end)
end
local function heading(q,list)
    list[#list+1]=poolRow()
    if q.stats.warnings+q.stats.missing>0 then
        list[#list+1]=row("Review coverage",q.stats.missing.." missing bag or bank scans  •  "..q.stats.warnings.." uncertain or missing plans",
            "Lower bound","Crafters",go(64,4))
    end
    if #q.plans==0 then
        list[#list+1]=row("Choose a recipe","Select Products, then adjust the number of casts on the actual crafter.","Account plans","Products",go(65,1))
    end
end
local function ownerStock(owner,h)
    if owner==SHARED then return "Shared vault  •  "..h.n.."  •  "..stamp(h.bankAt) end
    local parts={}
    if h.bags>0 then parts[#parts+1]=h.bags.." bags ("..stamp(h.bagsAt)..")" end
    if h.bank>0 then parts[#parts+1]=h.bank.." bank ("..stamp(h.bankAt)..")" end
    return ownerName(owner).."  •  "..table.concat(parts,", ")
end
local function stockNotes(q,id)
    local lines={}
    for owner,h in pairs(q.stock[id] and q.stock[id].holders or {}) do lines[#lines+1]=ownerStock(owner,h) end
    table.sort(lines)
    return table.concat(lines,"\n")
end
local function sortedNeeds(q,d,onlyShort)
    local list={}
    for _,v in pairs(d.need) do
        if not onlyShort or v.short>0 then
            v.name=itemName(q,v.id)
            list[#list+1]=v
        end
    end
    table.sort(list,function(a,b) return a.short>b.short or a.short==b.short and a.name<b.name end)
    return list
end
local function supplies(q,mode)
    local list={}
    if mode==4 then
        for _,v in ipairs(q.lost) do
            local a=v.owner
            list[#list+1]=row("Missing recipe  •  "..a.name,v.key.."  •  Reopen the profession to refresh the recipe.",
                "Not counted",v.n.." casts")
        end
        for _,a in ipairs(q.owners) do
            local owner=a.c
            local detail="Bags "..stamp(owner.bagsAt or owner.bagAt).."  •  Bank "..stamp(owner.bankAt)
            local books=owner.trade and owner.trade.book or {}
            if not next(books) then
                list[#list+1]=row(a.name,detail,"Open a profession","Unscanned")
            end
            local names={}
            for prof in pairs(books) do names[#names+1]=prof end
            table.sort(names)
            for _,prof in ipairs(names) do
                local book=books[prof]
                local note=prof.."  •  "..stamp(book.at).."  •  "..detail
                local b=row(a.name,note,prof,#(book.rows or {}).." recipes",function()
                    if ns.VisitCharacter then ns.VisitCharacter(a.key,21,1) end
                end)
                local keys={}
                for _,r in ipairs(book.rows or {}) do keys[#keys+1]=r.name.." "..(r.output or "") end
                b.keywords=table.concat(keys," ");b.extra=detail
                list[#list+1]=b
            end
        end
        return list,"Search by recipe or item ID. Click a recorded crafter to view their book."
    end
    local d=ledger(q,false)
    if mode~=2 then heading(q,list) end
    local needs=sortedNeeds(q,d,mode==3)
    for _,v in ipairs(needs) do
        local s=q.stock[v.id] or {total=0,holders={}}
        if mode==2 then
            for owner,h in pairs(s.holders) do
                if owner~=q.c then
                    local b=item(q,v.id,ownerStock(owner,h),owner==SHARED and "Shared" or "Other character",h.n.." recorded")
                    b.extra="Check binding and access before counting a transfer."
                    list[#list+1]=b
                end
            end
        else
            local b=item(q,v.id,v.n.." required  •  "..s.total.." account stock  •  "..(v.n-v.short).." allocated",
                #v.uses.." recipes",v.short>0 and "Need "..v.short or "Allocated")
            b.progress=1-v.short/v.n
            b.extra=stockNotes(q,v.id).."\nRequired by\n"..table.concat(v.uses,"\n")
            list[#list+1]=b
        end
    end
    if mode==2 then return list,"Recorded elsewhere. Quantities can already be committed to other plans.","No planned ingredients observed on other characters or in the shared vault." end
    if mode==3 and #needs==0 and #q.plans>0 then
        list[#list+1]=row("No known direct gaps","Verify freshness, special requirements and vault access before crafting.","Recorded only","Review",go(64,4))
    end
    list[#list+1]=row("Expand crafted ingredients","Calculate intermediate batches before buying direct gaps.","Craft routes","Steps",go(65,3))
    return list,"Direct inputs for all planned casts. Click an item for ownership and uses."
end

local function yieldText(v)
    local r=v.r
    if not positive(r.madeMin) then return "Yield ?" end
    return "Yield "..r.madeMin..(positive(r.madeMax) and r.madeMax>r.madeMin and "–"..r.madeMax or "")
end
local function product(q,v)
    local r=v.r
    local a=row(r.name,v.who.name.."  •  "..yieldText(v).."  •  "..stamp(v.at),v.issue or v.prof,
        v.n>0 and v.n.." casts" or "Inspect",function(mouse)
            if mouse=="RightButton" then ns.AdjustCraftPlan(v.who.c,r.key,"LeftButton")
            elseif positive(r.output) then
                choices[r.output]={c=v.who.c,key=r.key}
                S.open(q.c,r.output)
            elseif ns.VisitCharacter then ns.VisitCharacter(v.who.key,21,1) end
        end)
    a.icon=r.icon
    a.keywords=v.prof.." "..(r.output or "").." "..r.key
    a.extra="Click for ingredients. Right-click adds a craft on "..v.who.name.."."
    return a
end
local function ingredients(q)
    local id=selected[q.c]
    if not id then
        return {row("Select a product","Inspect a known recipe or a required material first.","Craft routes","Products",go(65,1))},"Select an item from Materials or Products."
    end
    local s=q.stock[id] or {total=0,holders={}}
    local list={row(itemName(q,id),"Item #"..id.."  •  Click to review this character’s auction observations.",
        "Account stock",s.total.." units",function() if ns.MarketOpen then ns.MarketOpen(q.c,id) end end)}
    local v=selectedRecipe(q,id)
    if v then
        local r=v.r
        list[#list+1]=row("Planned casts  •  "..v.who.name,
            "Left +1  •  Right −1  •  Shift for 5  •  "..yieldText(v),v.issue or v.prof,tostring(v.n),
            function(mouse) ns.AdjustCraftPlan(v.who.c,r.key,mouse) end)
        local qty=math.max(1,v.n)
        for _,p in ipairs(v.parts) do
            local stock=q.stock[p.id] or {holders={}}
            local here=stock.holders[v.who.c]
            local b=item(q,p.id,p.count.." per cast  •  "..(here and here.n or 0).." on crafter  •  "..(stock.total or 0).." account",
                v.n>0 and "Planned inputs" or "Preview only",qty*p.count.." required")
            b.extra=stockNotes(q,p.id)
            list[#list+1]=b
        end
        list[#list+1]=row("All planned crafts","Follow dependency order and check remaining gaps.","Craft routes","Steps",go(65,3))
        for _,candidate in ipairs(q.makers[id]) do
            local b=product(q,candidate)
            b.kind=candidate==v and "Selected" or "Alternative"
            list[#list+1]=b
        end
    else
        list[#list+1]=row("No recorded recipe","Open your characters' learned professions to discover other sources.","Recipes","Crafters",go(64,4))
    end
    for who,h in pairs(s.holders) do
        list[#list+1]=row(ownerName(who),ownerStock(who,h),"Verify access",tostring(h.n))
    end
    for _,use in ipairs(q.uses[id] or {}) do
        local b=product(q,use)
        b.kind="Used by"
        list[#list+1]=b
    end
    return list,"Select a maker to prefer it this session. Stock is shared across plans."
end

local function amount(n)
    return ns.Journey and ns.Journey.money(n) or n.."c"
end
local function estimated(c,id,n,t)
    local market=c.market and c.market.items and c.market.items[id]
    local sample=market and market.samples and market.samples[#market.samples]
    if not sample then return nil,"No price" end
    if market.missing or not t or type(sample.at)~="number" or type(sample.expires)~="number"
        or sample.at>t or sample.expires<=t or type(sample.price)~="number" or sample.price<=0 then
        return nil,"Refresh price"
    end
    if type(sample.count)~="number" or sample.count<n then return nil,"Low supply" end
    return n*sample.price,amount(sample.price).." each"
end
local function routes(q,mode)
    local list={}
    if mode==1 then
        table.sort(q.recipes,function(a,b)
            if a.n~=b.n then return a.n>b.n end
            return byRecipe(a,b)
        end)
        for _,v in ipairs(q.recipes) do list[#list+1]=product(q,v) end
        return list,"Click for inputs. Right-click adds a cast on the named crafter.",
            "Open learned professions to record products, materials and yields."
    end
    if mode==2 then return ingredients(q) end
    local d=ledger(q,true)
    heading(q,list)
    local gaps=sortedNeeds(q,d,true)
    if mode==3 then
        list[#list+1]=row("Shopping before crafting","Produce listed batches in order after resolving shortages and access.",
            d.extra.." extra batches",#gaps.." gaps",go(65,4))
        for i,step in ipairs(d.steps) do
            local v,n=step.recipe,step.n
            local b=product(q,v)
            b.name=i..". "..b.name
            b.note=v.who.name.."  •  "..n.." casts  •  "..(v.issue or "At least "..(n*v.r.madeMin).." produced")
            b.kind=v.prof;b.value=step.auto and "Intermediate" or "Planned"
            local parts={}
            for _,p in ipairs(v.parts) do parts[#parts+1]=itemName(q,p.id).." × "..(n*p.count) end
            b.extra=table.concat(parts,"\n").."\nRequired inputs before stock. Extra batches are estimates only."
            b.action=function()
                if positive(v.r.output) then
                    choices[v.r.output]={c=v.who.c,key=v.r.key}
                    S.open(q.c,v.r.output)
                elseif ns.VisitCharacter then ns.VisitCharacter(v.who.key,21,1) end
            end
            list[#list+1]=b
        end
        for _,x in ipairs(d.transfers) do
            list[#list+1]=item(q,x.id,ownerName(x.from).." to "..ownerName(x.to),"Verify transfer",tostring(x.n))
        end
        return list,"Assumes listed inputs acquired. Planned output can feed another recipe."
    end
    local t=(GetServerTime and GetServerTime()) or (time and time())
    local priced,total=0,0
    local top=row("Remaining inputs","","","",go(65,3))
    list[#list+1]=top
    for _,g in ipairs(gaps) do
        local cost,note=estimated(q.c,g.id,g.short,t)
        if cost then total=total+cost;priced=priced+1 end
        local b=item(q,g.id,g.short.." missing  •  "..note.."  •  "..g.n.." used across steps",
            g.reason or "Acquire",cost and amount(cost) or "Check")
        b.extra="Needed by\n"..table.concat(g.uses,"\n").."\nVerify withdrawal, binding and supply. Right-click to watch."
        list[#list+1]=b
    end
    top.note=priced.." / "..#gaps.." gaps priced  •  "..#d.transfers.." withdrawals or transfers to verify"
    top.kind="Priced subtotal"
    top.value=priced>0 and amount(total) or #gaps==0 and "No known gap" or "Unknown"
    return list,"Click to inspect. Right-click to watch. Check unpriced gaps in game."
end
function ns.SupplyRows(c,t,m)
    if not c then return {},"","Select a character." end
    local q=snapshot(c)
    if t==64 then return supplies(q,m) end
    return routes(q,m)
end

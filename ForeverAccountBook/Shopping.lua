-- One character's purchase estimate. Read the original plans each time. No orders or moves.
local _,ns=...
local G,J,P=ns.Gear,ns.Journey,ns.Planner
local S={};ns.Shopping=S
local plans={
    {key="pack",name="Packing list",page=70,mode=1,default=true,note="Keep the active kit stocked."},
    {key="goal",name="Item goals",page=11,mode=1,default=true,note="Count worn copies toward item goals only."},
    {key="craft",name="Craft plans",page=21,mode=2,default=true,note="Include reagents for saved casts."},
    {key="raid",name="Raid supplies",page=23,mode=2,note="Use role suggestions and adjusted targets."},
    {key="enhance",name="Enhancements",page=103,mode=3,note="Include the current enhancement plan and services."},
    {key="skill",name="Skill route",page=93,mode=3,note="Add projected attempts to planned casts."}
}
local filters={"All","Missing","Check","Ready"}
local views=setmetatable({},{__mode="k"})
local function view(c)
    if not views[c] then views[c]={filter=1} end
    return views[c]
end
local function options(c)
    c.shopping=c.shopping or {}
    return c.shopping
end
local function valid(n)
    return type(n)=="number" and n>=1 and n<=2147483647 and n==math.floor(n)
end
local function size(t)
    local count=0
    for _ in pairs(t) do count=count+1 end
    return count
end
local function clean(name)
    if type(name)=="string" and name~="" and #name<=180 and not name:find("[|%c]") then return name end
end
local function invalid()
    P.message="Enter an item ID or link and 1 to 99999 extra units. Zero removes the extra."
    return false
end
local function set(c,id,n,name)
    if not c or not valid(id) or n~=0 and not valid(n) or n>99999 then return invalid() end
    local list=c.shopping and c.shopping.manual or {}
    if n==0 then
        if not list[id] then P.message="No extra units to remove.";return false end
        list[id]=nil
        P.message="Extra units removed. Other plans kept."
    else
        if not list[id] and size(list)>=80 then P.message="80 manual items saved. Remove one before adding another.";return false end
        local v={id=id,qty=n,name=clean(name) or (list[id] and list[id].name)}
        list[id]=v
        P.message=G.title(v).."  •  "..n.." extra"
    end
    options(c).manual=next(list) and list or nil
    view(c).filter=1
    return true
end
function S.add(c,item,qty)
    local id=type(item)=="table" and item.id or item
    if not c or not valid(id) or qty~=nil and not valid(qty) then return invalid() end
    local old=c.shopping and c.shopping.manual and c.shopping.manual[id]
    return set(c,id,(old and old.qty or 0)+(qty or 1),type(item)=="table" and item.name)
end
function S.input(c,text)
    if type(text)~="string" or #text>1024 then return invalid() end
    local s=text:match("^%s*(.-)%s*$")
    local id,n=s:gsub("^item:",""):match("^#?(%d+)%s+(%d+)$")
    if not id then id=s:gsub("^item:",""):match("^#?(%d+)$") end
    local name
    if not id then
        local link=s:gsub("^|c%x%x%x%x%x%x%x%x",""):gsub("|r","")
        id,name,n=link:match("^|Hitem:(%d+)[^|]*|h%[([^|]+)%]|h%s*(%d*)$")
    end
    return set(c,tonumber(id),tonumber(n) or 1,name)
end
function S.cycle(c,mouse)
    local v=view(c)
    v.filter=(v.filter-1+(mouse=="RightButton" and -1 or 1))%#filters+1
end
function S.clear(c) view(c).id=nil end
function S.toggleBank(c)
    local o=options(c)
    o.bank=not o.bank
end
local function enabled(o,p)
    if o[p.key]~=nil then return o[p.key]==true end
    return p.default==true
end
local function row(name,note,kind,value,fn,icon)
    return {name=name,note=note,kind=kind,value=value,action=fn,icon=icon or 133633}
end
local function go(t,m) return function() ns.Navigate(t,m) end end
local function fresh(rows,at,now)
    return rows and type(at)=="number" and at>0 and at<=now and now-at<604800
end
local function stamp(at) return at and date("%d %b %H:%M",at) or "Unscanned" end
local function issue(a,why,t,m)
    a.issues[#a.issues+1]=row(why,"Resolve this before relying on a total.","Plan","Review",go(t,m),134400)
end
local function request(a,key,id,n,name)
    if not valid(id) or not valid(n) then return end
    local r=a.by[id]
    if not r then
        r={id=id,name=clean(name),link="item:"..id,pack=0,goal=0,craft=0,raid=0,enhance=0,skill=0,manual=0,alt=0}
        a.by[id]=r;a.items[#a.items+1]=r
    end
    r.name=r.name or clean(name)
    r[key]=r[key]+n
end
local function sources(c,a,o)
    for _,p in ipairs(plans) do
        a.enabled[p.key]=enabled(o,p)
        if a.enabled[p.key] then a.sources=a.sources+1 end
    end
    for id,v in pairs(o.manual or {}) do
        request(a,"manual",id,v.qty,v.name)
        a.manual=a.manual+1
    end
    for _,v in ipairs(ns.Pack.list(c)) do
        if not valid(v.id) or not valid(v.qty) then a.uncertain=true
        elseif a.enabled.pack then request(a,"pack",v.id,v.qty,v.name)
        else a.kit[v.id]=(a.kit[v.id] or 0)+v.qty end
    end
    if a.uncertain then issue(a,"Check packing list",70,1) end
    if c.trade and c.trade.plan and next(c.trade.plan) then
        local inputs=ns.Training.inputs(c)
        if inputs.uncertain then a.uncertain=true;issue(a,"Incomplete craft reservations",21,1) end
        if a.enabled.craft then
            for _,v in ipairs(inputs.all) do
                if v.planned>0 and not v.incomplete then
                    for _,part in ipairs(v.parts) do request(a,"craft",part.id,v.planned*part.n,part.name) end
                end
            end
        else a.reserved=inputs.reserved end
    end
    if a.enabled.goal then
        for _,v in ipairs(c.goals or {}) do
            if v.kind=="item" then request(a,"goal",v.id,v.qty,v.name) end
        end
    end
    if a.enabled.raid then
        for _,v in ipairs(P.consumables(c)) do
            if v.score==1 or (c.bookSupplies and c.bookSupplies[v.id]) then
                request(a,"raid",v.id,v.qty,v.name)
            end
        end
    end
    if a.enabled.enhance then
        local h=ns.Enhancements.summary(c)
        if not a.gearFresh or h.unknown>0 then issue(a,"Check equipped items and links",103,1) end
        for _,v in ipairs(h.list) do
            if v.id then request(a,"enhance",v.id,v.qty)
            else
                a.services=a.services+v.qty
                a.issues[#a.issues+1]=row(v.name,v.note,"Service","Ask",v.action,v.icon)
            end
        end
    end
    if a.enabled.skill then
        local skill=ns.SkillRoute.summary(c)
        if skill.partial then issue(a,skill.stop or "Partial skill route",93,4) end
        for _,v in ipairs(ns.SkillRoute.rows(c,3)) do
            if v.id then request(a,"skill",v.id,v.qty,v.name) end
        end
    end
end

-- Show possible copies separately. Binding, reservations and access can prevent a transfer.
local function otherCharacters(c,a)
    if #a.items==0 or not c.realm or c.realm=="" or (c.faction~="Horde" and c.faction~="Alliance") then return end
    for _,other in pairs(ForeverAccountBookDB.characters or {}) do
        if other~=c and other.realm==c.realm and other.faction==c.faction then
            local function count(rows,at)
                if not fresh(rows,at,a.now) then return end
                for _,v in ipairs(rows) do
                    local r=a.by[v.id]
                    if r and valid(v.count) and not (v.bound or v.isBound or v.binds=="pickup") then r.alt=r.alt+v.count end
                end
            end
            count(other.bags,other.bagAt or other.bagsAt)
            count(other.bank,other.bankAt)
        end
    end
end
local function allocate(a,r,q)
    r.bags=a.bagFresh and (q.bags or 0) or nil
    r.bank=a.bankFresh and (q.bank or 0) or nil
    local stock=math.max(r.pack,r.raid,r.goal)
    local extra=r.craft+r.skill+r.enhance+r.manual
    r.qty=stock+extra
    -- Equipped copies can satisfy a goal but cannot also be packed, consumed or sold.
    r.worn=a.gearFresh and math.min(q.gear or 0,stock-math.max(r.pack,r.raid)) or 0
    local pack=a.kit[r.id] or 0
    local craft=a.reserved[r.id] or 0
    r.reserved=craft+math.max(0,pack-(stock-r.worn))
    if a.uncertain then r.issue="Check plans"
    elseif not r.bags then r.issue="Refresh bags"
    else
        local free=math.max(0,r.bags+(a.bank and r.bank or 0)-craft)
        local shared=stock-r.worn
        local held=math.min(free,shared)+r.worn+math.min(extra,math.max(0,free-math.max(pack,shared)))
        if held<r.qty and a.bank and not r.bank then r.issue="Refresh bank"
        elseif held<r.qty and not a.gearFresh and (q.gear or 0)>0 and r.goal>math.max(r.pack,r.raid) then r.issue="Refresh gear"
        else
            r.held=held
            r.need=r.qty-held
            r.progress=held/r.qty
        end
    end
end
local function evaluate(c,a,r)
    if r.issue then
        r.status=r.issue;r.value="Unknown";a.unknown=a.unknown+1
    elseif r.need==0 then
        r.status="Ready";r.value="Covered";r.cost=0
        a.ready=a.ready+1
    else
        a.missing=a.missing+1;a.units=a.units+r.need
        local unit,why,sample=ns.MarketQuote(c,r.id,r.need,a.now)
        r.status="Need "..r.need
        r.quote=why or "Unseen"
        if sample then r.at=sample.at;r.depth=sample.count end
        if unit and unit>0 then
            r.unit=unit;r.cost=unit*r.need;r.value=J.money(r.cost)
            a.subtotal=a.subtotal+r.cost
        else
            a.unpriced=a.unpriced+1
            r.value=r.quote
        end
    end
    r.check=r.cost==nil
end
local function model(c)
    local v,o=view(c),c.shopping or {}
    local a={now=J.clock(),enabled={},kit={},reserved={},items={},by={},issues={},filter=filters[v.filter],bank=o.bank==true,
        ready=0,missing=0,units=0,unknown=0,unpriced=0,services=0,subtotal=0,manual=0,sources=0}
    a.gearFresh=fresh(c.gear,c.gearAt,a.now)
    a.bagFresh=fresh(c.bags,c.bagAt or c.bagsAt,a.now)
    a.bankFresh=fresh(c.bank,c.bankAt,a.now)
    sources(c,a,o)
    otherCharacters(c,a)
    local inv=G.inventory(c).quantities
    for _,r in ipairs(a.items) do
        local item=not r.name and ns.CatalogByID and ns.CatalogByID(r.id)
        r.name=G.title({id=r.id,name=r.name or item and item.name})
        allocate(a,r,inv[r.id] or {})
        evaluate(c,a,r)
    end
    a.total=#a.items
    a.selected=a.by[v.id] and a.by[v.id].name
    a.partial=a.unknown>0 or a.unpriced>0 or #a.issues>0
    if not a.partial then a.cost=a.subtotal end
    a.reserve=type(c.cashReserve)=="number" and math.max(0,c.cashReserve) or 0
    if c==J.player() and not G.read(InCombatLockdown) then
        local wallet=G.read(GetMoney)
        if type(wallet)=="number" and wallet>=0 then
            a.wallet=wallet
            a.available=math.max(0,wallet-a.reserve)
            if a.cost then a.affordable=a.cost<=a.available end
        end
    end
    return a
end
function S.summary(c)
    local a=model(c or {})
    a.items,a.by,a.issues,a.enabled,a.kit,a.reserved=nil,nil,nil,nil,nil,nil
    return a
end

local function uses(r)
    local list={}
    for _,p in ipairs(plans) do if r[p.key]>0 then list[#list+1]=p.name.." ×"..r[p.key] end end
    if r.manual>0 then list[#list+1]="Extra ×"..r.manual end
    return table.concat(list,"  •  ")
end
local function choose(c,r)
    return function(mouse)
        if mouse=="RightButton" and ns.ItemMenu then return ns.ItemMenu(c,r) end
        view(c).id=r.id
        ns.Navigate(114,2)
    end
end
local function order(x,y)
    local function rank(r) return not r.need and 1 or r.need>0 and 2 or 3 end
    if rank(x)~=rank(y) then return rank(x)<rank(y) end
    if x.name~=y.name then return x.name<y.name end
    return x.id<y.id
end
local function needs(c,a)
    local rows={}
    for _,r in ipairs(a.items) do
        if a.filter=="All" or a.filter=="Missing" and r.need and r.need>0 or
            a.filter=="Check" and r.check or a.filter=="Ready" and r.need==0 then
            r.note=(r.held or "?").." / "..r.qty.." covered  •  "..uses(r)
            r.action=choose(c,r)
            r.icon=G.icon(r.id)
            r.kind=r.status
            r.extra="Bags "..(r.bags or "?").."  •  Bank "..(r.bank or "?")..(a.bank and " included" or " excluded")
                .."\nWorn for goals "..r.worn.."  •  Other reservations "..r.reserved.."  •  Alt sightings "..r.alt
                .."\n"..uses(r).."\nClick for sources and edits. Right-click for item actions."
            rows[#rows+1]=r
        end
    end
    table.sort(rows,order)
    local empty=a.total==0 and (#a.issues>0 and "Check Budget for services and incomplete plans." or "Enter an item ID and quantity or choose plans in Options.")
        or "No items match this filter. Cycle the filter for other items."
    return rows,"Enter ID or link plus quantity. Use 0 to remove. Click for sources.",empty
end
local function detail(c,a,r)
    local rows={}
    local id=r.id
    local function add(x) rows[#rows+1]=x end
    add(row(r.name,"Bags "..(r.bags or "?").."  •  Bank "..(r.bank or "?").."  •  Worn for goals "..r.worn,
        r.status,r.held and r.held.." / "..r.qty or "Unknown",function() ns.BagAtlas.show(c,id,r.name) end,G.icon(id)))
    add(row("Extra units","Click to add one. Right-click to subtract. Shift changes ten.","Manual",r.manual,function(mouse)
        local step=G.read(IsShiftKeyDown) and 10 or 1
        if mouse=="RightButton" then step=-step end
        local cur=c.shopping and c.shopping.manual and c.shopping.manual[id]
        set(c,id,math.max(0,(cur and cur.qty or 0)+step),r.name)
    end,132620))
    local note=r.unit and J.money(r.unit).." each" or r.value
    if r.at then note=note.."  •  "..r.depth.." observed  •  "..stamp(r.at) end
    add(row("Market observations",note,r.need and r.need.." needed" or "Check stock","History",function() ns.MarketOpen(c,id) end,133785))
    add(row("Other characters",r.alt.." seen on this realm and side. Verify binding and commitments.","Bag atlas","Owners",
        function() ns.BagAtlas.show(c,id,r.name) end))
    add(row("Check reservations","Review packing and crafting claims before moving anything.","Protected",r.reserved,
        function() ns.Transfers.open(c,id) end))
    for _,p in ipairs(plans) do
        if r[p.key]>0 then
            local shared=p.key=="pack" or p.key=="raid" or p.key=="goal"
            add(row(p.name,p.note,shared and "Shared target" or "Additional",r[p.key],go(p.page,p.mode)))
        end
    end
    return rows,"Stock targets share the largest requirement. Casts, enhancement items, skill attempts and extras add units."
end
local function sourcesPage(c,a)
    if a.selected then return detail(c,a,a.by[view(c).id]) end
    local rows={}
    table.sort(a.items,order)
    for _,r in ipairs(a.items) do
        local x=row(r.name,uses(r),r.manual.." extra",r.qty.." total",choose(c,r),G.icon(r.id))
        x.id=r.id;x.link=r.link;x.extra="Click for stock, prices and manual adjustments."
        rows[#rows+1]=x
    end
    for _,x in ipairs(a.issues) do rows[#rows+1]=x end
    return rows,"Select an item to inspect its plans and change the extra quantity.","Add items in Needs or enable plans in Options."
end
local function budget(c,a)
    local rows={}
    local result=a.partial and "Incomplete" or not a.wallet and "Check wallet" or a.affordable and "Within budget" or "Over budget"
    rows[1]=row(a.partial and "Priced subtotal" or "Estimated total",
        a.unpriced.." unpriced  •  "..a.unknown.." unknown stock  •  "..a.services.." services",
        result,J.money(a.subtotal),go(114,1),133785)
    rows[2]=row("After gold reserve",a.wallet and J.money(a.wallet).." wallet  •  "..J.money(a.reserve).." reserved"
        or "Open this character outside combat to check current funds.","Available",J.money(a.available),go(104,4),133784)
    if a.available and a.cost then
        rows[#rows+1]=row(a.affordable and "Remaining funds" or "Additional funds needed",
            "Compare estimated prices to money above your reserve.","Estimate",J.money(math.abs(a.available-a.cost)),go(104,1),133785)
    end
    for _,x in ipairs(a.issues) do rows[#rows+1]=x end
    table.sort(a.items,function(x,y)
        if (x.cost or -1)~=(y.cost or -1) then return (x.cost or -1)>(y.cost or -1) end
        return x.id<y.id
    end)
    for _,r in ipairs(a.items) do
        if r.need~=0 then
            local note=r.unit and r.need.." × "..J.money(r.unit) or r.status
            local x=row(r.name,note,r.quote or "Check",r.value,function() ns.MarketOpen(c,r.id) end,G.icon(r.id))
            x.id=r.id;x.link=r.link
            x.extra=r.at and "Observed "..r.depth.." units at "..stamp(r.at)..". Check current lots and stack sizes." or "Check inventory and current listings."
            rows[#rows+1]=x
        end
    end
    return rows,"Recorded unit prices only. Listing depth, whole stacks, service fees and availability can change."
end
local function settings(c,a)
    local rows={}
    for _,p in ipairs(plans) do
        rows[#rows+1]=row(p.name,p.note,"Source",a.enabled[p.key] and "On" or "Off",function(mouse)
            if mouse=="RightButton" then return ns.Navigate(p.page,p.mode) end
            local o=options(c)
            o[p.key]=not enabled(o,p)
        end)
    end
    rows[#rows+1]=row("Personal bank","Include bank stock scanned in the last seven days.","Stock",a.bank and "On" or "Off",function() S.toggleBank(c) end)
    rows[#rows+1]=row("Manual extras","Enter an item link or ID with quantity in Needs. Use zero to remove.","Items",a.manual,go(114,1),132620)
    return rows,"Click to toggle. Right-click for the plan. Disabled kit and craft plans still protect their stock."
end
S.snapshot=model
function S.rows(c,m,context)
    if not c then return {},"","Choose a character." end
    local a=context or model(c)
    if m==2 then return sourcesPage(c,a)
    elseif m==3 then return budget(c,a)
    elseif m==4 then return settings(c,a) end
    return needs(c,a)
end

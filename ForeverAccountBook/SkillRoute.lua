-- Project attempts against recorded ranks. No craft, purchase or inventory actions.
local _,ns=...
local S={}
ns.SkillRoute=S
local T,J,G=ns.Training,ns.Journey,ns.Gear
local methods={"Difficulty","Lowest cash","Bags only"}
local colors={"Orange","Yellow","Green"}
local limits={"Orange only","Up to yellow","All colors"}
local function valid(n)
    return type(n)=="number" and n>0 and n<1e9 and n==math.floor(n)
end
local function money(n)
    if not n then return "Unknown" end
    if n<100 then return n.."c" end
    if n<10000 then return math.floor(n/100).."s "..(n%100).."c" end
    return J.money(n)
end
local function stamp(t)
    return type(t)=="number" and t>0 and date("%d %b %H:%M",t) or "unknown"
end
local function settings(c)
    c.skillRoute=c.skillRoute or {}
    return c.skillRoute
end
function S.open(c,prof)
    if not c then return end
    if type(prof)=="table" then prof=prof.name end
    if type(prof)=="string" and prof~="" then settings(c).name=prof end
    ns.Navigate(93,1)
end
local function target(p,n)
    if not p.rank or p.rank>=p.cap then return end
    local s=settings(p.c)
    s.goals=s.goals or {}
    s.goals[p.name]=math.max(p.rank+1,math.min(p.cap,n))
end
-- Trade replaces a profession book on scan. Cache only its ability to train
-- at this rank when the bar must choose between several unnamed defaults.
local defaults=setmetatable({},{__mode="k"})
local function eligible(book,skill)
    if not book or not skill or not valid(skill.rank) or not valid(skill.max) or skill.rank>=skill.max then return end
    local saved=defaults[book]
    if saved and saved.rank==skill.rank and saved.rows==book.rows then return saved.ok end
    local ok=false
    for _,r in ipairs(book.rows or {}) do
        if r.key and not r.partial and not r.choices and r.mats and #r.mats>0 then
            local _,order=ns.Field.difficulty(r,skill.rank)
            if order<=3 then
                ok=true
                for _,m in ipairs(r.mats) do if not valid(m.id) or not valid(m.count) then ok=false;break end end
                if ok then break end
            end
        end
    end
    defaults[book]={rank=skill.rank,rows=book.rows,ok=ok}
    return ok
end
local function profession(a,s,counts)
    if s.name and (a.skills[s.name] or a.books[s.name]) then return s.name end
    if #a.names==1 then return a.names[1] end
    local best,selected=-1
    for _,name in ipairs(a.names) do
        local skill=a.skills[name]
        local ready=counts and counts[name] or not counts and eligible(a.books[name],skill)
        local score=(ready and 8 or 0)+(a.books[name] and 4 or 0)
        if skill and valid(skill.rank) and valid(skill.max) then
            score=score+(skill.rank<skill.max and 2 or 1)
        end
        if score>best then best=score;selected=name end
    end
    return selected
end
local function ranks(skill,s,name)
    local rank=skill and valid(skill.rank) and skill.rank or nil
    local cap=skill and valid(skill.max) and skill.max or nil
    local stored=s.goals and s.goals[name]
    local fixed=valid(stored)
    local goal=rank and cap and (fixed and stored or math.min(rank+10,cap))
    return rank,goal,cap,fixed
end
function S.readout(c)
    if not c then return {} end
    local s=c.skillRoute or {}
    if s.name then
        for _,v in ipairs(c.skills or {}) do
            if v.name==s.name then
                local rank,goal=ranks(v,s,s.name)
                return {name=s.name,rank=rank,goal=goal}
            end
        end
    end
    local a={names={},skills={},books=c.trade and c.trade.book or {}}
    for _,v in ipairs(c.skills or {}) do
        if v.name and not a.skills[v.name] then a.skills[v.name]=v;a.names[#a.names+1]=v.name end
    end
    for name in pairs(a.books) do
        if not a.skills[name] then a.names[#a.names+1]=name end
    end
    table.sort(a.names)
    local name=profession(a,s)
    local rank,goal=ranks(a.skills[name],s,name)
    return {name=name,rank=rank,goal=goal}
end
local function selectSkill(a,p)
    p.counts={}
    for _,v in ipairs(a.all) do
        if not v.reason or v.reason=="Scan bags" then p.counts[v.prof]=(p.counts[v.prof] or 0)+1 end
    end
    p.name=profession(a,p.settings,p.counts)
    p.rank,p.goal,p.cap,p.fixed=ranks(a.skills[p.name],p.settings,p.name)
    p.book=a.books[p.name]
end

-- This is an additional scenario, so it protects all current crafts (including
-- planned casts of the chosen recipe) as well as the active packing list.
local function prepare(p)
    local a,c=p.a,p.c
    local at=c.bagAt or c.bagsAt
    if not c.bags then p.issue="Scan bags"
    elseif type(at)~="number" or at<=0 or at>a.now or a.now-at>=7*86400 then p.issue="Refresh bags" end
    if a.uncertain then p.issue="Check craft plans" end
    local kit={}
    for _,v in ipairs(ns.Pack.list(c)) do
        if valid(v.id) and valid(v.qty) then kit[v.id]=(kit[v.id] or 0)+v.qty
        else p.issue="Check packing list" end
    end
    for _,v in ipairs(a.all) do
        if v.prof==p.name then
            if v.reason and v.reason~="Scan bags" then
                p.skipped[#p.skipped+1]=v
            else
                p.recipes[#p.recipes+1]=v
                for _,part in ipairs(v.parts) do
                    local id=part.id
                    local m=p.items[id]
                    if not m then
                        local reserved,packed=a.reserved[id] or 0,kit[id] or 0
                        local held=a.bags[id] or 0
                        local price,state,sample=ns.MarketQuote(c,id,1,a.now)
                        m={id=id,name=part.name,icon=part.icon,held=held,reserved=reserved,packed=packed,
                            price=price,state=state,sample=sample,used=0,uses={}}
                        if not p.issue then m.free=math.max(0,held-reserved-packed) end
                        p.items[id]=m
                    end
                    part.material=m
                end
            end
        end
    end
end
-- Quote depth is shared across the entire route. An individual attempt may
-- look cheap even when earlier steps have already used up the observed supply.
local function marginal(v,n)
    local cost,unknown=0,0
    for _,part in ipairs(v.parts) do
        local m=part.material
        if not m.free then return nil,#v.parts end
        local total=m.used+n*part.n
        if total>m.free then
            if not m.price or total-m.free>m.sample.count then unknown=unknown+1
            else cost=cost+(total-math.max(m.free,m.used))*m.price end
        end
    end
    if unknown>0 then return nil,unknown end
    return cost,0
end
local function better(p,v,b)
    if not b then return true end
    if v.unknown~=b.unknown then return v.unknown<b.unknown end
    if p.method==2 and v.cash~=b.cash then return v.cash<b.cash end
    if v.order~=b.order then return v.order<b.order end
    if v.cash~=b.cash then return v.cash<b.cash end
    if v.bands[3]~=b.bands[3] then return v.bands[3]<b.bands[3] end
    return v.r.key<b.r.key
end
local function selectRecipe(p,rank,previous)
    -- Ranks only rise and available stock only decreases. A competing recipe
    -- cannot improve while the winner's color and marginal cost stay fixed.
    if previous and rank<previous.bands[previous.order] then
        local cash,unknown=marginal(previous,p.n)
        if cash==previous.cash and unknown==previous.unknown then return previous end
    end
    local best
    local usable,allowed=false,false
    for _,v in ipairs(p.recipes) do
        -- The thresholds and initial order are the Fieldwork reference bands.
        -- Crossing equal thresholds together avoids a fictitious extra rank.
        while v.order<=3 and rank>=v.bands[v.order] do v.order=v.order+1 end
        if v.order<=3 then usable=true end
        if v.order<=p.limit then
            allowed=true
            v.cash,v.unknown=marginal(v,p.n)
            if (p.method~=3 or v.cash==0) and better(p,v,best) then best=v end
        end
    end
    if not best then
        if #p.recipes==0 then p.stop="No eligible recipes"
        elseif not usable then p.stop="All recipes gray"
        elseif not allowed then p.stop="Color limit"
        else p.stop=p.issue or "Bag limit" end
    end
    return best
end
local function consume(p,v,rank)
    local previous=p.groups[#p.groups]
    local state=not v.cash and "Unknown" or v.cash==0 and "Bags" or "Buy"
    local g=previous
    if not g or g.v~=v or g.order~=v.order or g.state~=state then
        g={v=v,first=rank,order=v.order,casts=0,state=state,cash=0}
        p.groups[#p.groups+1]=g
    end
    g.last=rank+1;g.casts=g.casts+p.n
    g.cash=g.cash and v.cash and g.cash+v.cash
    for _,part in ipairs(v.parts) do
        local m=part.material
        if m.used==0 then p.materials[#p.materials+1]=m end
        m.used=m.used+p.n*part.n
        m.uses[v.r.name]=(m.uses[v.r.name] or 0)+p.n*part.n
    end
    p.attempts=p.attempts+p.n
    p.spent=p.spent and v.cash and p.spent+v.cash
    if p.spent and (p.spent==0 or p.a.budget and p.spent<=p.a.budget) then p.within=rank+1 end
    p.through=rank+1
end
local function amount(m,need)
    if not m.free then return end
    local buy=math.max(0,need-m.free)
    if buy==0 then return 0,0 end
    if m.price and m.sample.count>=buy then return buy,m.price*buy end
    return buy
end
local function total(p)
    p.subtotal=0;p.single=0
    for _,m in ipairs(p.materials) do
        m.buy,m.cash=amount(m,m.used)
        local _,one=amount(m,m.used/p.n)
        p.single=p.single and one and p.single+one
        if m.buy and m.buy>0 then p.missing=p.missing+1 end
        if m.cash then p.subtotal=p.subtotal+m.cash
        else p.unpriced=p.unpriced+1 end
        if not m.free then m.state="Stock unknown"
        elseif m.buy==0 then m.state="In bags"
        elseif m.price and not m.cash then m.state="Low supply" end
    end
    p.steps=#p.groups
    p.partial=not p.goal or not p.through or p.through<p.goal
    if not p.partial and p.unpriced==0 then p.cost=p.subtotal end
end
local function model(c)
    local a=T.inputs(c)
    local s=c.skillRoute or {}
    local p={c=c,a=a,settings=s,n=valid(s.n) and math.min(3,s.n) or 1,method=methods[s.method] and s.method or 1,
        limit=limits[s.limit] and s.limit or 3,groups={},items={},materials={},recipes={},skipped={},
        attempts=0,missing=0,unpriced=0,spent=0}
    selectSkill(a,p)
    p.through=p.rank;p.within=p.rank
    prepare(p)
    if not p.name then p.stop="Choose a profession"
    elseif not p.goal then p.stop="Check rank and cap"
    elseif p.rank>=p.cap then p.stop="At skill cap"
    elseif p.rank>=p.goal then p.stop="Goal reached"
    elseif not p.book then p.stop="Open profession"
    else
        local previous
        for rank=p.rank,math.min(p.goal,p.cap)-1 do
            local v=selectRecipe(p,rank,previous)
            if not v then break end
            consume(p,v,rank)
            previous=v
        end
        if p.through<p.goal and not p.stop then p.stop="At skill cap" end
    end
    total(p)
    return p
end
function S.summary(c)
    if not c then return {missing=0,steps=0,attempts=0,unpriced=0,partial=true} end
    local p=model(c)
    return {name=p.name,rank=p.rank,goal=p.goal,missing=p.missing,cost=p.cost,through=p.through,
        steps=p.steps,attempts=p.attempts,unpriced=p.unpriced,partial=p.partial,stop=p.stop}
end

local function row(name,note,kind,value,action,icon)
    return {name=name,note=note,kind=kind,value=value,action=action,icon=icon or 134708}
end
local function go(m) return function() ns.Navigate(93,m) end end
local function span(p)
    return (p.rank or "?").." to "..(p.goal or "?")
end
local function header(p)
    local hint=p.stop or ("Model through "..p.through)
    local r=row(p.name or "Choose a profession",hint.."   •   "..p.attempts.." attempts   •   Click for goal",
        span(p),money(p.cost),go(1))
    if p.goal and p.rank<p.goal then r.progress=(p.through-p.rank)/(p.goal-p.rank) end
    r.extra="Projected ranks with "..p.n.." attempts per point. No guaranteed gains.\n"..
        "Fully priced material subtotal  •  "..money(p.subtotal).."\nUnknown inputs  •  "..p.unpriced..
        "\nUnmodeled ranks and unknown purchases are excluded from the subtotal."
    return r
end
local function adjust(p,key,mod,value)
    return function(mouse)
        settings(p.c)[key]=(value-1+(mouse=="RightButton" and -1 or 1))%mod+1
    end
end
local function goals(p)
    local rows={}
    if p.name then
        local now=header(p)
        now.action=go(2)
        now.note=(p.stop or (p.steps.." steps")).."   •   "..p.attempts.." attempts   •   Open steps"
        rows[1]=now
        if p.goal and p.rank<p.cap then
            rows[#rows+1]=row("Target rank","Click +1, right-click −1. Shift changes five. Training cap "..p.cap,
                p.fixed and "Saved goal" or "Preview",tostring(p.goal),function(mouse)
                    local shift=G.read(IsShiftKeyDown)
                    target(p,math.max(p.goal,p.rank)+(mouse=="RightButton" and -1 or 1)*(shift and 5 or 1))
                end)
            local options={}
            for _,n in ipairs({5,10,25}) do
                if p.rank+n<p.cap then options[#options+1]=p.rank+n end
            end
            options[#options+1]=p.cap
            local nextGoal=options[1]
            for _,n in ipairs(options) do if n>p.goal then nextGoal=n;break end end
            rows[#rows+1]=row("Milestones","Click to select the next preset. Right-click to save the current target.",
                table.concat(options," / "),tostring(nextGoal),function(mouse)
                    target(p,mouse=="RightButton" and math.max(p.rank+1,p.goal) or nextGoal)
                end)
        else
            rows[#rows+1]=row("Check your trainer","Refresh rank, cap and learned recipes before spending.","Skills","Review",function() ns.Navigate(58,1) end)
        end
        rows[#rows+1]=row("Attempts per point","Try budgets of 1, 2 or 3 crafts per rank. No gain is guaranteed.",
            "Scenario","×"..p.n,adjust(p,"n",3,p.n))
        rows[#rows+1]=row("Recipe preference","Cycle difficulty, lowest cash or only materials already in bags.",
            "Priority",methods[p.method],adjust(p,"method",#methods,p.method))
        rows[#rows].extra="Each rank uses one learned recipe. Known cash costs take priority over uncertain prices. The method chooses between remaining candidates at each rank."
        rows[#rows+1]=row("Difficulty limit","Cycle orange only, orange and yellow, or all non-gray recipes.",
            "Allowed",limits[p.limit],adjust(p,"limit",#limits,p.limit))
    end
    for _,name in ipairs(p.a.names) do
        local skill=p.a.skills[name]
        local count=p.counts[name] or 0
        local status=skill and valid(skill.rank) and valid(skill.max) and skill.rank.." / "..skill.max or "Unknown rank"
        local note=p.a.books[name] and (count.." eligible now   •   Scanned "..stamp(p.a.books[name].at)) or "Open your profession to record learned recipes."
        rows[#rows+1]=row(name,note,status,p.name==name and "Selected" or "Choose",function() S.open(p.c,name) end)
    end
    return rows,"Choose a profession below. Adjust the target, then inspect Steps.",
        "Scan your character and open a profession to record learned recipes."
end
local function stepRows(p)
    local rows={header(p)}
    for _,g in ipairs(p.groups) do
        local v=g.v
        local band=colors[g.order]
        local r=row(v.r.name,g.casts.." casts   •   "..band.."   •   "..g.state,g.first.." to "..g.last,money(g.cash),
            function(mouse) T.open(p.c,mouse=="RightButton" and p.name or v.r.key) end,v.r.icon)
        local lines={"Reference color  •  "..band.." until rank "..v.bands[g.order],
            "Assumes "..p.n.." attempts per rank. Recheck actual skill after each gain."}
        for _,part in ipairs(v.parts) do
            lines[#lines+1]=(part.name or G.title(part)).." × "..g.casts*part.n
        end
        if v.yield and v.r.output then lines[#lines+1]="Minimum output for these casts  •  "..g.casts*v.yield end
        lines[#lines+1]="Outputs never fund later steps. Right-click to compare recipes at the current rank."
        r.extra=table.concat(lines,"\n")
        r.keywords=v.r.key.." "..band.." "..g.first.." "..g.last
        rows[#rows+1]=r
    end
    if p.stop then
        rows[#rows+1]=row(p.stop,"Review your current cap, available recipes, goals and filters.",
            "Through "..(p.through or "?"),"Review",go(4))
    end
    return rows,"Modeled ranks only. Click for a recipe. Recheck color after each gain."
end
local function shopping(p)
    local rows={header(p)}
    if p.issue then rows[#rows+1]=row(p.issue,"Only gross requirements are shown. Purchases are unknown.","Stock","Review",go(4)) end
    table.sort(p.materials,function(a,b)
        if (a.buy or 0)~=(b.buy or 0) then return (a.buy or 0)>(b.buy or 0) end
        return a.id<b.id
    end)
    for _,m in ipairs(p.materials) do
        local source=m.sample
        local note=m.used.." required   •   "..(m.free or "?").." free   •   "..(m.buy or "?").." to find"
        local r=row(m.name or G.title(m),note,m.state,money(m.cash),function(mouse)
            if mouse=="RightButton" then ns.Transfers.open(p.c,m.id) else ns.MarketOpen(p.c,m.id) end
        end,m.icon or G.icon(m.id))
        r.id=m.id;r.qty=m.used;r.link="item:"..m.id;r.keywords=tostring(m.id)
        local breakdown={}
        for name,n in pairs(m.uses) do breakdown[#breakdown+1]=name.." × "..n end
        table.sort(breakdown)
        local lines={"Recorded bags  •  "..(p.c.bags and m.held or "?").."    Bank  •  "..(p.c.bank and (p.a.bank[m.id] or 0) or "?"),
            "Other crafts  •  "..m.reserved.."    Packing list  •  "..m.packed,
            source and ("Observed  •  "..source.count.." at "..money(source.price).." each  •  "..stamp(source.at)) or "No observed quote.",
            "Bank excluded. Verify price, access and stack size before buying.",
            "Route inputs by recipe"}
        for i=1,math.min(10,#breakdown) do lines[#lines+1]=breakdown[i] end
        if #breakdown>10 then lines[#lines+1]="More recipes in Steps" end
        r.extra=table.concat(lines,"\n")
        if m.free then r.progress=math.min(1,m.free/m.used) end
        rows[#rows+1]=r
    end
    if #p.materials==0 then rows[#rows+1]=row("No projected materials","Review your target or missing recipe data.","Steps","Open",go(2)) end
    return rows,"Click for price history. Right-click for spare stock. No orders placed."
end
local function review(p)
    local rows={header(p)}
    if p.partial or p.stop then
        local reason=p.stop or "Partial route"
        local note="Check learned recipes, rank and current training cap."
        if reason=="All recipes gray" then note="No remaining learned recipe has a usable band. Check your trainer."
        elseif reason=="Color limit" then note="The selected color limit excludes all remaining recipes."
        elseif reason=="Bag limit" then note="No allowed batch fits in remaining free stock."
        elseif reason=="Goal reached" then note="Your recorded rank has reached this milestone. Choose the next one." end
        rows[#rows+1]=row(reason,note,"Goal","Review",go(1))
    end
    local summary=row("Attempts and cost",p.attempts.." planned casts. Prices cover "..(#p.materials-p.unpriced).." / "..#p.materials.." inputs.",
        p.partial and "Partial" or "Scenario",money(p.cost),go(2))
    summary.extra="A scenario assumes one point per "..p.n.." attempts. A point may require more or fewer casts. There is no known finite upper bound.\n"..
        "Using one cast per rank on this same route segment would cost "..(#p.groups>0 and money(p.single) or "unknown")..
        ".\nNo output credit, vendor fees, trainer fees, tools, proc effects or cooldown model."
    rows[#rows+1]=summary
    rows[#rows+1]=row("Shopping subtotal",p.missing.." input types short   •   "..p.unpriced.." unknown costs. Excludes unpriced lines.",
        "Known lines",#p.materials>p.unpriced and money(p.subtotal) or "Unknown",go(3))
    rows[#rows+1]=row("Training budget",p.a.share.."% of recorded cash. Covered purchases through rank "..(p.within or "?")..".",
        "Edit in Training",money(p.a.budget),function() T.open(p.c) end)
    rows[#rows+1]=row(p.issue or "Bag reservations","Active kit and all current craft plans are protected. Bank excluded.",
        "Bags",stamp(p.c.bagAt or p.c.bagsAt),function() ns.Navigate(64,1) end)
    rows[#rows+1]=row("Recorded profession","Skill "..stamp(p.c.skillAt).."   •   Recipes "..stamp(p.book and p.book.at),
        #p.recipes.." eligible",#p.skipped.." excluded",function() T.open(p.c,p.name) end)
    rows[#rows+1]=row("Selection rules","Each rank uses currently learned recipes and remaining price depth.",
        methods[p.method],limits[p.limit],go(1))
    rows[#rows].extra="At each rank prefer fewer unpriced inputs, then the selected priority. Ties use earlier gray thresholds and recipe key.\nThis local choice can miss cheaper combinations. No future recipe unlocks are assumed.\nFresh prices may change. Verify actual stack costs."
    table.sort(p.skipped,function(a,b) return a.r.key<b.r.key end)
    for _,v in ipairs(p.skipped) do
        rows[#rows+1]=row(v.r.name,"Excluded from this route. Click for the recorded recipe.",
            v.reason,"Inspect",function() T.open(p.c,v.r.key) end,v.r.icon)
    end
    return rows,"Reopen your profession after rank changes. Prices and bands can change."
end
function S.rows(c,m)
    if not c then return {},"","Select a character." end
    local p=model(c)
    if m==2 then return stepRows(p) end
    if m==3 then return shopping(p) end
    if m==4 then return review(p) end
    return goals(p)
end

-- Compare attempts using known recipe inputs. Difficulty is a reference band,
-- never a promised point, a success probability or a forecast of rank changes.
local _,ns=...
local T={}
ns.Training=T
local states=setmetatable({},{__mode="k"})
local shares={100,50,25,10,0}
local orders={"Cash","Replacement","Difficulty"}
local function view(c)
    local s=states[c]
    if not s then s={share=1,order=1,batch=1};states[c]=s end
    return s
end
local function number(n)
    return type(n)=="number" and n>=0 and n<1e14 and math.floor(n)==n
end
local function positive(n) return number(n) and n>0 end
local function gold(value)
    if not value then return "Unknown" end
    if value==0 then return "0c" end
    if value<100 then return value.."c" end
    if value<10000 then return math.floor(value/100).."s "..(value%100).."c" end
    return ns.Journey.money(value)
end
local function stamp(t) return t and date("%d %b %H:%M",t) or "unknown" end
local function row(name,note,kind,value,action)
    return {name=name,note=note,kind=kind,value=value,action=action}
end
local function go(t,m) return function() ns.Navigate(t,m) end end
local function stock(source)
    local have={}
    for _,v in ipairs(source or {}) do
        if positive(v.id) and positive(v.count) then have[v.id]=(have[v.id] or 0)+v.count end
    end
    return have
end
local function inspect(a,prof,book,r)
    local key=r.key
    if not key or a.byKey[key] then return end
    local skill=a.skills[prof]
    local rank=skill and skill.rank
    local color,order,bands=ns.Field.difficulty(r,positive(rank) and rank)
    local n=positive(a.plan[key]) and a.plan[key] or 0
    local v={r=r,prof=prof,at=book.at,skill=skill,color=color,order=order,bands=bands,
        planned=n,parts={},incomplete=r.partial or r.choices}
    local seen={}
    for _,m in ipairs(r.mats or {}) do
        if positive(m.id) and positive(m.count) then
            local p=seen[m.id]
            if not p then
                p={id=m.id,n=0,name=m.name,icon=m.icon}
                seen[p.id]=p;v.parts[#v.parts+1]=p
            end
            p.n=p.n+m.count
            a.reserved[p.id]=(a.reserved[p.id] or 0)+m.count*n
        else v.incomplete=true end
    end
    if #v.parts==0 then v.incomplete=true end
    if not positive(rank) or not positive(skill.max) then v.reason="Check rank"
    elseif rank>=skill.max then v.reason="At cap"
    elseif not bands then v.reason="Check band"
    elseif color=="Gray" then v.reason="Gray"
    elseif v.incomplete then v.reason=r.choices and "Check options" or "Check inputs"
    elseif not a.c.bags then v.reason="Scan bags" end
    if positive(r.madeMin) and (not r.madeMax or positive(r.madeMax) and r.madeMax>=r.madeMin) then
        v.yield=r.madeMin
    end
    a.byKey[key]=v
    a.all[#a.all+1]=v
end

-- Other existing plans reserve bag units first. A selected batch represents a
-- new total for its own recipe, so that recipe's existing casts are not counted twice.
local function prepare(a,v)
    local limit
    for _,p in ipairs(v.parts) do
        p.held=a.bags[p.id] or 0
        p.other=math.max(0,(a.reserved[p.id] or 0)-p.n*v.planned)
        p.free=math.max(0,p.held-p.other)
        limit=math.min(limit or math.huge,math.floor(p.free/p.n))
        p.price,p.state,p.sample=ns.MarketQuote(a.c,p.id,1,a.now)
    end
    if a.c.bags and not v.incomplete then v.ready=limit end
end
local function batch(a,v,n)
    local b={units=v.yield and n*v.yield,cost=0,replace=0,coverage=0,gaps=0}
    if v.incomplete then b.cost=nil;b.replace=nil;return b end
    if not a.c.bags then b.cost=nil end
    for _,p in ipairs(v.parts) do
        local need=p.n*n
        local buy=math.max(0,need-p.free)
        if p.price and p.sample.count>=need then
            b.coverage=b.coverage+1
            if b.replace then b.replace=b.replace+p.price*need end
        else b.replace=nil end
        if buy>0 then
            if not p.price or p.sample.count<buy then
                b.gaps=b.gaps+1
                b.cost=nil
            elseif b.cost then b.cost=b.cost+buy*p.price end
        end
    end
    b.fits=b.cost and (b.cost==0 or a.budget and b.cost<=a.budget)
    return b
end
local function better(a,b,order)
    local function score(v)
        if order==2 then return v.one.replace or math.huge end
        if order==3 then return v.order end
        return v.one.cost or math.huge
    end
    if score(a)~=score(b) then return score(a)<score(b) end
    if a.order~=b.order then return a.order<b.order end
    if a.one.cost~=b.one.cost then return (a.one.cost or math.huge)<(b.one.cost or math.huge) end
    if a.one.replace~=b.one.replace then return (a.one.replace or math.huge)<(b.one.replace or math.huge) end
    if a.r.name~=b.r.name then return a.r.name<b.r.name end
    return a.r.key<b.r.key
end
-- Freshly aggregated learned recipes, bag totals and all current reservations.
-- Each planner applies its own batch and purchase rules to this snapshot.
function T.inputs(c)
    local s=view(c)
    local trade=c.trade or {}
    local share=shares[s.share]
    local a={c=c,s=s,all={},byKey={},books=trade.book or {},plan=trade.plan or {},skills={},names={},
        bags=stock(c.bags),bank=stock(c.bank),reserved={},now=ns.Journey.clock(),share=share,
        budget=share==0 and 0 or number(c.money) and math.floor(c.money*share/100) or nil}
    local stats={skills=0,books=0,recipes=0,candidates=0,stocked=0,affordable=0,missing=0}
    for _,v in ipairs(c.skills or {}) do
        if v.name and not a.skills[v.name] then
            a.skills[v.name]=v;a.names[#a.names+1]=v.name
            stats.skills=stats.skills+1
        end
    end
    for name,book in pairs(a.books) do
        stats.books=stats.books+1
        if not a.skills[name] then a.names[#a.names+1]=name end
        for _,r in ipairs(book.rows or {}) do inspect(a,name,book,r) end
    end
    for key,n in pairs(a.plan) do
        if positive(n) and (not a.byKey[key] or a.byKey[key].incomplete) then a.uncertain=true end
    end
    table.sort(a.names)
    return a,stats
end
local function analyze(c)
    local a,stats=T.inputs(c)
    local best
    for _,v in ipairs(a.all) do
        prepare(a,v)
        v.one=batch(a,v,1)
        stats.recipes=stats.recipes+1
        if not v.reason then
            stats.candidates=stats.candidates+1
            if v.ready and v.ready>0 then stats.stocked=stats.stocked+1 end
            if v.one.fits then
                stats.affordable=stats.affordable+1
                if not best or better(v,best,1) then best=v end
            end
        end
        v.missing=(v.reason and v.reason~="At cap" and v.reason~="Gray") or
            (not v.reason and (not v.one.cost or not v.one.replace or (not a.budget and v.one.cost>0)))
        if v.missing then stats.missing=stats.missing+1 end
    end
    if best then stats.best=best.r.name;stats.cost=best.one.cost end
    a.stats=stats
    return a
end
function T.summary(c)
    if not c then return {skills=0,books=0,recipes=0,candidates=0,stocked=0,affordable=0,missing=0} end
    return analyze(c).stats
end
local function choose(c,v)
    local s=view(c)
    s.key=v.r.key;s.prof=v.prof;s.batch=1
    ns.Navigate(77,1)
end
function T.open(c,ref)
    if not c then return end
    local s=view(c)
    if not ref then s.prof=nil;s.key=nil;ns.Navigate(76,1);return end
    if type(ref)=="table" then ref=ref.key or ref.name end
    local a=analyze(c)
    if a.byKey[ref] then choose(c,a.byKey[ref]);return end
    s.prof=ref;s.key=nil;ns.Navigate(76,2)
end
local function rankText(skill)
    if not skill or not positive(skill.rank) or not positive(skill.max) then return "Rank unknown" end
    return skill.rank.." / "..skill.max
end
local function bandText(v)
    local b=v.bands
    return b and ("Yellow "..b[1].."  •  Green "..b[2].."  •  Gray "..b[3]) or "No matching threshold record."
end
local function budgetRow(a)
    return row("Spending limit","Click to cycle 100%, 50%, 25%, 10% or bags only. Recorded "..gold(a.c.money)..".",
        a.share.."% of cash",gold(a.budget),function() a.s.share=a.s.share%#shares+1 end)
end
local function skills(a)
    local list={budgetRow(a)}
    if a.uncertain then
        list[#list+1]=row("Verify reservations","An existing plan has incomplete or missing inputs. Refresh professions.","Supply plan","Review",go(64,4))
    end
    for _,name in ipairs(a.names) do
        local skill=a.skills[name]
        local count,within=0,0
        for _,v in ipairs(a.all) do
            if v.prof==name then
                count=count+1
                if not v.reason and v.one.fits then within=within+1 end
            end
        end
        local label=rankText(skill)
        local note=count.." learned  •  "..within.." within budget  •  Scanned "..stamp(a.books[name] and a.books[name].at)
        if not a.books[name] then note="No recipe book. Open a crafting window if this skill has recipes." end
        local capped=skill and positive(skill.max) and number(skill.rank) and skill.rank>=skill.max
        local r=row(name,note,label,capped and "At cap" or "Review",function() T.open(a.c,name) end)
        if skill and positive(skill.max) and number(skill.rank) then r.progress=math.min(1,skill.rank/skill.max) end
        r.extra="Recorded skill scan "..stamp(a.c.skillAt)..". At cap, check your trainer before spending."
        list[#list+1]=r
    end
    if #a.names==0 then list[2]=row("No profession scans","Log in and open your profession to record learned recipes.","Skills","Paths",go(58,1)) end
    return list,"Click a skill for learned recipes. Each estimate covers a craft attempt."
end

local function recipes(a,mode,focused)
    local s=a.s
    local list={}
    local prof=focused and focused.prof or s.prof
    if not focused then
        list[#list+1]=row(prof or "All professions",prof and "Click for all books." or "Click to select a profession.",
            "Scope",prof and "Show all" or "Choose",function()
                if prof then s.prof=nil;s.key=nil;return true else ns.Navigate(76,1) end
            end)
    end
    if mode==3 or focused then list[#list+1]=budgetRow(a) end
    if mode~=4 then
        list[#list+1]=row("Compare by","Click to cycle cash to buy, full replacement value or difficulty.",
            "Per attempt",orders[s.order],function() s.order=s.order%#orders+1;return true end)
    end
    if a.uncertain then
        list[#list+1]=row("Partial reservations","Some existing plans need a profession refresh. Verify stock.","Other plans","Review",go(64,4))
    end
    local all={}
    for _,v in ipairs(a.all) do
        if (not prof or v.prof==prof) and (mode==2 or mode==3 and not v.reason and v.one.fits or mode==4 and v.missing) then
            all[#all+1]=v
        end
    end
    table.sort(all,function(x,y)
        if (not x.reason)~=(not y.reason) then return not x.reason end
        return better(x,y,s.order)
    end)
    for _,v in ipairs(all) do
        local r,b=v.r,v.one
        local prefix=(focused==v and "> " or "")
        local note=gold(b.cost).." cash  •  "..gold(b.replace).." full  •  "..(v.ready or "?").." from bags"
        local value=s.order==2 and gold(b.replace) or gold(b.cost)
        if mode==4 then
            note=(v.reason or (b.gaps>0 and "Missing purchase prices" or not b.replace and "Check input values" or "Check money"))..
                "  •  "..b.coverage.." / "..#v.parts.." fully priced"
            value="Details"
        end
        local entry=row(prefix..r.name,note,v.prof.."  •  "..(v.reason or v.color),value,function() choose(a.c,v) end)
        entry.icon=r.icon
        entry.extra=rankText(v.skill).."\n"..bandText(v).."\n"..(v.reason or (b.fits and "Within estimate" or "Review budget and missing prices"))..
            ". Each row is an alternative. Skill gains vary."
        entry.keywords=r.key.." "..(r.output or "").." "..v.color
        list[#list+1]=entry
    end
    if #all==0 then
        local note=mode==4 and "No pricing or training gaps found for this selection." or
            mode==3 and "No qualifying attempts. Check skill caps, costs or budget." or "Open a profession to record recipes."
        list[#list+1]=row("Review selection",note,"Skills","Open",go(76,1))
    end
    return list,"Per attempt. Cash uses available bags. Full prices all inputs. Gains vary."
end
local function plan(a,v)
    return row("Current craft plan","Click +1, right-click −1. Hold Shift for five. Edits this recipe only.",
        "Planned casts",tostring(v.planned),function(button) ns.AdjustCraftPlan(a.c,v.r.key,button) end)
end
local function overview(a,v)
    local b=v.one
    local rows={}
    local nextChange=v.bands and v.bands[v.order]
    local state=v.reason or (b.fits and "Within budget" or not b.cost and "Need prices" or not a.budget and "Money unknown" or "Over budget")
    rows[1]=row(v.r.name,v.prof.."  •  "..rankText(v.skill).."  •  Recipe scan "..stamp(v.at),v.color,state,go(77,4))
    rows[1].icon=v.r.icon
    rows[2]=row("Difficulty guide",bandText(v),nextChange and "Band changes at" or "Reference",nextChange or "Check",go(58,1))
    if v.reason=="At cap" then rows[2].note="Recorded skill cap reached. Check your trainer before spending."
    elseif v.reason=="Gray" then rows[2].note="Past the gray threshold. Choose a different training recipe."
    elseif v.reason=="Check options" then rows[2].note="Interchangeable inputs. Confirm the chosen reagent before pricing."
    elseif v.reason=="Check inputs" then rows[2].note="Unrecorded requirements prevent a reliable cost estimate." end
    rows[3]=row("Cash to buy","One attempt after other plans' bag reservations. Bank excluded.","From bags",
        gold(b.cost),go(77,2))
    rows[4]=row("Full reagent value","Includes owned inputs at the observed low. No sale or resale credit.",
        b.coverage.." / "..#v.parts.." priced",gold(b.replace),go(77,2))
    rows[5]=row("Output per attempt",v.yield and "Minimum recorded yield. Extra output is excluded." or
        "No reliable minimum item yield. Only attempt costs are shown.","Min. units",v.yield or "Unknown",go(77,3))
    rows[6]=plan(a,v)
    rows[7]=row("Supply plan","Review all planned requirements and shared inventory.","Account","Open",go(64,1))
    rows[8]=row("Review shopping","Check stock across planned recipes before buying.","Crafting","Open",go(21,3))
    return rows,"Check tools and recipe availability in game. Skill gains are uncertain."
end
local function materials(a,v)
    local n=a.s.batch
    local b=batch(a,v,n)
    local out={row("Selected attempts","Click to change the batch. Bag scan "..stamp(a.c.bagAt)..".",n.." casts",gold(b.cost),go(77,3))}
    if v.incomplete or a.uncertain then
        out[#out+1]=row("Check requirements","First choices or incomplete plans can omit costs. Review profession.","Review","Plans",go(64,1))
    end
    for _,p in ipairs(v.parts) do
        local need=n*p.n
        local buy=a.c.bags and math.max(0,need-p.free)
        local state=p.state
        if buy==0 then state="In bags"
        elseif not buy then state="Scan bags"
        elseif p.price and p.sample.count<buy then state="Low supply" end
        local cost=buy and (buy==0 and 0 or p.price and p.sample.count>=buy and p.price*buy)
        local note=need.." required  •  "..(a.c.bags and p.free or "?").." free in bags  •  "..(a.c.bank and (a.bank[p.id] or 0) or "?").." bank"
        local name=p.name or ns.Gear.title({id=p.id})
        local r=row(name,note,state,not v.incomplete and gold(cost) or "Check",function(mouse)
            if mouse=="RightButton" then ns.MarketWatch(a.c,p.id,p.name)
            else ns.MarketOpen(a.c,p.id) end
        end)
        r.id=p.id;r.icon=p.icon;r.link="item:"..p.id
        r.extra="Per cast "..p.n..". Reserved by other plans "..p.other..". To buy "..(buy or "unknown")..".\n"..
            (p.sample and p.state.."  •  "..gold(p.sample.price).." each  •  "..p.sample.count.." observed  •  "..stamp(p.sample.at) or "Open auction details to record prices.")..
            "\nClick for history. Right-click to toggle price watch."
        out[#out+1]=r
    end
    return out,"Bags only. Review transfers before buying. Right-click to watch an input."
end
local function batches(a,v)
    local s=a.s
    local low,high=0,999
    if not v.reason then
        while low<high do
            local mid=math.ceil((low+high)/2)
            if batch(a,v,mid).fits then low=mid else high=mid-1 end
        end
    end
    local out={budgetRow(a),row("Budget and supply limit","At current prices and stock, up to 999 attempts. No skill gain forecast.",
        v.reason or "Estimated casts",v.reason and "Check" or tostring(low))}
    local counts,seen={},{}
    for _,n in ipairs({1,5,10,25,v.planned,low,s.batch}) do
        if n>0 and n<=999 and not seen[n] then seen[n]=true;counts[#counts+1]=n end
    end
    table.sort(counts)
    for _,n in ipairs(counts) do
        local b=batch(a,v,n)
        local note=(b.units and "Min. "..b.units.." produced" or "Yield unknown").."  •  "..gold(b.replace).." full reagent value"
        local status=v.reason or (b.fits and "Within limit" or not b.cost and "Check prices" or not a.budget and "Check money" or "Over limit")
        out[#out+1]=row((n==s.batch and "> " or "")..n.." attempts",note,status,gold(b.cost),function()
            s.batch=n;ns.Navigate(77,2)
        end)
    end
    out[#out+1]=plan(a,v)
    return out,"Click a batch for inputs. Check difficulty after each skill increase."
end
function ns.TrainingRows(c,t,m)
    if not c then return {},"","Select a character." end
    local a=analyze(c)
    if t==76 then
        if m==1 then return skills(a) end
        return recipes(a,m)
    end
    local v=a.byKey[a.s.key]
    if not v then
        return {row("Choose a learned recipe","Review current difficulty and materials for a recorded profession.","Training","Recipes",go(76,2))},
            "Select a recipe first."
    end
    if m==2 then return materials(a,v) end
    if m==3 then return batches(a,v) end
    if m==4 then return recipes(a,2,v) end
    return overview(a,v)
end

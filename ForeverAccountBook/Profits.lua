-- Read-only projections over the Farm log. Cash and item scenarios never mix.
local _,ns=...
local G,J,F,D=ns.Gear,ns.Journey,ns.Farming,ns.GatherData
local R={}
ns.Profits=R
local green,rose,gold,blue="6ee0c6","ff9487","f0c989","91cafe"
local wallets=133784
local views=setmetatable({},{__mode="k"})
local function view(c)
    if not views[c] then views[c]={days=30,fee=0} end
    return views[c]
end
local function number(n)
    return type(n)=="number" and n==math.floor(n) and math.abs(n)<1e12
end
local function list(t) return type(t)=="table" and t or {} end
local function money(n) return n and J.money(n) or "No estimate" end
local function color(n) return n and n<0 and rose or n and n>0 and green or blue end
local function signed(n) return (n>0 and "+" or "")..money(n) end
local function quality(x) return x.runs>=2 and x.elapsed>=1200 end
local function acceptable(t,at)
    if type(t)~="table" or t.closed or t.excluded or type(t.key)~="string" or not F.route(t.key)
        or not number(t.net) or not number(t.elapsed) or t.elapsed<300
        or not number(t.finish) or t.finish>at or t.finish<=t.elapsed then return false end
    return t.start==nil or t.start==t.finish-t.elapsed
end
local function items(t)
    if type(t.delta)~="table" then return false end
    for id,n in pairs(t.delta) do
        if not number(id) or id<=0 or id>1000000 or not number(n) or math.abs(n)>1000000 then return false end
    end
    return true
end
local function route(t)
    local r=F.route(t.key)
    if t.key~="local" then return t.key,r.title,r end
    local zone=type(t.zone)=="string" and t.zone:gsub("[|%c]","") or ""
    if zone=="" then zone="Unknown zone" end
    return "local/"..zone,r.title.."  •  "..zone,r
end
local function group(key,title,r)
    return {key=key,title=title,r=r,runs=0,elapsed=0,net=0,positive=0,travel=0,idle=0,
        delta={},trials={},units=0,missing=0,targets=0}
end
local function add(x,a)
    local t=a.t
    x.runs=x.runs+1;x.elapsed=x.elapsed+t.elapsed;x.net=x.net+t.net
    if t.net>0 then x.positive=x.positive+1 end
    if number(t.travel) and number(t.idle) and t.travel>=0 and t.idle>=0 and t.travel+t.idle<=t.elapsed then
        x.travel=x.travel+t.travel;x.idle=x.idle+t.idle
    end
    x.trials[#x.trials+1]=a
    if #a.r.targets==0 then return end
    x.targets=x.targets+1
    if not a.validBags then x.missing=x.missing+1;return end
    for _,id in ipairs(a.r.targets) do
        local n=t.delta[id] or 0
        if n<0 then x.decrease=true end
        x.delta[id]=(x.delta[id] or 0)+n
    end
end
-- Resolve the ask only once per item, for the entire visible quantity. A small
-- listing cannot cover multiple trials just because each one was small.
local function price(c,id,n,s,required)
    local value,status=G.read(ns.MarketQuote,c,id,required,s.at)
    if status~="Fresh" or not number(value) or value<=0 then
        value=nil
        if type(status)~="string" or status=="Fresh" then status="Unseen" end
    end
    local vendor=G.read(F.vendor,id)
    if not number(vendor) or vendor<=0 then vendor=nil end
    return {id=id,n=n,status=status,ask=value,vendor=vendor,
        estimate=value and math.floor(value*n*(100-s.fee)/100),base=vendor and vendor*n}
end
local function calculate(x,s)
    x.cash=F.hour(x.net,x.elapsed)
    x.reliable=quality(x)
    if x.runs>1 then
        local a=x.trials[1]
        x.latest=a.rate
        x.before=F.hour(x.net-a.t.net,x.elapsed-a.t.elapsed)
        x.trend=x.latest-x.before
    end
    local sum=0
    for id,n in pairs(x.delta) do
        if n>0 then
            x.units=x.units+n
            local item=s.prices[id]
            if item and item.ask then sum=sum+math.floor(item.ask*n*(100-s.fee)/100)
            else x.unpriced=(x.unpriced or 0)+1 end
        end
    end
    if x.missing>0 then x.reason="Missing bag data"
    elseif x.decrease then x.reason="Target loss"
    elseif x.units==0 then x.reason=x.targets==0 and "No targets" or "No gains"
    elseif x.unpriced then x.reason="Check prices"
    else
        x.estimate=sum
        x.material=F.hour(sum,x.elapsed)
    end
end
local function sorter(field)
    return function(a,b)
        if (a[field]==nil)~=(b[field]==nil) then return b[field]==nil end
        if a.reliable~=b.reliable then return a.reliable end
        if a[field]~=b[field] then return a[field]>b[field] end
        if a.runs~=b.runs then return a.runs>b.runs end
        return a.key<b.key
    end
end
function R.snapshot(c)
    local v,at=view(c),J.clock()
    local s={at=at,days=v.days,fee=v.fee,material=v.material,focus=v.focus,groups={},routes={},items={},prices={},
        all=group(),skipped=0,overlap=0,outside=0,maxRate=1,maxTrial=1,maxTrend=1,maxItem=1}
    local candidates={}
    for i,t in ipairs(list(c.farmLog)) do
        if i>40 then break end
        if not acceptable(t,at) then s.skipped=s.skipped+1
        elseif v.days and at-t.finish>v.days*86400 then s.outside=s.outside+1
        else candidates[#candidates+1]={t=t,i=i} end
    end
    table.sort(candidates,function(a,b)
        if a.t.finish~=b.t.finish then return a.t.finish>b.t.finish end
        return a.i<b.i
    end)
    local earliest=at
    for _,a in ipairs(candidates) do
        local t=a.t
        if t.finish>earliest then s.overlap=s.overlap+1
        else
            earliest=t.finish-t.elapsed
            a.key,a.title,a.r=route(t)
            a.rate=F.hour(t.net,t.elapsed);a.validBags=items(t)
            if not s.groups[a.key] then
                local x=group(a.key,a.title,a.r)
                s.groups[a.key]=x;s.routes[#s.routes+1]=x
            end
            add(s.groups[a.key],a)
            add(s.all,a)
        end
    end
    local selected=s.groups[s.focus]
    if not selected then s.focus=nil end
    s.selected=selected or s.all
    if selected then s.routes={selected} end
    for id,n in pairs(s.selected.delta) do
        if n>0 then
            -- A loss on one route cannot subsidize the supply check of another.
            local required=0
            for _,x in ipairs(s.routes) do required=required+math.max(0,x.delta[id] or 0) end
            local b=price(c,id,n,s,required)
            s.items[#s.items+1]=b;s.prices[id]=b
            s.maxItem=math.max(s.maxItem,b.estimate or 0)
        end
    end
    table.sort(s.items,function(a,b)
        if a.estimate~=b.estimate then return (a.estimate or -1)>(b.estimate or -1) end
        return a.id<b.id
    end)
    calculate(s.selected,s)
    for _,x in ipairs(s.routes) do
        if x~=selected then calculate(x,s) end
        s.maxRate=math.max(s.maxRate,math.abs(s.material and (x.material or 0) or x.cash))
        s.maxTrend=math.max(s.maxTrend,math.abs(x.trend or 0))
    end
    for _,a in ipairs(s.selected.trials) do s.maxTrial=math.max(s.maxTrial,math.abs(a.rate)) end
    table.sort(s.routes,sorter(s.material and "material" or "cash"))
    return s
end
function R.describe(c)
    local n=#list(c.farmLog)
    return n>0 and n.." farm trials" or "Time a route",n>0 and "Wallet and estimates" or "Start in Farm log"
end
local function open(t,m) return function() ns.Navigate(t,m) end end
local function filter(c,key,m)
    return function() view(c).focus=key;ns.Navigate(123,m) end
end
local function fee(c,m)
    return function()
        local v=view(c)
        v.fee=v.fee==0 and 5 or v.fee==5 and 15 or 0
        ns.Navigate(123,m)
    end
end
function R.toolbar(c,t,m,tile,action,menu,entry)
    local s,v=R.snapshot(c),view(c)
    local x=s.selected
    local function window()
        if v.days==30 then v.days=nil elseif v.days then v.days=30 else v.days=7 end
        v.focus=nil;ns.Navigate(t,m)
    end
    local function metric()
        v.material=not v.material
        ns.Navigate(t,1)
    end
    tile(1,"TIME WINDOW",v.days and v.days.." days" or "All saved",x.runs.." trials • Change",134376,window,blue)
    tile(2,"WALLET / HOUR",x.cash and money(x.cash) or "No trials",x.cash and "Open cash trends" or "Time your first run",wallets,
        x.cash and open(123,2) or open(43,1),color(x.cash))
    tile(3,"MATERIALS / HOUR",x.material and money(x.material) or x.reason,"AH less "..s.fee.."% • Details",134566,open(123,3),gold)
    tile(4,s.focus and "ONE ROUTE" or "RANK ROUTES BY",s.focus and x.title or s.material and "Materials" or "Wallet",
        s.focus and "Clear route filter" or "Switch metric",134269,s.focus and filter(c,nil,1) or metric,"d8b2ff")
    action("Tools",function()
        menu("Farm profits",{
            entry("All routes",filter(c,nil,m),134269,not s.focus),
            entry("Change time window",window,134376),
            entry("Switch ranking metric",metric,wallets),
            entry("Assumed fee • "..s.fee.."%",fee(c,m),134566),
            entry("Time a route",open(43,1),134376),
            entry("Review exclusions",open(43,3),134400),
            entry("Compare XP and items",open(110,1),134332),
            entry("Harvest notebook",open(122,1),134269)})
    end)
    return {owner=c,tab=t,data=s}
end

local function row(name,note,kind,value,fn,icon,accent,extra,bar)
    return {name=name,note=note,kind=kind,value=value,action=fn,icon=icon,accent=accent,extra=extra,signedRatio=bar}
end
local function detail(x)
    return x.runs.." trials  •  "..J.duration(x.elapsed).."  •  "..x.positive.." positive"
end
local function exclusions(s)
    return s.skipped.." ineligible  •  "..s.overlap.." overlapping  •  "..s.outside.." outside window"
end
local function summary(s)
    local x=s.selected
    local b=row(x.title or "All routes  •  Wallet change",detail(x),"Wallet",money(x.net),open(123,4),wallets,color(x.net),
        "All wallet changes count, including mail, costs and sales. Total divided by elapsed time gives the hourly rate. Bar shows share of trials with a positive wallet change.\n"..exclusions(s))
    b.progress=x.positive/x.runs
    return b
end
local function start(c,m,s)
    return {
        row("Time a route","Start a trial, gather for 5+ minutes, then stop and save before logout.","Farm log","Start here",open(43,1),134376,green),
        row("Choose a gathering loop","Scout by profession, zone and skill. Aim for two trials totaling 20 minutes.","Gather","Routes",open(118,1),134269,blue),
        row("Pick a gold farm","Use consistent vendor stops. Avoid unrelated purchases, trades or mail.","Farms","Browse",open(42,1),wallets,gold),
        row("Check saved trials",exclusions(s),"History","Inspect",open(43,3),134400,rose,
            "Short, excluded, invalid, duplicate and logout samples do not count. When trials overlap, the newest complete trial takes priority."),
        row("Set a fee assumption","Switch 0%, 5% or 15% to model fees on current auction asks only.","Scenario",s.fee.."% fee",fee(c,m),134566,gold,
            "Use Tools to change the assumed fee. Wallet results always use the observed coin change.")},
        "No eligible trials for this window. Change the time window or record a new run."
end
local function routes(c,s)
    local out={summary(s)}
    for _,x in ipairs(s.routes) do
        local amount=x.cash
        if s.material then amount=x.material end
        local note=detail(x).."  •  "..(x.reliable and "Repeat" or "Early")
        local tooltip="Wallet per hour  "..money(x.cash).."\nTarget estimate per hour  "..(x.reason or money(x.material))
            .."\nRepeat routes have two trials and 20 minutes. Hourly bars scale to the largest absolute rate in this view."
            .."\nClick to focus this route. Right-click to open the farm."
        out[#out+1]=row(x.title,note,s.material and "Estimate / h" or "Wallet / h",amount and money(amount) or x.reason,
            function(mouse)
                if mouse=="RightButton" then F.review(c,x.r.key)
                else filter(c,x.key,s.material and 3 or 4)() end
            end,s.material and 134566 or wallets,s.material and gold or color(amount),tooltip,amount and amount/s.maxRate)
    end
    return out,"Repeat routes first. Click a route for details. Right-click to open the farm."
end
local function trends(c,s)
    local out={}
    local order={}
    for i,x in ipairs(s.routes) do order[i]=x end
    table.sort(order,sorter("trend"))
    for _,x in ipairs(order) do
        local note=x.trend and ("Latest "..money(x.latest).." / h  •  Prior "..money(x.before).." / h")
            or "Time another run to compare wallet rates."
        local extra="Latest hourly wallet rate minus the hourly rate over all earlier trials here. Bars scale to the largest absolute gap.\n"
            ..detail(x).."\nRecorded travel  "..J.duration(x.travel).."  •  Idle  "..J.duration(x.idle).."\nAll elapsed time counts."
        out[#out+1]=row(x.title,note,x.trend and (x.reliable and "Change / h" or "Early / h") or "One trial",
            x.trend and signed(x.trend) or "Try again",
            x.trend and filter(c,x.key,4) or function() F.review(c,x.r.key) end,134376,color(x.trend),extra,x.trend and x.trend/s.maxTrend)
    end
    return out,"Latest wallet pace versus previous runs on that route. Click to inspect or repeat."
end
local function materials(c,s)
    local x=s.selected
    local out={
        row("Target materials  •  "..x.units.." units",x.reason and "Total withheld. Inspect target losses, bag data and auction supply." or
            x.targets.." target trials  •  "..J.duration(x.elapsed).." elapsed  •  Fresh asks", "Estimate",x.reason or money(x.estimate),
            open(123,4),134566,gold,
            "Only target items in saved farm bag changes count. Wallet changes and Harvest samples stay separate. A target decrease or missing data prevents a total."),
        row("Assumed auction fee","Click to cycle 0%, 5% and 15%. Applies to item estimates only.","Scenario",s.fee.."% fee",fee(c,3),wallets,blue,
            "A what-if comparison using fresh observed asks and enough listed units. No sale, deposit, demand or actual tax is inferred. Vendor values are an alternative.")
    }
    if #s.items==0 then
        out[#out+1]=row("No positive target balance","Use a route with target items and compare bags before selling.","Route","Browse",open(118,1),134269,green)
    end
    for _,b in ipairs(s.items) do
        local title=G.title({id=b.id,name=D.names[b.id]})
        local note=b.n.." units  •  "..(b.ask and ("Ask "..money(b.ask).." each") or b.status).."  •  Vendor "..(b.base and money(b.base) or "unknown")
        local r=row(title,note,"AH less "..s.fee.."%",b.estimate and money(b.estimate) or "Check AH",
            function() ns.MarketOpen(c,b.id) end,G.icon(b.id),b.estimate and gold or blue,
            "Each bar compares estimated value with the largest visible item estimate. Vendor totals use cached prices. Click for market history.")
        r.id=b.id;r.link="item:"..b.id
        r.progress=b.estimate and b.estimate/s.maxItem
        out[#out+1]=r
    end
    return out,"Scenario only. Click a material for observed prices. Wallet changes stay separate."
end
local function trials(c,s)
    local out={row("Sample quality",exclusions(s),"Farm log","History",open(43,3),134376,blue,
        "Short, excluded, invalid and logout trials are ignored. Newest complete trial wins on overlap. Review exclusions in Farm log.")}
    for _,a in ipairs(s.selected.trials) do
        local t=a.t
        local note=date("%d %b %H:%M",t.finish).."  •  "..J.duration(t.elapsed).."  •  Wallet "..money(t.net)
        local canInspect=a.validBags and t.start and (t.rate==nil or number(t.rate))
        local function inspect(mouse)
            if mouse=="RightButton" or not canInspect then F.review(c,a.r.key)
            else F.trial(c,t) end
        end
        out[#out+1]=row(a.title,note,"Wallet / h",money(a.rate),inspect,wallets,color(a.rate),
            (canInspect and "Click for bag changes. Right-click for the farm." or "Bag details unavailable. Click to review the farm.")
            .."\nSigned bars compare hourly wallet changes with the largest absolute trial rate.",a.rate/s.maxTrial)
    end
    return out,"Newest eligible trials first. Hourly rates include all travel and idle time."
end
function R.rows(c,m,s)
    s=s or R.snapshot(c)
    if s.selected.runs==0 then return start(c,m,s) end
    if m==2 then return trends(c,s) end
    if m==3 then return materials(c,s) end
    if m==4 then return trials(c,s) end
    return routes(c,s)
end

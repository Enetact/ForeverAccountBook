-- Personal, read-only comparisons over the 40 saved timed farm trials.
local _,ns=...
local J,G,F=ns.Journey,ns.Gear,ns.Farming
local R={}
ns.FarmReview=R
local views=setmetatable({},{__mode="k"})
local metrics={"net","xp","positive","item"}
local labels={net="Wallet/h",xp="XP/h",positive="Positive %",item="Item/h"}
local periods={0,7,30}
local minutes={5,10,15,20,30}
local function view(c)
    local v=c and views[c]
    if not v then
        v={metric=1,window=1,minimum=1}
        if c then views[c]=v end
    end
    return v
end
local function step(i,n,mouse) return (i-1+(mouse=="RightButton" and -1 or 1))%n+1 end
function R.cycle(c,mouse)
    local v=view(c)
    v.metric=step(v.metric,v.id and #metrics or #metrics-1,mouse)
end
function R.window(c,mouse)
    local v=view(c)
    v.window=step(v.window,#periods,mouse)
end
function R.clear(c)
    local v=view(c)
    v.key,v.filter=nil,nil
end
local function row(name,note,kind,value,action,icon)
    return {name=name,note=note,kind=kind,value=value,action=action,icon=icon or 133785}
end
local function round(n) return n<0 and math.ceil(n-.5) or math.floor(n+.5) end
local function format(k,n)
    if not n then return "—" end
    if k=="item" then return string.format("%.1f/h",n) end
    if k=="positive" then return round(n).."%" end
    if k=="xp" then return round(n).." XP/h" end
    return J.money(round(n)).."/h"
end
local function change(k,n)
    if k=="positive" then return string.format("%+d pts",round(n)) end
    return (n>0 and "+" or "")..format(k,n)
end
local function valid(n) return type(n)=="number" and n>-math.huge and n<math.huge end
local function stamp(n) return n and date("%d %b %H:%M",n) or "Time unknown" end
local function samples(n) return n..(n==1 and " run" or " runs") end
local function amount(a,t)
    if a.metricKey=="xp" then
        if valid(t.xp) and t.xp>=0 then return t.xp end
    elseif a.metricKey=="item" then
        if type(t.delta)=="table" then
            local n=t.delta[a.id]
            if n==nil then return 0 elseif valid(n) then return n end
        end
    elseif a.metricKey=="positive" then return t.net>0 and 1 or 0
    else return t.net end
end
local function rate(k,sum,seconds,n)
    if n>0 then
        if k=="positive" then return 100*sum/n end
        return sum*3600/seconds
    end
end
local function countItems(items)
    local count=0
    for _ in pairs(items) do count=count+1 end
    return count
end
local function add(a,x)
    a.runs=a.runs+1
    a.elapsed=a.elapsed+x.elapsed
    a.sum=a.sum+x.amount
end
local function aggregate(a,g,x)
    add(a,x)
    add(g,x)
    g.net=g.net+x.net
    if x.xp then g.xpRuns=g.xpRuns+1;g.xpTotal=g.xpTotal+x.xp end
    for id in pairs(x.items) do g.items[id]=true end
    g.rates[#g.rates+1]=x.rate
    -- Observations are newest first. Compare consecutive eligible runs of this route.
    local newer=g.previous
    if newer then
        newer.delta=change(a.metricKey,newer.rate-x.rate)
        if not g.delta then g.delta=newer.delta end
    else g.at=x.at end
    g.previous=x
end
local function summarize(a,g)
    table.sort(g.rates)
    local n=g.runs
    g.low,g.high=g.rates[1],g.rates[n]
    g.median=(g.rates[math.ceil(n/2)]+g.rates[math.floor(n/2)+1])/2
    g.rate=rate(a.metricKey,g.sum,g.elapsed,n)
    g.metric=format(a.metricKey,g.rate)
    g.materials=countItems(g.items)
    if g.xpRuns==n then g.xp=g.xpTotal end
    g.status=n>=2 and g.elapsed>=1200 and "Repeated" or "Early"
    if a.metricKey=="positive" then
        g.consistency=g.sum.."/"..n.." positive"
    elseif n<3 then g.consistency="Need 3 runs"
    else
        local close=0
        for _,r in ipairs(g.rates) do
            if math.abs(r-g.median)<=math.abs(g.median)*.2 then close=close+1 end
        end
        g.consistency=close.."/"..n.." close"
    end
    a.peak=math.max(a.peak,math.abs(g.rate))
    a.groups[#a.groups+1]=g
end
local function observation(a,t,i,now,cutoff)
    if type(t)~="table" then t={} end
    local duration=valid(t.elapsed) and t.elapsed>=0 and t.elapsed or nil
    local start=valid(t.start) and t.start>0 and t.start<=now and t.start or nil
    local at=valid(t.finish) and t.finish or start and duration and start+duration
    if at and at>0 and at<=now and at<cutoff then return end
    local route=F.route(t.key)
    local x={source=t,key=t.key,route=route,at=at and at>0 and at<=now and at or nil,index=i,
        elapsed=duration or 0,net=valid(t.net) and t.net or nil,xp=valid(t.xp) and t.xp>=0 and t.xp or nil,items={}}
    x.group=x.key
    x.title=route and route.title or "Saved trial"
    -- A quest circuit can start anywhere. Compare it only with the same recorded zone.
    if route and t.key=="local" and type(t.zone)=="string" and t.zone~="" then
        x.group=x.key.."@"..t.zone
        x.title=x.title.."  •  "..t.zone
    end
    -- Farm log details require a start timestamp, valid wallet and both bag endpoints.
    x.inspect=start and duration and x.net and type(t.delta)=="table"
    if type(t.delta)=="table" then
        for id,n in pairs(t.delta) do
            if valid(id) and id>0 and valid(n) and n~=0 then x.items[id]=n
            else x.inspect=false end
        end
    end
    x.materials=countItems(x.items)
    if t.excluded then x.reason=t.closed and "Logout" or "Excluded"
    elseif not route then x.reason="Unknown route"
    elseif not x.at or not duration or not x.net or (start and x.at<start) then x.reason="Incomplete"
    elseif duration<a.minimum*60 then x.reason="Under "..a.minimum.."m"
    else
        x.amount=amount(a,t)
        if x.amount==nil then x.reason=a.metricKey=="xp" and "No XP scan" or "No bag scan"
        else x.rate=rate(a.metricKey,x.amount,duration,1) end
    end
    a.sessions[#a.sessions+1]=x
end
local function model(c)
    local v=view(c)
    local k,days=metrics[v.metric],periods[v.window]
    local a={metric=labels[k],metricKey=k,period=days==0 and "All saved" or days.." days",
        minimum=minutes[v.minimum],runs=0,partial=0,excluded=0,locations=0,sum=0,elapsed=0,
        peak=0,sessionPeak=0,sessions={},groups={},by={},filter=v.filter,
        key=v.key,id=v.id,itemName=v.id and G.title({id=v.id})}
    local now=J.clock()
    local cutoff=days==0 and 0 or now-days*86400
    local log=c and type(c.farmLog)=="table" and c.farmLog or {}
    for i=1,math.min(40,#log) do observation(a,log[i],i,now,cutoff) end
    table.sort(a.sessions,function(x,y)
        if x.at~=y.at then return (x.at or 0)>(y.at or 0) end
        return x.index<y.index
    end)
    a.total=#a.sessions
    for _,x in ipairs(a.sessions) do
        local g
        if x.route then
            g=a.by[x.group]
            if not g then
                g={key=x.key,group=x.group,title=x.title,route=x.route,runs=0,elapsed=0,sum=0,net=0,
                    rates={},items={},xpRuns=0,xpTotal=0,partialCount=0,excluded=0}
                a.by[x.group]=g
            end
        end
        if x.reason then
            if x.source.excluded then
                a.excluded=a.excluded+1
                if g then g.excluded=g.excluded+1 end
            else
                a.partial=a.partial+1
                if g then g.partialCount=g.partialCount+1 end
            end
        else
            aggregate(a,g,x)
            a.sessionPeak=math.max(a.sessionPeak,math.abs(x.rate))
        end
    end
    for _,g in pairs(a.by) do if g.runs>0 then summarize(a,g) end end
    table.sort(a.groups,function(x,y)
        if x.rate~=y.rate then return x.rate>y.rate end
        if x.elapsed~=y.elapsed then return x.elapsed>y.elapsed end
        return x.group<y.group
    end)
    local first=a.groups[1]
    a.locations=#a.groups
    a.best,a.rate,a.route=first and first.title,first and first.metric or "—",first and first.key
    a.weighted=format(k,rate(k,a.sum,a.elapsed,a.runs))
    return a
end
function R.summary(c)
    local a=model(c)
    local selected=a.key and a.by[a.key]
    a.selectedRuns=a.key and (selected and selected.runs or 0) or a.runs
    a.selectedTotal=selected and selected.runs+selected.partialCount+selected.excluded or a.key and 0 or a.total
    if a.metricKey~="item" then a.itemName=nil end
    a.sessions,a.by,a.groups=nil,nil,nil
    return a
end

local function context(a)
    return a.metricKey=="item" and a.itemName.." / hour" or a.metric
end
local function scale(r,peak)
    r.progress=r.rate and peak>0 and math.abs(r.rate)/peak or 0
    r.verdict=r.rate and (r.rate>0 and "Upgrade" or r.rate<0 and "Downgrade" or "Sidegrade")
end
local function compare(c,a)
    local rows={}
    for _,g in ipairs(a.groups) do
        local function open(mouse)
            if mouse=="RightButton" then return F.review(c,g.key) end
            local v=view(c)
            v.key,v.filter=g.group,g.title
            ns.Navigate(110,2)
        end
        local r=row(g.title,samples(g.runs).."  •  "..J.duration(g.elapsed).."  •  "..g.consistency,g.status,g.metric,open)
        for _,field in ipairs({"key","title","metric","rate","delta","runs","elapsed","net","xp","materials",
            "status","consistency","low","high","median","at","partialCount","excluded","xpRuns"}) do r[field]=g[field] end
        r.partial=g.partialCount>0
        r.extra=g.route.zone.."  •  "..J.money(g.net).." wallet  •  "..g.materials.." items changed\n"
            .."Median "..format(a.metricKey,g.median).."  •  Range "..format(a.metricKey,g.low).." to "..format(a.metricKey,g.high)
            ..(g.delta and "\nLast vs previous  "..g.delta or "")
            .."\n"..g.partialCount.." incomplete or short  •  "..g.excluded.." excluded"
            ..(a.metricKey~="positive" and "\nClose means within 20% of the median. At least three runs needed." or "")
            .."\nClick for sessions. Right-click for route."
        scale(r,a.peak)
        rows[#rows+1]=r
    end
    local empty=a.total==0 and "No saved trials in this window. Start a timer in Farm log or widen the period."
        or "No matching trials. Check Sessions for reasons or adjust the options."
    local help=a.metricKey=="positive" and "Share of runs with wallet gains."
        or a.metricKey=="item" and "Net bag changes include transfers."
        or a.metricKey=="xp" and "Only runs with measured XP." or "All wallet changes, including transfers."
    return rows,context(a).."  •  "..a.minimum.."m minimum  •  "..help.." Click for sessions. Right-click for route.",empty
end
local function sessions(c,a)
    local rows={}
    for _,x in ipairs(a.sessions) do
        if not a.key or x.group==a.key then
            local g=x.route and a.by[x.group]
            local title=x.title
            local function open(mouse)
                if mouse=="RightButton" and x.route then return F.review(c,x.key) end
                if x.inspect then return F.trial(c,x.source) end
                if x.route then F.review(c,x.key) end
            end
            local status=x.reason or "Included"
            local value=format(a.metricKey,x.rate)
            local r=row(title,stamp(x.at).."  •  "..J.duration(x.elapsed).."  •  "..J.money(x.net),status,value,(x.inspect or x.route) and open)
            r.key,r.title,r.metric,r.rate,r.delta=x.key,title,value,x.rate,x.delta
            r.runs,r.elapsed,r.net,r.xp,r.materials=x.reason and 0 or 1,x.elapsed,x.net,x.xp,x.materials
            r.status,r.at,r.partial,r.excluded=status,x.at,x.reason~=nil and not x.source.excluded,x.source.excluded or false
            r.consistency,r.low,r.high=g and g.consistency or "—",g and g.low,g and g.high
            r.extra=(x.xp and x.xp.." XP" or "XP unavailable").."  •  "..x.materials.." items changed"
                ..(x.delta and "\nVs previous eligible run on this route  "..x.delta or "")
                ..(x.inspect and "\nClick for bag changes." or "\nIncomplete detail.")
                ..(x.route and " Right-click for route." or "")
            scale(r,a.sessionPeak)
            rows[#rows+1]=r
        end
    end
    return rows,(a.filter or "All routes").."  •  "..context(a).."  •  Review bag changes or right-click for route.",
        a.key and "No sessions for this route. Clear the filter or change period." or "No saved sessions in this period."
end

-- Count the full time of each eligible bag sample, including runs where the item never changed.
local function materials(c,a)
    local rows,by,elapsed,runs={},{},0,0
    for _,x in ipairs(a.sessions) do
        if not x.reason and (not a.key or a.key==x.group) and type(x.source.delta)=="table" then
            elapsed=elapsed+x.elapsed;runs=runs+1
            for id,n in pairs(x.items) do
                local b=by[id] or {plus=0,minus=0,up=0}
                if n>0 then b.plus=b.plus+n;b.up=b.up+1 else b.minus=b.minus-n end
                by[id]=b
            end
        end
    end
    for id,b in pairs(by) do
        local function choose(mouse)
            if mouse=="RightButton" and ns.MarketOpen then return ns.MarketOpen(c,id) end
            local v=view(c)
            v.id=id;v.metric=#metrics
            R.clear(c)
            ns.Navigate(110,1)
        end
        local net=b.plus-b.minus
        local pace=net*3600/elapsed
        local r=row(G.title({id=id}),b.up.."/"..runs.." runs gained  •  +"..b.plus.."  /  -"..b.minus,
            string.format("%+d net",net),format("item",pace),choose,G.icon(id))
        r.id,r.link,r.rate,r.runs,r.progress=id,"item:"..id,pace,runs,b.up/runs
        r.extra="Net bag changes over "..J.duration(elapsed)..". Transfers, purchases and consumption count.\n"
            .."Click to compare this item across routes. Right-click for market research."
        rows[#rows+1]=r
    end
    table.sort(rows,function(x,y)
        if x.progress~=y.progress then return x.progress>y.progress end
        if x.name~=y.name then return x.name<y.name end
        return x.id<y.id
    end)
    return rows,(a.filter or "All routes").."  •  "..samples(runs).."  •  Click an item to compare routes. Right-click for market.",
        "No changed stacks for these runs. Widen the period, change metric or clear the route filter."
end
local function options(c,a)
    local rows={}
    local function open(t,m) return function() ns.Navigate(t,m) end end
    rows[1]=row("Compare by","Cycle wallet pace, XP pace and share of runs with wallet gains.","Metric",a.metric,function(mouse) R.cycle(c,mouse) end)
    rows[2]=row("Finish time","All saved trials or the last 7 or 30 days.","Period",a.period,function(mouse) R.window(c,mouse) end,134376)
    rows[3]=row("Minimum trial","Skip shorter runs when comparing. Right-click to step back.","Duration",a.minimum.." min",function(mouse)
        local v=view(c)
        v.minimum=step(v.minimum,#minutes,mouse)
    end,134376)
    rows[4]=row("Compare one item",a.itemName or "Choose a bag change to see net units per hour by route.","Materials","Select",open(110,3),133633)
    rows[5]=row("Show all routes","Apply this to Sessions and Materials.","Filter",a.filter and "Clear" or "All",function() R.clear(c) end)
    rows[6]=row("Reset analysis","Reset view settings for this character. Keeps every trial.","Options","Reset",function() views[c]=nil end,134063)
    rows[7]=row("Inspect history","Right-click a saved trial in History to exclude or restore it.","Farm log","History",open(43,3))
    rows[8]=row("Time a route","Start in the field. End at the same point after at least "..a.minimum.." minutes.","Gold farms","Browse",open(42,1))
    return rows,"View settings last until reload. Longer trials carry more weight for hourly rates. Positive % counts runs equally."
end
function R.rows(c,m)
    if not c then return {},"","Choose a character." end
    local a=model(c)
    if m==2 then return sessions(c,a)
    elseif m==3 then return materials(c,a)
    elseif m==4 then return options(c,a) end
    return compare(c,a)
end

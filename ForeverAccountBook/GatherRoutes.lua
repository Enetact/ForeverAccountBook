-- Gathering routes share the Farm log. Keep cash, bag value and actual sales distinct.
local _,ns=...
local D,F,J,N,P=ns.GatherData,ns.Farming,ns.Journey,ns.Nav,ns.Planner
local R={routes=D.routes}
ns.GatherRoutes=R
local skills={"Mining","Herbalism","Skinning","Fishing"}
local byLine={[186]="Mining",[182]="Herbalism",[393]="Skinning",[356]="Fishing"}
local icons={Mining=134566,Herbalism=134206,Skinning=134366,Fishing=136245}
local aliases={mining="Mining",ore="Mining",herbs="Herbalism",herbalism="Herbalism",skinning="Skinning",fishing="Fishing"}
local function num(n) return type(n)=="number" and n==n and math.abs(n)<1e12 end
local function list(t) return type(t)=="table" and t or {} end
local function skill(c,name)
    for _,v in ipairs(list(c.skills)) do
        if type(v)=="table" and (byLine[v.line] or v.name)==name and num(v.rank) and v.rank>=1 then
            return v.rank,num(v.max) and v.max or nil
        end
    end
end
function R.trained(c,r)
    local n=skill(c,r.skill)
    return (n or 0)>=r.rank,r.skill.."  "..(n or "?").." / "..r.rank
end
function R.inBand(c,r)
    local rank=skill(c,r.skill)
    return rank and rank>=r.rank and math.min(rank,300)<=r.last or false
end
local function match(c,r)
    return (not r.side or r.side==c.faction) and (c.level or 0)>=r.lo and R.inBand(c,r)
end
local function point(r,i)
    local p=r.points[i]
    return {map=r.map,x=p[1],y=p[2],label=p[3],number=i,profession=r.skill,min=r.rank,routeID=r.key}
end
for _,r in ipairs(D.routes) do F.registerGather(r,D.names) end
function R.points(key)
    local r=type(key)=="string" and F.route(key)
    if not r or not r.gather then return nil end
    local points={}
    for i=1,#r.points do points[i]=point(r,i) end
    return points
end
-- Session planner takes a small sample of relevant local patrols only.
function R.nearby(c,map)
    local a={}
    for _,r in ipairs(D.routes) do
        if r.map==map and match(c,r) then
            for i=1,#r.points do
                local v=point(r,i);v.label=r.skill.."  •  "..v.label
                a[#a+1]=v
                if #a>=12 then return a end
            end
        end
    end
    return a
end
local function nameFor(c)
    if icons[c.gatherSkill] then return c.gatherSkill end
    for _,name in ipairs(skills) do if skill(c,name) then return name end end
    return skills[1]
end
local function market(c,id,qty,at)
    local value,state=ns.Gear.read(ns.MarketQuote,c,id,qty,at)
    if state=="Fresh" and num(value) and value>0 then return value,state end
    return nil,state or "Unseen"
end
-- Use comparable, recent samples. Missing quotes never become zero or an optimistic total.
function R.results(c,r,at)
    local x={runs=0,elapsed=0,net=0,travel=0,idle=0,units=0,basket=0,best=nil,missing=0,counts={}}
    at=at or J.clock()
    for _,t in ipairs(list(c.farmLog)) do
        if type(t)=="table" and t.key==r.key and not t.excluded and not t.closed and num(t.elapsed)
            and t.elapsed>=300 and num(t.net) and num(t.finish) and t.finish<=at and at-t.finish<=30*86400 then
            x.runs=x.runs+1;x.elapsed=x.elapsed+t.elapsed;x.net=x.net+t.net
            local rate=F.hour(t.net,t.elapsed)
            if not x.best or rate>x.best then x.best=rate end
            if num(t.travel) and t.travel>=0 and t.travel<=t.elapsed then x.travel=x.travel+t.travel end
            if num(t.idle) and t.idle>=0 and t.idle<=t.elapsed then x.idle=x.idle+t.idle end
            if type(t.delta)~="table" then x.missing=x.missing+1
            else
                for _,id in ipairs(r.targets) do
                    local n=t.delta[id]
                    if n~=nil and (not num(n) or n<0) then x.missing=x.missing+1
                    elseif n and n>0 then
                        x.units=x.units+n;x.counts[id]=(x.counts[id] or 0)+n
                        local price=market(c,id,n,at)
                        if price then x.basket=x.basket+n*price else x.missing=x.missing+1 end
                    end
                end
            end
        end
    end
    if x.elapsed>0 then
        x.cash=F.hour(x.net,x.elapsed)
        if x.missing==0 and x.units>0 then x.estimate=F.hour(x.basket,x.elapsed) end
        x.reliable=x.runs>=2 and x.elapsed>=1200
    end
    return x
end
local function training(s)
    if not s.rank then return "Unscanned or untrained. Choose a profession to browse." end
    if s.rank>=300 then return "Skill 300 reached. Compare timed routes in Max gold." end
    if s.cap and s.cap>0 and s.rank>=s.cap then
        if s.name=="Fishing" and s.cap==150 then return "Train before continuing. Check the Expert Fishing book." end
        if s.name=="Fishing" and s.cap==225 then return "Train before continuing. Check Nat Pagle's Artisan Fishing quest." end
        return "Training cap reached. Visit a trainer before another skill-up lap."
    end
    return "Check the target tooltip. Skill bands are suggestions and gains vary."
end
local function tier(s,r)
    if r.side and r.side~=s.c.faction then return 5,"Other faction" end
    if not s.rank then return 4,"Preview" end
    if s.rank<r.rank then return 3,"Skill "..r.rank end
    if (s.c.level or 0)<r.lo then return 3,"Level "..r.lo end
    if s.rank>r.last and r.last<300 then return 2,"Earlier" end
    if r.last<300 and s.cap and s.cap>0 and s.rank>=s.cap then return 1,"Train first" end
    return 0,"Ready"
end
function R.snapshot(c)
    local name=nameFor(c)
    local rank,cap=skill(c,name)
    local s={c=c,name=name,rank=rank,cap=cap,leveling={},gold={},metric=c.gatherBasket and "Materials" or "Wallet",at=J.clock()}
    local here=c==J.player() and ns.MapPins.outdoors() and N.here()
    s.here=here
    local first,band,earlier
    for order,r in ipairs(D.routes) do
        if r.skill==name and (not r.side or not c.faction or r.side==c.faction) then
            local a=r.last==300 and s.gold or s.leveling
            local k,note=tier(s,r)
            local x=R.results(c,r,s.at)
            local value=x.cash
            if c.gatherBasket then value=x.estimate end
            local v={r=r,tier=k,ready=note,x=x,rate=value,order=order,near=here and here.map==r.map or false}
            a[#a+1]=v
            if r.key==c.gatherRoute then s.chosen=v end
            if not first and k==0 then first=v end
            if rank and rank>=r.rank and rank<=r.last then band=band or v end
            -- Earlier bands already pass the level, faction and minimum rank checks.
            if k==2 and (not earlier or r.rank>earlier.r.rank) then earlier=v end
        end
    end
    table.sort(s.gold,function(a,b)
        if a.tier~=b.tier then return a.tier<b.tier end
        local ax=a.x.reliable and a.rate or nil
        local bx=b.x.reliable and b.rate or nil
        if ax~=bx then return ax~=nil and (bx==nil or ax>bx) end
        if a.tier~=0 and a.r.lo~=b.r.lo then return a.r.lo<b.r.lo end
        if a.near~=b.near then return a.near end
        return a.order<b.order
    end)
    s.automatic=(rank and rank>=300 and s.gold[1]) or band or first or s.leveling[1] or s.gold[1]
    s.chosen=s.chosen or s.automatic
    s.tip=training(s)
    if s.automatic.tier==3 and rank and rank>=s.automatic.r.rank then
        s.fallback=earlier
        s.tip=s.automatic.r.title.." • Suggested level "..s.automatic.r.lo.."+. "..
            (rank<300 and cap and cap>0 and rank>=cap and "Train first." or earlier and "Earlier gathering below." or "Preview only.")
    end
    s.now=s.automatic.tier==0 and s.automatic or s.fallback
    return s
end
R.summary=R.snapshot
function R.describe(c)
    local name=nameFor(c)
    local rank=skill(c,name)
    return name,rank and ("Skill "..rank.." / 300") or "Browse scouting routes",rank and math.min(1,rank/300)
end
local function go(m) return function() ns.Navigate(118,m) end end
local viewed=setmetatable({},{__mode="k"})
local function recommend(c,m)
    c.gatherRoute=nil;viewed[c]=nil
    ns.Navigate(118,m or 1)
end
local function open(c,v,m)
    c.gatherSkill=v.r.skill;c.gatherRoute=v.r.key
    viewed[c]=v.r.key
    ns.Navigate(118,m or 3)
end
function R.review(c,key)
    local r=F.route(key)
    if r and r.gather and (not r.side or r.side==c.faction) then open(c,{r=r})
    else P.message="Choose an available route for this character." end
end
function R.command(c,cmd,arg)
    local name=aliases[arg]
    if arg~="" and not name then P.message="Choose mining, herbalism, skinning or fishing.";print("AccountBook  •  "..P.message);return end
    if name then c.gatherSkill=name end
    recommend(c,cmd=="maxgold" and 2 or 1)
end
function R.selectView(c,m)
    if not c or ns.checking then return end
    if m==3 or m==4 then
        local r=F.route(viewed[c] or c.gatherRoute)
        if not r or r.skill~=nameFor(c) or r.side and r.side~=c.faction then r=R.snapshot(c).automatic.r end
        c.gatherRoute=r.key
    elseif m==1 or m==2 then c.gatherRoute=nil;viewed[c]=nil end
end
function R.saveTrail(c)
    local r=F.route(viewed[c] or c.gatherRoute)
    if not r or not r.gather then P.message="Choose a route before saving a trail.";return end
    if ns.Trails.importLoop(c,r.title,R.points(r.key)) then ns.Navigate(106,1) else ns.Changed() end
end
function R.toolbar(c,t,m,tile,action,menu,entry)
    local s=R.snapshot(c)
    if m==1 then s.chosen=s.automatic elseif m==2 then s.chosen=s.gold[1] end
    local v=s.chosen
    if not ns.checking then viewed[c]=v.r.key end
    local r=v.r
    local function choose()
        local options={entry("Recommended route",function() recommend(c) end,134269)}
        options[#options+1]=entry("Auto profession",function() c.gatherSkill=nil;recommend(c) end,134332,not c.gatherSkill)
        for _,name in ipairs(skills) do
            local rank=skill(c,name)
            options[#options+1]=entry(name.."  •  "..(rank or "Browse"),function()
                c.gatherSkill=name;recommend(c,m==2 and 2 or 1)
            end,icons[name],s.name==name)
        end
        menu("Choose a profession",options)
    end
    tile(1,"PROFESSION",s.name,s.rank and ("Skill "..s.rank.." / "..(s.cap or "?")) or "Choose a profession",icons[s.name],choose,"6ee0c6")
    local preview=v.tier>=3
    local goldPreview=not s.rank or s.rank<300
    local mapNote=r.zone
    if v.tier==3 and s.rank and s.rank>=r.rank then mapNote="Level "..r.lo.."+ • You "..(c.level or "?")
    elseif preview then mapNote=(v.tier==4 and "No rank" or v.ready).." • Lv "..r.lo.."+"
    elseif v.tier==2 then mapNote="Earlier band • Materials"
    elseif v.tier==1 then mapNote=v.ready end
    tile(2,preview and "PREVIEW MAP" or "ROUTE MAP",r.title,mapNote,134269,function() open(c,v,3) end,preview and "ffbc86" or "91cafe")
    tile(3,"MAX GOLD",goldPreview and "Preview • 300" or s.metric.." / h",goldPreview and "Requires skill 300" or "Switch ranking +",133784,function()
        if not goldPreview then c.gatherBasket=not c.gatherBasket end
        recommend(c,2)
    end,"f0c989")
    if F.active(c) then
        tile(4,"TRIALS","Trial running","Timing and stop",134376,function() ns.Navigate(43,1) end,"d8b2ff")
    elseif c~=J.player() then
        tile(4,"SAVED CHARACTER","View only","Review results",134376,function() open(c,v,4) end,"d8b2ff")
    elseif preview and s.now then
        tile(4,"GATHER NOW",s.now.r.title,s.fallback and "Skill-ups uncertain" or "View recommended map",
            icons[s.name],function() open(c,s.now,3) end,"6ee0c6")
    elseif preview or v.tier==1 then
        tile(4,"REQUIREMENTS",v.ready,"Review training",134376,function() ns.Navigate(58,1) end,"ffbc86")
    else
        tile(4,"TRIALS",v.x.runs.." recorded","Time this route",134376,function() open(c,v,4) end,"d8b2ff")
    end
    action("Tools",function()
        menu("Gathering tools",{
            entry("Choose profession",choose,icons[s.name]),
            entry("Recommended route",function() recommend(c) end,134269),
            entry("Save as a trail",function() R.saveTrail(c) end,134269),
            entry("Farm details",function() F.review(c,r.key) end,133784),
            entry("Personal spots",function() ns.Navigate(57,2) end,134269),
            entry("Compare trials",function() ns.Navigate(110,1) end,134376),
            entry("Plan an hour",function() ns.Navigate(117,1) end,134332)})
    end)
    return {owner=c,tab=t,data=s}
end
local function row(name,note,kind,value,fn,icon,extra)
    return {name=name,note=note,kind=kind,value=value,action=fn,icon=icon or 134269,extra=extra}
end
local function names(r)
    local a={}
    for _,id in ipairs(r.targets) do a[#a+1]=D.names[id] end
    return table.concat(a,", ")
end
local function hourly(n) return n and J.money(n).."/h" or "No rate" end
local function choices(c,s,gold)
    local out,ordered={},s.gold
    if not gold then
        out[1]=row(s.name.."  •  "..(s.rank and ("Skill "..s.rank) or "Preview"),s.tip,"Training","Paths",function() ns.Navigate(58,1) end,icons[s.name])
        ordered={}
        if s.fallback then ordered[1]=s.fallback end
        if s.automatic.r.last<300 then ordered[#ordered+1]=s.automatic end
        for _,v in ipairs(s.leveling) do
            if v~=s.fallback and v~=s.automatic then ordered[#ordered+1]=v end
        end
    end
    for i,v in ipairs(ordered) do
        local r,x=v.r,v.x
        local status=v.ready
        local extra=names(r).."\n"..r.loop.."\n"..r.risk.."\n"..r.sell.."\nClick for the loop. Right-click for details."
        if gold and v.tier==0 then
            if x.reliable and v.rate then status=i==1 and "Personal best" or "Compared"
            else status=x.runs==0 and "Try a lap" or v.rate and "Early result" or x.missing>0 and "Incomplete" or "No targets" end
        end
        local tag=gold and (v.tier>=3 and "Preview" or status) or (r.rank.."–"..r.last)
        local title=(v==s.fallback and "Gather now • " or v.tier>=3 and "Preview • " or v.near and "Here  •  " or "")..r.title
        local note=r.zone.."  •  Lv "..r.lo.."+  •  "..names(r)
        if v==s.fallback then note=r.zone.." • Lv "..r.lo.."+ • Skill-ups uncertain" end
        if v.tier==4 then status="Skill "..r.rank end
        local b=row(title,note,tag,
            gold and v.tier==0 and (v.rate and hourly(v.rate) or "Trial") or status,function(mouse)
                open(c,v,mouse=="RightButton" and 4 or 3)
            end,icons[r.skill],extra)
        b.verdict=v.tier==0 and "Upgrade" or v.tier==3 and "Future" or nil
        if not gold and s.rank then b.progress=math.min(1,math.max(0,(s.rank-r.rank)/(r.last-r.rank+1))) end
        out[#out+1]=b
    end
    if gold then
        out[#out+1]=row("How rankings work","Two trials totaling 20 min. Short, excluded and logout trials are ignored.","30 days","Compare",function() ns.Navigate(110,1) end,134376,
            "Wallet includes every coin change. Materials use fresh AH asks for positive target bag changes, before fees. Estimates exclude wallet changes. Unranked routes are suggestions.")
    end
    if gold and (not s.rank or s.rank<300) then return out,"Preview only. Max gold needs skill 300. Choose Skill-ups for progression." end
    return out,gold and (s.metric.." / h   •   Skill 300 routes. Click a loop or right-click for details.") or "Choose a skill band to scout a loop. Right-click for details."
end
local function route(c,s)
    local r=s.chosen.r
    local warning=s.chosen.tier>=3 and ("Preview • "..(s.chosen.tier==4 and "Skill "..r.rank or s.chosen.ready)) or s.chosen.tier==2 and "Earlier band • Skill-ups uncertain"
        or s.chosen.tier==1 and "Train first"
    local out={}
    for i=1,#r.points do
        local p=point(r,i)
        local b=row(p.label,string.format("%.1f, %.1f  •  %s",p.x,p.y,r.skill),"Stop "..i,"Directions",function(mouse)
            if mouse=="RightButton" then ns.Navigate(118,4);return end
            if ns.QuestMap.modified(mouse) then ns.QuestMap.showPoint(c,p);return end
            if c~=J.player() or not ns.MapPins.outdoors() then P.message="Choose Current outdoors after combat.";return end
            local ok,why=N.set(c,p)
            if not ok then P.message=why end
        end,icons[r.skill],r.loop.."\n"..r.risk.."\nCtrl-click to preview this stop on the World Map.")
        b.origin=s.here;b.loc=p
        if warning then
            local brief=s.chosen.tier==2 and "Gains uncertain" or warning
            b.brief=brief.." • "..string.format("%.1f, %.1f",p.x,p.y)
            b.extra=warning.." • Suggested level "..r.lo.."+\n"..b.extra
        end
        out[#out+1]=b
    end
    return out,warning and (warning.." • Suggested level "..r.lo.."+. Ctrl-click for World Map.") or "Approximate scouting areas. Click for directions. Ctrl-click for World Map."
end
local function results(c,s)
    local v=s.chosen
    local r,x=v.r,v.x
    local trial
    if F.active(c) or c~=J.player() or v.tier==0 or v.tier==2 then trial=F.gatherTrial(c,r.key)
    elseif s.now then
        trial=row("Gather now • "..s.now.r.title,s.fallback and "Earlier band. Skill-ups uncertain." or "Check your recommended gathering area.",
            "Alternative","Route map",function() open(c,s.now,3) end,icons[s.name])
    else
        trial=row(v.tier==1 and "Train first" or "Route preview","Check skill "..r.rank.." and suggested level "..r.lo.."+ before timing.",
            "Requirements","Skill-ups",function() recommend(c) end,icons[s.name])
    end
    local note=x.runs==0 and "No qualifying trial" or x.missing>0 and "Missing prices or bag changes" or x.units==0 and "No target gains" or "Fresh asks before fees"
    local out={
        row(r.title,r.zone.."  •  "..names(r),v.ready,"Route map",go(3),icons[r.skill],r.loop.."\n"..r.risk),
        trial,
        row("Wallet change",x.runs.." runs  •  "..J.duration(x.elapsed).."  •  Best run "..hourly(x.best),"Net / h",hourly(x.cash),function() ns.Navigate(110,1) end,133784),
        row("Target materials",x.units.." retained  •  "..note,"Estimate",hourly(x.estimate),function() ns.Navigate(53,1) end,134566,
            "Estimates use positive target bag deltas at current observed prices. These are unsold items. Excluded from wallet earnings."),
        row("Time breakdown","Travel "..J.duration(x.travel).."   •   Idle "..J.duration(x.idle).."   •   Includes both in rates","Manual","Farm log",function() ns.Navigate(43,1) end,134376),
        row("Run the loop",r.loop,"Approach","Scout",go(3),134269,r.loop),
        row("Watch for",r.risk,"Safety","Check",nil,134400,r.risk),
        row("After the run",r.sell,"Markets","Open",function() F.review(c,r.key,4) end,133784,r.sell)}
    for _,id in ipairs(r.targets) do
        local price,state=market(c,id,1,s.at)
        local b=row(D.names[id],(x.counts[id] or 0).." retained   •   Click for prices. Right-click to toggle watch.",state,
            price and J.money(price) or "Check AH",function(mouse)
                if mouse=="RightButton" then ns.MarketWatch(c,id,D.names[id]) else ns.MarketOpen(c,id) end
            end,ns.Gear.icon(id))
        b.id=id;b.link="item:"..id;out[#out+1]=b
    end
    return out,"Personal trials over 30 days. Inspect a target on page 2 for observed AH prices."
end
function R.rows(c,m,s)
    s=s or R.snapshot(c)
    if m==3 then return route(c,s) end
    if m==4 then return results(c,s) end
    return choices(c,s,m==2)
end

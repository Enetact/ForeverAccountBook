-- All actions open addon views or edit the selected character's local records.
local _,ns=...
local J,P,G,I,F,B=ns.Journey,ns.Planner,ns.Gear,ns.Insights,ns.Farming,ns.GearCompare
local A={};ns.Focus=A
A.sections={
    {"Quick plan",134414,{"Best fit","Gear","Adventure","Errands"}},
    {"Dungeon hunts",133739,{"Targets","Instances","Attempts","Plan"}},
    {"Alt supplies",133633,{"Needs","Providers","Pick list","Review"}},
    {"Quest circuit",134269,{"Nearby","Stops","Deferred","Options"}},
    {"Farm results",133785,{"By route","Runs","Materials","Data quality"}},
    {"Compare gear",132637,{"Compare","Pick left","Pick right","Saved pairs"}},
    {"Time budget",134376,{"Timer","Checklist","History","Options"}}
}
for i,d in ipairs(A.sections) do P.groups[83+i]=d[3] end
local function go(n,m) return function() ns.Navigate(n,m) end end
local function row(name,note,kind,value,fn,icon)
    return {name=name,note=note,kind=kind,value=value,action=fn,icon=icon or 134400}
end
local function when(t) return t and date("%d %b %H:%M",t) or "Unknown" end
local function percent(x,y) if x and y and y>0 then return math.min(1,x/y) end end
local function agenda(c)
    local open,done,first=0,0
    for _,v in ipairs(c.playAgenda or {}) do
        if v.done then done=done+1 else open=open+1;first=first or v end
    end
    return open,done,first
end

-- Only the active segment is in memory. A reload/logout stores a paused checkpoint.
local running={}
local times={15,30,60,120}
function A.valid(n) return n==15 or n==30 or n==60 or n==120 end
function A.minutes(c) return A.valid(c.focusMinutes) and c.focusMinutes or 30 end
function A.budget(c,n) if A.valid(n) then c.focusMinutes=n end end
local function sample(c)
    local j=J.sessions[c] or {}
    local a=ns.Activity.runs[c] or {}
    return {at=J.clock(),xp=j.gained,money=j.currentMoney,reals=j.currentReals,quests=a.quests}
end
local function measure(c,q)
    local s=running[c]
    local t={seconds=q.seconds,budget=q.budget,at=q.at,alert=q.alert}
    local b=s and sample(c)
    if s then t.seconds=t.seconds+math.max(0,b.at-s.at) end
    for _,k in ipairs({"xp","money","reals","quests"}) do
        t[k]=q[k]
        if s then
            if q[k]~=nil and b[k]~=nil and s[k]~=nil then t[k]=q[k]+b[k]-s[k]
            else t[k]=nil end
        end
    end
    return t
end
function A.clock(c)
    local q=c.focusClock
    local t=q and measure(c,q) or {seconds=0,budget=A.minutes(c)*60}
    t.remaining=t.budget-t.seconds;t.running=running[c]~=nil;t.active=q~=nil
    t.state=not q and "Ready" or not t.running and "Paused" or t.remaining<=0 and "Over time" or "Running"
    local n=math.abs(t.remaining)
    t.text=(t.remaining<0 and "+" or "")..string.format("%02d:%02d",math.floor(n/60),n%60)
    return t
end
function A.caption(c)
    if not c.focusClock then return ns.T("Focus") end
    return running[c] and A.clock(c).text or ns.T("Paused")
end
local pulse
local function pause(c)
    if running[c] then
        c.focusClock=measure(c,c.focusClock)
        running[c]=nil
        if pulse then pulse:SetScript("OnUpdate",nil) end
    end
end
function A.pulse(c)
    if not running[c] or not c.focusClock or c.focusClock.alert then return end
    if A.clock(c).remaining<=0 then
        c.focusClock.alert=true
        if not c.focusQuiet then
            J.notify("Timer","Time budget reached. Open /fabook timer to review or continue.")
            J.flush()
        end
    end
end
local function start(c)
    if c~=J.player() or running[c] then return end
    local now=sample(c)
    if not c.focusClock then
        c.focusClock={seconds=0,budget=A.minutes(c)*60,at=now.at,xp=0,money=0,reals=0,quests=0}
    end
    running[c]=now
    if not pulse then
        pulse=CreateFrame("Frame")
        pulse:RegisterEvent("PLAYER_LOGOUT")
        pulse:SetScript("OnEvent",function() local p=J.player();if p then pause(p) end end)
    end
    local wait=0
    pulse:SetScript("OnUpdate",function(_,dt)
        wait=wait+dt
        if wait>=1 then wait=0;A.pulse(c) end
    end)
end
function A.toggle(c)
    if c~=J.player() then P.message="Choose Current to time play."
    elseif running[c] then pause(c)
    else start(c) end
    ns.Changed()
end
function A.finish(c,discard)
    if c~=J.player() or not c.focusClock then return end
    pause(c)
    if not discard then
        local log=c.focusLog or {}
        local t=c.focusClock;t.finish=J.clock()
        table.insert(log,1,t);if #log>30 then table.remove(log) end
        c.focusLog=log
    end
    c.focusClock=nil;ns.Navigate(90,discard and 1 or 3)
end
local function timer(c,m)
    if m==1 then return {},"Tracks active segments. Pause before leaving. Closing the book keeps timing." end
    if m==2 then
        local list={}
        for _,r in ipairs(ns.Play.rows(c,73,1)) do list[#list+1]=r end
        return list,"Your agenda. Right-click to finish a linked task.","Add a task in My agenda or right-click a Quick plan suggestion."
    end
    local out={}
    if m==3 then
        for _,r in ipairs(c.focusLog or {}) do
            local v=row(when(r.at).."   •   "..J.duration(r.seconds),(r.xp or "?").." XP   •   "..(r.quests or "?").." turn-ins   •   "..(r.reals or "?").." Reals",
                math.floor(r.budget/60).." min plan",r.money and J.money(r.money) or "Unknown",nil,134376)
            v.extra="Finished "..when(r.finish).."\nElapsed includes active timer segments. Wallet change includes all transactions."
            v.progress=percent(r.seconds,r.budget);out[#out+1]=v
        end
        return out,"Last 30 completed timers. Wallet changes include spending and transfers.","Start a timer and click Finish to keep a summary."
    end
    for _,n in ipairs(times) do
        out[#out+1]=row(n.." minutes","Use for Quick plan and the next timer.","Budget",A.minutes(c)==n and "Selected" or "Choose",function() A.budget(c,n) end,134376)
    end
    out[#out+1]=row("Budget notice","One local notice at the time limit. Respects your alert settings.","Timer",c.focusQuiet and "Off" or "On",function() c.focusQuiet=not c.focusQuiet end,132485)
    if c==J.player() and c.focusClock then
        out[#out+1]=row("Discard timer","Skip the summary for this unfinished timer.","Timer","Confirm",function()
            ns.Explore.menu("Discard this timer?",{{name="Keep timing",fn=function() end},{name="Discard without saving",fn=function() A.finish(c,true) end}})
        end,132212)
    end
    return out,"Changing your budget leaves an active timer intact. Login resumes in a paused state."
end

-- Budgets are planning windows. Only a previous run with timing supplies a measured duration.
local function suggestions(c,m)
    local mins=A.minutes(c)
    local out={}
    local function add(category,rank,window,kind,title,why,page,mode,fn,extra,source)
        if m~=1 and m~=category or window>mins then return end
        local priority=rank+(window==mins and 8 or window==60 and mins>60 and 4 or 0)
        local r=row(title,why,kind,window.." min",fn or go(page,mode),ns.PageIcon(page))
        r.priority=priority;r.category=category;r.tripSource=source;r.page=page;r.mode=mode;r.window=window
        r.keywords=kind.." "..ns.PageName(page);r.extra=extra or "Planning window only. Check travel and access."
        r.tint=({"f0c989","91cafe","6ee0c6","d8b2ff"})[category]
        out[#out+1]=r
    end
    local run=c==J.player() and J.sessions[c] and J.sessions[c].run
    if m==1 or m==2 then
        local owned
        if c.gear and c.level then
            for _,r in ipairs(I.candidates(c,nil,"Owned")) do
                if r.gain and r.gain>0 and r.verdict=="Upgrade" and (not owned or r.gain>owned.gain) then owned=r end
            end
        end
        if owned then
            add(2,99,15,"Owned upgrade",owned.name,G.labels[owned.slot].."   •   "..string.format("+%.1f pts",owned.gain).."   •   "..owned.note,
                26,1,function() I.open(c,owned) end,owned.extra)
        end
        local trip=ns.Itinerary.best(c)
        if trip and trip.source~="Owned" and trip.tier>=2 and not trip.d then
            local window=trip.source=="Quest" and (trip.near and 15 or 30) or 15
            add(2,trip.near and 85 or 68,window,"Upgrade trip",trip.name,trip.note,62,1,function() ns.Itinerary.open(c,trip) end,nil,trip.source)
        end
        if not run and not c.focusSolo then
            for _,v in ipairs(ns.Hunts.picks(c)) do
                local t=v.minutes and math.max(15,math.ceil(v.minutes/15)*15) or 60
                if not v.blocked and not v.dungeon.raid and t<=mins and (v.minutes or mins>=60) then
                    add(2,v.minutes and 84 or 65,t,"Dungeon hunt",v.name,v.targets.." targets   •   "..(v.minutes and ("Median "..v.minutes.." min") or "Allow time to form a group"),
                        85,1,v.action,(v.minutes and "Median of "..v.timed.." recorded visits reaching a target boss." or "No comparable personal run time. One hour is a planning window.")..
                            "\nCheck access, travel and group availability. Verify unscanned inventory.")
                    break
                end
            end
        end
        if (c.level or 60)<60 then add(2,39,15,"Prepare gear","Next equipment levels","Compare future upgrades against your current build.",80,1) end
        add(2,24,15,"Compare gear","Review two candidates","Check individual stats and your saved comparisons.",89,1)
    end
    if m==1 or m==3 then
        local s=ns.Circuits.summary(c)
        if run then add(3,120,15,"Current instance",run.name,(run.kills or 0).." boss kills this visit. Review your next encounter.",29,1) end
        if s.stops>0 then
            local n=s.turnins>0 and 15 or math.min(mins,s.stops>2 and 30 or 15)
            add(3,s.turnins>0 and 97 or 80,n,"Quest circuit",s.best or "Next quest stop",
                s.stops..(s.stops==1 and " stop" or " stops").."   •   "..s.turnins..(s.turnins==1 and " turn-in" or " turn-ins")..(s.distance and "   •   "..math.floor(s.distance).." yd" or ""),
                87,2,function() ns.Circuits.open(c) end,"Start with the next point. Straight-line distances omit terrain and travel time.")
        else
            for _,a in ipairs(c.active or {}) do
                if a.done then
                    add(3,82,15,"Hand-in",a.title,"Complete in the log. Check the quest giver and map.",82,1,function() ns.Guide.open(c,a.id) end)
                    break
                end
            end
        end
        local f=F.recommend(c)
        if F.active(c) then add(3,111,15,"Active trial","Check your current farm","Review net gold and bag changes before stopping.",43,1)
        elseif f and f.r.key~="local" then
            add(3,mins>=30 and 69 or 48,math.min(30,mins),"Gold farm",f.r.title,f.r.zone.."   •   "..f.why,42,1,
                function() F.review(c,f.r.key) end,f.r.loop.."\n"..f.r.risk)
        end
        local pace,eta=ns.Activity.recent(c,15)
        if pace and eta and eta<=mins*60 then
            add(3,78,math.ceil(eta/900)*15,"XP pace","Work toward level "..(c.level+1),math.ceil(eta/60).." min at your recent pace. XP rates change.",51,1)
        end
        add(3,29,15,"Quest guide","Review quest rewards","Check level, faction and known prerequisites.",38,3)
    end
    if m==1 or m==4 then
        local free=J.free(c)
        if free and free<=3 then add(4,102,15,"Bag space",free.." free slots","Inspect your stacks before leaving town.",69,1) end
        local k=ns.Pack.summary(c)
        if k.total>0 and k.ready<k.total then add(4,76,15,"Packing",k.ready.." / "..k.total.." packed",k.unknown and "Refresh your bags." or k.missing.." more units required.",70,2) end
        local t=ns.Transfers.summary(c)
        if t.steps>t.checked then
            add(4,77,15,"Alt supplies",(t.steps-t.checked)..(t.steps-t.checked==1 and " pickup to review" or " pickups to review"),t.covered..(t.covered==1 and " need" or " needs").." covered in saved scans. Check bindings.",86,3)
        end
        local training=ns.Training.summary(c)
        if training.stocked>0 then
            add(4,73,15,"Training",training.stocked.." recipes in reach","Compare ingredients already in your bags.",76,3)
        end
        local n,_,first=agenda(c)
        if first then add(4,82,15,"Agenda",first.name,n..(n==1 and " unfinished task." or " unfinished tasks."),73,1) end
        if not c.bankAt then add(4,45,15,"Bank visit","Refresh your bank","Open your personal bank to check stored supplies.",3,2) end
        add(4,19,15,"Account","Check farming results","Separate money changes from unsold materials.",88,1)
    end
    table.sort(out,function(a,b) if a.priority~=b.priority then return a.priority>b.priority end;return a.name<b.name end)
    return out,"Each card is an alternative. Times are planning windows. Right-click to save a shortcut.","No activities match this search."
end

local function farm(c,m)
    local out={}
    if m==1 then
        local rates=F.rates(c)
        local peak=1
        for _,x in ipairs(rates) do peak=math.max(peak,math.abs(x.rate)) end
        for i,x in ipairs(rates) do
            local samples={}
            for _,t in ipairs(c.farmLog or {}) do
                if t.key==x.route.key and not t.excluded and t.elapsed>=300 then samples[#samples+1]=F.hour(t.net,t.elapsed) end
            end
            table.sort(samples)
            local n=#samples
            local median=math.floor((samples[math.ceil(n/2)]+samples[math.floor(n/2)+1])/2)
            local r=row(x.route.title,x.n..(x.n==1 and " run" or " runs").."   •   Median "..J.money(median).."/h   •   "..J.duration(x.elapsed),
                x.n>=2 and x.elapsed>=1200 and "Repeated" or "Early",J.money(x.rate).."/h",function(mouse)
                    if mouse=="RightButton" then F.review(c,x.route.key)
                    else A.route=x.route.key;A.owner=c;ns.Navigate(88,2) end
                end,133785)
            r.progress=math.abs(x.rate)/peak;r.verdict=x.rate<0 and "Downgrade" or "Upgrade"
            r.extra=J.money(x.net).." combined wallet change. Range "..J.money(samples[1]).." to "..J.money(samples[n]).."/h.\nTime-weighted rate. Includes sales, transfers and expenses. Right-click for route."
            out[i]=r
        end
        return out,"Wallet change per hour. Click a route to inspect runs. Right-click for directions.","Complete a trial of five minutes or longer in Farm log."
    end
    local selection=A.owner==c and A.route or nil
    local items={}
    for _,t in ipairs(c.farmLog or {}) do
        local route=F.route(t.key)
        local reason=t.excluded and "Excluded" or not route and "Unknown route" or t.elapsed<300 and "Too short"
        if not selection or selection==t.key then
            if m==2 or m==4 and reason then
                local rate=F.hour(t.net,t.elapsed)
                local r=row(route and route.title or t.key,when(t.start).."   •   "..J.duration(t.elapsed).."   •   "..J.money(t.net),
                    reason or "Included",not reason and J.money(rate).."/h" or "Inspect",function() F.trial(c,t) end,133785)
                r.extra="Open bag changes. Use Farm log history to include or exclude this trial."
                out[#out+1]=r
            elseif m==3 and not reason then
                for id,qty in pairs(t.delta or {}) do
                    local x=items[id] or {plus=0,minus=0}
                    items[id]=x
                    if qty>0 then x.plus=x.plus+qty else x.minus=x.minus-qty end
                end
            end
        end
    end
    if m==3 then
        for id,v in pairs(items) do
            local q=v.plus-v.minus
            local name=G.title({id=id})
            local price,why
            if q>0 then price,why=ns.MarketQuote(c,id,q,J.clock()) end
            local vendor=F.vendor(id)
            local r=row(name,"Bag gains "..v.plus.."   •   Losses "..v.minus.."   •   "..(vendor and vendor>0 and J.money(vendor).." vendor each" or "Check vendor"),
                string.format("%+d net",q),price and J.money(q*price) or "Inspect",function() ns.MarketOpen(c,id) end,G.icon(id))
            r.id=id;r.link="item:"..id
            r.extra="Change between bag snapshots, including purchases and transfers.\n"..(price and "Potential value at recorded price. Unsold goods are separate from wallet rates." or why or "No value estimated for this balance.")
            out[#out+1]=r
        end
        table.sort(out,function(a,b) return a.name<b.name end)
    end
    local title=selection and F.route(selection) and F.route(selection).title or "All routes"
    return out,title.."   •   "..(m==3 and "Observed prices for positive balances. No sales assumed." or "Inspect a trial to see bag changes."),
        m==4 and "No excluded or short samples for this selection." or "No trials or materials for this selection."
end

function A.rows(c,t,m)
    if t==84 then return suggestions(c,m)
    elseif t==85 then return ns.Hunts.rows(c,m)
    elseif t==86 then return ns.Transfers.rows(c,m)
    elseif t==87 then return ns.Circuits.rows(c,m)
    elseif t==88 then return farm(c,m)
    elseif t==89 then return B.rows(c,m)
    elseif t==90 then return timer(c,m) end
end

function A.toolbar(c,t,m,tile,action,menu,entry)
    local function card(i,n,head,body,sub,fn)
        tile(i,head,body,sub,ns.PageIcon(n),fn or go(n),({"6ee0c6","f0c989","91cafe","d8b2ff"})[i])
    end
    local function timeChoice()
        local buttons={}
        for _,n in ipairs(times) do buttons[#buttons+1]=entry(n.." minutes",function() A.budget(c,n);ns.Navigate(t,m) end,134376,A.minutes(c)==n) end
        menu("Choose a planning window",buttons)
    end
    if t==84 or t==90 then
        local time=A.clock(c)
        local n=agenda(c)
        card(1,90,"BUDGET   +",A.minutes(c).." minutes","Plan a session",timeChoice)
        if t==84 then
            card(2,85,"DUNGEON HUNTS",c.focusSolo and "Hidden" or "Included","Toggle suggestions",function() c.focusSolo=not c.focusSolo;ns.Navigate(t,m) end)
            card(3,90,"TIMER",time.state,time.active and "Review progress" or "Start when ready")
        else
            card(2,84,"QUICK PLAN","Choose a goal","Find a good fit")
            card(3,72,"SESSION","Since login","Inspect recent changes")
        end
        card(4,73,"MY AGENDA",n..(n==1 and " open task" or " open tasks"),"Task checklist",go(90,2))
        if t==90 then action("Add",function() ns.Navigate(73,3);ns.FillInput("") end)
        else action("Timer",go(90)) end
    elseif t==85 then
        card(1,85,"HUNTS","All targets","Clear boss focus",function() ns.Hunts.open(c) end)
        card(2,74,"BOSS JOURNAL","Encounters","Inspect recorded fights")
        card(3,78,"MAPS","Browse instances","Floors and bosses")
        card(4,55,"PREPARE","Group and access","Check your objectives")
        action("Loot",go(75))
    elseif t==86 then
        local s=ns.Transfers.summary(c)
        card(1,86,"SUPPLIES",s.covered.." / "..s.needed.." needs","Clear item selection",function() ns.Transfers.open(c) end)
        card(2,86,"PICK LIST",s.checked.." / "..s.steps.." checked","Manual handoff",go(86,3))
        card(3,70,"PACKING","Edit quantities","Active packing list")
        card(4,64,"CRAFTING","Supply plan","Review ingredients")
        action("Find",go(31))
    elseif t==87 then
        local s=ns.Circuits.summary(c)
        card(1,87,"CIRCUIT",s.stops.." stops",s.distance and math.floor(s.distance).." yd straight lines" or "Inspect mapped points",go(87,2))
        card(2,82,"QUEST LOG",s.turnins.." hand-ins","Review quest steps")
        card(3,47,"MY ROUTE","Queued quests","Edit the itinerary")
        card(4,87,"DEFERRED",s.deferred.." held back","Review exclusions",go(87,3))
        action("Guide",go(38))
    elseif t==88 then
        local sel=A.owner==c and A.route and F.route(A.route)
        card(1,88,"ROUTE   +",sel and sel.title or "All trials","Select recorded route",function()
            local keys,choices,seen={}, {}, {}
            local function choose(k) A.owner=c;A.route=k;ns.Navigate(88,m==1 and 2 or m) end
            for _,r in ipairs(c.farmLog or {}) do if F.route(r.key) and not seen[r.key] then seen[r.key]=true;keys[#keys+1]=r.key end end
            local function show(first)
                choices={entry("All routes",function() choose(nil) end,133785,not sel)}
                if first>1 then choices[#choices+1]=entry("Previous routes",function() show(first-17) end) end
                for i=first,math.min(#keys,first+16) do
                    local k=keys[i]
                    choices[#choices+1]=entry(F.route(k).title,function() choose(k) end,133785,sel and sel.key==k)
                end
                if #keys>=first+17 then choices[#choices+1]=entry("More routes",function() show(first+17) end) end
                menu("Filter runs and materials",choices)
            end
            show(1)
        end)
        card(2,43,"FARM LOG",#(c.farmLog or {}).." trials",F.active(c) and "View active trial" or "Time the next route")
        card(3,42,"FARMS",#F.routes.." routes","Find a suitable farm")
        card(4,53,"MARKET","Check prices","Recorded observations")
        action("Clear",function() A.route=nil;ns.Navigate(88,m) end)
    elseif t==89 then
        local v=B.view(c)
        card(1,89,"SLOT   +",G.labels[v.slot],"Change comparison",function()
            local choices={}
            for _,n in ipairs(G.slots) do choices[#choices+1]=entry(G.labels[n],function() B.slot(c,n) end,132637,n==v.slot) end
            menu("Compare equipment for one slot",choices)
        end)
        card(2,80,"LEVELS",v.include and "Through 60" or "Available now","Toggle future items",function() v.include=not v.include;ns.Navigate(89,m) end)
        card(3,28,"PROFILE",G.plan(c).name,"Review weights")
        card(4,89,"SAVED PAIRS",#(c.savedPairs or {}).." / 24","Recheck past picks",go(89,4))
        action("Save",function() B.save(c) end)
    end
end

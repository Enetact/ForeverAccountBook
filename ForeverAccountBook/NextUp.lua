-- Live suggestions are re-evaluated against the selected character on every render.
-- Only preferences and expiry times persist. No stale actions are saved.
local _,ns=...
local J,G,F=ns.Journey,ns.Gear,ns.Focus
local N={};ns.NextUp=N
N.goals={"Balanced","Gear","Leveling","Gold","Errands"}
local function go(n,m) return function() ns.Navigate(n,m or 1) end end
local function settings(c) return c.nextPrefs or {} end
local function prefs(c)
    if not c.nextPrefs then c.nextPrefs={} end
    return c.nextPrefs
end
function N.goal(c) return N.goals[settings(c).goal] or N.goals[1] end
function N.set(c,k) if N.goals[k] then prefs(c).goal=k end end
local function pinned(c,key) return (settings(c).pins or {})[key] end
function N.pin(c,key)
    local p=prefs(c);p.pins=p.pins or {}
    p.pins[key]=not p.pins[key] or nil
    ns.Planner.message=p.pins[key] and "Priority saved for this activity." or "Priority removed."
end
function N.later(c,key,value)
    local p=prefs(c)
    p.later=p.later or {}
    local now=J.clock()
    for k,t in pairs(p.later) do if t<=now then p.later[k]=nil end end
    p.later[key]=value and now+(p.delay or 60)*60 or nil
    ns.Planner.message=value and "Activity snoozed for "..(p.delay or 60).." min." or "Activity restored."
end
local function options(c)
    local p=settings(c)
    local rows={}
    local function add(k,name,value,note,action)
        rows[#rows+1]={kind=k,name=name,value=value,note=note,action=action,icon=134376}
    end
    add("Ranking","Primary goal",N.goal(c),"Cycle which kinds of activities appear first.",function() N.set(c,(p.goal or 1)%#N.goals+1) end)
    add("Group","Group suggestions",c.focusSolo and "Solo" or "Include","Shared with Quick plan. An active instance stays visible.",function() c.focusSolo=not c.focusSolo end)
    add("Delay","Snooze duration",(p.delay or 60).." min","Change how long new deferrals last.",function() prefs(c).delay=({[15]=60,[60]=240,[240]=15})[p.delay or 60] or 60 end)
    add("Reset","Wake all activities","Restore","Also clears hidden activities outside the current time budget.",function() prefs(c).later=nil end)
    add("Reset","Clear priority pins","Review","Restore normal ordering for this character.",function()
        ns.Explore.menu("Clear all activity priorities?",{{name="Clear priorities",fn=function() prefs(c).pins=nil end},{name="Cancel",fn=function() end}})
    end)
    add("Time","Time budget",F.minutes(c).." min","Open the session timer and checklist.",go(90))
    return rows,"Priorities and snoozes apply to activity types on this character."
end
local typeGoal={["Gold farm"]="Gold",["Active trial"]="Gold",["Dungeon hunt"]="Gear",["Alt supplies"]="Errands",
    ["XP pace"]="Leveling",["Quest circuit"]="Leveling",["Hand-in"]="Leveling"}
local colors={Gear="91cafe",Leveling="6ee0c6",Gold="f0c989",Errands="d8b2ff"}
local function build(c)
    local now=J.clock()
    local p=settings(c)
    local goal=N.goal(c)
    local rows={}
    local function add(key,kind,name,note,group,weight,minutes,page,action,extra,icon)
        if minutes>F.minutes(c) then return end
        local fav=pinned(c,key)
        local due=p.later and p.later[key]
        local later=due and due>now and due or nil
        local matching=group==goal
        local r={name=name,kind=kind,note=note,group=group,minutes=minutes,page=page,icon=icon or ns.PageIcon(page),key=key,
            priority=weight+(fav and 250 or 0)+(matching and 55 or 0),pin=fav,due=later,tint=colors[group],
            value=later and math.ceil((later-now)/60).." min left" or minutes.." min",
            why=later and "Snoozed" or fav and "Pinned" or matching and "Goal match" or weight>=100 and "Ready" or group}
        r.extra=note.."\n"..(extra or "Open "..ns.PageName(page).." for details.")..
            "\n"..group.."   •   "..minutes.." min planning window. Travel and group times vary."..
            (later and "\nClick to restore." or "\nClick to open. Shift-click to prioritize this activity. Right-click to snooze.")
        r.action=function(mouse)
            if later then N.later(c,key,false)
            elseif mouse=="RightButton" then N.later(c,key,true)
            elseif G.read(IsShiftKeyDown) then N.pin(c,key)
            else action("LeftButton") end
        end
        rows[#rows+1]=r
    end
    for _,r in ipairs(F.rows(c,84,1)) do
        -- Owned items come from the inbox so dismissed pieces stay dismissed.
        if r.priority>=45 and r.kind~="Owned upgrade" and r.kind~="Account" and r.tripSource~="Quest" then
            local group=typeGoal[r.kind] or (r.category==2 and "Gear" or r.category==3 and "Leveling" or "Errands")
            local fn,page=r.action,r.page
            if r.kind=="Bag space" then fn=go(100);page=100 end
            if r.tripSource then page=63 end
            add("plan:"..r.kind,r.kind,r.name,r.note,group,r.priority,r.window,page,fn,r.extra,r.icon)
        end
    end
    local inbox=ns.Progress.inbox(c)
    for i=1,2 do
        local item=inbox.lists[i][1] and inbox.lists[i][1].raw
        if item then
            local name=i==1 and "Ready in bags" or "Bank upgrade"
            local note=(G.labels[item.slot] or "Gear")..string.format("   •   +%.1f pts",item.gain)
            add("gear:"..i,name,item.name,note.."   •   "..(i==1 and "Inspect the item" or "Verify bank stock"),"Gear",i==1 and 116 or 81,15,96,
                function() ns.Insights.open(c,item) end,item.extra,item.icon)
        end
    end
    local timer=ns.Deadlines.nextTimer(c)
    if timer>0 then add("timers","Calendar","Review ready reminders",timer.." due on this character","Errands",108,15,99,go(99,3)) end
    local nextQuest
    local ctx=ns.Guide.context(c,true)
    for _,v in ipairs(c.active or {}) do
        local r=ctx.best[v.id]
        if r and r.gain and r.gain>0 and r.verdict=="Upgrade" then
            local score=(v.done and 100000 or 0)+r.gain
            if not nextQuest or nextQuest.score<score then nextQuest={q=v,r=r,score=score} end
        end
    end
    if nextQuest then
        local v,r=nextQuest.q,nextQuest.r
        add("gearquest",v.done and "Reward ready" or "Quest upgrade",v.title or "Quest #"..v.id,
            r.name..string.format("   •   +%.1f pts",r.gain),"Leveling",v.done and 112 or 86,v.done and 15 or 30,105,
            function() ns.QuestPaths.open(c,v.id) end,"Potential equipment gain. Check actual quest choices.",r.icon)
    end
    if c.gear and c.level and not nextQuest and F.minutes(c)>=30 then
        for _,candidate in ipairs(ns.Guide.picks(ctx,3)) do
            local id=candidate.questKey
            local q=ns.QuestIndex[id]
            local item=ctx.best[id]
            local group=q and (q.kind=="dungeon" or q.kind=="raid" or q.kind=="elite" or q.kind=="pvp")
            if candidate.verdict=="Upgrade" and q and item and not ctx.live[id] and not ctx.done[id] and
                q.start and not q.repReq and not q.repeatable and not group and (q.level or 0)>=(c.level-5) then
                add("gearlead","Quest reward",candidate.name,item.name..string.format("   •   +%.1f pts   •   ",item.gain)..(q.zone or "Check map"),
                    "Gear",79,30,105,function() ns.QuestPaths.open(c,id) end,"Check the giver and requirements before traveling.",item.icon)
                break
            end
        end
    end
    if c.gear and c.level then
        local a=ns.Enhancements.summary(c)
        if a.missing>0 then add("enchants","Enhancements",a.missing.." missing effects",a.profile.."   •   "..(a.draft and "Draft" or "Worn gear"),"Gear",73,15,103,go(103)) end
    end
    if c.cashReserve and c.money and c.cashReserve>c.money then
        add("reserve","Gold reserve","Review your savings",J.money(c.cashReserve-c.money).." left to reach your target","Gold",83,15,104,go(104))
    end
    local t=ns.Trails.summary(c)
    if t.active then add("trail","Compass",t.name,"Following stop "..t.index.." of "..t.count,"Leveling",88,15,106,go(106)) end
    if c.level and c.level<60 then
        add("road","Leveling path","Plan your next level","Level "..c.level.."   •   Inspect quests and loot opportunities","Leveling",43,15,109,go(109))
    else
        add("board","Gear planning","Review equipment slots","Compare attainable sources for each piece","Gear",43,15,101,go(101))
    end
    if not c.focusSolo and F.minutes(c)>=60 then add("instance","Dungeon board","Choose a dungeon","Compare quests, drops and group needs","Gear",60,60,108,go(108)) end
    table.sort(rows,function(a,b) if a.priority~=b.priority then return a.priority>b.priority end;return a.key<b.key end)
    return rows
end
function N.rows(c,m)
    if m==4 then return options(c) end
    local rows={}
    for _,r in ipairs(build(c)) do
        if m==3 and r.due or not r.due and (m==1 or m==2 and r.pin) then rows[#rows+1]=r end
    end
    return rows,m==3 and "Click to restore. Out-of-budget activities reappear when eligible." or "Shift-click to pin an activity. Right-click to snooze. Times are estimates.",
        m==2 and "Shift-click an activity in Now to pin its category." or m==3 and "No snoozed activities match this time budget." or "Try another time budget or check Snoozed."
end
function N.summary(c)
    return {goal=N.goal(c),minutes=F.minutes(c),solo=c.focusSolo,delay=settings(c).delay or 60}
end

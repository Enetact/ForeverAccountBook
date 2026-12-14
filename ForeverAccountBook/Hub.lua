-- The toolbar and page share one model for the duration of each draw.
local _,ns=...
local H={};ns.Hub=H
local A,R,S,D,I=ns.ActivityMap,ns.GearReasons,ns.Shopping,ns.RunCompanion,ns.Inbox
local J,G=ns.Journey,ns.Gear
H.sections={
    {"Activity map",134269,{"Map","Locations","Zones","Layers"}},
    {"Upgrade details",132637,{"Candidates","Breakdown","Sources","Options"}},
    {"Shopping list",133633,{"Needs","Sources","Budget","Options"}},
    {"Run companion",133739,{"Bosses","Objectives","My drops","Options"}},
    {"Inbox",134332,{"Unread","History","Categories","Options"}},
    {"Quest session",134269,{"Plan","Inspect","Options","Excluded"}},
    {"Gather routes",134566,{"Skill-ups","Max gold","Route map","My results"}}
}
for i,d in ipairs(H.sections) do ns.Planner.groups[111+i]=d[3] end
local handlers={A,R,S,D,I,ns.SessionPlan,ns.GatherRoutes}
function H.rows(c,t,m,q,context)
    if not c then return {},"","Choose a character." end
    if context and (context.owner~=c or context.tab~=t) then context=nil end
    local s=context and context.data
    if t==112 then return A.rows(c,m,q,s) end
    return handlers[t-111].rows(c,m,s,context and context.state)
end
function H.pageSize(t,m)
    if t==113 and m==2 or (t==114 or t==115) and m==1 or t==116 and m<=2 then return 6 end
end
local function count(n,noun)
    return n.." "..noun..(n==1 and "" or "s")
end
local function plan(s) return s.saved and "Saved plan" or s.automatic and "Active spec" or "Plan only" end
function H.describe(c,t)
    if t>=117 then return handlers[t-111].describe(c) end
    local s=handlers[t-111].summary(c)
    if t==112 then return s.title,count(s.count,"point").."   •   "..count(s.gains,"reward lead")
    elseif t==113 then return s.profile,plan(s).."   •   "..count(s.count,"candidate")
    elseif t==114 then return s.missing.." short",s.ready.." ready   •   "..s.unknown.." unknown",s.total>0 and s.ready/s.total or nil
    elseif t==115 then return s.title,s.source.."   •   "..s.kills.." / "..s.total.." bosses",s.progress
    else return s.unread.." unread",s.total.." recorded   •   "..(s.quiet and "Quiet" or s.delivery) end
end
local accents={"6ee0c6","f0c989","91cafe","d8b2ff"}
function H.toolbar(c,t,m,tile,action,menu,entry)
    local h=handlers[t-111]
    if t>=117 then return h.toolbar(c,t,m,tile,action,menu,entry) end
    local s,state=(h.snapshot or h.summary)(c)
    local function go(n) return function() ns.Navigate(t,n) end end
    local function card(i,key,text,note,fn,icon)
        tile(i,key,text,note,icon or ns.PageIcon(t),fn or go(i),accents[i])
    end
    if t==112 then
        local function filter()
            local a={entry("All visible",function() A.filter(c) end,134269,not c.activityFilter)}
            for _,l in ipairs(A.layers) do
                local key=l[2]
                a[#a+1]=entry(l[1].."   "..(s.counts[key] or 0),function() A.filter(c,key) end,l[4],key==c.activityFilter)
            end
            menu("Show one layer or combine visible layers",a)
        end
        card(1,"ZONE",s.title,s.count.." here   •   "..count(#s.zones,"zone"),go(3))
        card(2,"LAYER",s.filter,s.gains.." gear   •   "..s.ready.." ready",filter,134332)
        card(3,"ORDER",c.activityNear and "Nearest first" or "Priority first","Click to change order",function()
            c.activityNear=not c.activityNear;ns.Navigate(112,m<=2 and m or 1)
        end,134269)
        card(4,"FARMS & DUNGEONS",c.activityAll and "All levels" or "My level","Click to change range",function()
            c.activityAll=not c.activityAll;ns.Navigate(112,m)
        end,133739)
        action("Layer",filter)
    elseif t==113 then
        local function slots()
            local a={entry("All slots",function() R.slot(c,0) end,132637,s.slot==0)}
            for _,n in ipairs(G.slots) do
                a[#a+1]=entry(G.labels[n],function() R.slot(c,n) end,132637,s.slot==n)
            end
            menu("Pick a slot to include lower scores",a)
        end
        local function sources()
            local a={}
            for _,source in ipairs(ns.Insights.sources) do
                a[#a+1]=entry(source,function() R.source(c,source) end,134269,s.source==source)
            end
            menu("Filter by source",a)
        end
        card(1,"PROFILE",s.profile,plan(s).."   •   "..s.style,function() R.toggle(c) end,136244)
        card(2,"SLOT",s.label,count(s.count,"candidate"),slots)
        card(3,"SOURCE",s.source,"Choose a source",sources,134269)
        local max=(c.level or 60)>=60
        card(4,"LEVEL",s.ahead and "Through 60" or "Level "..(c.level or "?"),max and "View options" or "Click to change range",
            max and go(4) or function() R.future(c) end,133743)
        action("Slot",slots)
    elseif t==114 then
        local function filter() S.cycle(c);ns.Navigate(114,1) end
        card(1,"LIST   /   "..s.filter,s.ready.." / "..s.total.." ready","Click to cycle filter",filter)
        card(2,"SHORTFALL",count(s.units,"unit"),count(s.missing,"item").."   •   "..s.unknown.." unknown",go(1),132625)
        card(3,s.partial and "SUBTOTAL" or "ESTIMATE",s.partial and s.subtotal==0 and "Check prices" or J.money(s.subtotal),
            s.partial and "Incomplete prices" or s.affordable==nil and "Check wallet" or s.affordable and "Within budget" or "Over budget",nil,133785)
        card(4,"PLAN SOURCES",s.sources.." / 6 enabled",s.bank and "Bank included if fresh" or "Bags first",nil,134332)
        action("Add",function() ns.Navigate(114,1);ns.FillInput("") end)
    elseif t==115 then
        card(1,s.source:upper(),s.title,s.elapsed and ns.Splits.format(s.elapsed) or "Select a wing",function() D.board(c) end)
        card(2,"BOSSES",s.unknown and s.observed.." observed" or s.kills.." / "..s.total.." marked",s.next or "View boss list",go(1),133741)
        card(3,"OBJECTIVES",s.needed.." needed",count(s.quests,"quest").."   •   "..s.ready.." ready",go(2),134332)
        card(4,"MY DROPS",count(s.receipts,"receipt"),"Personal loot log",go(3),132625)
        action(s.preview and "Return" or s.enabled and "HUD on" or "HUD off",function()
            if s.preview then D.open(c) else D.toggle(c) end
        end)
    else
        card(1,"UNREAD",s.unread.." new","Review notices")
        card(2,"HISTORY",s.total.." / 80",s.disabled and "Recording off" or "Recent events",nil,134376)
        card(3,"DELIVERY",s.delivery,"Review categories",nil,134400)
        card(4,"QUIET HOURS",s.label,s.quiet and "Currently quiet" or "Set hours or pause",nil,136116)
        action("More",function()
            local function quiet(minutes)
                return function() I.snooze(c,minutes);ns.Changed() end
            end
            local a={
                entry("Mark all as read",function() I.mark(c);ns.Navigate(116,m) end,132272),
                entry("Pause for 15 minutes",quiet(15),134376),
                entry("Pause for 1 hour",quiet(60),134376),
                entry("Pause for 2 hours",quiet(120),134376),
                entry("Edit quiet hours",go(4),136116)}
            if s.paused then a[#a+1]=entry("End temporary pause",quiet(),132272) end
            menu("Inbox controls",a)
        end)
    end
    return {owner=c,tab=t,data=s,state=state}
end

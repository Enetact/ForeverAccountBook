-- Per-character tracking tools share the dashboard's navigation and card actions.
local _,ns=...
local T={};ns.Track=T
local J,P,S,E,C,H,A=ns.Journey,ns.Planner,ns.Splits,ns.Enhancements,ns.Cashflow,ns.QuestPaths,ns.Trails
T.sections={
    {"Run splits",134376,{"Pace","Visits","Records","Options"}},
    {"Enhancements",132864,{"Equipment","Options","Shopping","Review"}},
    {"Gold ledger",133785,{"Summary","Changes","Categories","Options"}},
    {"Quest paths",134332,{"Targets","Path","Rewards","Saved"}},
    {"Trails",134269,{"Map","Add stops","Edit list","My trails"}},
    {"Next up",134414,{"Now","Pinned","Snoozed","Options"}},
    {"Dungeon board",133739,{"Dungeons","Checklist","Quests","Loot"}},
    {"Leveling path",133743,{"Plan","Quests","Dungeons","Goals"}},
    {"Farm analysis",133785,{"Compare","Sessions","Materials","Options"}},
    {"Bag atlas",133633,{"Bags","Bank","Owners","Watch"}}
}
for i,d in ipairs(T.sections) do P.groups[101+i]=d[3] end
local N,D,L,R,B=ns.NextUp,ns.DungeonPrep,ns.LevelRoad,ns.FarmReview,ns.BagAtlas
local handlers={S,E,C,H,A,N,D,L,R,B}
function T.rows(c,n,m,q,context)
    if n>=119 then return ns.Coach.rows(c,n,m,q,context) end
    if n>=112 then return ns.Hub.rows(c,n,m,q,context) end
    if n==108 then return D.rows(c,m,context) end
    return handlers[n-101].rows(c,m,q)
end
function T.landing(c,n,m)
    if not c then return 1 end
    if n==109 and m==1 then
        local a=L.summary(c)
        return math.floor((a.index-a.current)/6)+1
    end
    if n==105 and m==2 then return math.ceil((H.summary(c).position or 1)/6) end
    if n==106 and m==1 then return math.max(1,math.ceil(A.summary(c).index/6)) end
    return 1
end
function T.pageSize(n,m)
    if n>=112 then return ns.Hub.pageSize(n,m) end
    if n==107 and m<=3 then return 5 end
    if n==108 and m==1 or n==109 and m==1 or n==110 and m<=2 then return 6 end
    if n==111 and m<=2 then return 60 end
    if m==1 then
        if n==102 then return 6 elseif n==103 then return 17 elseif n==104 then return 4 end
    elseif n==105 and m==2 then return 6 end
end
function T.delta(d)
    return not d and "No match" or d==0 and "Even" or (d<0 and "-" or "+")..S.format(math.abs(d))
end
function T.describe(c,n)
    if n>=119 then return ns.Coach.describe(c,n) end
    if n>=112 then return ns.Hub.describe(c,n) end
    local s=handlers[n-101].summary(c)
    if n==102 then return S.format(s.elapsed),s.title.."   •   "..s.kills.." kills"
    elseif n==103 then return s.missing.." missing",s.applied.." applied   •   "..s.profile,s.possible>0 and s.applied/s.possible or nil
    elseif n==104 then return J.money(s.known and s.net or nil),s.period.."   •   "..s.count.." changes"
    elseif n==105 then return s.done.." / "..s.total,s.title,s.total>0 and s.done/s.total or nil
    elseif n==107 then return s.goal,s.minutes.." min   •   "..(s.solo and "Solo" or "Any group")
    elseif n==108 then return s.name,s.first
    elseif n==109 then return s.title,s.quests.." quests   •   "..s.dungeons.." dungeons",s.progress
    elseif n==110 then return s.weighted,s.metric.."   •   "..s.runs.." sessions"
    elseif n==111 then return s.count.." watched",s.name
    else return s.index.." / "..s.count,s.name,s.count>0 and s.index/s.count or nil end
end
local marks={"6ee0c6","f0c989","91cafe","d8b2ff"}
function T.toolbar(c,t,m,tile,action,menu,entry)
    if t>=119 then return ns.Coach.toolbar(c,t,m,tile,action,menu,entry) end
    if t>=112 then return ns.Hub.toolbar(c,t,m,tile,action,menu,entry) end
    local function go(mode) return function() ns.Navigate(t,mode) end end
    local function update(fn,...)
        local args={...}
        return function() fn(c,unpack(args));ns.Changed() end
    end
    local function card(i,title,value,note,mode,fn,art)
        tile(i,title,value,note,art or ns.PageIcon(t),fn or go(mode),marks[i])
    end
    local s,context=handlers[t-101].summary(c,m)
    if t==102 then
        card(1,s.live and "LIVE PACE" or "VISIT TIME",S.format(s.elapsed),s.title,1)
        card(2,"VISITS",s.visits.." stored","Select a comparison",2,nil,134332)
        card(3,"LAST SPLIT",T.delta(s.delta),s.reference or "See your records",3,nil,133741)
        card(4,"TIMER",s.enabled and "Enabled" or "Off",s.goal and "Goal   "..S.format(s.goal) or "Click to toggle",4,update(S.toggle),134376)
        action(s.running and "Live" or "Latest",function() S.follow(c) end)
    elseif t==103 then
        card(1,s.draft and "DRAFT" or "WORN",s.applied.." / "..s.possible.." applied","Switch gear source",1,function() E.toggle(c) end,132637)
        card(2,"SLOT OPTIONS",s.missing.." missing",s.slot and ns.Gear.labels[s.slot] or "Pick a slot",s.slot and 2 or 1)
        card(3,"SHOPPING",s.shopping.." supplies",s.cost and J.money(s.cost) or "Check costs",3,nil,133633)
        card(4,"REVIEW",s.different.." to compare",s.profile,4,nil,134332)
        action("Slots",function() ns.Navigate(101,1) end)
    elseif t==104 then
        card(1,"PERIOD",s.period,"Click to cycle range",1,update(C.cycle),134376)
        card(2,"INCOMING",J.money(s.known and s.income or nil),s.count.." wallet changes",2)
        card(3,"SPENDING",J.money(s.known and s.spent or nil),"Inspect context",3,nil,133633)
        card(4,"RESERVE",s.goal and J.money(s.goal) or "Set a goal",s.paused and "Recording paused" or "Ledger options",4,nil,134332)
        action("Wealth",function() ns.Navigate(94,1) end)
    elseif t==105 then
        card(1,"TARGET LIST",s.mode,"Choose a source",1,function()
            local entries={}
            for i,name in ipairs(H.filters) do
                entries[i]=entry(name,function() c.pathMode=i;ns.Navigate(105,1) end,134332,s.mode==name)
            end
            menu("Quest path targets",entries)
        end)
        card(2,"QUEST PATH",s.done.." / "..s.total.." done",s.title,2)
        card(3,"GEAR REWARDS",s.count..(s.count==1 and " quest" or " quests"),"Compare gear gains",3,nil,132637)
        if (c.level or 60)<60 then
            card(4,"GEAR RANGE",s.limit and "Through 60" or "Current level","Switch planning level",1,function()
                c.pathAhead=not c.pathAhead;ns.Changed()
            end,133743)
        else
            card(4,"SAVED PATHS",#(c.pathPins or {}).." / 24","Open saved targets",4,nil,133743)
        end
        if s.id then action(s.pinned and "Unsave" or "Save",update(H.pin,s.id)) else action("Saved",go(4)) end
    elseif t==106 then
        card(1,"SELECTED TRAIL",s.name,s.total.." / 8 trails",4)
        card(2,"STOPS",s.count.." / 36",s.length and math.floor(s.length+.5).." yd   •   Add stops" or "Add a location",2,nil,134332)
        card(3,"PREVIOUS",s.count>0 and "Back one" or "No stops",s.loop and "Loop on" or "Manual direction",1,update(A.step,-1),134376)
        card(4,s.active and "NEXT" or "COMPASS",s.count>0 and s.index.." / "..s.count or "Add stops",s.active and "Advance one stop" or "Follow selection",1,
            s.count==0 and go(2) or s.active and update(A.step,1) or update(A.follow,math.max(1,s.index)))
        action("Tools",function()
            menu("Trail tools",{entry("Open map",go(1),134269),entry("Edit stops",go(3),134332),
                entry("Loop at ends",update(A.toggle),134376,s.loop),entry("Undo last edit",update(A.undo),134400),
                entry("Map layers",function() ns.Navigate(91,2) end,134269)})
        end)
    elseif t==107 then
        card(1,"PRIMARY GOAL",s.goal,"Priority settings",1,function()
            local a={}
            for k,label in ipairs(N.goals) do a[k]=entry(label,function() N.set(c,k);ns.Navigate(107,1) end,134414,s.goal==label) end
            menu("Which activities come first?",a)
        end)
        card(2,"TIME BUDGET",s.minutes.." min","Shared with Quick plan",1,function()
            local a={}
            for k,x in ipairs({15,30,60,120}) do a[k]=entry(x.." minutes",function() ns.Focus.budget(c,x);ns.Navigate(107,1) end,134376,x==s.minutes) end
            menu("Planning window",a)
        end,134376)
        card(3,"PLAY STYLE",s.solo and "Solo" or "Any group","Change group filter",1,function()
            c.focusSolo=not c.focusSolo;ns.Navigate(107,1)
        end,132485)
        card(4,"SNOOZE",s.delay.." min","Adjust duration",4,nil,134332)
        action("Timer",function() ns.Navigate(90,1) end)
    elseif t==108 then
        card(1,"DUNGEON LIST",s.filter,s.saved.." shortlisted",1,function() D.cycle(c);ns.Navigate(108,1) end)
        card(2,"CHECKLIST",s.name,s.first,2,nil,134332)
        card(3,"QUESTS",s.quests.." linked",s.logged and s.logged.." in log" or "Log unknown",3,nil,134332)
        card(4,"DROPS",s.gains..(s.gains==1 and " gain" or " gains"),s.top or "Review all loot",4,nil,132637)
        action(s.pinned and "Unpin" or "Pin",update(D.pin,s.d))
    elseif t==109 then
        card(1,"LEVEL RANGE",s.title,"Choose a band",1)
        card(2,"QUESTS",s.quests.." leads",s.ready..(s.ready==1 and " turn-in" or " turn-ins"),2,nil,134332)
        card(3,"DUNGEONS",s.dungeons.." options","View recommended runs",3,nil,133739)
        card(4,"GOALS",s.done.." / "..s.pins,"Saved objectives",4,nil,133741)
        action("Range",function()
            local a={entry("Current level",function() L.reset(c);ns.Navigate(109,m) end,133743)}
            local function shiftBy(n) return function() if L.step(c,n) then ns.Navigate(109,m) end end end
            if s.index>s.current then a[#a+1]=entry("Previous band",shiftBy(-1),134332) end
            if s.index<s.bands then a[#a+1]=entry("Next band",shiftBy(1),134332) end
            menu("Level range",a)
        end)
    elseif t==110 then
        card(1,"COMPARE BY",s.metric,s.itemName or "Click to cycle",1,function() R.cycle(c);ns.Navigate(110,1) end)
        card(2,"PERIOD",s.period,"Click to change",1,function() R.window(c);ns.Navigate(110,m) end,134376)
        card(3,"INCLUDED",(s.selectedRuns or s.runs).." / "..(s.selectedTotal or s.total),s.filter or "See session records",2,nil,134332)
        card(4,"ALL ROUTES",s.weighted,s.best and "Top   "..s.best or "Review data quality",4,nil,133741)
        if s.filter then action("Clear",function() R.clear(c);ns.Navigate(110,m) end)
        else action("Farms",function() ns.Navigate(42,1) end) end
    elseif t==111 then
        local function bins(k)
            return function()
                local function pick(id) return function() B.filter(c,k,id) end end
                local active=B.summary(c,k).filter
                local a={entry("All containers",pick(nil),133633,not active)}
                for _,b in ipairs(B.bins(c,k)) do
                    a[#a+1]=entry(b.name.."   •   "..b.used..(b.size and " / "..b.size or " recorded"),pick(b.id),133633,active==b.id)
                end
                menu("Select a container",a)
            end
        end
        card(1,"BAGS",s.bagFree and s.bagFree.." free" or "Unscanned",s.bagAt,1,bins(1))
        card(2,"PERSONAL BANK",s.bankFree and s.bankFree.." free" or "Unscanned",s.bankAt,2,bins(2),134414)
        card(3,"ACCOUNT STOCK",s.item and s.total.." recorded" or "Select a stack",s.name,3,nil,132485)
        card(4,"WATCH",s.count.." / 36","Review saved items",4,nil,133741)
        action("Review",function() ns.Navigate(100,1) end)
    end
    if t==108 then return context end
end

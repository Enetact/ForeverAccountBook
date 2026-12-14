-- Navigation and command cards for the seven field kit pages.
local _,ns=...
local G,J,P=ns.Gear,ns.Journey,ns.Planner
local R,B,L=ns.Progress,ns.FieldBar,ns.Loadouts
local K={};ns.Kit=K
K.sections={
    {"Map layers",134269,{"Display","Layers","Points","Status"}},
    {"Loadout lab",132637,{"Outfit","Pick item","Stats","Presets"}},
    {"Skill route",134708,{"Goal","Steps","Shopping","Review"}},
    {"Wealth",133785,{"Balances","Changes","Stock","Coverage"}},
    {"Field bar",134376,{"Preview","Modules","Layout","Behavior"}},
    {"Upgrade inbox",132620,{"Ready","In bank","Later","Dismissed"}},
    {"Milestones",133741,{"Overview","Progress","Earned","Records"}},
    {"Reward choices",134332,{"Choices","Details","Recent","Options"}},
    {"Calendar",134376,{"Timeline","Cooldowns","Timers","Options"}},
    {"Bag review",133633,{"Overview","Combine","Review","Keep"}},
    {"Slot board",132637,{"Board","Candidates","Watch","Filters"}}
}
for i,d in ipairs(K.sections) do P.groups[90+i]=d[3] end
local sizes={[92]=17,[94]=6,[95]=6,[97]=9,[98]=6,[99]=6,[100]=6,[101]=17}
function K.pageSize(t,m)
    if m==1 then return sizes[t] end
end
local dispatch={ns.MapPins.rows,L.rows,ns.SkillRoute.rows,R.wealth,B.rows,R.inboxRows,R.awards}
function K.rows(c,t,m)
    if t==98 then return ns.RewardChoices.rows(c,m)
    elseif t==99 then return ns.Deadlines.rows(c,m)
    elseif t==100 then return ns.BagReview.rows(c,m)
    elseif t==101 then return ns.SlotBoard.rows(c,m) end
    return dispatch[t-90](c,m)
end
local function on(x) return x and "On" or "Off" end
local function progress(a,b) if a and b and b>0 then return math.min(a/b,1) end end
local function goal(s) return s.rank and (s.rank.." / "..(s.goal or "?")) or "No scan" end
local function net(s)
    if not s.gain then return "Review needed" end
    return string.format("%+.1f points",s.gain)
end
function K.describe(c,n)
    if n==98 then
        local a=ns.RewardChoices.summary(c)
        return a.choicesKnown and a.choices.." choices" or "Inspect offer",a.title
    elseif n==99 then
        local a=ns.Deadlines.summary(c)
        return a.soon.." soon",a.ready.." ready   •   "..a.check.." to check"
    elseif n==100 then
        local s=ns.BagReview.summary(c)
        return s.free and s.free.." free" or "Check bags",s.combine.." possible slots   •   "..s.keep.." kept",progress(s.free,s.total)
    elseif n==101 then
        local s=ns.SlotBoard.summary(c)
        return s.count.." / 17",s.tracking.." watched   •   "..s.updates.." to review",s.count/17
    elseif n==91 then
        local a=ns.MapPins.summary(c)
        return a.points.." markers","World "..on(a.world).."   •   Mini "..on(a.mini)
    elseif n==92 then
        local a=L.summary(c)
        return a.changed.." changes",net(a).."   •   "..a.unresolved.." unresolved"
    elseif n==93 then
        local a=ns.SkillRoute.summary(c)
        return goal(a),a.name or "Inspect your learned recipes",progress(a.rank,a.goal)
    elseif n==94 then
        local a=R.balances(c)
        return J.money(a.count>0 and a.wallet or nil),R.scopes[R.scope(c)].."   •   "..a.stale.." to refresh"
    elseif n==95 then
        return on(c.fieldOn),#B.keys(c).." modules   •   Right-click Kit to toggle"
    elseif n==96 then
        local a=R.inbox(c)
        return a.ready.." ready",a.bank.." in bank   •   "..a.later.." for later"
    else
        local _,_,_,got,total=R.awards(c,1)
        return got.." / "..total,"Personal milestones",progress(got,total)
    end
end
function K.toolbar(c,t,m,tile,action,menu,entry)
    local function go(n,mode) return function() ns.Navigate(n,mode or 1) end end
    local function card(i,title,value,note,mode,fn,n)
        tile(i,title,value,note,ns.PageIcon(n or t),fn or go(n or t,mode),({"6ee0c6","f0c989","91cafe","d8b2ff"})[i])
    end
    if t==98 then
        local s=ns.RewardChoices.summary(c)
        card(1,s.live and "LIVE OFFER" or "LAST OFFER",s.choicesKnown and s.choices..(s.choices==1 and " choice" or " choices") or "Unavailable",s.title,1)
        card(2,"EQUIPMENT",s.upgrades..(s.upgrades==1 and " gain" or " gains"),s.guaranteedKnown and s.guaranteed.." guaranteed items" or "Inspect details",2)
        card(3,"RECENT",s.recent..(s.recent==1 and " offer" or " offers"),"Saved per character",3)
        card(4,"REWARD PANEL",on(s.enabled),"Toggle during turn-in",4,function() ns.RewardChoices.toggle(c) end)
        action("Lab",go(92))
    elseif t==99 then
        local s=ns.Deadlines.summary(c)
        card(1,"SCOPE   +",s.all and "All characters" or "Selected only","Click to switch",1,function() ns.Deadlines.scope(c);ns.Navigate(99,m) end)
        card(2,"NEXT "..s.hours.." HOURS",s.soon.." due soon",s.active.." scheduled",1)
        card(3,"STATUS",s.ready.." ready",s.check.." need checking",2)
        card(4,"TIMERS",s.timers.." / 12","Selected character",3)
        if m==3 then
            action(c.calendarOptions and c.calendarOptions.alerts and "Mute" or "Notify",function() ns.Deadlines.toggleAlerts(c);ns.Changed() end)
        else action("Prefs",go(99,4)) end
    elseif t==100 then
        local s=ns.BagReview.summary(c)
        card(1,"INVENTORY",s.free and s.free.." free" or "Unknown",s.stale and "Refresh bag scan" or "Inspect bag space",1)
        card(2,"COMBINE",s.combine.." slots","Possible savings",2)
        card(3,"VENDOR REVIEW",J.money(s.value),s.review.." priced   •   "..s.uncertain.." to check",3)
        card(4,"KEEP",s.keep.." protected","Review safeguards",4)
        action("Bags",go(69))
    elseif t==101 then
        local S=ns.SlotBoard
        local s=S.summary(c)
        local function choose()
            local a={}
            for _,n in ipairs(G.slots) do
                a[#a+1]=entry(G.labels[n],function() S.pick(c,n) end,132637,n==s.slot)
            end
            menu("Compare a specific position",a)
        end
        card(1,"PICK SLOT   +",G.labels[s.slot] or "Choose a slot",s.count.." slots with gains",2,choose)
        card(2,"LEVEL RANGE   +",s.limit and "Through "..s.limit or "Current level","Cycle future levels",1,function() S.cycle(c) end)
        card(3,"WATCH",s.updates.." changes",s.tracking.." slots watched",3)
        card(4,"FILTERS",s.active.." sources",s.owned.." owned picks",4)
        if m==3 then
            action("Seen",function()
                menu("Update all watched comparisons?",{entry("Mark all seen",function() S.ack(c);ns.Changed() end,132620),entry("Cancel",function() end)})
            end)
        elseif m==2 and s.slot then
            action(s.states[s.slot] and "Unwatch" or "Watch",function() S.watch(c,s.slot);ns.Changed() end)
        else action("Lab",go(92)) end
    elseif t==91 then
        local s=ns.MapPins.summary(c)
        card(1,"WORLD MAP",on(s.world),s.worldDrawn.." visible now",1)
        card(2,"MINIMAP",on(s.mini),s.miniDrawn.." visible now",1)
        card(3,"PREVIEW",s.points.." points",s.zone or "No outdoor map",3)
        card(4,"MAP STATUS","Check display","Client and map info",4)
        action("Layers",go(91,2))
    elseif t==92 then
        local s=L.summary(c)
        local function slot()
            local a={}
            for _,id in ipairs(G.slots) do
                a[#a+1]=entry(G.labels[id],function() L.pick(c,id) end,132637,s.slot==id)
            end
            menu("Choose a slot to simulate",a)
        end
        card(1,"PICK SLOT   +",G.labels[s.slot],s.profile,2,slot)
        card(2,"SCORE CHANGE",net(s),s.unresolved.." unresolved",3)
        card(3,"ITEM LEVELS",s.future and "Through 60" or "Current level","Toggle future gear",1,function() L.future(c) end)
        card(4,"PRESETS",s.changed.." changes","Import, undo or reset",4)
        action("Save",function() L.save(c) end)
    elseif t==93 then
        local s=ns.SkillRoute.summary(c)
        card(1,"GOAL",goal(s),s.name or "Inspect recipes",1)
        card(2,"STEPS",s.steps.." steps",s.attempts.." attempts",2)
        card(3,"MATERIALS",s.missing.." missing",s.unpriced.." unpriced",3)
        card(4,"COST ESTIMATE",J.money(s.cost),s.partial and "Incomplete route" or "Review assumptions",4)
        action("Crafts",go(21))
    elseif t==94 then
        local a=R.balances(c)
        local function scope()
            local items={}
            for i,v in ipairs(R.scopes) do
                items[i]=entry(v,function() c.wealthScope=i;ns.Navigate(t,m) end,132328,R.scope(c)==i)
            end
            menu("Choose characters to include",items)
        end
        card(1,"INCLUDE   +",R.scopes[R.scope(c)],#a.list.." characters",1,scope)
        card(2,"GOLD",J.money(a.count>0 and a.wallet or nil),a.count.." recorded",1)
        card(3,"REALS",a.tokens>0 and tostring(a.reals) or "Unknown",a.tokens.." recorded",1)
        card(4,"WALLET CHECK",a.stale.." to refresh","Older than 7d or new",4)
        action(R.days(c).."d +",function()
            local items={}
            for i,v in ipairs(R.periods) do
                items[i]=entry(v.." days",function() c.wealthPeriod=i;ns.Navigate(t,2) end,134376,R.days(c)==v)
            end
            menu("Compare changes in the last",items)
        end)
    elseif t==95 then
        local live=c==J.player()
        card(1,"FIELD BAR",on(c.fieldOn),live and "Click to toggle" or "Saved character",1,live and B.toggle or go(t,4))
        card(2,"MODULES",#B.keys(c).." / 6","Pick and reorder",2)
        card(3,"LAYOUT",(c.fieldScale or 100).."% scale",c.fieldSplit and "Two rows" or "Single row",3)
        card(4,"BEHAVIOR",(c.fieldLock or J.opts().lock) and "Locked" or "Movable","Hidden in combat",4)
        action("View",go(95))
    elseif t==96 then
        local s=R.inbox(c)
        card(1,"IN BAGS",s.ready.." ready","Compare with worn",1)
        card(2,"IN BANK",s.bank.." stored",c.bankAt and "Last bank scan" or "Visit your bank",2)
        card(3,"LATER",s.later.." upgrades","Through level 60",3)
        card(4,"DISMISSED",s.dismissed.." hidden","Right-click to restore",4)
        if m==4 then
            action("Reset",function()
                menu("Restore all dismissed gear?",{entry("Restore suggestions",function() R.restore(c);ns.Navigate(96,1) end,132620),entry("Cancel",function() end)})
            end)
        else
            action(c.inboxTips and "Tips on" or "Tips off",function()
                c.inboxTips=not c.inboxTips;ns.Changed()
            end)
        end
    else
        local _,_,_,got,total=R.awards(c,1)
        card(1,"MILESTONES",got.." / "..total,"Recorded locally",1)
        card(2,"NEXT TARGETS",total-got.." left","View next thresholds",2)
        card(3,"EARNED",got.." reached","First recorded dates",3)
        card(4,"RECORDS","Personal bests","Highest observed",4)
        action("Goals",go(11))
    end
end

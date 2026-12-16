-- One explicit analysis of the live player. Opening it never starts a timer,
-- shares a route, changes the dungeon board or moves a personal waypoint.
local _,ns=...
local Y={tabs={"My plan","Find quests","Dungeon","XP & loot"}}
ns.QuestAnalysis=Y
local R,E,Q,N,J,A=ns.LevelRoute,ns.QuestEligibility,ns.Guide,ns.Nav,ns.Journey,ns.Activity
local P=ns.Planner
local mint,gold,blue,violet,dim="6ee0c6","f0c989","91cafe","d8b2ff","a8bfcb"
local function mins(n) return string.format("%.1f min",n or 0) end
local function go(t,m) return function() ns.Navigate(t,m or 1) end end
local function route(c) return function() ns.LevelingViews.command(c,"") end end
local function show(a,m) return function() ns.ShowQuestAnalysis(a,m) end end
local function add(out,name,note,kind,value,fn,icon,tint)
    local r=Q.row(name,note,kind,value,fn,icon)
    r.accent=tint or blue;out[#out+1]=r
    return r
end
local function details(c,id,mode)
    return function() Q.open(c,id,mode) end
end
-- Use the same verb and remaining count everywhere. Never substitute the
-- first unchecked line for the task at a different camp.
local function objective(live,k,o)
    local line=live and live.objectives and live.objectives[k] or ""
    local count=live and live.counts and live.counts[k]
    local have,need=line:match("(%d+)%s*/%s*(%d+)")
    have,need=tonumber(have),tonumber(need)
    if count and count.need and count.need>0 then have,need=count.have,count.need end
    local done=line:sub(1,3)=="[+]" or have and need and need>0 and have>=need
    local text=line:gsub("^%[.%]%s*","")
    if not o or need and o.count and need~=o.count then
        return text~="" and text or "Read the quest log",done
    end
    local name=o.name
    local verb=o.kind=="monster" and "Defeat " or o.kind=="item" and "Collect "
    if not name or not verb then return text~="" and text or name or "Read the quest log",done end
    local left=have and need and need>0 and not done and need-have
    return verb..name..(left and "  •  "..left.." left" or ""),done
end
function Y.instruction(c,v)
    local q=v.q or {}
    if v.visit or v.stage=="Entrance" then return "Go to the entrance" end
    if v.stage=="Turn in" then return q.finisher and "Turn in to "..q.finisher or "Turn in the quest" end
    if v.stage=="Pick up" then return q.starter and "Accept from "..q.starter or "Accept the quest" end
    local live
    for _,a in ipairs(c and c.active or {}) do if a.id==v.id then live=a;break end end
    if live and live.partial then return "Check the quest log for progress" end
    local p=v.p or {}
    for i,o in ipairs(q.objectives or {}) do
        local k=o.line or i
        if p.line and p.line==k or not p.line and o.map==p.map and p.x and p.y and o.x and o.y and
            math.abs(p.x-o.x)<.001 and math.abs(p.y-o.y)<.001 then
            local text,done=objective(live,k,o)
            if not done then return text end
        end
    end
    if live and live.objectives and #live.objectives==1 then
        -- A live quest POI may mark the edge of a camp. For one confirmed
        -- line the name and count can identify the task without a pin match.
        local o=q.objectives and #q.objectives==1 and q.objectives[1]
        if o and ((o.line or 1)~=1 or not o.name or o.name=="" or
            not live.objectives[1]:find(o.name,1,true)) then o=nil end
        local text,done=objective(live,1,o)
        if not done then return text end
    end
    return "Follow the quest marker"
end
local function loot(v)
    local s=(v.xp or 0)>0 and (v.liveReward and "" or "~")..v.xp.." XP" or "No known XP"
    if (v.gain or 0)>0 then s=s..string.format(" • +%.1f gear",v.gain) end
    if (v.money or 0)>0 then s=s.." • "..J.money(v.money) end
    if v.reward then s=s.." • "..v.reward end
    return s
end
local function effort(v)
    local e=v.effort
    return e and e.detail or "No kill estimate"
end
function Y.evaluate(c,rate,quick)
    if not c or c~=J.player() then return end
    local base=R.snapshot(c,nil,true,{style="Quests",analyze=true,rate=rate,horizon=not quick})
    local d=ns.Expeditions.prep.analyze(c,base)
    local run=d and d.recommend and d.plan
    local plan=run or base
    local leads,reason=E.find(c,plan,d)
    local a={c=c,base=base,plan=plan,dungeon=d,leads=leads,reason=reason,rate=rate,
        offered={},ready={},review={},inPlan={},revision=Q.revision,horizon=base.horizon,
        party=ns.Gear.read(GetNumGroupMembers)}
    for i,v in ipairs(plan.steps) do if v.id then a.inPlan[v.id]=i end end
    for _,id in ipairs(E.offers(c)) do
        local e=E.resolve(plan.ctx,id)
        if e.status=="offer" and e.id==id and e.eligible then a.offered[#a.offered+1]=e end
    end
    for _,row in ipairs(c.active or {}) do
        local e=E.resolve(plan.ctx,row.id)
        if e.status=="turnin" and e.id==row.id then a.ready[#a.ready+1]=e end
    end
    for _,r in ipairs(plan.review) do
        if plan.ctx.live[r.id] and not a.inPlan[r.id] then a.review[#a.review+1]=r end
    end
    table.sort(a.ready,function(x,y)
        local i,j=a.inPlan[x.id] or 100,a.inPlan[y.id] or 100
        if i~=j then return i<j end
        return x.id<y.id
    end)
    return a
end
function Y.open()
    local a=Y.evaluate(J.player())
    if a then ns.ShowQuestAnalysis(a) else P.message="Waiting for your character scan." end
end
-- A player can start watching for new work without accepting a speculative
-- pickup. Recheck the empty preview on click just like a populated route.
local function waiting(s)
    return s and s.continuous and not s.run and not s.inside and #s.steps==0
end
local function samePlan(s,t)
    if not t or (#s.steps==0 and not (waiting(s) and waiting(t))) or
        s.style~=t.style or s.wing~=t.wing or s.continuous~=t.continuous or
        s.budget~=t.budget or #s.steps~=#t.steps then return false end
    for i,v in ipairs(s.steps) do
        local w=t.steps[i]
        if v.key~=w.key or v.stage~=w.stage or v.p.map~=w.p.map or v.p.x~=w.p.x or v.p.y~=w.p.y or
            v.p.floor~=w.p.floor or v.progress~=w.progress then return false end
    end
    return true
end
local function changed(fresh)
    if not fresh then return end
    fresh.notice="Your quests or route changed. Review the new plan before starting."
    ns.ShowQuestAnalysis(fresh)
end
local function start(a)
    local c=a.c
    if c~=J.player() then return end
    if R.guidance(c) then changed(Y.evaluate(c,a.rate));return end
    if A.route(c) or c.levelRouteClock then route(c)();return end
    local fresh=Y.evaluate(c,a.rate)
    if not samePlan(a.plan,fresh.plan) then changed(fresh);return end
    R.command(c,"start",fresh.plan)
    if R.current(c) then route(c)() end
end
local function overview(a)
    local s,d=a.plan,a.dungeon
    if a.feedback then return a.feedback.label end
    if s.run then return s.run.paused and "Review pause" or "View trip" end
    if waiting(s) then return "Start guidance" end
    if #s.steps>0 then return "Start route" end
    if s.inside then return "Run companion" end
    if #a.ready>0 then return "Check turn-ins" end
    if #a.leads>0 then return "Check giver" end
    if d then return "Check dungeon" end
    return "Check log"
end
local function primary(a)
    local signal=a.feedback
    if signal then return function() R.act(a.c,signal) end end
    if a.plan.run or #a.plan.steps>0 or waiting(a.plan) then return function() start(a) end end
    if a.plan.inside then return go(115) end
    if #a.ready>0 then return details(a.c,a.ready[1].id) end
    if #a.leads>0 then return show(a,2) end
    if a.dungeon then return show(a,3) end
    return go(52)
end
local function value(a)
    local s=a.plan
    if s.cap then return "At level cap" end
    local addition=a.dungeon and a.dungeon.recommend and a.dungeon.xp or 0
    local total=s.totalXP+addition
    if total==0 then return "XP uncertain" end
    return "~"..total.." XP"
end
function Y.toolbar(a,m,tile,action,menu,entry)
    -- Invalidate confirmed pickups as soon as the dialog closes. Other
    -- scans reuse the result until log, level, zone or group evidence changes.
    local c=a.c
    local live=R.current(c)
    local V=ns.LevelingViews
    a.checking=live and live.refreshing
    if a.checking then
        tile(1,"NEXT ACTION","Checking quests","Waiting for updates",134376,route(c),dim)
        tile(2,"QUEST LOG",#(c.active or {}).." held","Check log",134332,go(52),blue)
        tile(3,"DUNGEON","Dungeon board","Check your wings",133739,go(108),violet)
        tile(4,"TRIP MODE",a.plan.continuous and "Keep leveling" or "Timed trip","Trip settings",134376,route(c),gold)
        action("Pause",function() if R.current(c) then V.command(c,"pause") end end)
        return a
    end
    if a.revision~=Q.revision or a.plan.ctx.liveList~=c.active or a.plan.ctx.finished~=c.completed or
        a.party~=ns.Gear.read(GetNumGroupMembers) or
        a.plan.continuous~=R.options(c).continuous or
        a.plan.ctx.level~=c.level or a.plan.ctx.zone~=c.zone or a.plan.run~=c.levelRouteClock then
        local fresh=Y.evaluate(c,a.rate,true)
        if fresh then
            if (#a.plan.steps>0 or #fresh.plan.steps>0) and not samePlan(a.plan,fresh.plan) then
                fresh.notice="Your quests changed. Review the updated plan."
            end
            P.analysis=fresh;a=fresh
        end
    end
    local s=a.plan
    local d=a.dungeon
    a.feedback=R.guidance(c)
    a.menu=menu;a.entry=entry
    a.estimate=function()
        local items={}
        local function pick(rate)
            return function() ns.ShowQuestAnalysis(Y.evaluate(a.c,rate),4) end
        end
        items[1]=entry("Observed drops only",pick(nil),134332,not a.rate)
        for i,n in ipairs({25,50,75,100}) do
            items[i+1]=entry("Assume "..n.."% per kill",pick(n),134269,n==a.rate)
        end
        menu("Unknown quest drops • What if?",items)
    end
    if a.feedback then
        local tag,icon,tint=V.signal(a.feedback)
        tile(1,"NEXT ACTION",overview(a),tag.."  •  See My plan",icon,primary(a),tint)
    else
        tile(1,s.run and "CURRENT TRIP" or "NEXT ACTION",overview(a),
            s.run and (s.run.paused and "Open resume controls" or "Following • Review") or
            waiting(s) and "Check offers as you play" or #s.steps.." stops • "..value(a),
            134269,primary(a),mint)
    end
    tile(2,"FIND QUESTS",#a.offered.." offered now",#a.leads.." givers to check",134332,show(a,2),blue)
    tile(3,"DUNGEON",d and (d.recommend and "Run now" or "Prepare later") or "No clear match",
        d and d.held.." in log • Compare" or "Browse wings",133739,show(a,3),violet)
    a.settings=V.modeTile(c,s,4,tile,menu,entry,function()
        local fresh=Y.evaluate(c,a.rate)
        if fresh then ns.ShowQuestAnalysis(fresh,m<=5 and m or 1) end
    end,true)
    if s.progression and m~=5 then
        action("To 60",function()
            local x=a.horizon and a or Y.evaluate(a.c,a.rate)
            if x then ns.ShowQuestAnalysis(x,5) end
        end)
    else action("Time",a.settings) end
    return a
end
local function lead(out,a,r)
    local extras=#r.also>0 and "  +"..#r.also or ""
    local row=add(out,"Check "..r.giver..extras.."  •  "..r.title,
        N.format(r.p).."  •  "..r.why,r.remote and "Check travel" or "Possible quest","Map giver",
        function(mouse)
            if mouse=="RightButton" then Q.open(a.c,r.id);return end
            local fresh=Y.evaluate(a.c,a.rate,true)
            for _,x in ipairs(fresh and fresh.leads or {}) do
                if x.id==r.id and x.goal==r.goal and x.p.map==r.p.map and x.p.x==r.p.x and x.p.y==r.p.y then
                    ns.QuestMap.showQuest(a.c,x.id);return
                end
            end
            changed(fresh)
        end,134332,blue)
    row.extra=r.detail.."\nPossible pickup. Check the giver to confirm."
    if #r.also>0 then row.extra=row.extra.."\nAlso check for "..table.concat(r.also,", ") end
    if r.value then
        row.extra=row.extra.."\n"..loot(r.value).." • "..(r.value.partial and "Travel uncertain" or "~"..mins(r.value.minutes))..
            "\n"..effort(r.value)
    end
    row.extra=row.extra.."\nRight-click for the quest chain."
end
local function dungeon(out,a)
    local d=a.dungeon
    if not d then
        add(out,"No dungeon stands out","No matching run evidence or relevant nearby dungeon quests.",
            "Other wings","Browse",go(108),133739,violet)
        return
    end
    local r=add(out,(d.recommend and "Run now" or "Consider later").."  •  "..d.wing.name,d.reason,
        d.held.." in log","Compare",show(a,3),133739,violet)
    r.extra=d.detail
end
local function handin(out,a,e)
    local i=a.inPlan[e.id]
    local q=e.q
    local p=Q.destination(a.plan.ctx,q)
    local r=add(out,"Turn in  •  "..q.name,(q.finisher or "See quest log").."  •  "..
        (p and not p.legacy and N.format(p) or "Check location"),i and "Stop "..i or "Outside route",
        p and not p.legacy and "Map turn-in" or "Review",function(mouse)
            if p and not p.legacy and mouse~="RightButton" then ns.QuestMap.showQuest(a.c,e.id) else Q.open(a.c,e.id) end
        end,133743,gold)
    r.questKey=e.id
end
local function explain(a,i)
    return function()
        a.focus=i
        ns.ShowQuestAnalysis(a,7)
    end
end
function Y.routeHint(c)
    local trail=ns.MinimapRoute and ns.MinimapRoute.enabled(c)
    if trail then return "Follow the gold dots to 1. The edge arrow points to distant stops." end
    if J.setting("showCompass",true) then return "Turn until the floating arrow points up. Go straight ahead." end
    return "Click Map trail off or Arrow off above to turn guidance on."
end
local function planRows(a,out)
    local c,s=a.c,a.plan
    a.trip=nil
    if a.feedback then
        ns.LevelingViews.decisionRows(c,s,out,a.feedback,a.menu,a.entry)
        add(out,"Trip mode",s.continuous and "Plan ahead until you choose to stop." or
            "Choose Keep leveling to plan ahead without a deadline.","Settings","Change",a.settings,134376,gold)
        if s.run then
            add(out,"End and review","Save this report and clear temporary skips.","Session","Finish",function()
                if A.route(c)==s.run then ns.LevelingViews.command(c,"end") end
            end,133743,dim)
        end
        return out,"Choose the first card to continue. Use Find quests for other possibilities."
    end
    if a.notice then add(out,"Review updated plan",a.notice,"Preview","Review",show(a,1),134400,gold) end
    if s.run then
        local trip=s.run
        local paused=trip.paused
        add(out,trip.paused and "Your trip is paused" or "You're already on a trip",
            trip.paused and "Click Resume to keep going. The steps below are a new preview." or
            "View trip shows the trail you're following. This list is a preview.",
            "Current trip",trip.paused and "Resume" or "View trip",function()
                if paused and trip.paused and A.route(c)==trip then ns.LevelingViews.command(c,"resume") else route(c)() end
            end,134269,mint)
        local before=R.hint(c)
        if before then ns.LevelingViews.decisionRows(c,s,out,before,a.menu,a.entry,true) end
    end
    if waiting(s) then
        add(out,"Keep leveling","Watch for new quests. Check possible givers in game before traveling.",
            "No stops yet","Start guidance",function() start(a) end,134269,mint)
    end
    if #s.steps==0 then
        if s.inside then
            add(out,"Continue inside the instance","Return outdoors to plan your next trip.","Dungeon","Run companion",go(115),133739,mint)
        elseif a.ready[1] then handin(out,a,a.ready[1])
        elseif a.leads[1] then lead(out,a,a.leads[1])
        else
            add(out,"No confirmed stop fits",a.reason or "Check your position and log, or change the time budget.",
                "Review","Quest log",go(52),134332,gold)
        end
    end
    for i,v in ipairs(s.steps) do
        local first=i==1 and not s.run
        local function pick(mouse)
            if mouse=="RightButton" then explain(a,i)()
            elseif first then start(a)
            elseif v.visit then ns.QuestMap.showPoint(c,v.p,v.title)
            elseif v.stage=="Pick up" then Q.open(c,v.id)
            else ns.QuestMap.showQuest(c,v.id) end
        end
        local label=first and "Start route" or v.stage=="Pick up" and "Quest info" or "Map stop"
        local r=add(out,(i==1 and "First" or "Then").."  •  "..v.title,Y.instruction(c,v).."  •  "..N.zone(v.p.map),
            (i==1 and "First" or "Then").."  •  ~"..mins(v.eta),label,pick,
            v.visit and 133739 or v.stage=="Turn in" and 133743 or 134332,
            first and mint or v.visit and violet or v.stage=="Turn in" and gold or blue)
        r.step=i;r.progress=v.ratio;r.questKey=v.id
        r.extra=N.format(v.p).."\n"..v.why.."\n"..mins(v.travel).." travel • "..mins(v.work).." at stop"
        if v.id then
            r.extra=r.extra.."\n"..loot(v)..(v.effort and "\n"..effort(v) or "")..
                (v.stage=="Objective" and v.awardAt and "\nIf complete, return to "..(v.q.finisher or N.zone(v.finish.map))..
                    " by ~"..mins(v.awardAt) or "").."\nRight-click for instructions and the quest chain."
        end
    end
    if s.steps[1] then
        add(out,"How do I do step 1?","See the tasks, the turn-in and what you can earn.",
            "Walkthrough","How to",explain(a,1),134332,mint)
    end
    local leadIndex=(not s.steps[1] and not a.ready[1]) and 2 or 1
    local best=a.horizon and a.horizon.best
    if best then
        local r=add(out,"Road to 60  •  "..best.zone,best.why..(best.partial and " • Check travel" or ""),"Levels "..best.lo.."–"..best.hi,
            "Compare zones",show(a,5),134269,mint)
        r.extra=best.detail.."\nZone comparison only. Check availability before traveling."
    end
    if a.leads[leadIndex] then lead(out,a,a.leads[leadIndex]) end
    dungeon(out,a)
    for _,r in ipairs(a.review) do
        add(out,r.title,r.why,"Outside route","Quest info",details(c,r.id),134332,dim)
    end
    add(out,(s.continuous and "Plan ahead" or "Trip length").."  •  "..ns.LevelingViews.minutes(s.budget).." minutes",
        s.continuous and "Keep leveling until you stop. Your session timer stays separate." or
        "Choose Keep leveling to continue beyond your time budget.",
        "Trip mode","Change",a.settings,134376,gold)
    add(out,"Route options","Review group objectives, the tracker and manual leveling preferences.",
        "Level coach","Open",function() ns.LevelingViews.command(c,"options") end,134269,dim)
    return out,s.overland and "Check the crossing on your map. The arrow shows a straight line." or
        s.run and s.run.paused and "Choose Resume to recheck your saved trip. These steps are a preview." or
        s.run and "View trip shows your saved route. Right-click a preview step for instructions." or
        s.steps[1] and "Click Start route. "..Y.routeHint(c) or
        waiting(s) and "Click Start guidance to keep checking your log and offers as you play." or
        "Check a giver and accept the quest in game. Start your route once the log updates."
end
local function findRows(a,out)
    local s=a.plan
    for _,e in ipairs(a.offered) do
        local q=e.q
        local row=add(out,"Available now  •  "..q.name,"Speak to the current giver. Accept manually to update the route.",
            a.inPlan[e.id] and "Stop "..a.inPlan[e.id] or "Check time / space","Quest info",details(a.c,e.id),134332,mint)
        row.extra=loot({xp=E.projectXP(a.c.level,q),money=q.money}).."\n"..ns.QuestEffort.estimate(a.c,q,nil,a.rate).detail
    end
    for _,r in ipairs(a.leads) do lead(out,a,r) end
    if #a.leads==0 and #a.offered==0 then
        add(out,"No pickups confirmed",a.reason or "Check the giver before traveling.",
            s.slots and s.slots.." free slots" or "Check log","Open log",go(52),134332,gold)
    end
    for _,e in ipairs(a.ready) do handin(out,a,e) end
    add(out,"Browse the quest guide","Search by quest name, zone or giver and inspect its chain.","All entries","Browse",go(39),134332,dim)
    return out,"Green offers come from the open dialog. Blue givers are possible pickups. Hover for rewards and other quests."
end
local function dungeonRows(a,out)
    local d=a.dungeon
    if d then
        local r=add(out,d.wing.name,d.reason,d.held.." active quests",d.recommend and "See route" or "Dungeon board",
            d.recommend and show(a,1) or go(108),133739,violet)
        r.extra=d.detail
        for _,q in ipairs(d.quests) do
            add(out,q.title,"Check the dungeon objective and prerequisites before entering.",
                "In log","Quest info",details(a.c,q.id),134332,blue)
        end
        for _,x in ipairs(a.leads) do if x.dungeon==d.wing.name then lead(out,a,x) end end
        if d.plan then
            add(out,"Entrance  •  "..d.wing.name,N.format(d.plan.visit.p).."  •  "..d.plan.visit.why,
                "Approach","Map entrance",function() ns.QuestMap.showPoint(a.c,d.plan.visit.p,d.wing.name) end,134269,blue)
        end
    else dungeon(out,a) end
    local s=a.base
    add(out,"Outdoor alternative",#s.steps.." stops  •  ~"..mins(s.cost).."  •  ~"..s.xp.." quest XP + ~"..s.killXP.." kill XP counted",
        "Quest route","My plan",show(a,1),134269,mint)
    add(out,"Compare other wings","Review quests, travel, access and party needs before choosing a wing.",
        "Dungeons","Browse",go(108),133739,dim)
    return out,"Hover over the wing for timing and evidence. Starting a route never queues, invites or sends a message."
end
local function breakdown(a,out)
    local s=a.plan
    local dx=a.dungeon and a.dungeon.recommend and a.dungeon.xp or 0
    local pace=s.cost>0 and math.floor((s.totalXP+dx)*60/s.cost+.5) or 0
    local rate=not s.cap and pace>0 and "~"..pace.." XP/h" or "Check rewards"
    local r=add(out,value(a).."  •  "..mins(s.cost).." planned",
        s.xp.." turn-in XP  •  "..s.killXP.." kill XP counted  •  "..dx.." dungeon XP counted",
        rate,s.levelAt and "Level ~"..mins(s.levelAt) or "My plan",show(a,1),133743,mint)
    r.extra=s.known.."/"..s.rewards.." priced hand-ins. Older quests use a Classic-style discount when the live reward is unavailable.\n"..
        "Reward upgrades and coin can break close calls. The XP total excludes scoring bonuses.\n"..
        "The level estimate uses hand-ins and measured kills. Actual rewards and travel can vary."
    add(out,"Unknown quest drops  •  "..(a.rate and "Assume "..a.rate.."%" or "Observed only"),
        "Try a drop rate for a single item objective. It adds no unobserved XP.",
        "This preview","What if?",a.estimate,134332,gold)
    for _,v in ipairs(s.steps) do
        if v.id then
            local x=add(out,v.title.."  •  "..loot(v),v.effort and effort(v) or "Ready to hand in",
                v.awardAt and "Hand-in ~"..mins(v.awardAt) or "Reward later",
                v.effort and v.effort.kills and (v.effort.assumed and "If "..a.rate.."% • " or "")..v.effort.kills.." kills" or "Details",
                details(a.c,v.id),133743,(v.gain or 0)>0 and mint or blue)
            x.extra=effort(v).."\n"..mins(v.travel).." travel • "..mins(v.work).." at stop."..
                (v.camp and v.camp~=v.effort and "\nOnly this stop contributes to the route. "..effort({effort=v.camp}) or "")..
                (v.effort and not v.effort.minutes and "\nFallback time uses progress and a 30-second allowance per estimated kill." or "")
        end
    end
    for _,v in ipairs(a.leads) do
        if v.value then
            local x=add(out,"Possible  •  "..v.title,loot(v.value).."  •  "..effort(v.value),
                v.value.partial and "Travel uncertain" or "~"..mins(v.value.minutes),"Find giver",show(a,2),134332,dim)
            x.extra=v.detail.."\n"..effort(v.value).."\nPossible quests are excluded from route totals."
        end
    end
    if not s.cap then
        local actual,eta,left=A.pace(a.c)
        local x=add(out,left and left.." XP to level "..(a.c.level+1) or "Your pace this session",
            eta and "At this speed, about "..J.duration(eta).." to go." or "Earn XP to see your speed and time left.",
            actual and actual.." XP/h" or "Measuring","Live pace",
            function() ns.LevelingViews.command(a.c,"pace") end,134376,mint)
        if left and a.c.xpMax>0 then x.progress=1-left/a.c.xpMax end
        table.insert(out,3,table.remove(out))
    end
    return out,"Estimates use base rewards and personal samples. Shared kills count once. Hover for the breakdown."
end
local function roadRows(a,out)
    local h=a.horizon
    if not h then
        add(out,"Refresh the road to 60","Analyze outdoors after changes to your log, level or zone.",
            "New snapshot","Analyze",Y.open,134269,mint)
        return out,"The longer forecast runs when you request it."
    end
    local function zone(v,label)
        local title=v.lo.." to "..v.hi.."  •  "..v.zone
        local pace=v.minutes and v.minutes>0 and not v.partial and
            "~"..math.floor((v.xp+v.killXP)*60/v.minutes).." XP/h" or "Check travel"
        local r=add(out,title,v.why..(label and v.partial and " • Check travel" or ""),label or (v.count==0 and "No estimate" or pace),
            v.id and "See quests" or "Level bands",function()
                if not v.id then ns.Navigate(109,1);return end
                a.zone=v;ns.ShowQuestAnalysis(a,6)
            end,134269,label and blue or v==h.best and mint or v.count==0 and dim or gold)
        r.extra=v.detail.."\n"..(v.gains or 0).." potential gear upgrades • "..pace..
            "\nEstimate from these quests only. Recheck before traveling."
    end
    for _,v in ipairs(h.bands) do zone(v) end
    for _,v in ipairs(h.alternatives) do zone(v,v==h.current and "Current zone" or "Alternative") end
    local r=add(out,"Why these zones?","Compares XP over time, travel between hubs, quest density and gear.",
        "Forecast only","My plan",show(a,1),133743,blue)
    r.extra="Checks your current prerequisites at each projected level. Missing map data lowers confidence. "..
        "Later rewards require real hand-ins. The listed quests may cover only part of each level range."
    return out,"Select a zone for its quests. Estimates exclude locked follow-ups. Scroll for alternatives."
end
local function zoneRows(a,out)
    local v=a.zone
    if not v then return roadRows(a,out) end
    add(out,v.zone.."  •  "..v.lo.." to "..v.hi,v.why,"Road to 60","All zones",show(a,5),134269,mint)
    for _,id in ipairs(v.ids) do
        local q=ns.QuestIndex[id]
        local e=E.resolve(a.plan.ctx,id)
        local live=a.plan.ctx.live[id]
        local step=live and e.step or e.status=="offer" and "Offered here" or v.lo>a.c.level and "Future lead" or "Check giver"
        local r=add(out,q.name,(live and live.done and q.finisher or live and "In log" or q.starter or "Check giver")..
            " • "..ns.QuestEffort.estimate(v.lo==a.c.level and a.c or nil,q,live,a.rate).detail,step,"~"..E.projectXP(v.lo,q,live).." XP",
            details(a.c,id),134332,live and mint or blue)
        r.extra="Minimum level "..q.min.." • "..e.reason.."\nClick to inspect the chain and locations."
    end
    return out,"Review these opportunities before traveling. Only confirmed steps can start guidance."
end
function Y.openStep(c,v)
    local s=R.current(c)
    local a=Y.evaluate(c,nil,true)
    if not a then return end
    for i,step in ipairs(s and s.steps or {}) do
        if step==v and not s.refreshing then
            a.trip=s;a.focus=i
            ns.ShowQuestAnalysis(a,7)
            return
        end
    end
    -- A menu can survive a log update. Never reuse its old step number.
    route(c)()
end
-- This text is only readable for the selected quest on some clients. Never
-- select a quest on the player's behalf or cache its text in saved data.
local function logHint(id)
    if not GetQuestLogQuestText or E.selected()~=id or ns.Gear.read(InCombatLockdown) then return end
    local story,summary=ns.Gear.read(GetQuestLogQuestText)
    if E.selected()~=id or type(summary)~="string" or not summary:find("%S") then return end
    return summary:gsub("%s+"," "),type(story)=="string" and story or ""
end
local function walkRows(a,out)
    if a.feedback and (a.trip or not a.focus) then return planRows(a,out) end
    local c,s,i=a.c,a.trip or a.plan,a.focus
    local v=i and s.steps[i]
    if not v or a.trip and (R.current(c)~=s or s.refreshing) then
        add(out,"Your steps have changed","Open the new list to see what to do now.",
            "Updated",a.plan.run and "View trip" or "My plan",a.plan.run and route(c) or show(a,1),134269,mint)
        return out,"Check the new order before traveling."
    end
    local q=v.q or {}
    local live=v.id and s.ctx.live[v.id]
    local where=N.zone(v.p.map)
    local here=N.here()
    local travel="Go to "..where
    if here and here.map==v.p.map then
        local _,d=N.bearing(here,v.p)
        if d then travel=d<=12 and "You're here" or string.format("About %.0f yd away",d) end
    end
    local r=add(out,"Step "..i.."  •  "..v.title,Y.instruction(c,v),
        i.." of "..#s.steps,a.trip and "View trip" or "My plan",a.trip and route(c) or show(a,1),134332,mint)
    r.progress=v.ratio
    local pin=add(out,travel,where.."  •  "..(v.source or "Check the map"),
        "Destination","Show map",function() ns.QuestMap.showPoint(c,v.p,v.title) end,134269,blue)
    pin.extra="Destination • "..N.format(v.p)..(here and "\nYou • "..N.format(here) or "")..
        "\nThe distance is a straight line. Check the terrain before you leave."
    if v.visit then
        add(out,"Meet your group at the entrance",v.why or "Check the dungeon quests before going inside.",
            "Dungeon","Group plan",show(a,3),133739,violet)
    elseif v.id then
        local inspect=details(c,v.id)
        if v.stage=="Pick up" then
            add(out,"Read the offer and click Accept","After you accept it, check the new steps in your trip.",
                "Offered","Quest info",inspect,134332,mint)
        elseif v.stage=="Objective" then
            local lines={}
            for k,o in ipairs(q.objectives or {}) do lines[o.line or k]=o end
            for k,line in ipairs(live and not live.partial and live.objectives or {}) do
                local o=lines[k]
                local text,done=objective(live,k,o)
                local x=add(out,text,line:gsub("^%[.%]%s*",""),done and "Done" or "To do",
                    "Quest info",inspect,done and 133743 or 134332,done and dim or gold)
                if o and o.map and o.x and o.y then x.extra="Guide location • "..N.format(o) end
            end
            local clue,story=logHint(v.id)
            if clue then
                local x=add(out,"From your quest log",clue,"Hover to read","Quest info",inspect,134332,blue)
                x.extra=clue.."\n"..story
            elseif v.effort and v.effort.items and not v.effort.kills then
                add(out,"Where do I find these?","Check the quest log for clues. Look around the gold pin.",
                    "Source unknown","Quest info",inspect,134332,blue)
            end
        end
        local recipient=q.finisher and "Turn in to "..q.finisher or "Turn in the quest"
        local ready=v.stage=="Turn in"
        local hand=add(out,recipient,ready and "Check the reward and finish the quest in game." or
            "Finish all the tasks first. Wait for your log to say Complete.",
            ready and "Ready now" or "Later","Quest chain",details(c,v.id,2),133743,gold)
        if q.finish and q.finish.x and q.finish.y then hand.extra="Turn-in • "..N.format(q.finish) end
        if v.xp or v.effort then
            local reward=add(out,loot(v),v.effort and effort(v) or "You get the quest reward when you turn it in.",
                v.awardAt and "In this plan" or "Reward","XP & loot",show(a,4),133743,blue)
            reward.extra=v.why.."\nAbout "..mins(v.travel).." travel and "..mins(v.work).." at this stop."
        end
        local item=s.ctx.best[v.id]
        local id=item and item.id or q.choices and q.choices[1] or q.rewards and q.rewards[1]
        if id then
            local meta=ns.CatalogByID and ns.CatalogByID(id)
            local name=item and item.name or meta and meta.name or ns.Gear.title({id=id})
            local note=item and (item.delta or item.note) or "Check the live rewards before choosing."
            local gear=add(out,name,note,item and item.verdict or "Quest reward",
                "See rewards",details(c,v.id,3),ns.Gear.icon(id),item and item.verdict=="Upgrade" and mint or blue)
            gear.extra=item and item.extra or "See all rewards and choices for this quest."
        end
        local seen={}
        local function after(id)
            local nextQ=id and ns.QuestIndex[id]
            if not nextQ or seen[id] or s.ctx.done[id] then return end
            seen[id]=true
            local e=E.resolve(s.ctx,id)
            add(out,"Possible follow-up  •  "..nextQ.name,e.reason or "Check the quest chain before leaving.",
                (nextQ.min or 0)>0 and "Level "..nextQ.min.."+" or "Check first","Quest chain",details(c,id,2),134332,violet)
        end
        after(q.next)
        for _,id in ipairs(q.children or {}) do after(id) end
    end
    local nextStep=s.steps[i+1]
    if nextStep then
        add(out,"Next  •  "..nextStep.title,Y.instruction(c,nextStep),"Step "..(i+1),"How to",explain(a,i+1),134269,blue)
    else
        add(out,"After this stop","Check the same giver for follow-ups. Guidance updates as your log changes.",
            "Next steps","My plan",show(a,1),134269,mint)
    end
    return out,"When you see HERE, do the task. The guide updates as your quest log changes."
end
function Y.rows(a,m)
    if a.checking then return ns.LevelingViews.checking({}) end
    return ({planRows,findRows,dungeonRows,breakdown,roadRows,zoneRows,walkRows})[m](a,{})
end

-- Reuse the Coach card pool, game icons, contrast theme and keyboard entry.
local _,ns=...
local V={tabs={"Now","Errands","Pace","Options"}};ns.LevelingViews=V
local R,J,A,Q,N=ns.LevelRoute,ns.Journey,ns.Activity,ns.Guide,ns.Nav
local mint,gold,blue,violet,red,dim="6ee0c6","f0c989","91cafe","d8b2ff","ff9382","a8bfcb"
local shown=setmetatable({},{__mode="k"})
local function go(t,m) return function() ns.Navigate(t,m or 1) end end
local function here(m) ns.Navigate(120,m or 1) end
local function mins(n) return string.format("%.1fm",n or 0) end
function V.minutes(n)
    return n==math.floor(n) and tostring(n) or string.format("%.1f",n)
end
local function rate(n) return n and n.." XP/h" or "Measuring" end
local function eta(sec) return sec and J.duration(sec).." to level" or "No ETA yet" end
local function put(out,name,note,kind,value,fn,icon,tint,ratio)
    local r=Q.row(name,note,kind,value,fn,icon)
    r.accent=tint or blue;r.progress=ratio
    out[#out+1]=r;return r
end
function V.enabled(c)
    local a=ns.Planner.analysis
    return c and (a and a.c==c or shown[c] or shown[c]==nil and c.levelRouteClock~=nil)
end
function V.command(c,arg)
    if not c then return end
    arg=arg or ""
    shown[c]=arg~="classic"
    local m=arg=="pace" and 3 or arg=="options" and 4 or arg=="errands" and 2 or 1
    if arg=="start" or arg=="pause" or arg=="resume" or arg=="end" or arg=="undo" or arg=="wait" then
        R.command(c,arg)
        if arg=="end" then m=3 end
    elseif arg=="skip" then R.command(c,"skip",R.preview(c).steps[1])
    elseif arg=="map" then ns.QuestMap.showLevel(c);return end
    if c==J.player() and ns.SelectedCharacter()~=c then ns.VisitCharacter(ns.key,120,m) else here(m) end
end
local function hud()
    local o=J.opts()
    o.questOverlay=not J.setting("questOverlay",false)
    ns.UpdateLevelHUD()
end
local function arrow()
    N.toggleArrow()
end
local function toggle(c,k,on,m)
    return function() R.change(c,k,not on);here(m or 4) end
end
local function control(c,s)
    return s.run and (s.run.paused and "Resume" or "Pause") or "Start guidance",
        s.run and (s.run.paused and "resume" or "pause") or "start"
end
-- Both entrances to leveling edit the same character setting. Never start
-- or resume a trip as a side effect of changing its planning window.
function V.modeTile(c,s,i,tile,menu,entry,refresh,analysis)
    local rolling=s.continuous
    local function options()
        local function change(k,v)
            return function()
                if ns.SelectedCharacter()~=c or analysis and c~=J.player() then return end
                if k=="budget" and R.options(c).continuous~=rolling then return end
                R.change(c,k,v)
                refresh()
            end
        end
        local rows={
            entry("Timed trip",change("continuous",false),134376,not rolling),
            entry("Keep leveling",change("continuous",true),134269,rolling)
        }
        for _,n in ipairs(rolling and {30,45,60} or {15,30,45,60,90,120}) do
            rows[#rows+1]=entry(n.." minutes",change("budget",n),134376,s.budget==n)
        end
        local trip=s.run
        if not rolling and trip then
            rows[#rows+1]=entry("Add 15 min to this trip",function()
                if c==J.player() and A.route(c)==trip and not R.options(c).continuous then
                    R.command(c,"extend");refresh()
                end
            end,134376)
        end
        if analysis then
            rows[#rows+1]=entry("Leveling options",function() V.command(c,"options") end,134269)
        end
        menu(rolling and "Keep leveling  •  How far ahead to plan" or "Set a time limit or keep leveling until you stop",rows)
    end
    local recommend=analysis and s.progression and not s.run and not rolling
    tile(i,"TRIP MODE",rolling and "Keep leveling" or "Timed trip",
        V.minutes(s.budget)..(rolling and " min ahead  •  Change" or
            recommend and "m  •  Try Keep leveling" or " min total  •  Change"),
        rolling and 134269 or 134376,options,rolling and mint or gold)
    return options
end
local signals={
    expired={"TIME",134376,gold},short={"TIME",134376,gold},giver={"LEAD",134332,blue},
    offer={"OFFER",134332,mint},full={"LOG",133743,gold},blocked={"WHY",134400,red},
    log={"LOG",134332,gold},zone={"ZONE",134269,blue},instance={"RUN",133739,violet},
    search={"WAIT",134376,dim},check={"CHECK",134332,blue},cap={"LEVEL 60",132637,mint}
}
function V.signal(d)
    local a=signals[d.kind] or signals.check
    return a[1],a[2],a[3]
end
-- Keep the explanation lightweight. The expensive finder already ran on
-- publication, and a tooltip should not invalidate a route or inspect loot.
local function why(c,s,d)
    local state=s.state or {}
    local ready=0
    for _,q in ipairs(c.active or {}) do if q.done==true then ready=ready+1 end end
    local lines={d.reason or d.detail or d.title}
    if state.reason and state.reason~=lines[1] then lines[#lines+1]=state.reason end
    local held=#(c.active or {})
    lines[#lines+1]=held.." in log • "..ready.." ready • "..#ns.QuestEligibility.offers(c).." offered"..
        (d.leads and " • "..#d.leads.." possible givers" or "")
    local age=J.clock()
    local function since(at) return at and J.duration(math.max(0,age-at)).." ago" or "pending" end
    lines[#lines+1]="Quest scan • "..since(c.questAt)..(c.questRead and " ("..c.questRead..")" or "")
    if state.discoveryRuns then lines[#lines+1]="Giver searches this trip • "..state.discoveryRuns end
    if state.changedAt then lines[#lines+1]="Route changed • "..since(state.changedAt) end
    lines[#lines+1]=s.continuous and ("Rolling window • "..s.budget.." min ahead") or
        ("Time remaining • "..mins(math.max(0,s.budget-(s.run and s.run.seconds or 0)/60)))
    if d.kind=="giver" then
        lines[#lines+1]="Preview only. Check the giver in game. Reporting a missing quest hides it until new evidence or Undo."
    end
    if state.changes and state.changes[1] then
        lines[#lines+1]="Recent changes"
        for i=1,math.min(3,#state.changes) do
            local change=state.changes[i]
            lines[#lines+1]=since(change.at).."  •  "..change.title
            if change.reason and change.reason~=change.title and change.reason~=lines[1] then
                lines[#lines+1]=change.reason
            end
        end
    end
    return table.concat(lines,"\n")
end
function V.decisionRows(c,s,out,d,menu,entry,before)
    local tag,icon,tint=V.signal(d)
    local function alternatives()
        if c~=J.player() or not menu then return end
        local rows={}
        local function add(title,fn,art) rows[#rows+1]=entry(title,fn,art) end
        if d.id then
            add("Show clue",function() Q.open(c,d.id) end,134332)
            add("Check prerequisites",function() ns.QuestLens.open(c,d.id) end,134344)
            if d.kind=="giver" then
                local function report(k)
                    return function()
                        if c==J.player() and (R.guidance(c)==d or R.hint(c)==d) then R.command(c,k,d) end
                    end
                end
                add("Not offered here",report("missing"),134400)
                add("Skip for now",report("skip"),134269)
            end
        end
        if #s.state.undo>0 then add("Undo last edit",function()
            if R.tripState(c)==s.state then V.command(c,"undo") end
        end,134400) end
        add("Find other quests",function()
            local a=ns.QuestAnalysis.evaluate(c)
            if a then ns.ShowQuestAnalysis(a,2) end
        end,134332)
        add("Check trip options",function() V.command(c,"options") end,134376)
        add("Dungeon board",go(108),133739)
        menu("Quest Coach  •  More choices",rows)
    end
    local r=put(out,d.title,d.detail,before and "Before you leave" or tag,d.label,function(mouse)
        if mouse=="RightButton" then alternatives() else R.act(c,d) end
    end,icon,tint)
    r.extra=why(c,s,d).."\nRight-click for other choices."
    if not before then
        local more=put(out,"Why this suggestion?",d.reason or d.detail,"More choices",
            d.kind=="giver" and "I can't find it" or "Alternatives",alternatives,134344,dim)
        more.extra=r.extra
    end
end
function V.checking(out)
    put(out,"Checking your quests","Waiting for the latest log and route. Your directions will update here.",
        "Quest Coach","Refreshing",nil,134376,dim)
    return out,"Current quest availability is being checked."
end
function V.toolbar(c,m,tile,action,menu,entry)
    local a=ns.Planner.analysis
    if a and a.c==c then return ns.QuestAnalysis.toolbar(a,m,tile,action,menu,entry) end
    local live=R.current(c)
    if m==1 and live and live.refreshing then
        local pending=R.options(c)
        pending.run=A.route(c);pending.refreshing=true
        if pending.run and not pending.continuous and pending.run.limitSeconds then
            pending.budget=pending.run.limitSeconds/60
        end
        tile(1,"SMART LEVELING","Checking quests","Waiting for updates",134376,go(120,1),dim)
        V.modeTile(c,pending,2,tile,menu,entry,go(120,1))
        tile(3,"DUNGEON PLAN",pending.style,"View board",133739,go(108),violet)
        tile(4,"PACE","Measuring","View progress",133743,go(120,3),mint)
        action("Pause",function() if R.current(c) then V.command(c,"pause") end end)
        return pending
    end
    local s=R.preview(c)
    local clock=A.route(c)
    s.run=clock
    local name,cmd=control(c,s)
    local decision=R.guidance(c)
    local function actions()
        local items={}
        local function add(title,fn,icon,on) items[#items+1]=entry(title,fn,icon,on) end
        local function act(label,k,icon,a) add(label,function() R.command(c,k,a);here(k=="end" and 3 or 1) end,icon) end
        if decision then add(decision.label,function() R.act(c,decision) end,134269) end
        if not decision or decision.kind~="expired" then act(name,cmd,134269) end
        add("World Map",function() ns.QuestMap.showLevel(c) end,134269)
        if s.steps[1] then act("Skip current stop","skip",134400,s.steps[1]) end
        if #s.state.undo>0 then act("Undo last edit","undo") end
        if clock then
            act(s.state.waiting and "Stop waiting" or "Mark as waiting","wait",134376)
            act("Compare another route","compare",134269)
            if s.state.proposal then act("Switch route","switch",134269) end
            act("End and review","end",133743)
        end
        add("Floating tracker",hud,134332,J.setting("questOverlay",false))
        add("Direction arrow",arrow,134269,J.setting("showCompass",true))
        add("Arrow settings",go(41,4),134269)
        add("Dungeon board",go(108),133739)
        add("Level bands",go(109),133743)
        add("Classic planner",function() V.command(c,"classic") end,134400)
        menu("Smart leveling",items)
    end
    local function mode()
        local items={}
        for k,x in ipairs({"Quests","Prepare","Run now"}) do
            items[k]=entry(({"Quest loop","Prepare for later","Run now"})[k],function() R.change(c,"style",x);here(k==1 and 1 or 2) end,133739,x==s.style)
        end
        items[4]=entry("Choose wings",go(108),133739)
        menu("Dungeon quests and visits",items)
    end
    local pace,seconds=A.recent(c,s.window)
    if decision then
        local _,icon,tint=V.signal(decision)
        tile(1,"NEXT ACTION",decision.label,"Route button for options",icon,function() R.act(c,decision) end,tint)
    else
        tile(1,"SMART LEVELING",clock and (clock.paused and "Paused" or "Following") or "Preview",
            J.setting("showCompass",true) and "Arrow on • Controls" or "Arrow off • Controls",134269,actions,clock and mint or blue)
    end
    V.modeTile(c,s,2,tile,menu,entry,go(120,m))
    tile(3,"DUNGEON PLAN",s.style,s.wing and s.wing.name or "Choose a mode",133739,mode,violet)
    tile(4,"PACE  •  "..s.window.." MIN",s.cap and "Endgame" or rate(pace),s.cap and "Review rewards" or eta(seconds),133743,go(120,3),mint)
    action(clock and "Route" or "Start",clock and actions or function() R.command(c,"start");here(1) end)
    s.menu=menu;s.entry=entry
    return s
end
local function actionMenu(c,s,v)
    if not s.menu then return end
    local items={}
    local function item(label,fn,icon) items[#items+1]=s.entry(label,fn,icon) end
    local function op(label,k)
        item(label,function() R.command(c,k,v);here(1) end,134269)
    end
    if s==R.current(c) and v.key then
        item("How to do this step",function() ns.QuestAnalysis.openStep(c,v) end,134332)
    end
    if v.id then
        item("Why? • Step and chain",function() Q.open(c,v.id) end,134332)
        if v.goal~=v.id then item("See final goal",function() ns.QuestLens.open(c,v.goal) end,134344) end
        if v.key then
            op("Pin first","pin")
            item("Follow this step",function()
                if not R.command(c,"pin",v) then return end
                local x=R.preview(c).steps[1]
                if x and x.id==v.id and x.stage==v.stage then R.command(c,"start") end
                here(1)
            end,134269)
        elseif v.status=="lead" then op("Not offered","missing") end
        item("Quest branches",function() ns.QuestLens.open(c,v.goal) end,134344)
        item("Save or remove goal",function() Q.queue(c,v.goal);R.command(c,"refresh") end,133743)
    end
    if v.visit then item("Run companion",function() ns.RunCompanion.open(c,s.wing) end,133739) end
    if v.key then
        if s.state.stalled==v.key then
            item("Keep trying • Dismiss reminder",function()
                if s~=R.current(c) or s.steps[1]~=v then return end
                s.state.stallDismissed=true;here(1)
            end,134376)
        end
        op("Skip for now","skip")
        item("Map this zone",function() ns.QuestMap.showLevel(c,v.p.map) end,134269)
    end
    if #s.state.undo>0 then op("Undo last edit","undo") end
    s.menu(v.title,items)
end
local function now(c,s,out)
    local name,cmd=control(c,s)
    local left=s.continuous and s.left or math.max(0,s.budget-(s.run and s.run.seconds or 0)/60)
    local decision=R.guidance(c)
    local before=not decision and R.hint(c)
    local note=s.cap and "At cap • Gear and dungeon planning" or
        s.xp..(s.analyze and " est. quest XP • " or " base XP • ")..(s.killXP>0 and "~"..s.killXP.." kill XP" or s.known.."/"..s.rewards.." rewards known").." • "..mins(s.travel).." travel"
    local hint=s.run and s.run.paused and "Click Resume to continue your trip." or
        s.steps[1] and ns.QuestAnalysis.routeHint(c) or note
    if decision then
        V.decisionRows(c,s,out,decision,s.menu,s.entry)
    else
        local first=put(out,name,hint,"~"..mins(s.cost).." planned",mins(left)..(s.continuous and " ahead" or " left"),
            function() V.command(c,cmd) end,134269,mint,math.min(1,s.cost/s.budget))
        first.extra=note.."\nKnown hand-ins in this plan, assuming objectives succeed. "..s.later.." possible quest XP later.\n"..
            (s.levelAt and "Estimated next level in "..mins(s.levelAt) or "Base values may differ from awarded XP.")..
            "\n"..(s.run and s.state.reason and why(c,s,{reason=s.state.reason}) or
                "Select Smart leveling above for route controls.")
        if before then V.decisionRows(c,s,out,before,s.menu,s.entry,true) end
    end
    if s.state.proposal then
        local p=s.state.proposal
        put(out,"Switch route",p.totalXP.." estimated XP in "..mins(p.cost).." • Keeps your current goal","Alternative","Use plan",
            function() R.command(c,"switch");here(1) end,134269,gold)
    end
    s.state.stalled=nil
    -- Count time working at this stop. Waiting, combat, travel, loading and pauses do not qualify.
    if s.state.stallStart and s.run and not s.run.paused and s.run.times.quest-s.state.stallStart>=600
        and s.steps[1] and not s.state.waiting and not s.state.stallDismissed then
        s.state.stalled=s.steps[1].key
        put(out,"Stuck here?","Ten minutes here without progress. Review, skip or dismiss.","Recovery","Options",
            function() actionMenu(c,s,s.steps[1]) end,134400,gold)
    end
    for i,v in ipairs(s.steps) do
        local detail=v.progress~="" and v.progress.." • " or ""
        if v.shared>1 then detail=detail..v.shared.." here • " end
        local color=v.stage=="Turn in" and gold or v.goal~=v.id and violet or v.visit and mint or blue
        local r=put(out,(i==1 and "First" or "Then").."  •  "..v.title,
            ns.QuestAnalysis.instruction(c,v).."  •  "..N.zone(v.p.map),v.stage.."  •  "..mins(v.eta),
            v.visit and "One visit" or v.awardAt and v.xp>0 and "~"..v.xp.." XP" or "Progress",
            function(mouse)
                if mouse=="RightButton" and v.id then Q.open(c,v.id) else actionMenu(c,s,v) end
            end,v.visit and 133739 or v.stage=="Turn in" and 133743 or 134332,color,v.ratio)
        r.questKey=v.id;r.step=i
        r.extra=detail..N.format(v.p).."\n"..v.why.."\n"..(v.source or "Approximate approach").." • "..mins(v.travel).." travel, "..mins(v.work).." work"..
            (v.awardAt and "\nHand-in projected by "..mins(v.awardAt) or "\nNo hand-in XP counted.")..
            ((v.gain or 0)>0 and string.format("\nGear gain +%.1f",v.gain) or "")..
            (v.nearby and "\n"..v.nearby or "").."\nClick for actions. Ctrl-click a quest to preview."
    end
    if #s.steps==0 and not decision and not (s.run and s.run.paused) then
        put(out,s.inside and "Continue in Run companion" or "No confirmed steps nearby",
            s.block or (s.left<=0 and "Time budget used • End or extend" or "Check the quest log or review unconfirmed leads."),
            "Guidance",s.inside and "Open" or "Review",s.inside and go(115) or go(120,2),134332,gold)
    end
    put(out,"On the way",#s.errands.." short detours • "..#s.review.." quests to review","Check before travel","Errands",go(120,2),133739,violet)
    put(out,"Floating tracker","Show the current step, next stops and measured pace.","HUD",J.setting("questOverlay",false) and "On" or "Off",hud,134332,mint)
    if #s.state.undo>0 then put(out,"Undo last edit","Restore the previous pin, skip or giver report.","Session","Undo",function() V.command(c,"undo") end,134400) end
    if s.run then put(out,"End and review","Save your report and clear temporary skips.","Session","Finish",function() V.command(c,"end") end,134376,gold) end
    if decision then return out,"Choose the first card to continue. Hover for details. Trip mode changes the timer." end
    return out,"Click a stop for actions. Select Smart leveling for route controls. Hover for the forecast."
end
local function errands(c,s,out)
    local slots=s.slots and s.slots.." free" or "Check log"
    local free=J.free(c)
    local bags=free and free.." bag slots" or "Check bags"
    local repair=c.durability and c.durability<=.25
    put(out,"Before leaving town",bags.." • "..(repair and "Check repairs" or "Check supplies and training"),
        "Quest space",slots,go(100),133633,(repair or free==0 or s.slots==0) and red or mint)
    if s.style~="Quests" then
        local note=s.block or (s.style=="Run now" and (s.visit and s.visit.why or "Check access") or "Solo prep • No visit planned")
        put(out,s.wing and s.wing.name or "Shortlist your dungeons",note,
            #s.wings.." selected","Board",go(108),133739,violet)
        if s.wing then
            local count,held,offered,prereqs=0,0,0,0
            for id in pairs(s.links) do
                local d=ns.QuestEligibility.resolve(s.ctx,id)
                if d.status~="done" then
                    count=count+1
                    if d.id~=id then prereqs=prereqs+1
                    elseif s.ctx.live[id] then held=held+1
                    elseif d.status=="offer" then offered=offered+1 end
                end
            end
            put(out,"Dungeon checklist",held.." held • "..offered.." offered • "..prereqs.." earlier steps • "..count.." outstanding",
                "Keys and lockouts","Checks",function() ns.Readiness.open(c,s.wing) end,134344,gold)
        end
    else
        put(out,"Prepare dungeon quests","Include selected wings and their prerequisites along your route.",
            "Dungeon plan","Enable",function() R.change(c,"style","Prepare");here(2) end,133739,violet)
    end
    if ns.CoachCompanion then ns.CoachCompanion.rows(c,s,out,put,2) end
    for _,r in ipairs(s.errands) do
        local label=#s.steps==0 and "Nearby" or "Before "..r.before
        local a=put(out,r.title,r.why.." • "..N.format(r.p),label,"~+"..mins(r.extra),
            r.gather and function() ns.GatherRoutes.review(c,r.gather) end or function() actionMenu(c,s,r) end,
            r.gather and 134566 or 134332,mint)
        a.questKey=r.id
        a.extra="Optional check • Assumes direct travel. Availability and terrain can vary."
    end
    local sync=ns.RaidSocial and ns.RaidSocial.questSync
    local group=sync and sync(c)
    if group and group.enabled then
        for _,q in ipairs(c.active or {}) do
            if group.matches[q.id] then
                put(out,q.title or Q.quest(s.ctx,q.id).name,(group.same[q.id] or 0).." same stage • "..(group.ready[q.id] or 0).." ready to turn in",
                    "Party match",group.matches[q.id].." shared",function() Q.open(c,q.id) end,132485,mint)
            end
        end
    end
    for _,r in ipairs(s.review) do
        if not r.detour then
            local tint=(r.status=="blocked" and red) or (r.id~=r.goal and violet) or r.status=="lead" and gold or blue
            local row=put(out,r.title,r.why,r.links and #r.links.." wing links" or "Quest #"..r.goal,r.stage,
                function(mouse)
                    if mouse=="RightButton" then ns.QuestLens.open(c,r.goal) else actionMenu(c,s,r) end
                end,r.links and 133739 or 134332,tint)
            row.questKey=r.goal
            row.extra=(r.links and table.concat(r.links,"\n").."\n" or "")..Q.location(r.p).."\nCheck the giver before traveling."
        end
    end
    return out,"Review leads here. Only a live offer with free space can become a pickup step."
end
local function report(c,s,out,v,i)
    local header=i and ("Trip "..i.." • "..(v.wing or v.label or "Questing")) or "This route"
    local a=v.times
    local card=put(out,header,(v.xp or 0).." XP • "..v.quests.." turn-ins • "..v.questXP.." quest XP • "..v.otherXP.." other",
        J.duration(v.seconds),v.incomplete and "Data gap" or rate(v.rate),nil,134376,v.incomplete and red or mint)
    card.extra="Travel "..J.duration(a.travel).." • Questing "..J.duration(a.quest).." • Waiting "..J.duration(a.wait)..
        "\nInside "..J.duration(a.dungeon).." • Idle or unclassified "..J.duration(a.unknown)..
        "\nDungeon pace • "..rate(v.dungeonRate).."\nStarting plan • "..(v.forecast or 0).." projected XP in "..mins(v.planned)..
        (v.interrupted and "\nInterrupted • Excluded from comparisons" or "")
    if i then
        card.action=function()
            if not s.menu then return end
            local choices={s.entry(v.discarded and "Include in history" or "Exclude from estimates",function()
                v.discarded=not v.discarded;R.command(c,"refresh");here(3)
            end,134400,v.discarded)}
            if v.wing and v.instance and v.times.dungeon>60 then
                choices[2]=s.entry(v.cleared and "Mark partial visit" or "Confirm full clear",function()
                    v.cleared=not v.cleared;R.command(c,"refresh");here(3)
                end,133739,v.cleared)
            end
            s.menu("Review trip • "..J.duration(v.seconds),choices)
        end
        if v.discarded then card.value="Excluded";card.accent=dim end
    else
        put(out,"Time split",J.duration(a.travel).." travel • "..J.duration(a.quest).." work • "..J.duration(a.wait).." wait"..
            ((a.unknown or 0)>0 and " • "..J.duration(a.unknown).." other" or ""),
            J.duration(a.dungeon).." inside",v.dungeonRate and rate(v.dungeonRate) or "Dungeon",go(115),133739,violet)
    end
end
local function pace(c,s,out)
    local session,estimate,left=A.pace(c)
    local bar=left and c.xpMax and c.xpMax>0 and (1-left/c.xpMax) or nil
    put(out,"Level "..(c.level or "?"),s.cap and "At cap • Review loot and reputation" or
        (left and left.." XP remaining" or "Waiting for coherent XP")..(c.rested and " • "..c.rested.." rested" or ""),
        "Whole session",s.cap and "Endgame" or rate(session),go(109),133743,gold,bar).extra=eta(estimate)
    if not s.cap then
        for _,n in ipairs({5,15,30}) do
            local r,e,_,seconds=A.recent(c,n)
            put(out,"Last "..n.." minutes",eta(e).." • "..(seconds and J.duration(seconds).." observed" or "Awaiting samples"),
                s.window==n and "Tracker pace" or "Use this window",rate(r),function() R.change(c,"window",n);here(3) end,134376,s.window==n and mint or blue,
                seconds and math.min(1,seconds/(n*60)))
        end
    end
    if s.run then report(c,s,out,s.run) end
    put(out,"Comparable trips",s.range or "Finish three comparable trips for a personal range.",s.samples.." samples",
        s.clear and "~"..s.clear.."m inside" or "History",nil,133739,violet).extra="Same zone, build, mode, wing and group size, within three levels. Click a history row to exclude it or confirm a clear."
    if ns.CoachCompanion then ns.CoachCompanion.rows(c,s,out,put,3) end
    for i,v in ipairs(A.history(c)) do report(c,s,out,v,i) end
    return out,"Select a pace for the tracker. Timers exclude route pauses. Hover over a trip for its time split."
end
local function options(c,s,out)
    local function flag(k,name,note,icon)
        put(out,name,note,"Preference",s[k] and "On" or "Off",toggle(c,k,s[k]),icon,s[k] and mint or dim)
    end
    local function cycle(k,name,note,values,suffix)
        local idx=1
        for i,x in ipairs(values) do if x==s[k] then idx=i%#values+1 end end
        put(out,name,note,"Click to cycle",s[k]..(suffix or ""),function() R.change(c,k,values[idx]);here(4) end,134376,gold)
    end
    if s.cap then
        put(out,"Keep questing","Check your log and nearby opportunities.","Level 60","Quest guide",go(38),134332,mint)
        put(out,"Prepare dungeons","Compare wings, pickups and likely drops.","Level 60","Dungeon board",go(108),133739,violet)
        put(out,"Attunements","Check the next step for each entrance.","Level 60","Access",go(6),134344,gold)
        put(out,"Gear upgrades","Compare rewards and equipment by slot.","Level 60","By slot",go(119,2),132637,blue)
    end
    put(out,s.continuous and "Keep leveling" or "Timed trip",s.continuous and
        "Keep looking ahead as you play. Pause or end when you want." or
        "Use one deadline. Choose Keep leveling to continue until you stop.",
        "Trip mode",s.continuous and "Use timer" or "Keep leveling",toggle(c,"continuous",s.continuous),
        s.continuous and 134269 or 134376,s.continuous and mint or gold)
    if s.progression then
        put(out,"Road to 60","Compares XP across zones. Manual distance and goal settings resume when this trip ends.",
            "Analyzed trip","Review",ns.QuestAnalysis.open,134269,mint)
    else
        if not s.cap then cycle("goal","Target","Compare rewards by deadline or finish this level first.",{"XP by deadline","Next level"}) end
        flag("near","Stay nearby","Limit manual routes to 1,800 yards. Analyze compares zones through level 60.",134269)
    end
    flag("elite","Allow group and elite objectives","Review group difficulty before starting.",132485)
    flag("hub","Finish at a hand-in","Reserve enough time to return to a known quest giver.",134332)
    flag("gather","Gather on the way","Show trained local patrols with room in your bags.",134566)
    if s.analyze then
        put(out,"Rewards included","Gear upgrades and coin help rank close decisions. Your manual preferences are saved.",
            "Analyzed trip","Review",ns.QuestAnalysis.open,132637,gold)
    else
        flag("gear","Prefer upgrades","Favor positive gear comparisons when XP is tied.",132637)
        flag("gold","Prefer gold rewards","Break ties using positive base quest rewards.",133784)
    end
    cycle("detour","Extra travel per errand","Estimate up to five extra minutes across suggested detours.",{1,2,3,5},"m")
    cycle("wait","Expected group wait","Reserve time before a planned dungeon visit.",{0,5,10,15,30},"m")
    put(out,"Dungeon board","Select a wing or shortlist several for your next trip.","Prepare","Choose",go(108),133739)
    put(out,"Floating tracker","Show guidance and measured XP pace while playing.","HUD",J.setting("questOverlay",false) and "On" or "Off",hud,134332)
    put(out,"Direction arrow","Size, contrast, motion and visibility.","HUD","Adjust",go(41,4),134269)
    put(out,"Training","Review your recorded professions and training gaps.","Town","Review",go(76),134566)
    local sync=ns.RaidSocial and ns.RaidSocial.questSync
    if sync and c==J.player() then
        local x=sync(c)
        put(out,"Match quests with group",x.note,"Receive reports",x.enabled and "On" or "Off",function()
            ns.Planner.message=sync(c,"toggle").note;here(4)
        end,132485,x.enabled and mint or dim).extra="Requires Party discovery. Reports expire after two minutes. Sending is a separate click."
        if x.enabled then
            put(out,"Share quest stages once","Send up to 25 logged IDs and stages to your current party or raid.",
                x.peers.." received","Send once",function() ns.Planner.message=sync(c,"send").note end,132485,gold)
        end
    end
    put(out,"Classic planner","Return to activity planning. Active guidance continues.","Level coach","Open",
        function() V.command(c,"classic") end,133743)
    put(out,"Clear leveling history","Keep all characters, saved paths and active trips.","Personal data","Review",function()
        if s.menu then s.menu("Clear this character's trip and travel samples?",{
            s.entry("Cancel",function() end,134400),s.entry("Clear leveling history",function()
                c.levelTravel=nil;c.levelRouteLog=nil;R.command(c,"refresh");here(3)
            end,134376)}) end
    end,134400,red)
    return out,"Preferences apply to this character. Group quest matching is optional."
end
function V.rows(c,m,s)
    local a=ns.Planner.analysis
    if a and a.c==c then return ns.QuestAnalysis.rows(a,m) end
    if s and s.refreshing then return V.checking({}) end
    if not s or not s.state then s=R.snapshot(c) end
    local out,note=({now,errands,pace,options})[m](c,s,{})
    if ns.CoachCompanion and (m==1 or m==4) then ns.CoachCompanion.rows(c,s,out,put,m) end
    return out,note
end

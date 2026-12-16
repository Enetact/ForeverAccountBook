-- The route owns confirmed destinations. Discovery may only explain or preview.
local _,ns=...
local R,E,A,J,G=ns.LevelRoute,ns.QuestEligibility,ns.Activity,ns.Journey,ns.Gear
local floor,min,ceil=math.floor,math.min,math.ceil
local function answer(kind,title,detail,label,reason)
    return {kind=kind,title=title,detail=detail,label=label,reason=reason or detail}
end
local function recent(c)
    local w=c.fabTurnins and c.fabTurnins[1]
    local age=w and w.at and J.clock()-w.at
    if age and age>=0 and age<=120 then return w.id end
end
local function expired(t,run)
    if t.expiredFor~=run or not t.expired then
        t.expiredFor=run
        t.expired=answer("expired","Time is up","Save this trip and find your next quest.","Plan next trip",
            "No time remains. Save the report, add time or choose Keep leveling.")
    end
    return t.expired
end
local function short(s)
    local least
    for _,v in ipairs(s.nodes) do
        if not v.forecast and not v.detour and (v.stage~="Pick up" or (s.slots or 0)>0) then
            local d=ns.RouteSolver.distance(s.origin,v.p,s.progression)
            if d then least=min(least or math.huge,(d<=25 and 0 or d/s.speed)+v.work) end
        end
    end
    if least and least>s.left then
        if s.continuous then
            return answer("blocked","Plan a longer leg","Try a longer window or check your log.","Options")
        end
        return answer("short","More time needed",
            ceil(s.left).." min left • next leg about "..ceil(least).." min","Add 15 min",
            "Travel and work must fit in the time left. Add time to this trip only.")
    end
end
-- Cache only the most recent answer. Identical scans replace log tables.
-- Include meaningful progress and offer changes, never a frame counter.
local function key(c,t,s,turned)
    local p=s.origin
    local parts={c.level or 0,s.map or 0,floor((p.x or 0)/2),floor((p.y or 0)/2),
        E.discoveryRevision(c),c.questRead or "",s.budget,s.slots or -1,
        s.style,turned or 0,c.zone or "",s.wing and s.wing.name or "",s.elite and 1 or 0,
        s.near and 1 or 0,s.analyze and 1 or 0,t.facts or 0,#(c.completed or {}),c.completedAt or 0,
        G.read(GetNumGroupMembers) or 0}
    for _,a in ipairs(c.active or {}) do
        parts[#parts+1]=a.id or 0
        parts[#parts+1]=a.done and 1 or 0
        for i,line in ipairs(a.objectives or {}) do
            local x=a.counts and a.counts[i]
            parts[#parts+1]=line
            if x then parts[#parts+1]=x.have or 0 end
        end
    end
    local extra={}
    for id in pairs(s.tracked) do extra[#extra+1]="t"..id end
    for id in pairs(s.exclusions) do extra[#extra+1]="x"..id end
    for id in pairs(t.skip) do extra[#extra+1]="s"..id end
    table.sort(extra)
    return table.concat(parts,"|")..":"..table.concat(extra,",")
end
-- Called only for a live trip, never for a what-if, alt or page render.
function R.decorate(c,t,s,yieldPoint)
    s.decorated=true
    if not s.run or not t.active then return end
    if not s.continuous and s.left<=0 then s.decision=expired(t,s.run);return end
    if s.inside then
        s.decision=answer("instance","Inside an instance","Check your run and return outdoors for directions.","Run companion")
        return
    end
    if not s.origin then
        s.decision=answer("check","Waiting for position","Check again when you are outdoors.","Retry")
        return
    end
    local turned=recent(c)
    if s.steps[1] then
        local h=turned and E.followups(c,s,turned)
        if h and h.id~=s.steps[1].id then s.before=h end
        return
    end
    if c.questRead=="unavailable" then
        s.decision=answer("check","Quest log unavailable","Open the log and retry when it is ready.","Retry")
        return
    end
    s.decision=short(s)
    if s.decision then
        -- Retain the deadline even when another giver is possible.
        local h=turned and E.followups(c,s,turned)
        if h then s.decision.reason=s.decision.reason.." • "..h.title.." • "..h.detail end
        return
    end
    local k=key(c,t,s,turned)
    local old=t.discovery
    if old and old.key==k and (not old.recheckAt or s.left>=old.recheckAt) and E.currentSuggestion(c,s,old.result) then
        s.decision=old.result
        return
    end
    local d=E.continuation(c,s,turned,yieldPoint)
    if d.kind=="giver" and d.leads and not s.continuous then
        local shortest
        for _,lead in ipairs(d.leads) do
            if lead.value and not lead.value.partial then
                shortest=min(shortest or math.huge,lead.value.minutes)
            end
        end
        if shortest and shortest>s.left then
            local revision,map=d.revision,d.map
            d=answer("short","More time needed",ceil(s.left).." min left • suggested loop about "..ceil(shortest).." min",
                "Add 15 min","Check other quests or extend this trip. Giver offers are unconfirmed.")
            d.revision,d.map=revision,map
        end
    end
    if d.kind=="zone" and s.cap then
        d.kind,d.title,d.label="cap","Level 60 projects","Choose goal"
        d.detail="Choose gear, attunements or a dungeon goal."
        d.reason=d.detail
    elseif d.kind=="zone" and s.progression and not s.horizon and yieldPoint then
        -- Escalate only after the indexed search fails. Keep the world scan
        -- off the synchronous fallback path on older clients.
        local horizon=ns.LevelHorizon.build(c,s,nil,yieldPoint)
        local hub=horizon and horizon.best
        if hub then d.detail="Compare "..hub.zone.." with the other quest hubs." end
    end
    s.decision=d
    local recheck
    for _,candidate in ipairs(d.leads or {}) do
        local v=candidate.value
        if v and v.minutes and v.minutes<=s.left then recheck=math.max(recheck or 0,v.minutes) end
    end
    s.discovery={key=k,result=d,recheckAt=recheck}
end
function R.acceptDecision(c,t,s,old)
    if s.discovery then t.discovery=s.discovery;t.discoveryRuns=(t.discoveryRuns or 0)+1 end
    if s.steps[1] then t.discovery=nil end
    local d=s.decision or s.before
    local summary=table.concat({s.steps[1] and s.steps[1].key or "",t.stage or "",t.progress or "",
        d and d.kind or "",d and d.id or 0,d and d.title or ""},"|")
    if summary~=t.summary then
        t.summary=summary;t.changedAt=J.clock()
        t.reason=d and (d.reason or d.detail) or (old and old~=t.lock and "Next confirmed task" or
            s.steps[1] and s.steps[1].why) or "Trip refreshed"
        local v=s.steps[1]
        local title=d and d.title or v and (v.stage.." • "..v.title) or "Trip refreshed"
        t.changes=t.changes or {}
        table.insert(t.changes,1,{at=t.changedAt,title=title,reason=t.reason})
        if #t.changes>3 then table.remove(t.changes) end
    end
end
function R.guidance(c)
    if not c or c~=J.player() then return end
    local trip=c.levelRouteClock
    if not trip or trip.ended then return end
    local t=R.tripState(c)
    if not trip.continuous and (trip.seconds or 0)>=(trip.limitSeconds or R.options(c).budget*60) then
        return expired(t,trip)
    end
    if t.active and t.plan and not t.plan.refreshing then return t.plan.decision end
end
function R.hint(c)
    if not c or c~=J.player() or R.guidance(c) then return end
    local plan=R.current(c)
    return plan and plan.before or nil
end
function R.act(c,d)
    if not d or c~=J.player() or G.read(InCombatLockdown) or (d~=R.guidance(c) and d~=R.hint(c)) then return false end
    local run=A.route(c)
    if not run or run~=c.levelRouteClock or (d~=R.guidance(c) and d~=R.hint(c)) then return false end
    if d.kind=="expired" then
        R.command(c,"end")
        ns.QuestAnalysis.open()
    elseif d.kind=="short" then
        R.command(c,"extend")
    elseif d.kind=="instance" then
        if not G.read(IsInInstance) then return false end
        ns.Navigate(115,1)
    elseif d.kind=="check" or d.kind=="search" then
        local t=R.tripState(c)
        t.discovery=nil
        if ns.RetryQuestScan then ns.RetryQuestScan() else R.invalidate("scan") end
    elseif d.kind=="cap" then ns.LevelingViews.command(c,"options")
    else
        local plan=R.current(c)
        if not plan or plan.refreshing or d.revision and not E.currentSuggestion(c,plan,d) then
            R.invalidate("scan");return false
        end
        if d.kind=="giver" and d.p then ns.QuestMap.showQuest(c,d.id)
        elseif d.kind=="blocked" and d.id then ns.QuestLens.open(c,d.id)
        elseif d.kind=="blocked" then ns.LevelingViews.command(c,"options")
        elseif d.id then ns.Guide.open(c,d.id)
        elseif d.kind=="zone" then
            local a=ns.QuestAnalysis.evaluate(c)
            if a then ns.ShowQuestAnalysis(a,a.horizon and 5 or 2) end
        else ns.Navigate(52,1) end
    end
    return true
end

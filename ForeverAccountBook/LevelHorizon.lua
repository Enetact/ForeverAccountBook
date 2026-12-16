-- Explicit analysis only. This is a comparison of outdoor quest clusters,
-- never a source of live waypoints, accepted quests or predicted level-ups.
local _,ns=...
local H={};ns.LevelHorizon=H
local E,Q,N,S=ns.QuestEligibility,ns.Guide,ns.Nav,ns.RouteSolver
local max,min,floor=math.max,math.min,math.floor
-- Only the immutable atlas positions are reusable. Never cache a character's
-- log, rewards, live flags, travel speed or projected eligibility here.
local atlasPoints=setmetatable({},{__mode="k"})
local function point(p)
    if not p or p.legacy or not p.map or p.x==0 and p.y==0 then return end
    local cached=atlasPoints[p]
    if not cached or cached.map~=p.map or cached.x~=p.x or cached.y~=p.y then
        cached=N.copy(p)
        atlasPoints[p]=cached
    end
    return cached
end
local function distance(a,b)
    if not a or not b then return end
    if a.map==b.map then return S.distance(a,b) end
    -- A straight-line projection only works in a common world space.
    local x,y,measured=N.vector(a,b)
    if measured and x and y then return math.sqrt(x*x+y*y) end
end
local function eligible(plan,band,q,live)
    local id=q.id
    if not live and band.first and not (plan.slots and plan.slots>0) then return end
    if not live and (q.startItem or not q.starter or (q.startKind~="npcs" and q.startKind~="objects")) then return end
    if q.min>band.lo or (q.max and q.max>0 and q.max<band.lo) then return end
    -- Cheap negative filter before invoking the full recursive gate. It
    -- never grants a quest, and preserves optional chains and turn-in records.
    if not live and q.prev and not q.parentMode and
        not band.ctx.done[q.prev] and not band.history[q.prev] then return end
    local e=E.resolve(band.ctx,id)
    -- Never count a later quest merely because its predecessor is a lead.
    if e.id~=id then return end
    if live then return e.status=="objective" or e.status=="turnin" end
    if e.status~="lead" and e.status~="offer" then return end
    local log=C_QuestLog or {}
    if log.IsOnQuest and ns.Gear.read(log.IsOnQuest,id)~=false then return end
    if log.IsQuestFlaggedCompleted and ns.Gear.read(log.IsQuestFlaggedCompleted,id)~=false then return end
    return true
end
local function evaluate(plan,band,q,live,lead)
    if not q.finish or q.finish.legacy or not live and
        (not q.start or q.start.legacy or q.start.map~=q.finish.map) then return end
    local xp=E.projectXP(band.lo,q,live)
    if xp<=0 or not eligible(plan,band,q,live) then return end
    local finish=point(q.finish)
    local start=not live and point(q.start)
    if not finish or not live and not start then return end
    local from,travel,partial=start,0,false
    local function visit(p)
        if from then
            local yards=distance(from,p)
            if yards then travel=travel+yards/plan.speed else partial=true end
        end
        from=p
    end
    if not (live and live.done) then
        for i,o in ipairs(q.objectives or {}) do
            local progress=live and live.objectives and live.objectives[o.line or i]
            if not progress or progress:sub(1,3)~="[+]" then
                local p=point(o)
                if p and p.map~=finish.map then return end
                if p then start=start or p;visit(p) else partial=true end
            end
        end
    else start=finish end
    if not start then return end
    visit(finish)
    -- Future ranges have their own projected level, never the live player's
    -- current solo kill XP samples or hypothetical quest completions.
    local effort=ns.QuestEffort.estimate(band.ctx.c,q,live,plan.rate)
    local work=live and live.done and 0 or effort.minutes or max(12,(effort.kills or 0)*.5)
    local reward=plan.ctx.best[q.id]
    local gain=reward and reward.verdict=="Upgrade" and max(0,reward.gain or 0) or 0
    local v={id=q.id,title=q.name,p=start,finish=finish,zone=q.finish.zone or N.zone(finish.map),
        xp=xp,bonus=E.rewardBonus(xp,gain,max(0,q.money or 0)),gain=gain,effort=effort,
        minutes=work+1+travel,partial=partial,held=live~=nil,
        tier=live and (live.done and 3 or 2) or lead and 1 or 0}
    v.score=(v.xp+v.bonus+(effort.killXP or 0))/v.minutes
    return v
end
local function before(a,b)
    if a.tier~=b.tier then return a.tier>b.tier end
    if a.partial~=b.partial then return not a.partial end
    if a.score~=b.score then return a.score>b.score end
    return a.id<b.id
end
local function cluster(band,items,speed)
    table.sort(items,before)
    local a=items[1]
    local r={lo=band.lo,hi=band.hi,zone=a.zone,map=a.p.map,p=a.p,id=a.id,title=a.title,
        count=#items,xp=0,killXP=0,bonus=0,held=0,gains=0,minutes=0,ids={},uncertain=0,handinsOnly=true}
    local kills={}
    for i,v in ipairs(items) do
        r.ids[i]=v.id
        if v.tier~=3 then r.handinsOnly=false end
        r.xp=r.xp+v.xp
        r.bonus=r.bonus+v.bonus
        r.minutes=r.minutes+v.minutes
        if r.finish then
            local yards=distance(r.finish,v.p)
            if yards then r.minutes=r.minutes+yards/speed else v.partial=true end
        end
        r.finish=v.finish
        if v.partial then r.uncertain=r.uncertain+1 end
        if v.held then r.held=r.held+1 end
        if v.gain>0 then r.gains=r.gains+1 end
        for mob,g in pairs(v.effort.groups or {}) do
            -- Two quests can make progress on the same kill.
            kills[mob]=max(kills[mob] or 0,g.xp or 0)
        end
    end
    for _,xp in pairs(kills) do r.killXP=r.killXP+xp end
    return r
end
local function edge(p,r,speed)
    local d=distance(p,r.p)
    local travel=d and d/speed
    -- Favor clusters with several opportunities. Incomplete map evidence
    -- lowers confidence instead of inventing transfer times or free travel.
    local weight=r.count/(r.count+2)*(1-.4*r.uncertain/r.count)*(travel and 1 or .65)
    -- Never extrapolate a single unpriced hand-in into an hourly rate.
    -- For missing transfers, compare at most one cluster per planning window.
    local span=travel and r.minutes+travel or max(r.minutes,r.window or 60)
    local rate=(r.xp+r.killXP+r.bonus)/span
    return rate*weight*(r.hi-r.lo)+(r.future or 0),travel
end
local function describe(r,from,speed)
    r.score,r.travel=edge(from,r,speed)
    r.partial=r.uncertain>0 or not r.travel
    r.minutes=r.minutes+(r.travel or 0)
    r.why=r.count..(r.count==1 and " quest • " or " quests • ")..r.xp.." est. XP • "..r.held.." in log"
    if r.handinsOnly then r.why=r.why.." • Turn-ins only" end
    r.detail=(r.held>0 and "In log • " or "Preview • ")..r.title
        ..(r.partial and " • Travel incomplete" or string.format(" • ~%.0fm incl. travel",r.minutes))
    r.p,r.finish=N.copy(r.p),N.copy(r.finish)
    return r
end
local function better(a,b)
    -- A completed errand belongs in the live route or its alternatives.
    -- Prefer a hub with work left when laying out the next several levels.
    if a.handinsOnly~=b.handinsOnly then return b.handinsOnly end
    return a.score>b.score or (a.score==b.score and a.map<b.map)
end
function H.build(c,plan,leads,yieldPoint)
    local out={bands={},alternatives={},xp=0,count=0}
    if not c or not c.level or c.level<1 or c.level>=60 then out.reason="No leveling range";return out end
    local ctx=plan.ctx
    if c~=ns.Journey.player() or ctx.c~=c or not c.completed or not c.active or
        ctx.finished~=c.completed or ctx.liveList~=c.active or ctx.level~=c.level then
        out.reason="Refresh your quest log";return out
    end
    local ranges,known,seen,history={},{},{},{}
    for _,row in ipairs(c.fabTurnins or {}) do if row.id then history[row.id]=true end end
    for _,r in ipairs(leads or {}) do known[r.id]=true end
    for lo=c.level,59,4 do
        -- Project only the level. The real character, guide cache, completion
        -- history, route preferences and directions are never edited.
        local projected=lo==c.level and ctx or setmetatable({
            c=setmetatable({level=lo},{__index=c}),level=lo},{__index=ctx})
        ranges[#ranges+1]={lo=lo,hi=min(60,lo+4),first=lo==c.level,ctx=projected,
            history=history,zones={},options={}}
    end
    local function add(q)
        local id=q.id
        if seen[id] or ctx.done[id] or history[id] or
            not q.observed or q.repeatable or q.event or q.kind~="normal" or not q.min or q.min<1 or
            q.min>=60 or not q.level or q.level<1 or q.level>60 then return end
        seen[id]=true
        local live=ctx.live[id]
        -- Assign each quest to one range. A minimum above its opening level
        -- defers it to the next range; a level-60 quest still needs a legal minimum.
        local k=live and 1 or max(1,math.ceil((q.min-c.level)/4)+1,
            min(#ranges,floor((q.level-c.level)/4)+1))
        local b=ranges[k]
        if not b or not live and q.level<b.lo-6 or plan.state.skip[id]
            or plan.exclusions["q"..id] or not Q.allowed(c,q) then return end
        local v=evaluate(plan,b,q,live,known[id])
        if v then
            local items=b.zones[v.p.map] or {}
            items[#items+1]=v;b.zones[v.p.map]=items
        end
    end
    for i,id in ipairs(ns.QuestIDs) do
        if yieldPoint and i%16==0 then yieldPoint() end
        add(ns.QuestIndex[id])
    end
    -- Backwards dynamic programming. Each candidate remembers the best
    -- continuation after paying to move from its last hand-in to the next hub.
    local nextOptions
    for i=#ranges,1,-1 do
        local b=ranges[i]
        for _,items in pairs(b.zones) do
            if yieldPoint then yieldPoint() end
            local r=cluster(b,items,plan.speed)
            r.window=plan.budget
            for _,nextZone in ipairs(nextOptions or {}) do
                local score=edge(r.finish,nextZone,plan.speed)
                if not r.future or score>r.future or score==r.future and nextZone.map<r.follow.map then
                    r.future=score;r.follow=nextZone
                end
            end
            b.options[#b.options+1]=r
        end
        if #b.options>0 then nextOptions=b.options end
    end
    local from,selected=plan.origin
    for _,b in ipairs(ranges) do
        if #b.options==0 then
            out.bands[#out.bands+1]={lo=b.lo,hi=b.hi,count=0,xp=0,ids={},zone="Recheck at level "..b.lo,
                why="No matching outdoor cluster",detail="Reanalyze after new quests or hand-ins"}
        else
            if not selected then
                for _,v in ipairs(b.options) do
                    if yieldPoint then yieldPoint() end
                    describe(v,from,plan.speed)
                end
                table.sort(b.options,better)
                selected=b.options[1]
                if b.first then
                    out.best=selected
                    for i,v in ipairs(b.options) do
                        if from and from.map==v.map or not from and c.zone==v.zone then out.current=v end
                        if i>1 then out.alternatives[#out.alternatives+1]=v end
                    end
                end
            else describe(selected,from,plan.speed) end
            out.bands[#out.bands+1]=selected
            out.xp=out.xp+selected.xp;out.count=out.count+selected.count
            from,selected=selected.finish,selected.follow
        end
    end
    if not out.best then out.reason="No matching outdoor cluster at this level" end
    return out
end

-- A route is a short-lived view of the current character. Never persist
-- computed directions. A reload restores the timer paused, with a fresh plan.
local _,ns=...
local R={};ns.LevelRoute=R
local S,E,A,Q,N,J,B,G=ns.RouteSolver,ns.QuestEligibility,ns.Activity,ns.Guide,ns.Nav,ns.Journey,ns.Expeditions.prep,ns.Gear
local min,max,floor=math.min,math.max,math.floor
local state=setmetatable({},{__mode="k"})
local pulse=CreateFrame("Frame")
local pulseElapsed=0
local function stopPulse()
    pulse:SetScript("OnUpdate",nil)
    pulseElapsed=0
end
local function memory(c)
    if not state[c] then state[c]={skip={},undo={},revision=0} end
    return state[c]
end
local function one(x,t,default)
    for _,v in ipairs(t) do if x==v then return v end end
    return default
end
function R.options(c)
    local cap=(c.level or 0)>=60
    local p=type(c.levelPrefs)=="table" and c.levelPrefs or {}
    local run=c.levelRouteClock
    local continuous=p.continuous==true
    if run and run.continuous~=nil then continuous=run.continuous==true end
    local budget=continuous and one(p.lookAhead,{30,45,60},45) or one(c.coachMinutes,{15,30,45,60,90,120},60)
    local s={budget=budget,continuous=continuous,cap=cap,
        goal=cap and "Endgame" or one(p.goal,{"XP by deadline","Next level"},"XP by deadline"),
        style=one(p.style,{"Quests","Prepare","Run now"},"Quests"),near=p.near~=false,elite=p.elite==true,
        hub=p.hub==true,gather=p.gather==true,gear=p.gear==true,gold=p.gold==true,
        window=one(p.window,{5,15,30},15),detour=one(p.detour,{1,2,3,5},2),wait=one(p.wait,{0,5,10,15,30},5)}
    return s
end
local function reliable(p)
    -- The outdoor compass stores a map and coordinates, never a floor.
    return p and not p.floor and not p.legacy and not (p.x==0 and p.y==0) and N.copy(p)
end
local function samePoint(a,b)
    return a and b and a.map==b.map and a.floor==b.floor and a.x==b.x and a.y==b.y
end
local function sameStep(a,b)
    return a and b and a.key==b.key and a.stage==b.stage and samePoint(a.p,b.p)
end
local function outdoor()
    return not G.read(InCombatLockdown) and not G.read(IsInInstance) and not G.read(UnitOnTaxi,"player")
end
local function build()
    local _,b=G.read(GetBuildInfo)
    return tostring(b or "local")
end
local function groupSize()
    return max(1,tonumber((G.read(GetNumGroupMembers))) or 1)
end
local function movement()
    return G.read(IsMounted) and "ride" or "foot"
end
local function speed(c,map)
    local sum,n,mode,patch=0,0,movement(),build()
    for _,v in ipairs(c.levelTravel or {}) do
        if v.map==map and v.mode==mode and v.patch==patch then sum=sum+v.rate;n=n+1 end
    end
    return n>=3 and sum/n or 300,n
end
local function comparable(c,s)
    s.clearXP={}
    local patch,n,visits,rates,wait=build(),groupSize(),{},{},0
    for _,v in ipairs(A.history(c)) do
        if v.ended and not v.incomplete and not v.interrupted and not v.discarded and v.patch==patch and
            v.mode==s.style and v.wing==(s.wing and s.wing.name) and v.origin==s.map and
            v.size==n and math.abs((v.level or 0)-(c.level or 0))<=3 and v.seconds>=60 then
            if v.rate then rates[#rates+1]=v.rate end
            if s.wing and v.times.dungeon>60 and v.cleared and v.instance and B.applicable(s.wing,v.instance) then
                visits[#visits+1]=v.times.dungeon/60
                if type(v.dungeonXP)=="number" and v.dungeonXP>=0 and v.dungeonXP<math.huge then
                    s.clearXP[#s.clearXP+1]=v.dungeonXP
                end
                wait=wait+v.times.wait/60
            end
        end
    end
    table.sort(visits);table.sort(rates)
    if #visits>=3 then s.clear=math.ceil(visits[math.ceil(#visits/2)]);s.pastWait=math.ceil(wait/#visits) end
    if #rates>=3 then s.range=rates[1].." – "..rates[#rates].." XP/h" end
    s.samples=#rates
end
R.comparable=comparable
local function prepare(c,s)
    s.wings={};s.links={}
    if s.style=="Quests" then return end
    local selected=s.onlyWing or B.lookup(c.dungeonChoice or "")
    for _,d in ipairs(ns.LootData) do
        if not d.raid and (d==selected or not s.onlyWing and c.dungeonShortlist and c.dungeonShortlist[d.name]) then
            s.wings[#s.wings+1]=d
            if d==selected or not s.wing then s.wing=d end
            for _,a in ipairs(d.quests or {}) do
                local t=s.links[a.id] or {}
                t[#t+1]=d.name;s.links[a.id]=t
            end
        end
    end
end
local function visitBlock(c,d)
    if not d then return "Choose a wing on the dungeon board" end
    if B.hostile(c,d) then return "Check opposing city access" end
    if not c.level or not d.min or c.level<d.min then return "Check the recommended level" end
    if not G.read(IsInGroup) or G.read(IsInRaid) then return "Waiting for a party" end
    for _,v in ipairs(c.lockouts or {}) do
        if v.reset and v.reset>J.clock() and B.applicable(d,v.name) then return "Check active lockout" end
    end
    for _,v in ipairs(c.access or {}) do
        if B.applicable(d,v.name) and v.status~="No attune" and v.status~="Attuned" and v.status~="Carried" then
            return (v.kind or "Access").." • "..(v.status or "Check key")
        end
    end
end
R.visitBlock=visitBlock
local function addVisit(c,s,work)
    if s.style~="Run now" then return end
    local d=s.wing
    local t=memory(c)
    s.block=visitBlock(c,d)
    if s.inside then s.block="In instance • Run companion"
    elseif d and t.visited==d.name then s.block="Visit finished • Check hand-ins"
    elseif t.skip.visit then s.block="Skipped this visit" end
    if s.block then return end
    local p=reliable({map=B.entrances[d.zone],x=d.x,y=d.y,label=d.name})
    if not S.distance(s.origin,p,s.progression) then s.block="Review travel to "..d.zone;return end
    local reserve=(s.clear or 45)+s.wait+3
    if reserve+S.distance(s.origin,p,s.progression)/s.speed>s.left then s.block="Visit exceeds budget";return end
    local pending={}
    for _,a in ipairs(d.quests or {}) do if work[a.id] then pending[#pending+1]=a.id end end
    -- A linked quest does not prove it will be completed by this clear.
    s.visit={key="visit",title=d.name,id=nil,p=p,stage="Entrance",work=reserve,visit=true,
        pending=pending,progress=#pending.." held",why=s.wait.."m wait • "..(s.clear or 45).."m inside • 3m exit",
        value=30,priority=500}
    s.nodes[#s.nodes+1]=s.visit
end
local function goals(c,s)
    local list,seen={},{}
    local function offer(id,tracked)
        if type(id)~="number" or id<1 then return end
        if tracked then s.tracked[id]=true end
        if not seen[id] then list[#list+1]=id;seen[id]=true end
    end
    for _,id in ipairs(E.offers and E.offers(c) or {}) do offer(id) end
    for _,a in ipairs(c.active or {}) do offer(a.id) end
    for _,a in ipairs({c.routeQuests or {},c.questStars or {},c.pathPins or {}}) do
        for _,id in ipairs(a) do offer(id,true) end
    end
    offer(c.guideWatch,true)
    for _,g in ipairs(c.goals or {}) do
        if g.kind=="quest" then offer(g.id,true)
        elseif g.kind=="item" and ns.CatalogByID then
            local item=ns.CatalogByID(g.id)
            local held=G.inventory(c).quantities[g.id]
            if item and (not held or held.bags+held.bank+held.gear<(g.qty or 1)) then offer(item.questID,true) end
        end
    end
    for id in pairs(s.links) do offer(id) end
    -- Review a small local set. Read only indexed fields on unrelated records.
    local lvl=c.level or 0
    if s.origin and c.zone then
        local n=0
        local cache=s.state
        if cache.zone~=c.zone or not cache.locals then
            cache.zone=c.zone;cache.locals={}
            for _,id in ipairs(ns.QuestIDs) do
                if ns.QuestIndex[id].zone==c.zone then cache.locals[#cache.locals+1]=id end
            end
        end
        for _,id in ipairs(cache.locals) do
            local q=ns.QuestIndex[id]
            if q.zone==c.zone and q.observed and q.level>=lvl-6 and q.level<=lvl+4 and Q.allowed(c,q)
                and not s.ctx.done[id] and not seen[id] then
                offer(id);n=n+1
                if n>=32 then break end
            end
        end
    end
    table.sort(list)
    return list
end
local function review(s,e,why,p)
    local q=e.q
    local id=e.goal
    local item={id=e.id,goal=id,q=q,title=Q.quest(s.ctx,id).name,why=why or e.reason,status=e.status,
        stage=e.step,links=s.links[id],p=p or e.status=="lead" and reliable(q.start) or nil}
    if e.id~=id then item.why=q.name.." • "..item.why end
    if s.links[id] or s.tracked[id] or not s.links[e.id] then s.review[#s.review+1]=item end
    return item
end
-- A later hand-in is forecast only if every unfinished line can be priced.
-- Different locations and missing lines remain conditional until observed.
local function oneCamp(v,live)
    local q=v.q
    local todo={}
    for i,text in ipairs(live.objectives or {}) do
        if text:sub(1,3)~="[+]" then todo[i]=true end
    end
    for i,o in ipairs(q.objectives or {}) do
        local line=o.line or i
        if todo[line] and (S.distance(v.p,reliable(o)) or 1e9)<=25 then todo[line]=nil end
    end
    if #(live.objectives or {})==1 and v.source=="Live waypoint" then return true end
    return #(live.objectives or {})>0 and not next(todo)
end
local function addQuest(s,e,batch,by,work)
    local c,ctx,t=s.ctx.c,s.ctx,s.state
    local id,q,goal=e.id,e.q,e.goal
    if e.status=="done" then return end
    if c.questRead=="unavailable" then review(s,e,"Waiting for the quest log");return end
    if not e.eligible then
        if e.reason~="Other character" then review(s,e) end
        return
    end
    if t.skip[id] or t.skip[goal] or s.exclusions["q"..id] or s.exclusions["q"..goal] then
        review(s,e,"Skipped this session");return
    end
    local active=ctx.live[id]
    local objective=e.status=="objective"
    local pickup=e.status=="offer"
    local turn=e.status=="turnin"
    if objective then work[id]=true end
    if objective and active and active.partial then
        review(s,e,"Check the quest log • Objective data incomplete");return
    end
    local old=by[id]
    if old then
        old.goals[#old.goals+1]=goal
        if goal~=id then old.goal=goal;old.why="Opens a path to "..Q.quest(ctx,goal).name end
        if s.links[goal] then old.links=s.links[goal] end
        return
    end
    local point,source,actual=Q.destination(ctx,q,batch)
    -- Offers are known at the current interaction only. A distant reference
    -- giver is never substituted for the NPC currently being spoken to.
    local p=pickup and s.origin or reliable(point)
    if pickup then source="Open dialog" end
    if objective and (q.kind=="raid" or q.kind=="dungeon" and (not p or source~="Live waypoint")) then
        review(s,e,"Check run objectives • "..(s.block or "Run companion"));return
    end
    if pickup and q.kind=="raid" then review(s,e,"Check raid requirements");return end
    if (objective or pickup) and (q.kind=="elite" or q.kind=="group" or q.kind=="pvp") and not s.elite then
        review(s,e,"Group objectives off");return
    end
    if actual and actual.id~=id or not p then review(s,e,"Open log • No verified point");return end
    local meters=S.distance(s.origin,p,s.progression)
    if not meters then
        if pickup or not s.origin or p.map~=s.origin.map or s.hub then
            review(s,e,s.inside and "In instance • Review log" or "Review travel • "..N.zone(p.map),p);return
        end
    elseif s.near and meters>1800 then review(s,e,"Beyond 1,800 yd • Stay nearby",p);return end
    local ratio,label=S.progress(active)
    local reward=ctx.best[id]
    local gain=s.gear and reward and reward.verdict=="Upgrade" and reward.gain or 0
    local v={key="q"..id,id=id,q=q,goal=goal,goals={goal},links=s.links[goal],stage=turn and "Turn in" or pickup and "Pick up" or "Objective",
        p=p,progress=turn and "Ready" or pickup and "Offered here" or label,ratio=turn and 1 or ratio,source=source,
        distance=meters,xp=not s.cap and max(0,q.xp or 0) or 0,title=active and active.title or q.name,hub=turn,
        value=(turn and 15 or pickup and 4 or 6)+floor(5*ratio)+(s.tracked[goal] and 6 or 0)+(s.links[goal] and 4 or 0)
            +min(10,gain or 0)+(s.gold and min(5,max(0,q.money or 0)/1000) or 0),
        why=goal~=id and "Opens a path to "..Q.quest(ctx,goal).name or e.reason,
        work=turn and 1 or pickup and .5 or max(1,math.ceil(12*(1-ratio))),gain=gain}
    if pickup then v.priority=100;v.detour=s.links[goal]~=nil end
    local single=objective and oneCamp(v,active)
    if s.analyze then
        v.xp,v.liveReward=E.projectXP(c.level,q,active)
        local effort=not turn and ns.QuestEffort.estimate(c,q,active,s.rate)
        if effort then
            v.effort=effort
            -- Retain the progress heuristic when no timing samples exist.
            -- For a known workload, budget at least 30 seconds per kill.
            if objective then
                local camp=single and effort or ns.QuestEffort.estimate(c,q,active,nil,v.p)
                v.camp=camp
                v.countKills=not s.cap and (single or camp.kills~=nil)
                v.work=max(1,camp.minutes or max(v.work,(camp.kills or 0)*.5))
            end
        end
        v.reward=gain>0 and reward.name or nil
        v.money=max(0,q.money or 0)
        v.bonus=E.rewardBonus(v.xp,gain or 0,v.money)
        if pickup then
            -- With one free slot, prefer a worthwhile offer. A pickup never
            -- earns XP until it is accepted, completed and handed in.
            local work=effort.minutes or max(12,(effort.kills or 0)*.5)
            v.value=v.value+(v.xp+v.bonus+(effort.killXP or 0))/(work+1)
        end
    end
    if t.pin==id and sameStep(t.pinStep,v) then v.priority=-3
    elseif pickup and not s.progression then v.priority=-2
    elseif s.order[v.key] then v.priority=s.order[v.key]
    elseif pickup then v.priority=nil
    elseif t.lock==id and t.stage==v.stage and samePoint(t.lockPoint,p) then v.priority=-1 end
    by[id]=v
    if not meters then
        review(s,e,"Map scale unknown • Check travel",p)
        return
    end
    s.nodes[#s.nodes+1]=v
    if single then
        local finish=reliable(q.finish)
        -- A projected return must be legal under the same distance filter
        -- as the real turn-in once the objective is complete.
        if S.distance(p,finish,s.progression) and
            (not s.near or (S.distance(s.origin,finish) or math.huge)<=1800) then
            v.finish=finish
            s.nodes[#s.nodes+1]={key="return"..id,id=id,stage="Turn in",p=finish,work=1,value=8,
                xp=v.xp,bonus=v.bonus,hub=true,forecast=true,needs=v.key}
        end
    end
end
local function errands(s,c)
    local available=min(s.left-s.cost,5-(s.run and s.run.detours or 0))
    local leads={}
    for _,r in ipairs(s.review) do
        if r.status=="lead" and r.p and (r.links or s.tracked[r.goal]) then leads[#leads+1]=r end
    end
    if s.gather and s.map and (J.free(c) or 0)>0 then
        for _,p in ipairs(ns.GatherRoutes.nearby(c,s.map)) do
            leads[#leads+1]={p=p,gather=p.routeID,title=p.label,stage="Patrol",why="Skill in range • Check nodes"}
        end
    end
    local origin=s.origin
    for i=1,max(1,#s.steps) do
        local step=s.steps[i]
        local dest=step and step.p or origin
        local direct=S.distance(origin,dest)
        if direct then
            for _,r in ipairs(leads) do
                local a,b=S.distance(origin,r.p),S.distance(r.p,dest)
                if a and b then
                    local extra=max(0,a+b-direct)/s.speed+(r.gather and 1 or .5)
                    if extra<=s.detour and (not r.extra or r.extra>extra) and
                        (r.gather or s.slots and s.slots>0) then r.extra=extra;r.before=i end
                end
            end
        end
        origin=dest
    end
    table.sort(leads,function(a,b)
        if a.extra~=b.extra then return (a.extra or 1e6)<(b.extra or 1e6) end
        return a.title<b.title
    end)
    local slots=s.slots or 0
    local seen={}
    for _,r in ipairs(leads) do
        local key=r.gather or r.id
        if r.extra and available>=r.extra and not seen[key] and (r.gather or slots>0) then
            if not r.gather then slots=slots-1 end
            seen[key]=true
            available=available-r.extra
            r.detour=true
            s.errands[#s.errands+1]=r
            local stop=s.steps[r.before]
            if stop and not stop.nearby then stop.nearby="Check • "..r.title end
        end
    end
end
local function tier(r)
    return r.detour and 0 or r.status=="offer" and 1 or r.status=="turnin" and 2 or r.status=="objective" and 3
        or r.links and 4 or r.status=="lead" and 5 or 6
end
function R.snapshot(c,yieldPoint,unlock,choice)
    local t=memory(c)
    local s=R.options(c)
    s.state=t;s.run=A.route(c)
    if not choice and s.run and s.run.analyzed then
        choice={style=s.run.mode,wing=s.run.wing and B.lookup(s.run.wing),analyze=true,rate=t.rate,
            hubPoint=t.hubLevel==c.level and t.hubPoint}
    end
    if not choice and s.continuous and not s.cap and s.style=="Quests" and
        not (c.levelPrefs and c.levelPrefs.near==true) then
        choice={style=s.style,analyze=true}
    end
    if choice then
        s.style=choice.style;s.onlyWing=choice.wing;s.analyze=choice.analyze;s.rate=choice.rate
        if s.analyze then s.gear=true;s.gold=true end
        if s.analyze and not s.cap then
            s.progression=true;s.near=false;s.goal="Road to 60"
        end
    end
    if s.run and not s.continuous and s.run.limitSeconds then s.budget=s.run.limitSeconds/60 end
    local deadline=s.run and s.run.limitSeconds or s.budget*60
    s.left=s.continuous and s.budget or max(0,deadline-(s.run and s.run.seconds or 0))/60
    s.player=c==J.player()
    s.inside=s.player and G.read(IsInInstance)
    s.origin=s.player and outdoor() and N.here() or nil
    s.map=s.origin and s.origin.map
    s.speed,s.calibration=speed(c,s.map)
    s.slots,s.capacity=E.capacity(c)
    s.ctx=ns.Circuits.context(c,s.gear and c.gear~=nil)
    s.review={};s.nodes={};s.tracked={};s.errands={};s.order={}
    local excluded,order=ns.SessionPlan.preferences(c)
    s.exclusions=excluded
    if s.progression then
        -- Revisit the region on a new level or map. No atlas scan per pulse.
        local update=s.continuous and yieldPoint and s.run and s.run.analyzed and
            (t.hubLevel~=c.level or t.hubMap~=s.map)
        s.hubPoint=choice.hubPoint
        if (choice.horizon or update) and not s.inside and s.origin then
            s.horizon=ns.LevelHorizon.build(c,s,nil,yieldPoint)
            s.hubPoint=nil
            local best=s.horizon.best
            if best and not best.partial then s.hubPoint=best.p end
        end
    end
    for k,id in ipairs(order) do s.order[id]=k end
    prepare(c,s)
    comparable(c,s)
    local by,batch,work={},{},{}
    for _,id in ipairs(goals(c,s)) do
        addQuest(s,E.resolve(s.ctx,id),batch,by,work)
        if yieldPoint then yieldPoint() end
    end
    if unlock then
        for _,v in ipairs(s.nodes) do if v.priority==-1 then v.priority=nil end end
    end
    addVisit(c,s,work)
    local _,_,remaining=A.pace(c)
    local settings={origin=s.origin,slots=s.slots,budget=s.left,speed=s.speed,hub=s.hub,detour=s.detour,
        allowance=max(0,5-(s.run and s.run.detours or 0)),progression=s.progression,
        checkpoint=s.progression and remaining or nil,nextHub=s.hubPoint,
        target=(s.goal=="Next level" or s.progression and c.level==59) and remaining or nil,yieldPoint=yieldPoint}
    local result=S.solve(s.nodes,settings)
    for k,x in pairs(result) do s[k]=x end
    local chosen={}
    s.later=0
    for _,v in ipairs(s.steps) do
        chosen[v.key]=true
        if v.p.map~=s.map or v.awardAt and v.finish and v.p.map~=v.finish.map then s.overland=true end
        v.shared=0
        for _,z in ipairs(s.steps) do if (S.distance(v.p,z.p) or 1e9)<=25 then v.shared=v.shared+1 end end
        if v.shared>1 then v.why=v.shared.." at this stop • "..v.why end
        if not v.awardAt and v.xp then s.later=s.later+v.xp end
    end
    for _,v in ipairs(s.nodes) do
        if not v.forecast and not chosen[v.key] and v.id then
            review(s,E.resolve(s.ctx,v.id),s.hub and "No hand-in finish within budget" or "Outside this trip",v.p)
        end
    end
    errands(s,c)
    table.sort(s.review,function(a,b)
        if tier(a)~=tier(b) then return tier(a)<tier(b) end
        if (a.links~=nil)~=(b.links~=nil) then return a.links~=nil end
        if (s.tracked[a.goal] or false)~=(s.tracked[b.goal] or false) then return s.tracked[a.goal] or false end
        return a.goal<b.goal
    end)
    local rows,seen={},{}
    for _,r in ipairs(s.review) do
        local prior=seen[r.id]
        if not prior or s.links[r.goal] or s.tracked[r.goal] then
            r.goals={r.goal};rows[#rows+1]=r;seen[r.id]=r
        else prior.goals[#prior.goals+1]=r.goal end
    end
    s.review=rows
    t.revision=t.revision+1
    s.revision=t.revision;s.stamp=J.clock()
    return s
end
function R.tripState(c)
    return memory(c)
end
function R.current(c)
    local t=c and state[c]
    return t and t.active and t.plan or nil
end
function R.owns(c)
    return c and state[c] and state[c].owned and c.fabPoint==state[c].owned or false
end
function R.preview(c)
    local t=memory(c)
    if t.active and t.plan and not t.plan.refreshing then return t.plan end
    local s=t.preview
    if not s or J.clock()-s.stamp>3 or s.ctx.liveList~=c.active or s.ctx.level~=c.level or s.choice~=c.dungeonChoice then
        s=R.snapshot(c);t.preview=s
        s.choice=c.dungeonChoice
    end
    return s
end
local function clear(c,t)
    if R.owns(c) or c.fabPoint and c.fabPoint.levelRoute then
        c.fabPoint=nil;c.guideWatch=nil
    end
    t.owned=nil
end
-- A trip borrows the local compass. Keep a personal destination in memory
-- across replans, but never overwrite a new choice or restore a stale quest pin.
local function release(c,t,reason)
    clear(c,t)
    local prior=t.prior
    t.prior=nil
    if not prior or c.fabPoint or c.guideWatch or reason=="Manual destination" then return end
    if prior.quest then
        c.guideWatch=prior.quest
        -- On logout save only the watched ID. The next scan resolves its stage.
        if reason~="logout" and not G.read(InCombatLockdown) then Q.update(c) end
    else
        c.fabPoint=prior.point
    end
end
local function repaint()
    if ns.UpdateLevelHUD then ns.UpdateLevelHUD() elseif N.refresh then N.refresh() end
    if ns.RefreshLevelPage then ns.RefreshLevelPage() end
end
local function track(c,t,p)
    if t.waiting then t.sample=nil;return "wait" end
    local now=J.clock()
    local sample=t.sample
    local dist=p and S.distance(N.here(),p)
    if not dist then t.sample=nil;return "unknown" end
    -- A distant pin alone is not evidence of travel. Do not let idle time
    -- or unreadable movement distort the learned speed of the next leg.
    if dist>25 then
        local velocity=G.read(GetUnitSpeed,"player")
        if not (type(velocity)=="number" and velocity>0) then t.sample=nil;return "unknown" end
    end
    if sample and sample.target.map==p.map and sample.target.x==p.x and sample.target.y==p.y then
        if dist<=12 and not sample.done and not sample.invalid then
            sample.done=true
            local seconds=now-sample.at
            local rate=seconds>0 and sample.span*60/seconds or 0
            if seconds>=15 and seconds<600 and rate>=100 and rate<=850 and sample.mode==movement() then
                local list=c.levelTravel or {}
                table.insert(list,1,{map=p.map,mode=sample.mode,rate=rate,patch=build()})
                if #list>24 then table.remove(list) end
                c.levelTravel=list
            end
        end
        if sample.mode~=movement() then sample.invalid=true end
    else t.sample={at=now,span=dist,mode=movement(),target=p} end
    return dist>25 and "travel" or "quest"
end
local function currentStep(c,s,v)
    if not outdoor() then return false end
    if v.visit then return not visitBlock(c,s.wing) end
    local ctx=ns.Circuits.context(c)
    local e=E.resolve(ctx,v.id)
    if not e.eligible or e.id~=v.id or
        ({offer="Pick up",objective="Objective",turnin="Turn in"})[e.status]~=v.stage then return false end
    -- Only an open dialog uses the player's position. The same quest can
    -- move between objectives without a change of status or quest ID.
    if e.status=="offer" then return (E.capacity(c) or 0)>0 end
    local p=Q.destination(ctx,e.q)
    return samePoint(v.p,reliable(p))
end
local function compute(c,t,yieldPoint)
    local s=R.snapshot(c,yieldPoint)
    R.decorate(c,t,s,yieldPoint)
    return s
end
local function publish(c,t,s)
    if not t.active then return end
    local v=s.steps[1]
    local run=A.route(c)
    if s.ctx.liveList~=c.active or s.ctx.finished~=c.completed or s.ctx.level~=c.level or
        run and not s.continuous and s.left>0 and (run.seconds/60+s.cost>s.budget or run.seconds>=s.budget*60) or
        v and not currentStep(c,s,v) then
        -- An event may race the last coroutine yield. Rebuild once without
        -- yielding so the compass and tracker publish the same fresh stop.
        s=compute(c,t);v=s.steps[1]
        if v and not currentStep(c,s,v) then R.pause(c,"Quest evidence changed");return end
    end
    if not s.decorated then R.decorate(c,t,s) end
    local old=t.lock
    clear(c,t)
    t.plan=s;t.preview=nil
    if s.horizon and s.run and s.run.analyzed then
        t.hubPoint=s.hubPoint;t.hubLevel=c.level;t.hubMap=s.map
    end
    if s.run and s.run.wing~=(s.wing and s.wing.name) then s.run.interrupted=true end
    if s.inside and s.wing and B.applicable(s.wing,c.zone) then t.visited=s.wing.name end
    t.suggestions=t.suggestions or {}
    for _,r in ipairs(s.errands) do
        if r.id then t.suggestions[r.id]=r.extra end
    end
    local moved=v and not samePoint(t.lockPoint,v.p)
    t.lock=v and v.id;t.stage=v and v.stage;t.lockPoint=v and v.p
    if t.pin and not sameStep(t.pinStep,v) then t.pin=nil;t.pinStep=nil end
    if moved or t.last~=(v and v.key) or t.progress~=(v and v.progress) or t.lastStage~=t.stage then
        t.since=J.clock();t.stallStart=run and run.times.quest;t.stallDismissed=nil
        t.progress=v and v.progress;t.last=v and v.key;t.lastStage=t.stage
    end
    R.acceptDecision(c,t,s,old)
    if v and outdoor() then
        local point=N.copy(v.p)
        point.label=v.stage.." • "..v.title
        local prior
        if c.fabPoint or c.guideWatch then prior={quest=c.guideWatch,point=N.copy(c.fabPoint)} end
        local msg=ns.Planner.message
        R.painting=true
        local ok=N.set(c,point,nil)
        R.painting=false
        ns.Planner.message=msg
        if ok then
            t.prior=prior or t.prior
            t.owned=c.fabPoint;t.owned.levelRoute=true
        end
    end
    A.route(c,"phase",{phase=track(c,t,v and outdoor() and v.p)})
    repaint()
end
-- Event batches use one cancellable job. Yield between beam expansions on
-- clients with timers. Older clients can slice by work count without profiling.
local function replan(c,t,async)
    t.serial=(t.serial or 0)+1
    t.preview=nil;t.proposal=nil
    if not t.active then return end
    local token=t.serial
    if not async or not C_Timer or not C_Timer.After or not coroutine or not coroutine.create then
        publish(c,t,compute(c,t));return
    end
    local start,work
    local profile=type(debugprofilestop)=="function" and debugprofilestop
    local job=coroutine.create(function()
        return compute(c,t,function()
            work=work+1
            if work>=64 or profile and profile()-start>=2 then coroutine.yield() end
        end)
    end)
    local function resume()
        if t.serial~=token or not t.active or c~=J.player() then return end
        work=0;start=profile and profile()
        local ok,s=coroutine.resume(job)
        if not ok then
            clear(c,t);t.plan=nil;R.pause(c,"Refresh route")
            ns.Trap("Level route",function() error(s) end)
        elseif coroutine.status(job)=="dead" then publish(c,t,s)
        else C_Timer.After(.01,resume) end
    end
    C_Timer.After(.03,resume)
end
function R.invalidate(why)
    local c=J.player()
    if not c then return end
    local t=state[c]
    if c.fabPoint and c.fabPoint.levelRoute and (not t or not t.active) then c.fabPoint=nil end
    if not t then return end
    t.preview=nil
    if not t.active then return end
    if why=="facts" then t.facts=(t.facts or 0)+1 end
    if why=="tick" and t.plan and t.plan.stamp and J.clock()==t.plan.stamp then return end
    if why~="tick" then
        clear(c,t)
        t.plan={steps={},revision=t.revision,refreshing=true}
        repaint()
    end
    replan(c,t,true)
end
-- Update elapsed time even while the log is quiet. Do no work while idle.
local function onPulse(_,elapsed)
    pulseElapsed=pulseElapsed+elapsed
    if pulseElapsed<3 then return end
    pulseElapsed=0
    local c=J.player()
    local t=c and state[c]
    if not t or not t.active then stopPulse();return end
    local s=t.plan
    if not s or s.refreshing or G.read(InCombatLockdown) then return end
    local v=s.steps[1]
    local r=A.route(c,"phase",{phase=track(c,t,v and outdoor() and v.p)})
    if not r then R.pause(c,"Waiting for player data");return end
    local age=J.clock()-s.stamp
    local here=outdoor() and N.here() or nil
    local moved=S.distance(here,s.origin)
    if (here and here.map)~=s.map or (v and v.visit and visitBlock(c,s.wing)) then
        R.invalidate("travel")
    elseif not s.continuous and r.seconds>=(r.limitSeconds or s.budget*60) and s.left>0 then
        R.invalidate("deadline")
    elseif not s.continuous and s.left<=0 then return
    elseif age>=30 or moved and moved>=180 then
        R.invalidate("tick")
    end
end
function R.pause(c,reason)
    local t=memory(c)
    if not t.active then return end
    stopPulse()
    -- A suspended job may resume after a pause and immediate resume.
    t.serial=(t.serial or 0)+1
    t.active=false;t.reason=reason;t.sample=nil;t.plan=nil;t.preview=nil
    release(c,t,reason);A.route(c,"pause");repaint()
end
function R.command(c,cmd,v)
    local t=memory(c)
    if c~=J.player() then ns.Planner.message="Choose Current to follow a route.";return end
    if cmd=="pause" then R.pause(c,"Paused");return end
    if cmd=="extend" then
        local trip=A.route(c)
        local o=R.options(c)
        if not trip or o.continuous then return end
        trip.limitSeconds=max(trip.seconds,trip.limitSeconds or o.budget*60)+900
        t.expired=nil
        replan(c,t)
        if not t.active then repaint() end
        return true
    end
    local run=A.route(c)
    if cmd=="end" then
        stopPulse()
        t.active=false
        release(c,t);A.route(c,"end")
        state[c]=nil;repaint();return
    end
    if cmd=="start" or cmd=="resume" then
        if G.read(InCombatLockdown) then ns.Planner.message="Start after combat.";return end
        if not run and cmd=="resume" then cmd="start" end
        local analyzed=not run and cmd=="start" and v and v.analyze and v.ctx.c==c
        local s=analyzed and v or R.snapshot(c)
        if not run then
            run=A.route(c,"start",{wing=s.wing and s.wing.name,mode=s.style,label=s.goal})
            if not run then ns.Planner.message="Waiting for character scan.";return end
            if analyzed then
                run.analyzed=true;t.rate=s.rate;t.hubPoint=s.hubPoint;t.hubLevel=c.level
            end
            run.origin=s.map;run.size=groupSize();run.patch=build();run.forecast=s.totalXP;run.planned=s.cost
        elseif run.paused then A.route(c,"resume") end
        run.continuous=s.continuous
        if s.continuous then run.limitSeconds=nil
        else run.limitSeconds=run.limitSeconds or s.budget*60 end
        if not t.active then
            t.active=true;t.reason=nil
            pulse:SetScript("OnUpdate",onPulse)
        end
        t.serial=(t.serial or 0)+1
        s.run=run
        publish(c,t,s)
        return
    elseif cmd=="wait" then t.waiting=not t.waiting
    elseif cmd=="compare" then
        local p=R.snapshot(c,nil,true)
        local old=t.plan
        if old and old.cost and (p.totalXP>old.totalXP and p.totalXP>=old.totalXP*1.1 or
            p.totalXP>=old.totalXP and p.cost<=old.cost-2) then
            t.proposal=p;ns.Planner.message="Better trip available • Choose Switch route to accept"
        else t.proposal=nil;ns.Planner.message="Keep this route • No clear improvement" end
        return
    elseif cmd=="switch" then t.lock=nil;t.pin=nil;t.pinStep=nil
    elseif cmd=="undo" then
        local item=table.remove(t.undo)
        if item then
            if item.missing then E.restore(c,item.id) end
            t.pin=item.pin;t.pinStep=item.pinStep;t.skip[item.id]=item.skip;t.lock=nil
        end
    elseif cmd=="skip" or cmd=="pin" or cmd=="missing" then
        local id=v and (v.id or v.visit and "visit")
        if not id then return end
        local fresh=R.snapshot(c)
        local found=false
        for _,x in ipairs(fresh.steps) do
            if sameStep(x,v) and x.progress==v.progress and x.ratio==v.ratio then found=true end
        end
        if v.kind=="giver" then
            found=(cmd=="missing" or cmd=="skip") and (v==R.guidance(c) or v==R.hint(c))
                and E.currentSuggestion(c,fresh,v)
        elseif cmd=="missing" then
            local e=E.resolve(fresh.ctx,id)
            found=e.id==id and e.status=="lead"
        end
        if not found then ns.Planner.message="Step changed • Review the refreshed route";replan(c,t);return end
        table.insert(t.undo,{id=id,pin=t.pin,pinStep=t.pinStep,skip=t.skip[id],missing=cmd=="missing"})
        if #t.undo>20 then table.remove(t.undo,1) end
        t.lock=nil
        if cmd=="missing" then E.missing(c,id)
        elseif cmd=="pin" then t.pin=id;t.pinStep={key=v.key,stage=v.stage,p=v.p}
        else t.skip[id]=true;if t.pin==id then t.pin=nil;t.pinStep=nil end end
    end
    replan(c,t)
    return true
end
function R.change(c,k,value)
    local trip=A.route(c)
    local opts=R.options(c)
    local t=memory(c)
    c.levelPrefs=type(c.levelPrefs)=="table" and c.levelPrefs or {}
    if k=="budget" then
        if opts.continuous then
            c.levelPrefs.lookAhead=one(value,{30,45,60},45)
        else
            c.coachMinutes=one(value,{15,30,45,60,90,120},60)
            if trip then trip.limitSeconds=c.coachMinutes*60 end
        end
    elseif k=="continuous" then
        c.levelPrefs.continuous=value==true
        if trip and opts.continuous~=c.levelPrefs.continuous then
            trip.continuous=c.levelPrefs.continuous
            if trip.continuous then trip.limitSeconds=nil
            else trip.limitSeconds=trip.seconds+one(c.coachMinutes,{15,30,45,60,90,120},60)*60 end
        end
    else c.levelPrefs[k]=value end
    t.expired=nil;t.discovery=nil
    if t.active and k=="style" and c.levelRouteClock then c.levelRouteClock.interrupted=true end
    if k=="style" and c.levelRouteClock then c.levelRouteClock.analyzed=nil;t.rate=nil end
    t.lock=nil;replan(c,t)
end
local f=CreateFrame("Frame")
for _,evt in ipairs({"PLAYER_REGEN_DISABLED","PLAYER_REGEN_ENABLED","PLAYER_LEAVING_WORLD","PLAYER_ENTERING_WORLD",
    "GROUP_ROSTER_UPDATE","ZONE_CHANGED_NEW_AREA","PLAYER_LOGOUT","QUEST_ACCEPTED","PLAYER_LEVEL_UP","PLAYER_MOUNT_DISPLAY_CHANGED"}) do
    pcall(f.RegisterEvent,f,evt)
end
f:SetScript("OnEvent",function(_,event,_,quest)
    local c=J.player()
    if not c then return end
    local t=state[c]
    if c.fabPoint and c.fabPoint.levelRoute and (not t or not t.active) then c.fabPoint=nil end
    if not t or not t.active then return end
    if event=="PLAYER_LOGOUT" then stopPulse();t.active=false;release(c,t,"logout");return end
    if event=="PLAYER_REGEN_DISABLED" or event=="PLAYER_LEAVING_WORLD" then
        A.route(c,"phase",{phase=track(c,t,nil)})
        t.serial=(t.serial or 0)+1;clear(c,t);t.sample=nil;t.plan={steps={},revision=t.revision,refreshing=true};repaint();return
    end
    if event=="QUEST_ACCEPTED" and t.suggestions and not (issecretvalue and issecretvalue(quest)) then
        local cost=t.suggestions[quest]
        if cost and c.levelRouteClock then
            c.levelRouteClock.detours=(c.levelRouteClock.detours or 0)+cost
            t.suggestions[quest]=nil
        end
    end
    local d=t.plan and t.plan.wing or B.lookup(c.dungeonChoice)
    if d and G.read(IsInInstance) and B.applicable(d,c.zone) then t.visited=d.name end
    R.invalidate("event")
end)

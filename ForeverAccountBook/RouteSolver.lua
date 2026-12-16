-- Pure search. A forecast hand-in is an internal node and can never be a direction.
local _,ns=...
local S={};ns.RouteSolver=S
local min,max,floor,sqrt=math.min,math.max,math.floor,math.sqrt
function S.distance(a,b,overland)
    if not a or not b or a.floor~=b.floor or a.map~=b.map and
        (not overland or a.floor or not a.map or not b.map) then return end
    local x,y,measured=ns.Nav.vector(a,b)
    if measured and x and y then return sqrt(x*x+y*y) end
end
function S.progress(a)
    local n,sum,label=0,0
    for _,text in ipairs(a and a.objectives or {}) do
        if type(text)=="string" then
            local done=text:sub(1,3)=="[+]"
            local x,y=text:match("(%d+)%s*/%s*(%d+)")
            local counts=a.counts and a.counts[n+1]
            if type(counts)=="table" and type(counts.have)=="number" and type(counts.need)=="number"
                and counts.have>=0 and counts.have<=counts.need and counts.need>0 then
                x,y=counts.have,counts.need
            end
            local f=done and 1 or y and tonumber(y)>0 and min(1,tonumber(x)/tonumber(y)) or 0
            n=n+1;sum=sum+f
            if not done and not label then label=x and x.."/"..y or text:gsub("^%[.%]%s*","") end
        end
    end
    return n>0 and sum/n or 0,label or ""
end
-- An ordered subset of stop IDs may be explicitly pinned. Compare only
-- feasible extensions. An unavailable pin cannot invalidate other work.
local function better(a,b)
    if not b then return true end
    if a.pinned~=b.pinned then return a.pinned>b.pinned end
    if a.levelAt~=b.levelAt then return (a.levelAt or math.huge)<(b.levelAt or math.huge) end
    if a.utility~=b.utility then return a.utility>b.utility end
    if a.totalXP~=b.totalXP then return a.totalXP>b.totalXP end
    if a.progression and a.totalXP>0 then
        if a.offers~=b.offers then return a.offers>b.offers end
        if a.through~=b.through then return a.through<b.through end
        if a.cost~=b.cost then return a.cost<b.cost end
        if a.delay~=b.delay then return a.delay<b.delay end
    end
    if a.value~=b.value then return a.value>b.value end
    if a.travel~=b.travel then return a.travel<b.travel end
    if a.cost~=b.cost then return a.cost<b.cost end
    return a.key<b.key
end
local function promising(a,b)
    if a.priority~=b.priority then return a.priority<b.priority end
    if a.pinned~=b.pinned then return a.pinned>b.pinned end
    if a.levelAt or b.levelAt then return better(a,b) end
    if a.rank~=b.rank then return a.rank>b.rank end
    return better(a,b)
end
local function unpackPlan(best)
    local list,handins={},{}
    local p=best
    while p and p.node do
        local v=p.node
        if v.stage=="Turn in" then handins[v.id]=p.cost end
        if not v.forecast then
            local step={}
            for k,x in pairs(v) do step[k]=x end
            step.eta=p.cost;step.travel=p.leg;step.awardAt=handins[v.id]
            table.insert(list,1,step)
        end
        p=p.prev
    end
    return {steps=list,handins=handins,xp=best.xp,killXP=best.killXP,totalXP=best.totalXP,
        travel=best.travel,cost=best.cost,levelAt=best.levelAt or best.checkpointAt,
        known=best.known,rewards=best.rewards,score=best.value}
end
-- A single kill can advance multiple quests. Carry forward the largest
-- measured amount for each creature, never the sum of overlapping lines.
-- Parent paths share their table until a candidate actually adds XP.
local function combatCredit(p,v)
    local amounts,total=p.amounts,p.killXP
    local effort=v.camp or v.effort
    if v.countKills and v.stage=="Objective" and effort then
        for id,g in pairs(effort.groups or {}) do
            local old=amounts[id] or 0
            if g.xp and g.xp>old then
                if amounts==p.amounts then
                    amounts={}
                    for k,x in pairs(p.amounts) do amounts[k]=x end
                end
                amounts[id]=g.xp
                total=total+g.xp-old
            end
        end
    end
    return total,amounts
end
-- Time is in minutes. Unknown legs never get priced as zero. Distances are
-- cached for this calculation only, including the starting position.
function S.solve(nodes,opts)
    local cache,beam={},{}
    local function leg(a,b)
        if not a or not b then return end
        local row=cache[a]
        if not row then row={};cache[a]=row end
        if row[b]==nil then
            local d=S.distance(a,b,opts.progression)
            row[b]=d and (d<=25 and 0 or d/(opts.speed or 300)) or false
        end
        return row[b]
    end
    local first={cost=0,travel=0,p=opts.origin,used={},xp=0,slots=opts.slots or 0,known=0,rewards=0,
        value=0,pinned=0,key="",visible=0,extra=0,amounts={},killXP=0,totalXP=0,utility=0,bonus=0,delay=0,offers=0}
    local best=first
    beam[1]=first
    local explored=0
    for depth=1,24 do
        local pool={}
        for _,p in ipairs(beam) do
            local candidates={}
            for _,v in ipairs(nodes) do
                if not p.used[v.key] and (not v.needs or p.used[v.needs]) and
                    -- An open giver dialog is evidence here and now. A
                    -- later stop cannot reopen it or promise the same offer.
                    (v.forecast or p.visible<12) and (v.stage~="Pick up" or p.slots>0 and p.offers==p.visible) then
                    local t=leg(p.p,v.p)
                    local cost=t and p.cost+t+v.work
                    local extra=p.extra+(v.detour and t and t+v.work or 0)
                    if cost and cost<=opts.budget and (not v.detour or
                        (extra<=(opts.allowance or 5) and t+v.work<=(opts.detour or 2))) then
                        local turn=v.stage=="Turn in"
                        local xp=p.xp+(turn and v.xp or 0)
                        local kills,amounts=combatCredit(p,v)
                        local total=xp+kills
                        -- Reward preferences influence close choices without
                        -- awarding fictitious XP or triggering a level early.
                        local bonus=p.bonus+(turn and (v.bonus or 0) or 0)
                        local priority=v.priority or 1e6
                        local n={p=v.p,prev=p,node=v,leg=t,cost=cost,travel=p.travel+t,xp=xp,
                            rewards=p.rewards+(turn and 1 or 0),known=p.known+(turn and (v.xp or 0)>0 and 1 or 0),
                            visible=p.visible+(v.forecast and 0 or 1),value=p.value+(v.value or 1),extra=extra,
                            priority=priority,pinned=p.pinned+(v.priority and 1 or 0),
                            key=p.key.."/"..v.key,slots=p.slots+(turn and 1 or v.stage=="Pick up" and -1 or 0)}
                        n.killXP,n.amounts,n.totalXP,n.bonus=kills,amounts,total,bonus
                        n.utility=total+bonus
                        n.progression=opts.progression
                        local onward=opts.nextHub and leg(v.p,opts.nextHub)
                        n.through=opts.nextHub and (onward and cost+onward or math.huge) or cost
                        n.offers=p.offers+(v.stage=="Pick up" and 1 or 0)
                        -- Continue past intermediate levels. Among paths that
                        -- earn the same XP in the same time, prefer earlier credit.
                        n.checkpointAt=p.checkpointAt or opts.checkpoint and total>=opts.checkpoint and cost or nil
                        n.delay=p.delay+(total-p.totalXP)*cost
                        n.levelAt=p.levelAt or opts.target and total>=opts.target and cost or nil
                        local after=v.finish and leg(v.p,v.finish)
                        local due=after and cost+after+1<=opts.budget and (v.xp or 0) or 0
                        n.rank=(n.utility+due+(due>0 and (v.bonus or 0) or 0))/(cost+(due>0 and after+1 or 0)+.25)+n.value/100
                        candidates[#candidates+1]=n
                        explored=explored+1
                    end
                end
            end
            table.sort(candidates,promising)
            local forced=candidates[1] and candidates[1].node.priority
            for i=1,min(#candidates,forced and 1 or opts.fan or 6) do
                local n=candidates[i]
                if (not opts.hub or n.node.hub) and better(n,best) then best=n end
                if not n.levelAt or opts.hub and not n.node.hub then pool[#pool+1]=n end
            end
            if opts.yieldPoint then opts.yieldPoint() end
        end
        if #pool==0 then break end
        table.sort(pool,promising)
        beam={}
        for i=1,min(#pool,opts.width or 8) do
            local n=pool[i]
            n.used={}
            for k in pairs(n.prev.used) do n.used[k]=true end
            n.used[n.node.key]=true
            beam[i]=n
        end
    end
    local result=unpackPlan(best)
    result.explored=explored
    return result
end

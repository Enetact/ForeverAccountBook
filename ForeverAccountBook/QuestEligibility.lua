-- Separate what can be done now from a position in the reference atlas.
-- Live interaction evidence is never serialized or copied between characters.
local _,ns=...
local Q,G,J=ns.Guide,ns.Gear,ns.Journey
local E={};ns.QuestEligibility=E
local function valid(n) return type(n)=="number" and n>0 and n<2147483648 and n==math.floor(n) end
local function current(c) return c and c==J.player() end
local function now() return G.read(GetServerTime) or G.read(time) end
local function public(v) return not issecretvalue or not issecretvalue(v) end
local function npc()
    local guid=G.read(UnitGUID,"npc")
    return type(guid)=="string" and guid or nil
end
function E.capacity(c)
    local api=C_QuestLog
    if not current(c) or not api then return end
    local maximum=G.read(api.GetMaxNumQuestsCanAccept)
    local shown,n=G.read(api.GetNumQuestLogEntries)
    if not valid(maximum) then return end
    if (shown~=0 and not valid(shown)) or (n~=0 and not valid(n)) or n>maximum or n<#(c.active or {}) then
        return nil,maximum
    end
    return maximum-n,maximum
end

-- Keep a compact reverse index without expanding the lazy quest records.
local conflicts={}
for _,d in ipairs(ns.LootData or {}) do
    if not d.raid then
        for _,a in ipairs(d.quests or {}) do
            local q=ns.QuestIndex[a.id]
            if q and (not a.min or a.min~=q.min or
                (a.side and a.side~="Both" and q.faction and a.side~=q.faction)) then conflicts[a.id]=true end
        end
    end
end
local dialog,declined,removed={},setmetatable({},{__mode="k"}),{}
local function isOffered(c,id)
    return current(c) and c==dialog.owner and dialog.ids[id] and (not dialog.guid or npc()==dialog.guid)
end
function E.offers(c)
    local list={}
    for id in pairs(dialog.ids or {}) do if isOffered(c,id) then list[#list+1]=id end end
    table.sort(list)
    return list
end
local function invalidate()
    Q.revision=Q.revision+1
    if ns.LevelRoute and ns.LevelRoute.invalidate then ns.LevelRoute.invalidate("offer") end
end
local function giver(id)
    local q=ns.QuestIndex[id]
    local guid=npc()
    return guid and guid:match("^%a+%-%d+%-%d+%-%d+%-%d+%-(%d+)%-") or tostring(q and q.starterID or "?")
end
function E.missing(c,id)
    if not current(c) or not valid(id) then return end
    declined[c]=declined[c] or {}
    local q=ns.QuestIndex[id] or {}
    declined[c][id]={giver=giver(id),level=c.level,completion=c.completed,
        skills=q.profession and c.skills,reps=q.repReq and c.reps,bags=q.startItem and c.bags}
    invalidate()
end
function E.restore(c,id)
    if declined[c] then declined[c][id]=nil;invalidate() end
end
local function missing(c,id)
    local v=declined[c] and declined[c][id]
    return v and v.level==c.level and v.giver==giver(id) and v.completion==c.completed
        and (not v.skills or v.skills==c.skills) and (not v.reps or v.reps==c.reps) and (not v.bags or v.bags==c.bags)
end
local function update(_,event,id)
    local c=J.player()
    if event=="PLAYER_ENTERING_WORLD" then removed={} end
    if event=="QUEST_REMOVED" or event=="QUEST_TURNED_IN" then
        if c and public(id) and valid(id) then
            if removed.log~=c.active then removed={log=c.active} end
            removed[id]=true
        end
    end
    dialog={}
    if c and (event=="GOSSIP_SHOW" or event=="QUEST_GREETING" or event=="QUEST_DETAIL") then
        local ids={}
        local function found(k)
            if public(k) and valid(k) then
                ids[k]=true
                if declined[c] then declined[c][k]=nil end
            end
        end
        if event=="QUEST_DETAIL" then found(G.read(GetQuestID))
        else
            local list=G.read(C_GossipInfo and C_GossipInfo.GetAvailableQuests)
            if type(list)=="table" then
                for _,r in ipairs(list) do
                    if public(r) and type(r)=="table" then found(r.questID) end
                end
            end
        end
        dialog={owner=c,ids=ids,guid=npc()}
    end
    invalidate()
    if c and c.guideWatch and c.fabPoint and not E.resolve(Q.context(c),c.guideWatch).eligible then
        c.fabPoint=nil
        if ns.Nav and ns.Nav.refresh then ns.Nav.refresh() end
    end
    if ns.Planner and ns.Planner.analysis and ns.Changed then ns.Changed() end
end
if CreateFrame then
    local f=CreateFrame("Frame")
    for _,v in ipairs({"GOSSIP_SHOW","GOSSIP_CLOSED","QUEST_GREETING","QUEST_DETAIL","QUEST_FINISHED",
        "QUEST_ACCEPTED","QUEST_REMOVED","QUEST_TURNED_IN","QUEST_PROGRESS","QUEST_COMPLETE",
        "PLAYER_ENTERING_WORLD","PLAYER_LEAVING_WORLD"}) do
        pcall(f.RegisterEvent,f,v)
    end
    f:SetScript("OnEvent",update)
end

local function gate(c,q,offer)
    if not valid(c.level) then return "unknown","Check character level" end
    if not valid(q.min) and not offer then return "unknown","Pickup level unknown" end
    if q.min and q.min>c.level then return "blocked","Needs level "..q.min end
    if conflicts[q.id] then return "unknown","Conflicting dungeon requirements" end
    if missing(c,q.id) then return "blocked","Not offered by this giver" end
    if q.event and not offer then return "unknown","Check event availability" end
    if q.observed==false and not offer then return "unknown","Verify this reference quest" end
    if q.startItem then
        local held=G.inventory(c).quantities[q.startItem]
        if not held or held.bags<1 then
            if held and held.bank>0 then return "blocked","Starting item in bank" end
            return c.bags and "blocked" or "unknown","Check bags for item #"..q.startItem
        end
    end
    if q.profession then
        local rank
        for _,s in ipairs(c.skills or {}) do
            if s.name==q.profession or s.line==q.profession then rank=s.rank end
        end
        if not rank then return "unknown","Check profession "..q.profession end
        if rank<(q.skill or 1) then return "blocked","Needs "..q.profession.." "..(q.skill or 1) end
    end
    if q.repReq then
        -- Multiple values can include upper bounds. Never assume they are all minimums.
        local name,need=q.repReq:match("^([^,]+) (%-?%d+)$")
        local value
        if name then
            for _,v in ipairs(c.reps or {}) do if v.name==name then value=v.absolute end end
        end
        if not value then return "unknown","Check reputation • "..q.repReq end
        if value<tonumber(need) then return "blocked","Needs "..q.repReq end
    end
    if q.access and not (c.access and c.access[q.access]==true) then return "unknown","Check access" end
    if offer then
        local n=E.capacity(c)
        if not n then return "unknown","Check quest log space" end
        if n==0 then return "blocked","Quest log full" end
        return "offer","Offered here"
    end
    return "lead","Check giver • Preview only"
end

local stages={turnin="Turn in",objective="In log",offer="Offered here",lead="Check giver",
    unknown="Check first",blocked="Locked",done="Turned in"}
local function decision(ctx,id,status,reason)
    return {id=id,goal=id,q=Q.quest(ctx,id),status=status,step=stages[status],reason=reason,
        eligible=current(ctx.c) and (status=="objective" or status=="turnin" or status=="offer") or false}
end
local function prior(q)
    -- Recorded story order can include optional or parallel objectives. It
    -- belongs on the path page, never in the mandatory prerequisite list.
    local ids=q.parents
    if not ids or #ids==0 then ids=q.prev and {q.prev} or {} end
    local mode=q.parentMode or (#ids>1 and "unknown" or "all")
    if mode=="suggested" then return {},mode end
    return ids,mode
end
local score={turnin=6,objective=5,offer=4,lead=3,blocked=2,unknown=1}
function E.resolve(ctx,goal)
    if not valid(goal) then return decision(ctx,0,"unknown","Missing quest ID") end
    local c,log=ctx.c,C_QuestLog or {}
    if current(c) and (ctx.liveList~=c.active or ctx.finished~=c.completed or ctx.level~=c.level) then
        return decision(ctx,goal,"unknown","Refresh quest log")
    end
    local visiting,memo,count={},{},0
    local function result(id,s,why) return decision(ctx,id,s,why) end
    local function stop(id,why)
        local r=result(id,"unknown",why);r.unsafe=true;return r
    end
    local history=c.fabTurnins
    if history and (not ctx.turnins or ctx.turnins.newest~=history[1] or ctx.turnins.count~=#history) then
        local index={newest=history[1],count=#history}
        for _,m in ipairs(history) do if valid(m.id) and not index[m.id] then index[m.id]=m end end
        ctx.turnins=index
    end
    local function record(id) return history and ctx.turnins[id] end
    local function completed(id)
        return ctx.done[id] or record(id)~=nil
    end
    local walk
    local function check(id,depth)
        local a,q=ctx.live[id],ns.QuestIndex[id]
        local repeatable=q and q.repeatable
        local done=completed(id)
        if a then
            local ready,checked=a.done,false
            if current(c) then
                if removed.log==c.active and removed[id] or log.IsOnQuest and G.read(log.IsOnQuest,id)~=true or
                    not log.IsOnQuest and log.GetLogIndexForQuestID and not valid(G.read(log.GetLogIndexForQuestID,id)) then
                    return stop(id,"Refresh quest log")
                end
                checked=not not (log.IsOnQuest or log.GetLogIndexForQuestID)
                if not repeatable and (done or G.read(log.IsQuestFlaggedCompleted,id)==true) then
                    return stop(id,"Completion changed • Refresh log")
                end
                -- A confirmed log entry can become ready or lose progress
                -- between a row being drawn and its click.
                if checked and log.IsComplete then
                    ready=G.read(log.IsComplete,id)
                    if type(ready)~="boolean" then return stop(id,"Refresh quest log") end
                end
            end
            local r=result(id,ready and "turnin" or "objective",
                (ready and "Turn in " or "Finish ")..(a.title or (q and q.name) or ("#"..id)))
            r.checked=checked
            return r
        end
        if done and not repeatable then return result(id,"done","Turned in") end
        if not q then return stop(id,"Missing quest #"..id) end
        if (q.faction and not c.faction) or ((q.class or q.classes) and not c.class) or
            (q.race and not c.raceToken and (not c.race or ns.CurrentLanguage()~="enUS")) then
            return stop(id,"Check character restrictions")
        end
        if not Q.allowed(c,q) then return result(id,"blocked","Other character") end
        if q.max and q.max>0 and c.level and c.level>q.max then return result(id,"blocked","Past level "..q.max) end
        for _,n in ipairs(q.excludes or {}) do
            if ctx.live[n] or completed(n) then return result(id,"blocked","Exclusive choice #"..n) end
        end
        local offer=isOffered(c,id)
        if done and repeatable then
            local m=record(id)
            local t=now()
            if m and m.untilTime and (not t or t<m.untilTime) then return result(id,"blocked","Wait for reset") end
            if not offer and not (t and m and m.untilTime and t>=m.untilTime) then return result(id,"unknown","Verify repeat or reset") end
        end
        local parents,mode=prior(q)
        if #parents>120 then return stop(id,"Chain limit") end
        if #parents>0 then
            if mode~="all" and mode~="any" and mode~="exclusive" then return stop(id,"Check branches") end
            local met,active=0,0
            for _,p in ipairs(parents) do
                if completed(p) and not ctx.live[p] then met=met+1 end
                if ctx.live[p] then active=active+1 end
            end
            if mode=="exclusive" and met+active>1 then return stop(id,"Conflicting choices") end
            if met==0 or (mode=="all" and met<#parents) then
                local best
                for _,p in ipairs(parents) do
                    if (ctx.live[p] or not completed(p)) and (mode~="exclusive" or active==0 or ctx.live[p]) then
                        local r=walk(p,depth+1)
                        if r.unsafe then return r end
                        if r.status~="done" and (not best or score[r.status]>score[best.status] or
                            score[r.status]==score[best.status] and r.id<best.id) then best=r end
                    end
                end
                if best then
                    if mode~="all" and #parents>1 and not best.eligible then return stop(id,"Choose a branch") end
                    return best
                end
            end
        end
        if offer and log.IsOnQuest and G.read(log.IsOnQuest,id)~=false then return stop(id,"Refresh quest log") end
        if offer and not repeatable and G.read(log.IsQuestFlaggedCompleted,id)==true then return result(id,"done","Turned in") end
        return result(id,gate(c,q,offer))
    end
    walk=function(id,depth)
        if not valid(id) then return stop(goal,"Invalid prerequisite") end
        if depth>48 then return stop(id,"Chain depth limit") end
        if visiting[id] then return stop(id,"Quest chain loop") end
        if memo[id] then return memo[id] end
        if count>=120 then return stop(id,"Chain limit") end
        count=count+1
        visiting[id]=true
        local d=check(id,depth)
        visiting[id]=nil
        memo[id]=d
        return d
    end
    local out=walk(goal,0)
    out.goal=goal
    out.blockers=out.id~=goal and {out.id} or {}
    out.nodes=count
    return out
end
function E.label(ctx,q)
    local e=E.resolve(ctx,q.id)
    if e.reason=="Check branches" then return e.reason end
    if e.id~=q.id then return "Check chain" end
    if e.status=="blocked" or e.status=="unknown" then return e.reason end
    return e.step
end

-- A displayed point may still exist after its objective has changed. Re-read
-- before every click and allow only a preview for a different step or goal.
function E.canFollowAt(c,id,p)
    if not current(c) or type(p)~="table" then return false end
    local ctx=ns.Circuits and ns.Circuits.context(c,false) or Q.context(c)
    local e=E.resolve(ctx,id)
    if not e.eligible then return false end
    if e.id~=id then
        -- Following a goal may take the player to an eligible predecessor.
        -- A location row for the later, locked quest is still preview-only.
        local goal=ns.QuestIndex[id]
        if not goal or p==goal.start or p==goal.finish then return false end
        for _,o in ipairs(goal.objectives or {}) do if p==o then return false end end
    end
    -- Identical coordinates are common for an NPC who starts and ends a
    -- quest. A completed objective can also share the next objective's camp.
    if p==e.q.start and e.status~="offer" or p==e.q.finish and e.status~="turnin" then return false end
    if p.line and e.status~="objective" then return false end
    local dest,_,actual=Q.destination(ctx,e.q)
    return dest and actual and actual.id==e.id and (not p.line or p.line==dest.line)
        and dest.map==p.map and dest.x==p.x and dest.y==p.y or false
end

-- Discovery is an explicit analysis, never a source of route nodes. Index the
-- cheap headers by level. A quest's category can differ from its giver's map.
local byLevel,atlas
local function levels()
    if atlas~=ns.QuestIDs then
        atlas,byLevel=ns.QuestIDs,{}
        for _,id in ipairs(atlas) do
            local q=ns.QuestIndex[id]
            if q and q.observed and not q.event and valid(q.level) then
                local bucket=byLevel[q.level] or {}
                bucket[#bucket+1]=id
                byLevel[q.level]=bucket
            end
        end
    end
    return byLevel
end
local function alongRoute(s,r)
    local distance=ns.RouteSolver.distance
    local limit=math.min(s.detour,s.left-s.cost,5-(s.run and s.run.detours or 0))
    local from=s.origin
    for i,step in ipairs(s.steps) do
        local direct,a,b=distance(from,step.p),distance(from,r.p),distance(r.p,step.p)
        if direct and a and b then
            local extra=math.max(0,a+b-direct)/s.speed+.5
            if extra<=limit and (not r.extra or extra<r.extra) then r.before,r.extra=i,extra end
        end
        from=step.p
    end
end
-- Compare a single lead from the giver through the recorded camps to its
-- hand-in. Missing points and cross-map legs are not zero-minute shortcuts.
-- Only measured segments contribute to travel; prefer complete comparisons.
-- Classic-style overlevel discount, used for ranking when the client
-- does not expose this specific reward. Forever can award different XP.
function E.selected()
    local log=C_QuestLog or {}
    local selected=G.read(log.GetSelectedQuest)
    if selected then return selected end
    local index=G.read(GetQuestLogSelection)
    local row=valid(index) and G.read(log.GetInfo,index)
    if type(row)=="table" and public(row.questID) then return row.questID end
end
function E.projectXP(level,q,active)
    if not level or level>=60 then return 0 end
    if active and q.id and E.selected()==q.id then
        local n=G.read(GetQuestLogRewardXP)
        if valid(n) then return n,true end
    end
    local xp=math.max(0,q.xp or 0)
    local gap=q.level and q.level>0 and level-q.level or 0
    if gap<=5 then return xp end
    return 5*math.floor(xp*math.max(.1,1-(gap-5)*.2)/5+.5)
end
function E.rewardBonus(xp,gain,money)
    return xp*(math.min(1,math.max(0,gain)/20)*.05+math.min(1,money/10000)*.01)
end
local function appraise(c,s,r)
    local q=ns.QuestIndex[r.id]
    local reward=s.ctx.best[r.id]
    local gain=reward and reward.verdict=="Upgrade" and math.max(0,reward.gain or 0) or 0
    local xp=E.projectXP(c.level,q)
    local money=math.max(0,q.money or 0)
    local effort=ns.QuestEffort and ns.QuestEffort.estimate(c,q,nil,s.rate) or {}
    -- With no personal timing samples allow 12 minutes, or at least 30
    -- seconds per estimated kill. The extra minute covers the two dialogs.
    local work=effort.minutes or math.max(12,(effort.kills or 0)*.5)
    local yards,from,partial=r.distance or 0,r.p,not r.distance
    local function visit(point)
        local dest=point and not point.legacy and not (point.x==0 and point.y==0) and ns.Nav.copy(point)
        if not dest then partial=true;return end
        local leg=ns.RouteSolver.distance(from,dest,s.progression)
        if leg then yards=yards+leg else partial=true end
        from=dest
    end
    for _,point in ipairs(q.objectives or {}) do visit(point) end
    visit(q.finish)
    local travel=yards/s.speed
    local minutes=work+1+travel
    local bonus=E.rewardBonus(xp,gain,money)
    r.value={xp=xp,gain=gain,money=money,effort=effort,minutes=minutes,travel=travel,partial=partial}
    r.score=(xp+bonus+(s.cap and 0 or effort.killXP or 0))/minutes
end
local function prefer(a,b)
    if a.progression and b.progression then
        if a.value.partial~=b.value.partial then return not a.value.partial end
        if a.fits~=b.fits then return a.fits end
        if a.score~=b.score then return a.score>b.score end
    end
    if a.priority~=b.priority then return a.priority>b.priority end
    if a.projected~=b.projected then return (a.projected or math.huge)<(b.projected or math.huge) end
    if a.value and b.value and a.value.partial~=b.value.partial then return not a.value.partial end
    if a.score~=b.score then return a.score>b.score end
    if a.extra~=b.extra then return (a.extra or math.huge)<(b.extra or math.huge) end
    if a.distance~=b.distance then return (a.distance or math.huge)<(b.distance or math.huge) end
    if a.gap~=b.gap then return a.gap<b.gap end
    if a.id~=b.id then return a.id<b.id end
    return a.goal<b.goal
end
function E.find(c,s,dungeon)
    if not current(c) or s.ctx.c~=c then return {},"Switch to your active character" end
    if not valid(c.level) or not c.active or not c.completed or s.ctx.liveList~=c.active or
        s.ctx.finished~=c.completed or s.ctx.level~=c.level then return {},"Refresh your quest log" end
    if s.inside or not s.origin then return {},"Check outside with a map position" end
    if not s.slots then return {},"Check quest log space" end
    if s.slots<1 then return {},"Quest log full • Turn in a quest first" end
    local ctx,log,wing=s.ctx,C_QuestLog or {},dungeon and dungeon.wing
    local linked,targets,here,away,farther={},{},{},{},{}
    for _,a in ipairs(wing and wing.quests or {}) do linked[a.id]=wing.name;targets[a.id]=true end
    for id in pairs(s.tracked) do targets[id]=true end
    local function allowed(id)
        local q=ns.QuestIndex[id]
        return q and q.observed and not q.event and valid(q.min) and q.min<=c.level and
            not (q.max and q.max>0 and q.max<c.level) and Q.allowed(c,q) and
            q.kind~="raid" and (s.elite or (q.kind~="elite" and q.kind~="group" and q.kind~="pvp")) and
            not (ctx.live[id] or ctx.done[id] or s.state.skip[id] or s.exclusions["q"..id] or
                 removed.log==c.active and removed[id])
    end
    local function consider(goal,e)
        local id=e and e.id or goal
        local q=ns.QuestIndex[id]
        if not allowed(id) or not valid(q.level) or q.level<c.level-6 or q.level>c.level+4 then return end
        local start=q.start
        if not q.starter or q.startItem or (q.startKind~="npcs" and q.startKind~="objects") or
            not start or start.legacy or (start.x==0 and start.y==0) then return end
        local p=ns.Nav.copy(start)
        if not p then return end
        local r={id=id,goal=goal,p=p,giver=q.starter,zone=start.zone or ns.Nav.zone(p.map),
            title=q.name,remote=p.map~=s.origin.map,dungeon=linked[goal],gap=math.abs(q.level-c.level),
            priority=linked[goal] and 2 or s.tracked[goal] and 1 or 0,status="lead",preview=true,eligible=false}
        if r.remote then away[#away+1]=r else here[#here+1]=r end
    end
    -- A tracked goal or dungeon quest may point to its first unmet prerequisite.
    -- Never label that prerequisite as the dungeon quest itself.
    for id in pairs(targets) do
        if allowed(id) then
            local e=E.resolve(ctx,id)
            if e.status=="lead" then consider(id,e) end
        end
    end
    local index=levels()
    for level=math.max(1,c.level-6),c.level+4 do
        for _,id in ipairs(index[level] or {}) do if not targets[id] then consider(id) end end
    end
    local function candidate(r)
        local id=r.id
        local e=E.resolve(ctx,r.goal)
        if e.status~="lead" or e.id~=id then return false end
        if log.IsOnQuest and G.read(log.IsOnQuest,id)~=false then return false end
        if log.IsQuestFlaggedCompleted and G.read(log.IsQuestFlaggedCompleted,id)~=false then return false end
        if r.remote then
            -- A different map needs a real relationship or a common world
            -- projection. Projected separation is not a travel estimate.
            local x,y,measured=ns.Nav.vector(s.origin,r.p)
            if measured and x and y then
                r.projected=math.sqrt(x*x+y*y)
                if s.progression then r.distance=r.projected end
            elseif r.priority==0 and not (e.q.finish and e.q.finish.map==s.origin.map) then return false end
        else
            r.distance=ns.RouteSolver.distance(s.origin,r.p)
            if s.near and (not r.distance or r.distance>1800) then
                r.farther,r.remote=true,true
                farther[#farther+1]=r
                return false
            end
            alongRoute(s,r)
        end
        return true
    end
    local function rank(pool)
        local rows={}
        for _,r in ipairs(pool) do if candidate(r) then rows[#rows+1]=r end end
        return rows
    end
    local rows=rank(here)
    if s.progression and #rows>0 then
        for _,r in ipairs(rank(away)) do rows[#rows+1]=r end
    end
    if #rows==0 then rows=farther end
    if #rows==0 then rows=rank(away) end
    if #rows==0 then return {},"No matching givers • Check your quest log" end
    if s.analyze then
        for _,r in ipairs(rows) do
            appraise(c,s,r)
            r.progression=s.progression
            r.fits=r.value.minutes<=s.left
        end
    end
    table.sort(rows,prefer)
    local seen,result={},{}
    for _,r in ipairs(rows) do
        local q=ns.QuestIndex[r.id]
        local key=q.startKind..":"..(q.starterID or r.giver)
        local same=seen[key]
        if (s.progression or r.p.map==rows[1].p.map) and same then
            -- Different dungeon goals can share one prerequisite. List that
            -- title only once and never add its reward twice.
            if not same.titles[r.title] then
                same.also[#same.also+1]=r.title
                same.titles[r.title]=true
            end
        elseif (s.progression or r.p.map==rows[1].p.map) and #result<math.min(5,s.slots) then
            r.also={}
            seen[key]={also=r.also,titles={[r.title]=true}}
            r.why=r.farther and (r.distance and "Outside 1,800 yd" or "Distance unknown")
                or r.dungeon and ("Prep • "..r.dungeon) or r.before and ("Before stop "..r.before)
                or r.remote and "Another zone • Check travel" or s.tracked[r.goal] and "Tracked quest" or "Check giver"
            r.detail=string.format("Check %s • %s %.1f, %.1f",r.giver,r.zone,r.p.x,r.p.y)
            if r.id~=r.goal then r.detail=r.detail.." • Leads to "..ns.QuestIndex[r.goal].name end
            result[#result+1]=r
        end
    end
    return result
end

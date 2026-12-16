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
-- The collector may replace a log table without changing a single quest.
-- Keep a separate revision for evidence that lives outside the saved log.
local discovery=setmetatable({},{__mode="k"})
local function evidence(c)
    if not discovery[c] then discovery[c]={revision=0,suppress={}} end
    return discovery[c]
end
local function changed(c)
    local d=evidence(c)
    d.revision=d.revision+1
end
function E.discoveryRevision(c)
    return discovery[c] and discovery[c].revision or 0
end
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
function E.missing(c,id)
    if not current(c) or not valid(id) then return end
    declined[c]=declined[c] or {}
    local q=ns.QuestIndex[id] or {}
    declined[c][id]={level=c.level,completion=c.completed,
        skills=q.profession and c.skills,reps=q.repReq and c.reps,bags=q.startItem and c.bags}
    changed(c);invalidate()
end
function E.restore(c,id)
    if declined[c] and declined[c][id] then declined[c][id]=nil;changed(c);invalidate() end
end
local function sameCompletions(v,c)
    if v.completion==c.completed then return true end
    if not v.completion or not c.completed or #v.completion~=#c.completed then return false end
    for i,id in ipairs(c.completed) do if v.completion[i]~=id then return false end end
    v.completion=c.completed
    return true
end
local function missing(c,id)
    local v=declined[c] and declined[c][id]
    -- Talking to an unrelated NPC must not re-enable a rejected atlas lead.
    -- An actual offer from any giver clears this in found() below.
    return v and v.level==c.level and sameCompletions(v,c)
        and (not v.skills or v.skills==c.skills) and (not v.reps or v.reps==c.reps) and (not v.bags or v.bags==c.bags)
end
local function different(a,b)
    if a.owner~=b.owner or a.guid~=b.guid then return true end
    for id in pairs(a.ids or {}) do if not b.ids[id] then return true end end
    for id in pairs(b.ids or {}) do if not a.ids[id] then return true end end
    return false
end
local function update(_,event,id,quest)
    local c=J.player()
    local before=dialog
    local dirty=event=="PLAYER_ENTERING_WORLD" or event=="PLAYER_LEAVING_WORLD"
    if dirty then
        removed={}
        if c then evidence(c).suppress={} end
    end
    if event=="QUEST_REMOVED" or event=="QUEST_TURNED_IN" then
        if c and public(id) and valid(id) then
            if removed.log~=c.active then removed={log=c.active} end
            removed[id]=true
            -- Removing an entry is not a hand-in. Don't send the player
            -- straight back to an abandoned quest when the new log arrives.
            local d=evidence(c)
            dirty=not d.suppress[id] or event=="QUEST_TURNED_IN" and d.suppress[id]~="done"
            if dirty then d.suppress[id]=event=="QUEST_TURNED_IN" and "done" or "removed" end
        end
    elseif event=="QUEST_ACCEPTED" and c and public(quest) and valid(quest) then
        local d=evidence(c)
        if d.suppress[quest]~="accepted" then
            d.suppress[quest]="accepted";dirty=true
        end
    end
    dialog={}
    if c and (event=="GOSSIP_SHOW" or event=="QUEST_GREETING" or event=="QUEST_DETAIL") then
        local ids={}
        local function found(k)
            if public(k) and valid(k) then
                ids[k]=true
                if declined[c] and declined[c][k] then declined[c][k]=nil;dirty=true end
                local d=evidence(c)
                if d.suppress[k] then d.suppress[k]=nil;dirty=true end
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
    if c and (dirty or different(before,dialog)) then changed(c) end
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

-- Discovery is a preview only, never a source of route nodes. Index the
-- cheap headers by level. A quest's category can differ from its giver's map.
local byLevel,atlas
local function levels(yieldPoint)
    if atlas~=ns.QuestIDs then
        -- Publish only when complete. A cancelled coroutine must not expose
        -- a half-populated index to a manual Analyze between two batches.
        local ids,index=ns.QuestIDs,{}
        for i,id in ipairs(ids) do
            if yieldPoint and i%128==0 then yieldPoint() end
            local q=ns.QuestIndex[id]
            if q and q.observed and not q.event and valid(q.level) then
                local bucket=index[q.level] or {}
                bucket[#bucket+1]=id
                index[q.level]=bucket
            end
        end
        atlas,byLevel=ids,index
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
        if a.rankScore~=b.rankScore then return a.rankScore>b.rankScore end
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
local function excluded(s,id)
    return id and (s.state.skip[id] or s.exclusions["q"..id])
end
local function permitted(s,q)
    return q and q.kind~="raid" and (s.elite or (q.kind~="elite" and q.kind~="group" and q.kind~="pvp"))
end
local function suppressed(c,id)
    return removed.log==c.active and removed[id] or discovery[c] and discovery[c].suppress[id]
end
local function absent(log,id)
    return (not log.IsOnQuest or G.read(log.IsOnQuest,id)==false)
        and (not log.IsQuestFlaggedCompleted or G.read(log.IsQuestFlaggedCompleted,id)==false)
end
local function preview(q)
    local start=q.start
    if not q.starter or q.startItem or (q.startKind~="npcs" and q.startKind~="objects") or
        not start or start.legacy or start.floor or (start.x==0 and start.y==0) then return end
    return ns.Nav.copy(start)
end
local function giverKey(r)
    local q=ns.QuestIndex[r.id]
    return r.p.map..":"..q.startKind..":"..(q.starterID or r.giver)
end
function E.find(c,s,dungeon,yieldPoint)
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
            permitted(s,q) and not (ctx.live[id] or ctx.done[id] or excluded(s,id) or suppressed(c,id))
    end
    local function consider(goal,e)
        local id=e and e.id or goal
        local q=ns.QuestIndex[id]
        if not allowed(id) or not valid(q.level) or q.level<c.level-6 or q.level>c.level+4 then return end
        local p=preview(q)
        if not p then return end
        local r={id=id,goal=goal,p=p,giver=q.starter,zone=q.start.zone or ns.Nav.zone(p.map),
            title=q.name,remote=p.map~=s.origin.map,dungeon=linked[goal],gap=math.abs(q.level-c.level),
            priority=linked[goal] and 2 or s.tracked[goal] and 1 or 0,status="lead",preview=true,eligible=false}
        if r.remote then away[#away+1]=r else here[#here+1]=r end
    end
    -- A tracked goal or dungeon quest may point to its first unmet prerequisite.
    -- Never label that prerequisite as the dungeon quest itself.
    for id in pairs(targets) do
        if yieldPoint then yieldPoint() end
        if allowed(id) then
            local e=E.resolve(ctx,id)
            if e.status=="lead" then consider(id,e) end
        end
    end
    local index=levels(yieldPoint)
    for level=math.max(1,c.level-6),c.level+4 do
        for i,id in ipairs(index[level] or {}) do
            if yieldPoint and i%16==0 then yieldPoint() end
            if not targets[id] then consider(id) end
        end
    end
    local function candidate(r)
        local id=r.id
        local e=E.resolve(ctx,r.goal)
        if e.status~="lead" or e.id~=id then return false end
        if not absent(log,id) then return false end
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
        for i,r in ipairs(pool) do
            if yieldPoint and i%8==0 then yieldPoint() end
            if candidate(r) then rows[#rows+1]=r end
        end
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
        local groups,seen={},{}
        for _,r in ipairs(rows) do
            if yieldPoint then yieldPoint() end
            appraise(c,s,r)
            r.progression=s.progression
            r.fits=r.value.minutes<=s.left
            if s.progression and r.fits and not r.value.partial and not seen[r.id] then
                local key=giverKey(r)
                groups[key]=(groups[key] or 0)+1
                seen[r.id]=true
            end
        end
        -- A small tie-break for a productive hub. Additional offers are
        -- conditional and never contribute XP or consume a quest-log slot.
        local hub=s.horizon and s.horizon.best
        for _,r in ipairs(rows) do
            local bundle=math.min(groups[giverKey(r)] or 1,s.slots,3)-1
            local toward=hub and not hub.partial and hub.map==r.p.map and not hub.handinsOnly
            r.rankScore=r.score*(1+bundle*.02+(toward and .02 or 0))
        end
    end
    table.sort(rows,prefer)
    local seen,result={},{}
    for _,r in ipairs(rows) do
        local key=giverKey(r)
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

-- A continuation is an instruction or preview. It never becomes a solver
-- node, claims the compass, modifies the underlying atlas or advances a quest.
local function fresh(c,s)
    local ctx=s and s.ctx
    return current(c) and ctx and ctx.c==c and valid(c.level) and c.active and c.completed
        and ctx.liveList==c.active and ctx.finished==c.completed and ctx.level==c.level and ctx.zone==c.zone
end
local function hint(c,s,kind,title,detail,label,id,status)
    local partial=c and c.questRead=="partial"
    return {kind=kind,title=title,detail=detail,label=label,id=id,status=status,
        reason=partial and (detail.." Some objective counts are unavailable.") or detail,
        revision=E.discoveryRevision(c),map=s and s.origin and s.origin.map}
end
local function complete(c,s,id)
    if not valid(id) or s.ctx.live[id] then return false end
    if s.ctx.done[id] then return true end
    for _,v in ipairs(c.fabTurnins or {}) do if v.id==id then return true end end
    return false
end
local function pickup(c,s,q)
    return hint(c,s,"offer","Offered here","Check "..q.name.." in the open quest dialog.","Quest info",q.id,"offer")
end
local function giverHint(c,s,r,same)
    local extra=r.also and #r.also or 0
    local h=hint(c,s,"giver","Check "..r.giver..(extra>0 and " +"..extra or ""),
        "Possible • "..r.title,r.p and "Map giver" or "Quest info",r.id,"lead")
    h.sameGiver=same
    h.goal=r.goal
    h.p=ns.Nav.copy(r.p)
    local q=ns.QuestIndex[r.id]
    local reason=same and "The last hand-in and this follow-up share a giver." or r.why
    if q.kind=="dungeon" then reason=reason.." • Dungeon quest in "..(q.zone or "an instance") end
    if q.kind=="elite" or q.kind=="group" then reason=reason.." • Group recommended" end
    if r.remote then h.detail=r.zone.." • "..h.detail end
    if extra>0 then
        reason=reason.." • Also check "..table.concat(r.also,", ",1,math.min(3,extra))
    end
    if r.value and not r.value.partial then
        reason=reason.." • About "..math.ceil(r.value.minutes).." min including travel and return"
    end
    h.reason=reason.." • Confirm the offer in game."
    if c.questRead=="partial" then h.reason=h.reason.." Some objective counts are unavailable." end
    return h
end

-- Only a confirmed hand-in may open the next branch. A reward window,
-- objective count, removed quest or matching NPC name is not sufficient.
function E.followups(c,s,turnedID)
    if not fresh(c,s) or s.inside or not s.origin or not s.slots or s.slots<=0
        or not complete(c,s,turnedID) then return end
    local parent=ns.QuestIndex[turnedID]
    if not parent or not parent.children then return end
    local best,also,offered=nil,{},nil
    local log=C_QuestLog or {}
    for _,id in ipairs(parent.children) do
        local q=ns.QuestIndex[id]
        if permitted(s,q) and not excluded(s,id) and not suppressed(c,id) then
            local e=E.resolve(s.ctx,id)
            if e.id==id and e.status=="offer" then
                if not offered or id<offered.id then offered=q end
            elseif e.id==id and e.status=="lead" and q.observed and q.starter and not q.startItem
                and valid(parent.finisherID) and q.starterID==parent.finisherID
                and (q.startKind=="npcs" or q.startKind=="objects") and q.startKind==parent.finishKind
                and absent(log,id) then
                local p=preview(q)
                local here=p or parent.finish
                local gap=ns.RouteSolver.distance(s.origin,here)
                -- A missing position can still support a name-only hint at
                -- the same giver. Never borrow the previous quest's pin.
                if (not here or here.map==s.origin.map) and (not gap or gap<=180) then
                    local r={id=id,goal=id,title=q.name,giver=q.starter,p=p,score=E.projectXP(c.level,q)}
                    if not best or r.score>best.score or r.score==best.score and r.id<best.id then r,best=best,r end
                    if r then also[#also+1]=r.title end
                end
            end
        end
    end
    if offered then return pickup(c,s,offered) end
    if best then
        best.also=also
        return giverHint(c,s,best,true)
    end
end

-- The caller owns session expiry, pause and combat. A fresh empty plan can
-- still have an actionable turn-in, e.g. one without a known location.
function E.continuation(c,s,turnedID,yieldPoint)
    local function check(reason)
        return hint(c,s,"check","Check quest log",reason,"Retry")
    end
    if not fresh(c,s) or c.questRead=="unavailable" then return check("Waiting for your current quest log.") end
    if s.inside or not s.origin then return check("Check your position outdoors.") end
    local revision=E.discoveryRevision(c)
    local ready,held,block,partial
    for _,a in ipairs(c.active) do
        if valid(a.id) and not excluded(s,a.id) then
            local e=E.resolve(s.ctx,a.id)
            if e.status=="turnin" then ready=ready or e
            elseif e.status=="objective" and permitted(s,e.q) then
                held=held or e
                -- A single unrelated blank row must not prevent on-going discovery.
                if a.partial and (a.previousHint or s.tracked[a.id] or s.state.lock==a.id) then
                    partial=partial or a
                end
            end
        end
    end
    if not s.slots or s.slots<=0 then
        local e=ready or held
        local why=not s.slots and "Check quest log space."
            or ready and "Turn in "..ready.q.name.." to free a slot."
            or "Finish a quest before picking up another."
        return hint(c,s,s.slots and "full" or "log",s.slots and "Quest log full" or "Check log space",
            why,e and "Show quest" or "Check log",e and e.id,e and e.status)
    end
    local follow=E.followups(c,s,turnedID)
    if follow and follow.kind=="offer" then return follow end
    for _,id in ipairs(E.offers(c)) do
        local e=E.resolve(s.ctx,id)
        if e.id==id and e.status=="offer" and permitted(s,e.q) and not excluded(s,id) then
            return pickup(c,s,e.q)
        end
    end
    if ready then return hint(c,s,"log","Ready to turn in",ready.q.name,"Show quest",ready.id,"turnin") end
    if partial then
        local h=check("Open "..(partial.title or "your quest").." in the log and check progress.")
        local prior=partial.previousHint
        if prior and prior.at and prior.text then
            h.reason=h.reason.."\nLast seen "..date("%d %b %H:%M",prior.at).." • "..prior.text.." (unconfirmed)"
        end
        return h
    end
    if follow then return follow end
    for _,r in ipairs(s.review or {}) do
        if not excluded(s,r.id) and not excluded(s,r.goal) then
            if s.tracked[r.goal] and (r.status=="blocked" or r.status=="unknown") then
                block=block or r
            end
        end
    end
    local rows,why=E.find(c,s,s.wing and {wing=s.wing},yieldPoint)
    if revision~=E.discoveryRevision(c) or not fresh(c,s) then return check("Quest evidence changed. Check again.") end
    local r=rows[1]
    if r and not (s.near and r.remote) then
        local h=giverHint(c,s,r,false)
        h.leads=rows
        return h
    end
    if block then
        local h=hint(c,s,"blocked","Check prerequisite",block.why,"Quest chain",block.id,block.status)
        h.goal=block.goal
        return h
    end
    if r then return hint(c,s,"blocked","Outside your range","Review Stay nearby to compare farther givers.","Options") end
    if held then return hint(c,s,"log","Review your log",held.q.name.." • Check the next step.","Show quest",held.id,"objective") end
    return hint(c,s,"zone",s.elite and "No matching quests" or "No matching solo quests",
        s.block or why or "Check another quest hub or your filters.","Compare zones")
end

-- Revalidate a button against the current dialog, quest stage and point before
-- opening a preview. The route revision and trip identity are owned by the UI.
function E.currentSuggestion(c,s,h)
    if not h or not fresh(c,s) or h.revision~=E.discoveryRevision(c)
        or h.map~=(s.origin and s.origin.map) or G.read(InCombatLockdown) or G.read(IsInInstance) then return false end
    local id=h.id
    if not id then return true end
    if excluded(s,id) or h.goal and excluded(s,h.goal) then return false end
    local e=E.resolve(s.ctx,h.goal or id)
    if e.id~=id or e.status~=h.status then return false end
    if h.kind=="giver" or h.kind=="offer" then
        if not permitted(s,e.q) or (E.capacity(c) or 0)<1 then return false end
        local here=ns.Nav.here()
        if here and here.map~=h.map then return false end
        if h.kind=="giver" then
            if suppressed(c,id) or not absent(C_QuestLog or {},id) then return false end
            local p=preview(e.q)
            if h.p then
                return p~=nil and p.map==h.p.map and p.x==h.p.x and p.y==h.p.y
            end
            return p==nil and h.sameGiver==true
        end
    end
    return true
end

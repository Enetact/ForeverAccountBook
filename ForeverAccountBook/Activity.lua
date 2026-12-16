-- Local XP measurements and repeatable quests. Never infer a daily turn-in
-- from the lifetime completed-ID list or use another character's observations.
local _,ns=...
local G,J,Q,P=ns.Gear,ns.Journey,ns.Guide,ns.Planner
local A={runs={}}
ns.Activity=A
local row=Q.row
local function currentRun(c) return c==J.player() and A.runs[c] or nil end
local function go(t,m) return function() ns.Navigate(t,m) end end
local function valid(n) return type(n)=="number" and n>=0 and n<1e10 end
local function key(now)
    return date("%Y-%m-%d",now)
end
local function expiry(kind,now)
    local api=C_DateAndTime or {}
    local fn=kind=="weekly" and api.GetSecondsUntilWeeklyReset or nil
    if kind=="daily" then fn=api.GetSecondsUntilDailyReset or GetQuestResetTime end
    local remaining=G.read(fn)
    if valid(remaining) and remaining>0 and remaining<=8*86400 then return now+remaining end
end
local function cycle(q,live)
    if live and live.frequency==1 then return "daily" end
    if live and live.frequency==2 then return "weekly" end
    return q and q.cadence
end
-- Reward events explain measured XP and must never add to the measured gain.
-- Keep one short reconciliation window, also allowing XP to arrive first.
local function reconcile(s,now)
    local claim,gain=s.claim,s.unmatched
    if not claim or not gain or claim.unknown or claim.xp~=gain.xp then return end
    if claim.at<gain.at-2 or claim.at>gain.at or now-gain.at>0 then return end
    s.questXP=s.questXP+gain.xp
    s.otherXP=s.xp-s.questXP
    local r=gain.route
    if r and r==s.route and not r.paused then
        r.questXP=r.questXP+gain.xp
        r.otherXP=r.xp-r.questXP
    end
    s.claim,s.unmatched=nil,nil
end
function A.turnin(c,id,now,rewardXP)
    if not c or c~=J.player() or not valid(id) or id<1 or not valid(now) then return end
    local live
    for _,v in ipairs(c.active or {}) do if v.id==id then live=v;break end end
    local q=ns.QuestIndex[id]
    local kind=cycle(q,live)
    local list=c.fabTurnins or {}
    for _,entry in ipairs(list) do
        if entry.at~=now then break end
        if entry.id==id then return end
    end
    local mark={id=id,at=now,cycle=kind,untilTime=expiry(kind,now),title=live and live.title or q and q.name}
    table.insert(list,1,mark);if #list>180 then table.remove(list) end
    c.fabTurnins=list
    local s=A.runs[c]
    if s then
        s.quests=s.quests+1
        local r=s.route
        if r and not r.paused and (not r.limitSeconds or r.seconds+math.max(0,now-r.at)<=r.limitSeconds) then
            r.quests=r.quests+1
        end
        if not s.claim or now-s.claim.at>2 then s.claim={xp=0,at=now} end
        if valid(rewardXP) then s.claim.xp=s.claim.xp+rewardXP else s.claim.unknown=true end
        reconcile(s,now)
    end
end
local function rate(xp,elapsed)
    if elapsed and elapsed>=60 and valid(xp) then return math.floor(xp*3600/elapsed+.5) end
end
local function speed(v) return v and v.." XP/h" or "Measuring" end
local function elapsed(s,now) return math.max(0,(now or J.clock())-s.start) end
local phases={travel=true,quest=true,wait=true,unknown=true}
local function tick(r,now)
    if now<r.at then return end
    if not r.paused then
        local seconds=now-r.at
        -- An overrun from an older save is evidence, never trim it on upgrade.
        if r.limitSeconds then seconds=math.min(seconds,math.max(0,r.limitSeconds-r.seconds)) end
        local phase=r.inside and "dungeon" or r.phase
        r.times[phase]=r.times[phase]+seconds
        r.seconds=r.seconds+seconds
    end
    r.at=now
    r.rate=not r.incomplete and rate(r.xp,r.seconds) or nil
    r.dungeonRate=not r.incomplete and rate(r.dungeonXP,r.times.dungeon) or nil
end
function A.history(c)
    return c and c.levelRouteLog or {}
end
-- This clock is independent of session time. Only active, observed segments
-- contribute. SavedVariables hold numbers and labels, never runtime pointers.
function A.route(c,action,context)
    local s=currentRun(c)
    if not s then return end
    local now,r=J.clock(),s.route
    context=context or {}
    if r then tick(r,now) end
    if r and (action=="end" or (action=="start" and r.paused)) then
        r.ended=true
        r.finish=c.level
        r.replaced=action=="start"
        local log=A.history(c)
        table.insert(log,1,r)
        if #log>30 then table.remove(log) end
        c.levelRouteLog,c.levelRouteClock,s.route=log,nil,nil
        if action=="end" then return r end
        r=nil
    end
    local j=J.sessions[c]
    if action=="start" and not r then
        r={start=now,at=now,level=c.level,xp=0,seconds=0,quests=0,questXP=0,otherXP=0,
            paused=false,ended=false,wing=context.wing,mode=context.mode,label=context.label,
            times={travel=0,quest=0,wait=0,dungeon=0,unknown=0},phase="unknown",
            dungeonXP=0,inside=j and j.run~=nil,incomplete=j and (j.xMissing or j.xPending~=nil)}
        c.levelRouteClock,s.route=r,r
    end
    if not r then return end
    if action=="pause" and not r.paused then
        r.paused,r.interrupted=true,true
    elseif action=="resume" and r.paused then
        r.paused=false
        r.inside=j and j.run~=nil
    end
    if phases[context.phase] then r.phase=context.phase end
    return r
end
local function routeGain(s,j,gain,now,gap)
    local r=s.route
    if not r or r.paused then return end
    -- Session XP keeps rolling independently of a finished timed trip.
    if r.limitSeconds and (r.seconds>=r.limitSeconds or
        r.seconds+math.max(0,now-r.at)>r.limitSeconds) then
        tick(r,now)
        return
    end
    if gap then r.incomplete=true end
    r.xp=r.xp+gain
    r.otherXP=r.xp-r.questXP
    if r.inside then r.dungeonXP=r.dungeonXP+gain end
    tick(r,now)
    r.inside=j.run~=nil
    if j.run then
        r.group=j.run.largest or r.group
        r.instance=j.run.name
    end
    return r
end
local function upsert(list,entry)
    if not list[1] or list[1].start~=entry.start then
        table.insert(list,1,entry)
        if #list>30 then table.remove(list) end
    else list[1]=entry end
end
function A.capture(c,now)
    local j=J.sessions[c]
    if not j or not valid(now) or not c.level or c~=J.player() then return end
    local s=A.runs[c]
    if not s or j~=s.journey then
        s={start=j.start,level=c.level,lastLevel=c.level,lastAt=now,base=j.gained or 0,quests=0,
            xp=0,deaths=0,areas={},blocks={},area=c.zone,journey=j,
            questXP=0,otherXP=0,buckets={},since=now}
        A.runs[c]=s
        local r=c.levelRouteClock
        if r and not r.ended then
            r.paused,r.reconnected,r.interrupted=true,true,true
            s.route=r
        end
    end
    if now<s.lastAt then return end
    local gap=j.xMissing or j.xGaps~=s.gaps
    if gap or not s.since then
        s.incomplete,s.gaps=true,j.xGaps
        s.claim,s.unmatched=nil,nil
        s.buckets={}
        s.since=not j.xMissing and now or nil
    end
    local total=math.max(0,(j.gained or 0)-s.base)
    local gain=math.max(0,total-s.xp)
    local zone=s.area or c.zone or "Unknown"
    local a=s.areas[zone] or {name=zone,xp=0,seconds=0}
    s.areas[zone]=a
    a.seconds=a.seconds+now-s.lastAt;a.xp=a.xp+gain
    s.area=c.zone or "Unknown"
    if not s.areas[s.area] then s.areas[s.area]={name=s.area,xp=0,seconds=0} end
    s.lastAt=now;s.lastLevel=c.level;s.xp=total;s.deaths=j.deaths or 0
    s.net=j.net;s.reals=j.reals
    local route=routeGain(s,j,gain,now,gap)
    s.otherXP=s.xp-s.questXP
    if gain>0 then
        s.unmatched={at=now,xp=gain,route=route}
        reconcile(s,now)
        if s.claim then s.claim,s.unmatched=nil,nil end
    end
    -- Empty ten-second buckets are implicit. Store per-second totals within
    -- each occupied bucket for exact rolling-window boundaries.
    local slot=math.floor(now/10)
    if gain>0 then
        local b=s.buckets[slot] or {xp=0}
        b.xp=b.xp+gain
        b[now]=(b[now] or 0)+gain
        s.buckets[slot]=b
    end
    if slot~=s.slot then
        for k in pairs(s.buckets) do if k<slot-180 then s.buckets[k]=nil end end
        s.slot=slot
    end
    local index=math.floor(elapsed(s,now)/300)
    if gain>0 then s.blocks[index]=(s.blocks[index] or 0)+gain end
    for k in pairs(s.blocks) do if k<index-29 then s.blocks[k]=nil end end
    if elapsed(s,now)>=60 or s.xp>0 or s.quests>0 then
        c.paceLog=c.paceLog or {}
        upsert(c.paceLog,{start=s.start,at=now,xp=s.xp,level=s.level,finish=c.level,quests=s.quests,
            seconds=elapsed(s,now),net=s.net,deaths=s.deaths,incomplete=s.incomplete or j.xPending~=nil,
            questXP=s.questXP,otherXP=s.otherXP})
    end
end
local function estimate(c,minutes)
    local s=currentRun(c)
    local j=s and J.sessions[c]
    if not c or not c.level or c.level>=60 or not valid(c.xp) or not valid(c.xpMax) or c.xp>=c.xpMax then return end
    if j and (j.xPending or j.xMissing or j.xLevel~=c.level or c.xp~=j.x or c.xpMax~=j.cap) then return end
    local remaining=c.xpMax-c.xp
    if not s then return nil,nil,remaining end
    local now=J.clock()
    if now<s.lastAt then return end
    local seconds,gained=elapsed(s,now),s.xp
    if minutes then
        if not s.since then return end
        seconds=math.min(now-s.since,minutes*60)
        gained=0
        local cutoff=now-minutes*60
        local first=math.floor(cutoff/10)
        for k,b in pairs(s.buckets) do
            if k>first then gained=gained+b.xp
            elseif k==first then
                for at,xp in pairs(b) do
                    if at~="xp" and at>cutoff then gained=gained+xp end
                end
            end
        end
    end
    local v=(minutes or not s.incomplete) and rate(gained,seconds) or nil
    if j and j.xCapPending then remaining=nil end
    local eta=remaining and v and v>0 and math.ceil(remaining*3600/v) or nil
    return v,eta,remaining,seconds
end
function A.pace(c)
    return estimate(c)
end
function A.recent(c,minutes)
    minutes=minutes or 15
    if (minutes==5 or minutes==15 or minutes==30) and currentRun(c) then return estimate(c,minutes) end
end
local function intervals(s)
    local list={}
    if s then
        local n=math.floor(elapsed(s)/300)
        for k=math.max(0,n-29),n do
            list[#list+1]={title=date("%H:%M",s.start+k*300),value=s.blocks[k] or 0,
                note=(k==n and "Current interval" or "Five minutes").."  •  "..(s.blocks[k] or 0).." XP"}
        end
    end
    return list
end
function A.graph(c,mode)
    if mode==1 then return intervals(currentRun(c)),"XP earned  •  Five-minute intervals" end
    local points={}
    for i=#(c.paceLog or {}),1,-1 do
        local h=c.paceLog[i]
        local v=not h.incomplete and rate(h.xp,h.seconds)
        if v then
            points[#points+1]={title=date("%d %b %H:%M",h.start),value=v,note=speed(v).."  •  "..h.xp.." XP in "..J.duration(h.seconds)}
        end
    end
    return points,"XP per hour  •  Sessions of at least one minute"
end
local function rollingRow(c,n)
    local v,eta,_,seconds=A.recent(c,n)
    local span=seconds and J.duration(seconds).." observed" or "Waiting for a clean XP reading"
    local note=span.."   •   "..(eta and J.duration(eta).." to level" or "No estimate")
    local r=row("Last "..n.." minutes",note,"Rolling",speed(v),go(51,1),134376)
    if seconds and seconds<n*60 then r.progress=seconds/(n*60) end
    r.extra="The bar fills as the window warms up. Empty intervals count toward elapsed time.\nMeasured after 60 seconds. Travel and rests are included."
    return r
end
local function routeRow(r)
    local t=r.times
    local state=r.ended and "Last route" or r.paused and "Paused route" or "Active route"
    local note=r.xp.." XP   •   "..r.quests.." turn-ins   •   "..r.questXP.." quest XP"
    local value=r.incomplete and "Partial" or r.rate and speed(r.rate) or r.ended and "Short" or "Measuring"
    local entry=row(state..(r.label and "  •  "..r.label or ""),note,J.duration(r.seconds),value,nil,134269)
    entry.extra="Route timer excludes pauses. Session pace includes them.\n"..note.."   •   "..r.otherXP.." other / unknown XP"
        .."\nTravel  "..J.duration(t.travel).."   •   Quest  "..J.duration(t.quest).."   •   Wait  "..J.duration(t.wait)
        .."\nDungeon  "..J.duration(t.dungeon).."   •   Unclassified  "..J.duration(t.unknown)
        ..(r.dungeonRate and "\nIn dungeon  "..speed(r.dungeonRate) or "")
        ..(r.interrupted and "\nInterrupted run" or "")
    return entry
end
function A.leveling(c,mode)
    local s=currentRun(c)
    local v,eta,remain=A.pace(c)
    local list={}
    if mode==1 then
        local capped=(c.level or 0)>=60
        list[1]=row(capped and "Level cap reached" or "Level "..(c.level or "?").." progress",
            capped and "Review gear, keys and group objectives." or remain and (c.xp.." / "..c.xpMax.." XP   •   "..remain.." remaining") or "XP not recorded.",
            "Next level",capped and "At cap" or eta and J.duration(eta) or "No estimate",go(capped and 55 or 38),133743)
        if remain then list[1].progress=math.min(1,c.xp/c.xpMax) end
        if s then
            list[2]=row("Session pace",s.xp.." XP over "..J.duration(elapsed(s)).." including downtime.",s.incomplete and "Partial" or "Observed",capped and "At cap" or s.incomplete and "Unknown" or speed(v),go(51,2),134939)
            if not capped then list[#list+1]=rollingRow(c,15) end
            local sources=row("Quest turn-ins",s.quests.." this session   •   "..s.questXP.." quest XP   •   "..s.otherXP.." other / unknown XP","Wallet",J.money(s.net),go(50,4),134400)
            sources.progress=s.xp>0 and s.questXP/s.xp or nil
            sources.extra="Only XP matching a reported hand-in is credited to quests. Other gains include uncertain sources.\n"..s.deaths..(s.deaths==1 and " death" or " deaths").." this session."
            list[#list+1]=sources
            local route=A.route(c) or A.history(c)[1]
            if route then list[#list+1]=routeRow(route) end
            if not capped then
                list[#list+1]=row("Rested experience","Reported bonus pool. Already reflected in measured XP.","Last scan",c.rested and c.rested.." XP" or "Unknown",go(9),132341)
                list[#list+1]=rollingRow(c,5)
                list[#list+1]=rollingRow(c,30)
            end
            list[#list+1]=row("Compare places","Compare XP gained and time in each observed zone.","Session","Zones",go(51,3),134269)
        else
            list[2]=row("Archived character","Visit Sessions to inspect recorded experience.","History","Sessions",go(51,2),134939)
        end
        return list,"Estimates use elapsed play time. Reloading starts a new session."
    elseif mode==2 then
        for _,h in ipairs(c.paceLog or {}) do
            local r=row(date("%d %b   %H:%M",h.start).."  •  Lv "..h.level.." to "..h.finish,
                h.xp.." XP   •   "..h.quests..(h.quests==1 and " turn-in" or " turn-ins").."   •   "..h.deaths..(h.deaths==1 and " death" or " deaths").."   •   "..J.money(h.net),J.duration(h.seconds),
                h.incomplete and "Partial" or h.seconds<60 and "Short" or speed(rate(h.xp,h.seconds)),nil,134939)
            if h.questXP then r.extra=r.note.."\n"..h.questXP.." quest XP   •   "..h.otherXP.." other / unknown XP" end
            list[#list+1]=r
        end
        return list,"Last 30 sessions through the latest scan. Short and partial sessions are excluded from the chart.","No recorded sessions yet."
    elseif mode==3 then
        if s then
            for _,z in pairs(s.areas) do
                local seconds=z.seconds+(z.name==s.area and math.max(0,J.clock()-s.lastAt) or 0)
                local n=rate(z.xp,seconds)
                local r=row(z.name,z.xp.." XP in "..J.duration(seconds),"Observed",speed(n),go(46),134269)
                r.rank=n or -1;r.progress=s.xp>0 and z.xp/s.xp or nil
                list[#list+1]=r
            end
        end
        table.sort(list,function(a,b) return a.rank>b.rank or a.rank==b.rank and a.name<b.name end)
        return list,"Session only. Bars show share of XP. Gains are assigned to the last observed zone.","Select the current character to compare zones."
    end
    return {
        row("Build a local route","Start with quests on your current map.","Guided","Preview",go(49),134269),
        row("Gear and XP","Find useful equipment rewards in your level range.","Quest guide","Browse",go(38,3),132637),
        row("Plan the next five levels","Explore upcoming quest regions.","Zones","Explore",go(46,2),134269),
        row("Dungeon preparation","Check quests, keys and bosses before gathering a group.","Dungeons","Prepare",go(55),133741),
        row("Your next upgrade","Compare the next five levels of dungeon gear.","Equipment","Soon",go(25,3),132620),
        row("XP formula","Gained XP divided by wall time. A projection starts after one minute with a positive rate.","Includes","Travel & rests")
    },"Rates describe your recorded progress. Group size, travel, difficulty and rested XP can change them."
end
local function review(c,kind)
    local ctx=Q.context(c)
    local now=J.clock()
    local list,seen={},{}
    for _,v in ipairs(c.active or {}) do
        local q=Q.quest(ctx,v.id)
        seen[v.id]=true
        if cycle(q,v)==kind then
            list[#list+1]=Q.qrow(ctx,q,v.title,kind,v.done and "Turn in" or "In log")
        end
    end
    -- A live frequency may identify quests absent from the bundled index.
    -- Keep that observation only until its own recorded reset. Newest wins.
    for _,v in ipairs(c.fabTurnins or {}) do
        if not seen[v.id] and v.cycle and v.untilTime and v.at<=now and v.untilTime>now then
            seen[v.id]=true
            if v.cycle==kind then
                local q=Q.quest(ctx,v.id)
                local note="Turned in "..date("%d %b %H:%M",v.at)
                local r=Q.qrow(ctx,q,note,kind,"Observed")
                r.name=v.title or r.name
                r.verdict="Upgrade"
                r.extra=note.."  •  #"..v.id.."\nRecorded reset  •  "..date("%d %b %H:%M",v.untilTime).."\nClick for details."
                list[#list+1]=r
            end
        end
    end
    if not A.repeatable then
        A.repeatable={daily={},weekly={}}
        for _,id in ipairs(ns.QuestIDs) do
            local q=ns.QuestIndex[id]
            if q.repeatable and A.repeatable[q.cadence] then table.insert(A.repeatable[q.cadence],q) end
        end
    end
    for _,q in ipairs(A.repeatable[kind]) do
        if not seen[q.id] and Q.allowed(c,q) and (q.min or 0)<=(c.level or 0) and (not q.max or q.max==0 or q.max>=(c.level or 0)) then
            local r=Q.qrow(ctx,q,(q.zone or "Check zone").."  •  "..(q.starter or "Check availability"),Q.lv(q),"Check giver")
            r.verdict=nil
            r.extra="Availability unknown. Earlier completion is not evidence for this reset.\n"..r.note.."  •  #"..q.id.."\nClick for details. Right-click toggles My route."
            list[#list+1]=r
        end
    end
    local reset=expiry(kind,now)
    return list,(reset and ("Reset in "..J.duration(reset-now)) or "Reset unavailable").."   •   Verify availability and events in game.","No matching repeatable quests in this record."
end
function A.today(c,mode)
    if mode==2 or mode==3 then return review(c,mode==2 and "daily" or "weekly") end
    local now=J.clock()
    local list={}
    if mode==4 then
        for _,v in ipairs(c.fabTurnins or {}) do
            local r=Q.qrow(Q.context(c),Q.quest(Q.context(c),v.id),date("%d %b   %H:%M",v.at),v.cycle or "Quest","Turned in")
            r.extra="Recorded turn-in  •  "..r.note.."  •  #"..v.id.."\nClick for current quest details."
            r.verdict=nil
            r.name=v.title or r.name;list[#list+1]=r
        end
        return list,"Last 180 turn-ins observed on this character since installation.","Turn in a quest to start recording this journal."
    end
    local urgent={}
    for id,a in pairs(ForeverAccountBookDB.characters) do
        local done=0
        for _,v in ipairs(a.active or {}) do if v.done then done=done+1 end end
        local n,first=0,nil
        for _,v in ipairs(a.lockouts or {}) do
            if v.reset and v.reset>now then n=n+1;first=math.min(first or v.reset,v.reset) end
        end
        local function visit(t,m) return function() ns.VisitCharacter(id,t,m) end end
        local count=0
        for _,v in ipairs(a.fabTurnins or {}) do if key(v.at)==key(now) then count=count+1 end end
        local r=row(a.name or "Character",count.." turn-ins today   •   "..n.." lockouts   •   "..(a.updated and date("%d %b %H:%M",a.updated) or "No scan"),
            "Lv "..(a.level or "?"),done>0 and done.." ready" or "Inspect",visit(done>0 and 36 or 1,done>0 and 4 or 1),133741)
        r.verdict=done>0 and "Upgrade" or nil;r.rank=(a==c and 1000 or 0)+done
        list[#list+1]=r
        if first then
            local m=row((a.name or "Character").."  •  Lockout",date("%d %b %H:%M",first),"Next reset",J.duration(first-now),visit(10),134344)
            m.when=first;urgent[#urgent+1]=m
        end
        local mail=a.trade and a.trade.mail
        local earliest
        for _,v in ipairs(mail and mail.rows or {}) do
            if v.expires and v.expires>now and v.expires<now+172800 and ((v.money or 0)>0 or #(v.items or {})>0) then
                earliest=math.min(earliest or v.expires,v.expires)
            end
        end
        if earliest then
            local m=row((a.name or "Character").."  •  Mail","Recorded valuables. Revisit the mailbox.","Expires",J.duration(earliest-now),visit(22,1),133633)
            m.when=earliest;urgent[#urgent+1]=m
        end
    end
    table.sort(list,function(a,b) return a.rank>b.rank or a.rank==b.rank and a.name<b.name end)
    table.sort(urgent,function(a,b) return a.when<b.when end)
    for i=1,math.min(3,#urgent) do table.insert(list,i,urgent[i]) end
    for i=4,#urgent do list[#list+1]=urgent[i] end
    return list,"Today uses the client calendar. Offline characters show their last scan."
end

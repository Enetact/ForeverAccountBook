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
function A.turnin(c,id,now)
    if not c or c~=J.player() or not valid(id) or id<1 or not valid(now) then return end
    local live
    for _,v in ipairs(c.active or {}) do if v.id==id then live=v;break end end
    local q=ns.QuestIndex[id]
    local kind=cycle(q,live)
    local list=c.fabTurnins or {}
    if list[1] and list[1].id==id and now==list[1].at then return end
    local mark={id=id,at=now,cycle=kind,untilTime=expiry(kind,now),title=live and live.title or q and q.name}
    table.insert(list,1,mark);if #list>180 then table.remove(list) end
    c.fabTurnins=list
    local s=A.runs[c]
    if s then s.quests=s.quests+1 end
end
local function rate(xp,elapsed)
    if elapsed and elapsed>=60 and valid(xp) then return math.floor(xp*3600/elapsed+.5) end
end
local function speed(v) return v and v.." XP/h" or "Measuring" end
local function elapsed(s,now) return math.max(0,(now or J.clock())-s.start) end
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
    if not s or j.start~=s.start then
        s={start=j.start,level=c.level,lastLevel=c.level,lastAt=now,base=j.gained or 0,quests=0,
            xp=0,deaths=0,areas={},blocks={},area=c.zone}
        A.runs[c]=s
    end
    if now<s.lastAt then return end
    if c.level>s.lastLevel+1 or c.level<s.lastLevel then s.incomplete=true end
    if c.level>s.lastLevel and not s.lastCap then s.incomplete=true end
    if c.level~=s.lastLevel or not s.lastCap then
        s.lastCap=valid(c.xpMax) and c.xpMax>0 and c.xpMax or nil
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
    local index=math.floor(elapsed(s,now)/300)
    if gain>0 then s.blocks[index]=(s.blocks[index] or 0)+gain end
    for k in pairs(s.blocks) do if k<index-29 then s.blocks[k]=nil end end
    if elapsed(s,now)>=60 or s.xp>0 or s.quests>0 then
        c.paceLog=c.paceLog or {}
        upsert(c.paceLog,{start=s.start,at=now,xp=s.xp,level=s.level,finish=c.level,quests=s.quests,
            seconds=elapsed(s,now),net=s.net,deaths=s.deaths,incomplete=s.incomplete})
    end
end
function A.pace(c)
    local s=currentRun(c)
    local j=s and J.sessions[c]
    -- The XP reset can arrive before its new level. Wait for a single
    -- coherent sample before projecting the next level from these values.
    if j and j.level==c.level and j.x and c.xp and c.xp<j.x then return nil,nil,nil end
    local remaining=c.level and c.level<60 and c.xpMax and c.xpMax>0 and c.xp and math.max(0,c.xpMax-c.xp)
    local v=s and not s.incomplete and rate(s.xp,elapsed(s)) or nil
    local eta=remaining and v and v>0 and math.ceil(remaining*3600/v) or nil
    return v,eta,remaining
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
            list[2]=row("Session pace",s.xp.." XP over "..J.duration(elapsed(s)).." including downtime.",s.incomplete and "Partial" or "Observed",s.incomplete and "Unknown" or speed(v),go(51,2),134939)
            list[3]=row("Rested experience","Reported bonus pool. It can change during the session.","Last scan",c.rested and c.rested.." XP" or "Unknown",go(9),132341)
            list[4]=row("Quest turn-ins",s.quests.." this session   •   "..s.deaths..(s.deaths==1 and " death" or " deaths"),"Wallet",J.money(s.net),go(50,4),134400)
            list[5]=row("Compare places","Compare XP gained and time in each observed zone.","Session","Zones",go(51,3),134269)
        else
            list[2]=row("Archived character","Visit Sessions to inspect recorded experience.","History","Sessions",go(51,2),134939)
        end
        return list,"Estimates use elapsed play time. Reloading starts a new session."
    elseif mode==2 then
        for _,h in ipairs(c.paceLog or {}) do
            local r=row(date("%d %b   %H:%M",h.start).."  •  Lv "..h.level.." to "..h.finish,
                h.xp.." XP   •   "..h.quests..(h.quests==1 and " turn-in" or " turn-ins").."   •   "..h.deaths..(h.deaths==1 and " death" or " deaths").."   •   "..J.money(h.net),J.duration(h.seconds),
                h.incomplete and "Partial" or h.seconds<60 and "Short" or speed(rate(h.xp,h.seconds)),nil,134939)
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

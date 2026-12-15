-- Journey owns visit and encounter boundaries. Store only observed personal
-- changes on its bounded attempt records. No names of other players or combat log.
local _,ns=...
local J,G,R=ns.Journey,ns.Gear,ns.RaidNight
local P={revision=0}
ns.PullSummary=P
local visit,seen,baseline,pending
local function live(c)
    local s=c and c==J.player() and J.sessions[c]
    return s and s.run
end
local function elapsed(e)
    if e and e.start and e.finish and e.finish>=e.start then return e.finish-e.start end
end
function P.locked()
    if R.paused() then return true end
    if IsEncounterInProgress then
        local ok,active=pcall(IsEncounterInProgress)
        if not ok or (issecretvalue and issecretvalue(active)) or active then return true end
    end
    return false
end
-- Counts are observations in this visit. Do not assume a missing end is a wipe,
-- or count an untimed kill after a late join as a first-pull victory.
local function totals(t)
    local a={active=false,name="",boss="",kills=0,attempts=0,firsts=0,failed=0,unknown=0,
        seconds=0,elapsed=0,deaths=0,timed=0,limited=false}
    if not t then return a end
    a.name=t.name or ""
    a.deaths=t.deaths or 0
    a.limited=t.encountersLimited or false
    if t.start then a.elapsed=math.max(0,(t.finish or J.clock())-t.start) end
    local known={}
    for _,e in ipairs(t.encounters or {}) do
        local key=e.name
        a.boss=key
        a.attempts=a.attempts+1
        if e.result=="Kill" then
            a.kills=a.kills+1
            if not known[key] and elapsed(e) then a.firsts=a.firsts+1 end
        elseif e.result=="Failed" then a.failed=a.failed+1
        else a.unknown=a.unknown+1 end
        known[key]=true
        local d=elapsed(e)
        if d then a.timed=a.timed+1;a.seconds=a.seconds+d end
    end
    return a
end
function P.summary()
    local t=live(J.player())
    local a=totals(t)
    a.active=t~=nil
    return a
end

-- Resolve the small planner list once, outside combat. Include personal raid
-- targets at capture time, keeping only a bounded number of IDs in memory.
local catalog={}
local function loadItems(c)
    if not c or catalog[1] or P.locked() then return end
    for _,v in ipairs(ns.Planner.consumables(c)) do
        catalog[#catalog+1]=v.id
    end
end
local function itemCounts(c)
    local readCount=C_Item and C_Item.GetItemCount or GetItemCount
    if not readCount then return end
    local counts,count={},0
    local function include(id)
        if counts[id] or count>=48 then return end
        local n=G.read(readCount,id,false)
        if type(n)=="number" and n>=0 and n<1e7 then
            counts[id]=n
            count=count+1
        end
    end
    for _,id in ipairs(catalog) do include(id) end
    local night=R.active(c)
    for id in pairs(night and night.pack and night.pack.items or {}) do include(id) end
    return counts
end
local function gear()
    if not GetInventoryItemDurability or not GetInventoryItemID then return end
    local list={}
    for slot=1,18 do
        local id=G.read(GetInventoryItemID,"player",slot)
        if type(id)=="number" and id>0 then
            local a,b=G.read(GetInventoryItemDurability,slot)
            if type(a)=="number" and type(b)=="number" and b>0 and a>=0 and a<=b then
                list[slot]={id=id,pct=a/b}
            end
        end
    end
    return list
end
local function snapshot(c,t,e)
    return {event=e,deaths=t.deaths,items=itemCounts(c),gear=gear()}
end
local function compare(c,t,first)
    local a={}
    if first.deaths and t.deaths and t.deaths>=first.deaths then a.deaths=t.deaths-first.deaths end
    local last=itemCounts(c)
    local changes={}
    if last and first.items then
        for id,v in pairs(first.items) do
            if last[id] then
                a.counted=(a.counted or 0)+1
                a.net=(a.net or 0)+last[id]-v
                if last[id]~=v then changes[#changes+1]={id=id,n=last[id]-v} end
            end
        end
    end
    if #changes>0 then
        table.sort(changes,function(x,y) return x.id<y.id end)
        -- Keep a short tooltip. The net above includes every known pair.
        if #changes>6 then
            a.more=#changes-6
            for i=#changes,7,-1 do changes[i]=nil end
        end
        a.changes=changes
    end
    local after=gear()
    if first.gear and after then
        local low,now
        for slot,v in pairs(first.gear) do
            local w=after[slot]
            if w and w.id==v.id then
                low=math.min(low or 1,v.pct)
                now=math.min(now or 1,w.pct)
                a.slots=(a.slots or 0)+1
            end
        end
        if low then
            a.before=math.floor(low*100+.5)
            a.after=math.floor(now*100+.5)
        end
    end
    -- A vendor quote is for all repairs. Never attribute the price to one pull.
    if c.repairAt and c.repairAt<=t.start and t.start-c.repairAt<=3600 and c.repair then
        a.quote=c.repair;a.quotedAt=c.repairAt
    end
    return a
end
local function showPending()
    if not pending or P.locked() then return end
    local e=pending
    pending=nil
    local c=J.player()
    if live(c)==visit and e.finish and J.clock()-e.finish<=60 and P.changed then P.changed(e,c.pullAuto==true) end
end
local function retryPending()
    -- The encounter-end notification can precede the client unlocking the UI.
    -- Retry once, never poll or revive an older recap over a newer fight.
    if pending and C_Timer and C_Timer.After then
        local expected=pending
        C_Timer.After(.4,function()
            if pending==expected then ns.Trap("Pull recap",showPending) end
        end)
    end
end
function P.observe(c,t,event)
    if not t or t~=live(c) or (event~="ENCOUNTER_START" and event~="ENCOUNTER_END" and event~="BOSS_KILL") then return end
    if visit~=t then visit,seen,baseline,pending=t,{},nil,nil end
    for _,e in ipairs(t.encounters or {}) do
        if seen[e]~=e.result then
            P.revision=P.revision+1
            seen[e]=e.result
            if e.result=="Started" then
                pending=nil
                if P.close then P.close() end
                baseline=snapshot(c,t,e)
            elseif e.finish then
                if baseline and baseline.event==e then
                    e.personal=compare(c,t,baseline)
                    baseline=nil
                end
                if not baseline then pending=e end
            end
        end
    end
    showPending()
end

-- Newest first, reusing the existing 60-visit / 80-attempt limits.
local function same(a,b)
    return a.t.name==b.t.name and a.e.name==b.e.name and
        (not a.e.id or not b.e.id or a.e.id==b.e.id) and a.e.difficulty==b.e.difficulty
end
function P.list(c,filter)
    local out={}
    if not c or c~=J.player() then return out end
    local function add(t)
        local events=t.encounters or {}
        for i=#events,1,-1 do
            local e=events[i]
            local v={t=t,e=e,seconds=elapsed(e),result=e.result=="Started" and "Unresolved" or e.result,at=e.finish or e.start}
            if not filter or same(filter,v) then out[#out+1]=v end
        end
    end
    local current=live(c)
    if current then add(current) end
    for _,t in ipairs(c.visits or {}) do if t~=current then add(t) end end
    return out
end
function P.detail(list,index)
    local v=list[index]
    if not v then return end
    local a={current=v,attempt=0,history={},total=totals(v.t),bossSeconds=0,bossTimed=0}
    -- Restrict to evidence available by the selected attempt, never future kills.
    for i=index,#list do
        local w=list[i]
        if same(v,w) then
            if w.result=="Kill" and w.seconds then
                if i>index then a.priorBest=math.min(a.priorBest or w.seconds,w.seconds) end
                a.best=math.min(a.best or w.seconds,w.seconds)
            end
            if v.t==w.t then
                a.attempt=a.attempt+1
                if w.seconds then a.bossSeconds=a.bossSeconds+w.seconds;a.bossTimed=a.bossTimed+1 end
                if #a.history<5 then a.history[#a.history+1]=w end
                if i>index and not a.previous then
                    a.previous=w
                    if w.e.finish and v.e.start and v.e.start>=w.e.finish then a.gap=v.e.start-w.e.finish end
                    if w.seconds and v.seconds then a.change=v.seconds-w.seconds end
                end
            else
                if not a.lastVisit then a.lastVisit=w end
                if v.at and w.at and v.at-w.at>=604800 and v.at-w.at<1209600 and not a.priorWeek then
                    a.priorWeek=w
                end
            end
        end
    end
    a.record=v.result=="Kill" and v.seconds and a.priorBest and v.seconds<a.priorBest
    return a
end
function P.note(v,s)
    if not v or P.locked() then return false end
    for _,w in ipairs(P.list(J.player())) do
        if w.t==v.t and w.e==v.e then
            local clean=R.clean(s,160)
            w.e.pullNote=clean~="" and clean or nil
            return true
        end
    end
    return false
end

local events=CreateFrame("Frame")
for _,event in ipairs({"PLAYER_ENTERING_WORLD","PLAYER_LOGIN","PLAYER_LEAVING_WORLD","PLAYER_LOGOUT",
                        "PLAYER_REGEN_DISABLED","PLAYER_REGEN_ENABLED","ENCOUNTER_END"}) do
    pcall(events.RegisterEvent,events,event)
end
events:SetScript("OnEvent",function(_,event)
    if event=="PLAYER_LOGOUT" or event=="PLAYER_LEAVING_WORLD" or event=="PLAYER_REGEN_DISABLED" then
        pending=nil
        if event=="PLAYER_LEAVING_WORLD" then baseline=nil end
        if event=="PLAYER_LOGOUT" then visit,seen,baseline=nil,nil,nil end
        if P.close then ns.Trap("Pull window",P.close) end
    elseif event=="PLAYER_REGEN_ENABLED" or event=="ENCOUNTER_END" then
        ns.Trap("Pull recap",showPending)
        retryPending()
        if event=="PLAYER_REGEN_ENABLED" then ns.Trap("Pull supplies",loadItems,J.player()) end
    else
        ns.Trap("Pull supplies",loadItems,J.player())
    end
end)

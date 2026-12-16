-- In-memory session, bounded visit summaries, local notices. No chat/network sends.
local _,ns=...
local G=ns.Gear
local J={notices={},announced={},pending={},sessions={}}
ns.Journey=J
function J.clock() return G.read(GetServerTime) or time() end
function J.player()
    local db=ForeverAccountBookDB
    return db and db.characters and db.characters[ns.key]
end
function J.opts() return ForeverAccountBookDB and ForeverAccountBookDB.ui or {} end
function J.setting(k,default)
    local value=J.opts()[k]
    if value==nil then return default end
    return value
end
function J.money(v)
    if not v then return "Unknown" end
    local n=math.abs(v)
    return (v<0 and "-" or "")..string.format("%dg %02ds %02dc",math.floor(n/10000),math.floor(n/100)%100,n%100)
end
function J.duration(s)
    s=math.max(0,math.floor(s or 0))
    if s>=86400 then return math.floor(s/86400).."d "..math.floor(s%86400/3600).."h" end
    if s>=3600 then return math.floor(s/3600).."h "..math.floor(s%3600/60).."m" end
    return math.floor(s/60).."m "..(s%60).."s"
end
function J.here(c)
    local zone=(c.zone or ""):lower()
    if zone=="" then return end
    for _,d in ipairs(ns.LootData or {}) do
        if d.name:lower()==zone then return d end
    end
end
function J.free(c)
    if c.bagFree then return c.bagFree-(c.keySlots or 0)+(c.keysUsed or 0) end
end
function J.tracked(c,id)
    for i,g in ipairs(c.goals or {}) do if g.kind=="item" and g.id==id then return i end end
end
J.types={"Level","Talent","Gear","Goal","Dungeon","Bags","Repair","Mail","Currency","Reputation","Quest","Craft","Lockout","Timer"}
function J.notify(kind,text,key)
    local o=J.opts()
    if o["mute"..kind] or o.notices=="Off" then return end
    local now=J.clock()
    if key and J.announced[key] and (not o.repeatAlerts or now-J.announced[key]<60) then return end
    if key then J.announced[key]=now end
    local c=J.player()
    if ns.Inbox then ns.Inbox.capture(c,kind,text,now) end
    local r={name=kind,note=text,kind=date("%H:%M",now),value="Review"}
    table.insert(J.notices,1,r)
    if #J.notices>30 then table.remove(J.notices) end
    if ns.Inbox and ns.Inbox.silent(c,kind,now) then return end
    if #J.pending<6 then J.pending[#J.pending+1]=r end
end
function J.flush()
    if G.read(InCombatLockdown) then return end
    local o=J.opts()
    while #J.pending>0 do
        local v=table.remove(J.pending,1)
        if not o["mute"..v.name] and o.notices~="Off" and not (ns.Inbox and ns.Inbox.silent(J.player(),v.name,J.clock())) then
            if o.notices=="Chat" then print("|cff7ce6c7AccountBook|r  "..v.note)
            elseif o.notices~="Journal" and ns.Toast then ns.Toast(v.name,v.note) end
            if o.sound and PlaySound and SOUNDKIT then G.read(PlaySound,SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON) end
        end
    end
end
local function measure(t,c,s,now)
    t.elapsed=math.max(0,now-t.start)
    t.gold=t.gold or s.currentMoney
    t.realStart=t.realStart or s.currentReals
    t.net=s.currentMoney and t.gold and s.currentMoney-t.gold
    t.xp=s.gained-t.base
    t.reals=s.currentReals and t.realStart and s.currentReals-t.realStart
    t.rate=t.elapsed>=30 and math.floor(t.xp*3600/t.elapsed) or nil
end
local function finish(c,s,now)
    local t=s.run
    if not t then return end
    measure(t,c,s,now)
    s.run=nil
    if t.elapsed<5 and t.kills==0 and not (t.encounters and t.encounters[1]) and not t.loot[1] then return end
    c.visits=c.visits or {}
    t.finish=now
    table.insert(c.visits,1,t)
    if #c.visits>60 then table.remove(c.visits) end
end
local function instance(c,s,now)
    local inside,kind=G.read(IsInInstance)
    if inside==nil then return end
    local name=inside and (kind=="party" or kind=="raid") and (G.read(GetInstanceInfo) or c.zone)
    if not name or (s.run and s.run.name~=name) then finish(c,s,now) end
    if name and not s.run then
        s.run={name=name,level=c.level,start=now,base=s.gained,deaths=0,kills=0,bosses={},loot={}}
        J.notify("Dungeon",name.."  •  Open the run guide for targets.","enter"..name)
    end
    if s.run then
        local party=G.read(GetNumGroupMembers)
        if type(party)=="number" and party>=0 and party<=40 then
            local count=math.max(party,1)
            s.run.smallest=math.min(s.run.smallest or count,count)
            s.run.largest=math.max(s.run.largest or count,count)
        end
        s.run.endLevel=c.level
        measure(s.run,c,s,now)
    end
end
local function noticeChanges(s,c)
    local level=c.level or 0
    if s.level and level>s.level then
        local message="Level "..level.."  •  Review new equipment and enchants"
        local rows=ns.UpgradeRows(c,2)
        for _,r in ipairs(rows) do
            local source=G.sources()[r.id]
            if source and (source.item.level or 0)==level then message="Level "..level.."  •  "..r.name;break end
        end
        J.notify("Level",message,"level"..level)
    end
    local talent=c.talents
    if talent and talent.points then
        local key=(talent.group or 0).." / "..table.concat(talent.points,"/")
        if s.split and s.split~=key then J.notify("Talent",G.talentLabel(c,true),"spec"..key) end
        s.split=key
    end
    if c.bags and c.bags~=s.bags then
        local counts,new={},{}
        for _,v in ipairs(c.bags) do counts[v.id]=(counts[v.id] or 0)+v.count end
        if s.counts then
            for id,n in pairs(counts) do
                if (s.counts[id] or 0)<n then new[id]=true end
            end
        end
        if next(new) and not J.opts().muteGear then
            for _,r in ipairs(ns.UpgradeRows(c,1)) do
                if new[r.id] then J.notify("Gear","In bags  •  "..r.name,"gear"..r.id);break end
            end
        end
        s.bags=c.bags;s.counts=counts
    end
    if (J.free(c) or 99)<5 then J.notify("Bags","Only "..J.free(c).." free general bag slots.","bags") end
    if c.durability and c.durability<=.25 then J.notify("Repair","Equipment at "..math.floor(c.durability*100).."% durability.","repair") end
    local inv=G.inventory(c).quantities
    for _,goal in ipairs(c.goals or {}) do
        local held=inv[goal.id]
        local amount=goal.kind=="item" and held and held.gear+held.bags+held.bank or
                     goal.kind=="currency" and goal.id==3469 and c.reals
        if amount and amount>=goal.qty then
            local currency=goal.kind=="currency"
            J.notify(currency and "Currency" or "Goal","Goal reached  •  "..(currency and "Reals" or G.title({id=goal.id})),goal.kind..goal.id.."/"..goal.qty)
        end
    end
    for _,v in ipairs(c.reps or {}) do
        if s.ranks[v.name] and v.reaction and v.reaction>s.ranks[v.name] then
            J.notify("Reputation",v.name.."  •  "..(v.standing or "Rank improved"),v.name..v.reaction)
        end
        s.ranks[v.name]=v.reaction
    end
    for _,q in ipairs(c.active or {}) do
        if s.quests[q.id]==false and q.done then J.notify("Quest","Ready to turn in  •  "..q.title,"quest"..q.id) end
        s.quests[q.id]=q.done or false
    end
end
-- UnitLevel, UnitXP and UnitXPMax don't always change in a single event.
-- xLevel belongs to the last accepted XP pair, while level tracks notices.
local function experience(s,c,now,recent)
    if s.xAt and now<s.xAt then return end
    s.xAt=now
    local level,x,cap=c.level,c.xp,c.xpMax
    local function baseline()
        s.xLevel,s.x,s.cap=level,x,cap
        s.xPending,s.xMissing,s.xCapPending=nil,nil,nil
    end
    local function gap()
        if not s.xMissing then s.xGaps=(s.xGaps or 0)+1 end
        s.xLevel,s.x,s.cap=nil,nil,nil
        s.xPending,s.xMissing,s.xCapPending=nil,true,nil
    end
    if not level or level<1 or (recent and recent.levelMissing) then gap();return end
    if level>=60 then
        if s.xLevel and level==60 and s.xLevel==59 then
            s.gained=s.gained+s.cap-s.x
        elseif s.xLevel and level~=s.xLevel then gap() end
        x,cap=0,0
        baseline()
        return
    end
    -- Never combine the last saved XP value with the current scan's cap.
    if (recent and recent.xpMissing) or not x or not cap or cap<=0 or x<0 then
        gap()
        return
    end
    -- A full old bar can precede the XP reset. Never use it as a baseline.
    if x>=cap then
        s.xPending=s.xPending or now
        if not s.xLevel or now-s.xPending>=5 then gap() end
        return
    end
    if not s.xLevel then baseline();return end
    local step=level-s.xLevel
    if step<0 or step>1 then gap();baseline();return end
    local stale=step==0 and (x<s.x or cap~=s.cap and not s.xCapPending)
        or step==1 and (x==s.x and x>0 or cap==s.cap and x>=s.x)
    if stale then
        s.xPending=s.xPending or now
        if now-s.xPending>=5 then gap();baseline() end
        return
    end
    -- The reset and level can agree before the new XP maximum arrives.
    -- A provisional maximum never drives an ETA or another rollover.
    if step==1 and s.xCapPending then gap();baseline();return end
    local pending=cap==s.cap and (step==1 or s.xCapPending)
    s.gained=s.gained+x-s.x+(step==1 and s.cap or 0)
    baseline()
    s.xCapPending=pending
end
function J.observe(c,now,flags,recent)
    local s=J.sessions[c]
    if not s then
        s={start=now,base=0,gained=0,deaths=0,ranks={},quests={},resets={}}
        J.sessions[c]=s
    end
    if recent then
        s.currentMoney=recent.money
        if recent.wallet then s.currentReals=recent.reals end
    else s.currentMoney,s.currentReals=c.money,c.reals end
    experience(s,c,now,recent)
    measure(s,c,s,now)
    instance(c,s,now)
    if (s.level and c.level and c.level>s.level) or not flags or flags.all or flags.bags or flags.gear or flags.talents or flags.rep or flags.quests or flags.wallet then
        noticeChanges(s,c)
    end
    s.level=c.level
    for id,reset in pairs(s.resets) do
        if reset<=now then J.notify("Lockout",id.."  •  Recorded reset time reached.",id..reset);s.resets[id]=nil end
    end
    for _,r in ipairs(c.lockouts or {}) do if r.reset>now then s.resets[r.name]=r.reset end end
    if ns.RefreshCompanion then ns.RefreshCompanion() end
    J.flush()
end
function J.trade(c)
    local t=c.trade or {}
    local now=J.clock()
    for _,m in ipairs(t.mail and t.mail.rows or {}) do
        if (m.money>0 or #m.items>0) and m.expires>now and m.expires-now<172800 then
            J.notify("Mail",c.name.."  •  Valuables expire within 48 hours.","mail"..c.name)
        end
    end
    if t.plan and next(t.plan) and ns.TradeRows then
        local rows=ns.TradeRows(c,"materials")
        if #rows>0 then
            for _,r in ipairs(rows) do if r.value~="Covered" then return end end
            J.notify("Craft","Recorded materials covered. Verify recipes.","craft")
        end
    end
end
local function record(frame,event,a,b,arg3,arg4,success,classFile)
    local c=J.player()
    local s=c and J.sessions[c]
    if not s then return end
    local t=s.run
    if event=="PLAYER_LOGOUT" then finish(c,s,J.clock())
    elseif event=="PLAYER_DEAD" then s.deaths=s.deaths+1;if t then t.deaths=t.deaths+1 end
    elseif event=="PLAYER_REGEN_ENABLED" then J.flush()
    elseif ns.Encounters then
        if t then
            local before=t.receipts and #t.receipts or 0
            ns.Encounters.record(c,t,event,a,b,arg3,arg4,success,classFile)
            if ns.RaidSocial and before<#(t.receipts or {}) then ns.RaidSocial.milestone("loot") end
            if ns.RaidSocial and event=="BOSS_KILL" then ns.RaidSocial.milestone("kill") end
            if ns.PullSummary then ns.Trap("Pull recap",ns.PullSummary.observe,c,t,event) end
            if ns.RaidNight and ns.RaidNight.active(c) and
                (event~="ENCOUNTER_LOOT_RECEIVED" or before~=#(t.receipts or {}) or t.receiptsLimited) then
                ns.Trap("Raid journal",ns.RaidNight.observe,c,{event=true})
                if not ns.RaidNight.paused() then ns.Trap("Raid journal display",ns.RaidNight.refresh) end
            end
        end
    elseif t and (event=="BOSS_KILL" or event=="ENCOUNTER_END") then
        if issecretvalue and (issecretvalue(b) or issecretvalue(success)) then return end
        if type(b)=="string" and (event=="BOSS_KILL" or success==1) and not t.bosses[b] then
            t.kills=t.kills+1;t.bosses[b]=J.clock()-t.start
        end
    elseif t and event=="ENCOUNTER_LOOT_RECEIVED" then
        local who=select(1,success)
        if issecretvalue and (issecretvalue(b) or issecretvalue(who)) then return end
        if type(b)=="number" and type(who)=="string" and who==c.name and #t.loot<60 then
            t.loot[#t.loot+1]=b
        end
    end
    if not G.read(InCombatLockdown) and ns.RefreshCompanion then ns.RefreshCompanion() end
end
local evt=CreateFrame("Frame")
for _,e in ipairs({"BOSS_KILL","ENCOUNTER_START","ENCOUNTER_END","ENCOUNTER_LOOT_RECEIVED","PLAYER_DEAD","PLAYER_REGEN_ENABLED","PLAYER_LOGOUT"}) do
    pcall(evt.RegisterEvent,evt,e)
end
evt:SetScript("OnEvent",ns.Guard("Dungeon session",record))

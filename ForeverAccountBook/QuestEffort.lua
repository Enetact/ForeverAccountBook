-- Work left on one quest. Only a named solo XP event can teach us mob XP.
-- Never convert unclassified XP gains, vendor items or loot chat into kills.
local _,ns=...
local F={};ns.QuestEffort=F
local J,read=ns.Journey,ns.Gear.read
local ceil,max=math.ceil,math.max
local function integer(v)
    return type(v)=="number" and v>=0 and v<10000000 and v==math.floor(v)
end
local function remaining(o,a,i)
    if not integer(o.count) or o.count<1 then return end
    if not a then return o.count end
    if a.done then return 0 end
    local k=o.line or i
    local text=a.objectives and a.objectives[k]
    if type(text)=="string" and text:sub(1,3)=="[+]" then return 0 end
    local counts=a.counts and a.counts[k]
    local have,need
    if type(counts)=="table" then have,need=counts.have,counts.need
    elseif type(text)=="string" then
        local x,y=text:match("(%d+)%s*/%s*(%d+)")
        have,need=tonumber(x),tonumber(y)
    end
    -- A different requirement can mean the client reordered the lines.
    if integer(have) and need==o.count and have<=need then return need-have end
end

-- Session memory only. Distinct creatures, character levels, maps and
-- rest states cannot share observations. Reopening a corpse adds no samples.
local session
local function observations(c,create)
    if not c or c~=J.player() or not integer(c.level) or c.level<1 or c.level>=60 or
       read(IsInGroup)~=false or read(IsInInstance)~=false or read(UnitLevel,"player")~=c.level then return end
    local map=read(C_Map and C_Map.GetBestMapForUnit,"player")
    local rest=read(GetRestState)
    if not integer(map) or map<1 or (rest~=1 and rest~=2) then return end
    if not session or session.c~=c or session.level~=c.level or session.map~=map or session.rest~=rest then
        if not create then return end
        session={c=c,level=c.level,map=map,rest=rest,kills={},byGUID={}}
    end
    return session
end
-- Match the client's own format, never a hardcoded language, quest reward
-- message or party bonus. Unsupported formats yield no estimate.
local function reward(format,text,target)
    if (issecretvalue and issecretvalue(format)) or type(format)~="string" then return end
    local pattern=format:gsub("%%[1-4]%$","%%"):gsub("(%W)","%%%1")
    pattern=pattern:gsub("%%%%s","(.-)",1):gsub("%%%%d","(%%d+)",1):gsub("%%%%[sd]",".-")
    local who,n=text:match("^"..pattern.."$")
    if who==target and n then return tonumber(n) end
end
local function record(c,text)
    if (issecretvalue and issecretvalue(text)) or type(text)~="string" or #text>512 or
        read(UnitIsDead,"target")~=true then return end
    local guid=read(UnitGUID,"target")
    local id=type(guid)=="string" and tonumber((guid:match("^Creature%-[^%-]+%-[^%-]+%-[^%-]+%-[^%-]+%-(%d+)%-")))
    local name=read(UnitName,"target")
    if not integer(id) or id==0 or type(name)~="string" or name=="" then return end
    local xp=reward(COMBATLOG_XPGAIN_FIRSTPERSON,text,name) or reward(COMBATLOG_XPGAIN_EXHAUSTION1,text,name)
        or reward(COMBATLOG_XPGAIN_EXHAUSTION2,text,name)
    if not integer(xp) or xp==0 then return end
    local s=observations(c,true)
    if not s or s.byGUID[guid] then return end
    local v={id=id,name=name,guid=guid,xp=xp,at=J.clock(),wanted={}}
    for _,a in ipairs(c.active or {}) do
        local q=ns.QuestIndex[a.id]
        for i,o in ipairs(q and q.objectives or {}) do
            if o.kind=="item" and o.id and (remaining(o,a,i) or 0)>0 then v.wanted[o.id]=true end
        end
    end
    if #s.kills>=100 then s.byGUID[table.remove(s.kills,1).guid]=nil end
    s.kills[#s.kills+1]=v;s.byGUID[guid]=v;s.summary=nil
end
local function inspect(c)
    if not session then return end
    local s=observations(c)
    if not s then return end
    local count=read(GetNumLootItems)
    if not integer(count) or count<1 or count>100 then return end
    local sample,drops=nil,{}
    for i=1,count do
        local guid,n,second=read(GetLootSourceInfo,i)
        local v=s.byGUID[guid]
        -- Ignore multi-source loot windows, secret values and unreadable slots.
        if not v or v.drops or second or (sample and sample~=v) or J.clock()-v.at>120 then return end
        sample=v
        local link=read(GetLootSlotLink,i)
        local id=type(link)=="string" and tonumber((link:match("item:(%d+)")))
        if id then
            if not integer(n) or n==0 then return end
            if v.wanted[id] then drops[id]=(drops[id] or 0)+n end
        else
            local kind=read(GetLootSlotType,i)
            if not kind or (kind~=LOOT_SLOT_MONEY and kind~=LOOT_SLOT_CURRENCY) then return end
        end
    end
    sample.drops=drops;s.summary=nil
end
local f=CreateFrame("Frame")
for _,evt in ipairs({"CHAT_MSG_COMBAT_XP_GAIN","LOOT_READY","LOOT_OPENED","PLAYER_ENTERING_WORLD","PLAYER_LEVEL_UP"}) do
    pcall(f.RegisterEvent,f,evt)
end
f:SetScript("OnEvent",function(_,event,...)
    if event=="CHAT_MSG_COMBAT_XP_GAIN" then ns.Trap("Quest XP",record,J.player(),...)
    elseif event=="LOOT_READY" or event=="LOOT_OPENED" then ns.Trap("Quest drops",inspect,J.player())
    else session=nil end
end)

local function samples(c)
    local s=session and observations(c)
    if not s then return {} end
    if s.summary then return s.summary end
    local byID,prev={}
    for _,v in ipairs(s.kills) do
        local x=byID[v.id] or {name=v.name,total=0,n=0,gaps={},items={}}
        byID[v.id]=x;x.total=x.total+v.xp;x.n=x.n+1
        if prev and prev.id==v.id then
            local delta=v.at-prev.at
            if delta>=2 and delta<=120 then x.gaps[#x.gaps+1]=delta end
        end
        prev=v
        if v.drops then
            for item in pairs(v.wanted) do
                local r=x.items[item] or {count=0,hits=0,seen=0}
                x.items[item]=r;r.seen=r.seen+1
                if v.drops[item] then r.count=r.count+v.drops[item];r.hits=r.hits+1 end
            end
        end
    end
    for _,x in pairs(byID) do table.sort(x.gaps) end
    s.summary=byID
    return byID
end
local function source(data,item)
    local mob,sample
    for id,x in pairs(data) do
        local r=x.items[item]
        if r and r.seen>=5 and r.hits>=2 then
            if mob then return end -- Multiple sources need a choice of camp.
            mob,sample=id,r
        end
    end
    return mob,sample
end

-- A nil active row requests a full preview. A scenario applies only to
-- a single unsourced item objective. It adds no measured XP or kill time.
function F.estimate(c,q,active,rate,camp)
    local r={groups={},detail="Check objectives"}
    if not q or (active and active.id and active.id~=q.id) then return r end
    if active and active.done then r.detail="Ready to turn in";return r end
    local data=samples(c)
    local lines,items,info={},{},{}
    local known=true
    local function need(id,n)
        local g=r.groups[id] or {kills=0}
        g.kills=max(n,g.kills);r.groups[id]=g
    end
    for i,o in ipairs(q.objectives or {}) do
        local n=remaining(o,active,i)
        lines[o.line or i]=true
        local here=not camp or (not o.legacy and (ns.RouteSolver.distance(camp,o) or math.huge)<=25)
        if here and not n then known=false
        elseif here and n>0 then
            -- A preview in another zone cannot inherit this camp's samples.
            if session and o.map and o.map~=session.map then data={} end
            if not integer(o.id) or o.id==0 then known=false
            elseif o.kind=="monster" then need(o.id,n)
            elseif o.kind=="item" then items[o.id]=max(items[o.id] or 0,n)
            else known=false end
        end
    end
    for i,text in ipairs(active and active.objectives or {}) do
        if not lines[i] and (type(text)~="string" or text:sub(1,3)~="[+]") then known=false end
    end
    local missing=0
    for item,n in pairs(items) do
        r.items=(r.items or 0)+n
        local mob,sample=source(data,item)
        if mob then
            need(mob,ceil(n*sample.seen/sample.count))
            info[#info+1]=data[mob].name.." • "..sample.count.." items on "..sample.seen.." inspected corpses"
        else missing=missing+1 end
    end
    if r.items then table.insert(info,1,r.items..(r.items==1 and " item left" or " items left")) end
    if missing>0 then
        if missing==1 and not next(r.groups) and known and (rate==25 or rate==50 or rate==75 or rate==100) then
            r.assumed=true;r.assumedKills=ceil(r.items*100/rate);r.kills=r.assumedKills
            info[#info+1]="If dropped at "..rate.."% • ~"..r.kills.." kills (scenario)"
        else info[#info+1]="Drop source or yield unknown" end
        known=false
    end
    local seconds,measured=0,0
    for id,g in pairs(r.groups) do
        local x=data[id]
        r.kills=(r.kills or 0)+g.kills
        if x and x.n>=3 then
            g.xp=math.floor(x.total*g.kills/x.n+.5)
            r.killXP=(r.killXP or 0)+g.xp;measured=measured+g.kills
        end
        if x and #x.gaps>=3 then
            seconds=seconds+x.gaps[ceil(#x.gaps/2)]*g.kills
        else known=false end
    end
    if known and seconds>0 then r.minutes=seconds/60 end
    if r.kills and not r.assumed then
        table.insert(info,1,(r.items and "~" or "")..r.kills..(r.kills==1 and " kill left" or " kills left"))
        if r.killXP then
            info[#info+1]="~"..r.killXP.." XP for "..measured..(measured==1 and " kill" or " kills").." at your observed solo average"
        else info[#info+1]="Kill XP unknown" end
    end
    if #info>0 then r.detail=table.concat(info," • ") end
    return r
end

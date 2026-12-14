-- Account calendar. All dates are server epoch seconds, displayed with the client's local date().
local _,ns=...
local G,J=ns.Gear,ns.Journey
local D={};ns.Deadlines=D
local day=86400
local maxRecords,maxTimers=64,12
local horizons={1,6,12,24,48,168}
local icons={Recipe=134708,Mail=133633,Auction=133785,Instance=134344,Timer=134376}
local function public(v) return not issecretvalue or not issecretvalue(v) end
local function text(v) return public(v) and type(v)=="string" and v~="" and #v<=256 and v or nil end
local function number(v) return public(v) and type(v)=="number" and v>=0 and v<1e12 and v or nil end
local function stamp(t) return t and date("%d %b %H:%M",t) or "Unknown" end
local function length(s)
    if s<day then return J.duration(s) end
    return J.duration(s)..(s%3600>=60 and (" "..math.floor(s%3600/60).."m") or "")
end
local function row(name,note,kind,value,action)
    return {name=name,note=note,kind=kind,value=value,action=action,icon=icons[kind] or icons.Timer}
end
local function cycle(list,i,mouse)
    return 1+(i-1+(mouse=="RightButton" and -1 or 1))%#list
end
local function options(c)
    if not c.calendarOptions then c.calendarOptions={} end
    return c.calendarOptions
end
local function horizon(c)
    local o=c.calendarOptions or {}
    return horizons[o.window] or 24
end
function D.scope(c)
    local o=options(c);o.only=not o.only
end

-- Reject linked, guild, NPC, changing, hidden and failed source checks.
local function permits(fn,ready)
    if not fn then return true end
    local ok,v=pcall(fn)
    if not ok or not public(v) then return false end
    if ready then return v==true end
    return not v
end
local function own(api)
    return permits(api.IsTradeSkillLinked) and permits(api.IsTradeSkillGuild) and permits(api.IsNPCCrafting)
        and permits(api.IsDataSourceChanging) and permits(api.IsTradeSkillReady,true)
        and permits(IsTradeSkillLinked) and permits(IsTradeSkillGuild)
end
-- Only retain a recipe after a positive cooldown observation. An elapsed
-- deadline is a reason to check, never proof that crafting is available.
local function observe(c,now)
    local api=C_TradeSkillUI or {}
    if not own(api) or (c.calendarOptions or {}).noCapture then return end
    local old=c.calendarRecipes or {}
    local changes,seen={},{}
    local function sample(key,name,prof,icon,fn,id)
        if not name or seen[key] then return end
        seen[key]=true
        local ok,left=pcall(fn,id)
        if not ok or not public(left) then return end
        if left==nil or left==0 then
            local before=old[key]
            if before and not before.clear and (left==0 or before.at<=now) then
                changes[key]={name=name,prof=prof,icon=before.icon,scan=now,at=now,clear=true}
            end
        elseif number(left) and left<=366*day then
            changes[key]={name=name,prof=prof,icon=number(icon),scan=now,at=now+math.ceil(left)}
        end
    end
    if api.GetAllRecipeIDs and api.GetRecipeInfo and api.GetRecipeCooldown then
        local ids=G.read(api.GetAllRecipeIDs)
        if type(ids)~="table" or #ids==0 or #ids>10000 then return end
        local p=G.read(api.GetBaseProfessionInfo) or G.read(api.GetChildProfessionInfo)
        local _,line=G.read(api.GetTradeSkillLine)
        local prof=type(p)=="table" and text(p.professionName) or text(line)
        for _,id in ipairs(ids) do
            if number(id) and id>0 then
                local v=G.read(api.GetRecipeInfo,id)
                if type(v)=="table" and public(v.learned) and v.learned==true then
                    sample("s"..id,text(v.name),prof,v.icon,api.GetRecipeCooldown,id)
                end
            end
        end
    elseif GetTradeSkillCooldown then
        local prof=text(G.read(GetTradeSkillLine))
        local n=number(G.read(GetNumTradeSkills))
        if not prof or not n or n<1 or n>10000 then return end
        for index=1,n do
            local name,kind=G.read(GetTradeSkillInfo,index)
            if text(name) and text(kind) and kind~="header" and kind~="subheader" then
                local key="c"..prof.."/"..name
                sample(key,name,prof,nil,GetTradeSkillCooldown,index)
                if changes[key] then changes[key].icon=number(G.read(GetTradeSkillIcon,index)) end
            end
        end
    else return end
    if not own(api) or c~=J.player() then return end
    local list,keys={},{}
    for key,v in pairs(old) do
        if v.at>now-7*day and not changes[key] then list[key]=v;keys[#keys+1]=key end
    end
    for key,v in pairs(changes) do list[key]=v;keys[#keys+1]=key end
    if #keys>maxRecords then
        table.sort(keys,function(a,b)
            local x,y=list[a],list[b]
            if (x.at>now)~=(y.at>now) then return x.at>now end
            if x.scan~=y.scan then return x.scan>y.scan end
            if x.at~=y.at then return x.at<y.at end
            return a<b
        end)
        for i=maxRecords+1,#keys do list[keys[i]]=nil end
    end
    c.calendarRecipes=next(list) and list or nil
    if (next(changes) or #keys==0 and next(old)) and ns.Changed then ns.Changed() end
end

-- Collapse profession window events. A deferred callback never reads a
-- closed, switched or combat-blocked source.
local open,pending,queued,changing
local function flush()
    queued=nil
    if not pending or not open or changing or G.read(InCombatLockdown) then return end
    local c=J.player()
    if c and c==pending then
        pending=nil
        ns.Trap("Recipe cooldowns",observe,c,J.clock())
    end
end
local watcher=CreateFrame("Frame")
for _,e in ipairs({"TRADE_SKILL_SHOW","TRADE_SKILL_LIST_UPDATE","TRADE_SKILL_CLOSE","TRADE_SKILL_NAME_UPDATE",
        "TRADE_SKILL_DATA_SOURCE_CHANGING","TRADE_SKILL_DATA_SOURCE_CHANGED","PLAYER_REGEN_ENABLED","PLAYER_LOGOUT"}) do
    pcall(watcher.RegisterEvent,watcher,e)
end
watcher:SetScript("OnEvent",function(_,e)
    if e=="TRADE_SKILL_CLOSE" or e=="PLAYER_LOGOUT" then open,pending,changing=nil,nil,nil;return end
    if e=="TRADE_SKILL_SHOW" then open=true;changing=nil end
    if not open then return end
    if e=="TRADE_SKILL_DATA_SOURCE_CHANGING" then pending=nil;changing=true;return end
    if e=="TRADE_SKILL_DATA_SOURCE_CHANGED" then changing=nil end
    if changing then return end
    if e~="PLAYER_REGEN_ENABLED" then pending=J.player() end
    if not pending or queued then return end
    queued=true
    if C_Timer and C_Timer.After then C_Timer.After(.45,flush) else flush() end
end)

local function visit(key,page,m)
    return function() ns.VisitCharacter(key,page,m or 1) end
end
local function study(key,a,id)
    return function()
        for _,book in pairs(a.trade and a.trade.book or {}) do
            for _,r in ipairs(book.rows or {}) do
                if r.key==id then
                    ns.VisitCharacter(key,76,1)
                    ns.Training.open(a,id)
                    return
                end
            end
        end
        ns.VisitCharacter(key,58,1)
    end
end
local function gather(c,m)
    local now=J.clock()
    local o=c.calendarOptions or {}
    local s={active=0,ready=0,check=0,soon=0,timers=#(c.calendarTimers or {}),all=not o.only,hours=horizon(c)}
    local rows={}
    local function character(key,a)
        local t=a.trade or {}
        local function record(kind,v,at,scan,id)
            if not at then return end
            local state
            if at>now then
                state=at<=now+s.hours*3600 and "Soon" or "Later"
                if m==0 then
                    s.active=s.active+1
                    if state=="Soon" then s.soon=s.soon+1 end
                end
            elseif kind=="Timer" or (v.clear and now-at<day) then
                state="Ready";s.ready=s.ready+1
            else
                state="Check";s.check=s.check+1
            end
            if m==0 then return end
            local name,details,action
            if kind=="Recipe" then
                name=v.name
                details=(v.prof or "Recipe").."   •   "..(v.clear and "No cooldown at scan" or "Check charges in your profession")
                action=study(key,a,id)
            elseif kind=="Mail" then
                local n=#(v.items or {})
                name=(v.cod or 0)>0 and "COD mail" or "Mailbox"
                details=n.." stacks   •   "..((v.cod or 0)>0 and "COD "..J.money(v.cod) or J.money(v.money))
                action=visit(key,22,1)
            elseif kind=="Auction" then
                name=v.name or (v.link and v.link:match("%[(.-)%]")) or ("Item #"..tostring(v.id or "?"))
                details=(v.sold and "Sold at scan" or "Listed at scan").."   •   "..(v.count or 1).." items"
                action=visit(key,22,2)
            elseif kind=="Instance" then
                name=v.name or "Instance"
                details="Saved reset"..(v.progress and v.total and ("   •   "..v.progress.." / "..v.total.." bosses") or "")
                action=visit(key,10)
            else
                name=v.name;details="Manual   •   "..length(v.at-v.start)
                action=visit(key,99,3)
            end
            local owner=a.name or "Character"
            local r=row(name,(m==2 and owner.."   •   " or "")..details,kind,
                state=="Check" and "Recheck" or state=="Ready" and "Ready" or length(at-now),action)
            r.at=at;r.state=state;r.owner=owner;r.icon=v.icon or icons[kind]
            if kind=="Timer" then r.duration=at-v.start end
            r.extra=owner..(a.realm and "   •   "..a.realm or "").."\n"..details.."\n"..
                (kind=="Timer" and "Started " or "Observed ")..stamp(scan).."\n"..
                (v.clear and "No remaining cooldown seen" or v.sold and "Check auction proceeds" or "Due "..stamp(at))
            if kind~="Timer" then r.extra=r.extra.."\nReopen the activity on this character to confirm the latest state." end
            r.keywords=owner.." "..(a.realm or "").." "..kind.." "..state
            rows[#rows+1]=r
        end
        if m==2 or not o.Recipe then
            for id,v in pairs(a.calendarRecipes or {}) do
                if v.at>now-7*day then record("Recipe",v,v.at,v.scan,id) end
            end
        end
        if m==2 then return end
        if not o.Instance then
            for _,v in ipairs(a.lockouts or {}) do record("Instance",v,v.reset,a.lockoutAt) end
        end
        if not o.Mail and t.mail then
            for _,v in ipairs(t.mail.rows or {}) do
                if (v.money or 0)>0 or (v.cod or 0)>0 or #(v.items or {})>0 then record("Mail",v,v.expires,t.mail.at) end
            end
        end
        if not o.Auction and t.auctions then
            for _,v in ipairs(t.auctions.rows or {}) do
                record("Auction",v,v.sold and t.auctions.at or v.expires,t.auctions.at)
            end
        end
        if not o.Timer then
            for _,v in ipairs(a.calendarTimers or {}) do record("Timer",v,v.at,v.start) end
        end
    end
    for key,a in pairs(ForeverAccountBookDB and ForeverAccountBookDB.characters or {}) do
        if s.all or a==c then character(key,a) end
    end
    if m==0 then return s end
    local order={Ready=1,Soon=2,Later=3,Check=4}
    table.sort(rows,function(a,b)
        if a.state~=b.state then return order[a.state]<order[b.state] end
        if a.at~=b.at then
            if a.state=="Check" or a.state=="Ready" then return a.at>b.at end
            return a.at<b.at
        end
        if a.owner~=b.owner then return a.owner<b.owner end
        if a.name~=b.name then return a.name<b.name end
        return a.note<b.note
    end)
    if m==2 then
        local available=(C_TradeSkillUI and C_TradeSkillUI.GetRecipeCooldown) or GetTradeSkillCooldown
        local empty=not available and "This client does not expose recipe cooldowns. Add a manual timer." or
            o.noCapture and "Enable cooldown observations under Options for this character." or
            "Open your own profession while a learned recipe has a cooldown."
        return rows,"Reopen your profession to verify readiness and charges.",empty
    end
    return rows,"Soon covers "..s.hours.."h. "..s.check.." to recheck. Click for the source.",
        "Add a timer, open a profession, check mail or review the timeline filters."
end
function D.summary(c) return gather(c,0) end

local tasks={"Crafting","Restock","Check auctions","Check mail","Dungeon run","Group meetup","Farming","Return to town"}
local presets={15,30,60,120,240,480,720,1200,1440,2880,4320,10080}
-- Manual timers are local reminders. Only the current character can emit a
-- notice. A reload or late login preserves the delivered state.
local alarm
function D.nextTimer(c)
    local now,count,nextDue=J.clock(),0,nil
    for _,v in ipairs(c.calendarTimers or {}) do
        if v.at<=now then count=count+1
        elseif not nextDue or nextDue.at>v.at then nextDue=v end
    end
    return count,nextDue
end
local function alertsEnabled(c)
    return c and c==J.player() and c.calendarOptions and c.calendarOptions.alerts
end
local function check(c)
    if not alertsEnabled(c) or G.read(InCombatLockdown) then return end
    local due,now,first=0,J.clock()
    for _,v in ipairs(c.calendarTimers or {}) do
        if not v.notified and v.at<=now then
            v.notified=true;first=first or v.name;due=due+1
        end
    end
    if due>0 then
        J.notify("Timer",(due>1 and due.." calendar timers ready" or first.." timer ready").."   •   /fabook calendar")
        J.flush()
        if ns.Changed then ns.Changed() end
    end
    D.sync(c)
end
local function tick(f,dt)
    f.elapsed=(f.elapsed or 0)+dt
    if f.elapsed<1 then return end
    f.elapsed=0
    local c=J.player()
    if not alertsEnabled(c) then f:SetScript("OnUpdate",nil);return end
    if J.clock()>=f.due and not ns.Trap("Calendar notice",check,c) then f:SetScript("OnUpdate",nil) end
end
function D.sync(c)
    if c~=J.player() then return end
    local due
    if alertsEnabled(c) then
        for _,v in ipairs(c.calendarTimers or {}) do
            if not v.notified then due=math.min(due or v.at,v.at) end
        end
    end
    if due then
        alarm=alarm or CreateFrame("Frame","ForeverAccountBookCalendarAlarm",UIParent)
        alarm.due=due;alarm:SetScript("OnUpdate",tick)
    elseif alarm then alarm:SetScript("OnUpdate",nil) end
end
function D.toggleAlerts(c)
    local o=options(c)
    o.alerts=not o.alerts
    D.sync(c)
end
local function timers(c)
    local o=c.calendarOptions or {}
    local now=J.clock()
    local list=c.calendarTimers or {}
    local title=tasks[o.task] or tasks[1]
    local minutes=o.minutes or 60
    local out={}
    local function nextTask(mouse) options(c).task=cycle(tasks,o.task or 1,mouse) end
    local function nextTime(mouse)
        local value
        if mouse=="RightButton" then
            for i=#presets,1,-1 do if presets[i]<minutes then value=presets[i];break end end
            value=value or presets[#presets]
        else
            for _,n in ipairs(presets) do if n>minutes then value=n;break end end
            value=value or presets[1]
        end
        options(c).minutes=value
    end
    local function adjust(mouse)
        local by=G.read(IsShiftKeyDown) and 30 or 5
        options(c).minutes=math.min(10080,math.max(5,minutes+(mouse=="RightButton" and -by or by)))
    end
    local function create()
        if #list>=maxTimers then return end
        local start=J.clock()
        list[#list+1]={name=title,start=start,at=start+minutes*60}
        c.calendarTimers=list;D.sync(c)
    end
    out[1]=row("Reminder","Click to change the activity. Right-click for previous.","Activity",title,nextTask)
    out[2]=row("Duration","Cycle 15 minutes to seven days. Right-click for shorter.","Presets",length(minutes*60),nextTime)
    out[3]=row("Adjust minutes","Add five minutes or right-click to subtract. Shift changes 30.","Fine tune",minutes.." min",adjust)
    out[4]=row("Start   •   "..title,"Due "..stamp(now+minutes*60).."   •   "..#list.." / "..maxTimers.." saved",
        c.name or "Manual",#list>=maxTimers and "Full" or "Start",create)
    for _,v in ipairs(list) do
        local done=v.at<=now
        local function change(mouse)
            if mouse=="RightButton" then
                for i,x in ipairs(list) do if x==v then table.remove(list,i);break end end
            elseif v.at<=J.clock() then
                local start=J.clock();v.start,v.at=start,start+v.at-v.start;v.notified=nil
            end
            D.sync(c)
        end
        local r=row(v.name,stamp(v.at).."   •   "..(done and "Click to repeat. " or "").."Right-click to remove.",
            length(v.at-v.start),done and "Ready" or length(v.at-now),change)
        r.progress=math.min(1,math.max(0,(now-v.start)/(v.at-v.start)))
        out[#out+1]=r
    end
    return out,"Selected character only. Manual timers continue offline. Review them here."
end
local function preferences(c)
    local o=c.calendarOptions or {}
    local out={
        row("Characters","Affects Timeline and Cooldowns.","Scope",o.only and "Selected" or "All",function() D.scope(c) end),
        row("Due soon","Set a window between one hour and one week.","Window",horizon(c).." hours",
            function(mouse) options(c).window=cycle(horizons,o.window or 4,mouse) end),
        row("Observe cooldowns","Only while viewing this character's own recipes. Keeps past records.","Capture",
            o.noCapture and "Off" or "On",function() options(c).noCapture=not o.noCapture end)
    }
    for _,key in ipairs({"Recipe","Timer","Instance","Mail","Auction"}) do
        local hints={Recipe="Learned recipes with observed wait times",Timer="Manual reminders",Instance="Saved instance resets",
            Mail="Mail with money, COD or attachments",Auction="Owned listings with deadlines and observed sales"}
        out[#out+1]=row(key.." entries",hints[key],"Timeline",o[key] and "Hidden" or "Shown",
            function() options(c)[key]=not o[key] end)
    end
    out[#out+1]=row("Timer notices","One reminder for due manual timers on login or after combat. Uses notice preferences.",
        "This character",o.alerts and "On" or "Off",function() D.toggleAlerts(c) end)
    return out,"Filters only change the timeline. Mail, auctions and resets need fresh scans."
end
function D.rows(c,m)
    if not c then return {},"","Select a character." end
    if m==3 then return timers(c) end
    if m==4 then return preferences(c) end
    return gather(c,m)
end

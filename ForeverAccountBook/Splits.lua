-- Read-only timing over Journey's recorded first kills. A split is evidence of
-- one observed boss. It does not imply a complete clear or a fresh instance.
local _,ns=...
local G,J=ns.Gear,ns.Journey
local S={};ns.Splits=S
local selected=setmetatable({},{__mode="k"})
local prior=setmetatable({},{__mode="k"})
local saved=setmetatable({},{__mode="k"})
local function row(name,note,kind,value,action,icon)
    return {name=name,note=note,kind=kind,value=value,action=action,icon=icon or 134376}
end
local function stamp(t) return t and date("%d %b %H:%M",t) or "Unknown date" end
function S.format(n)
    if type(n)~="number" or n<0 then return "—" end
    local h=math.floor(n/3600)
    return (h>0 and h..":" or "")..string.format("%02d:%02d",math.floor(n/60)%60,n%60)
end
local function diff(n)
    return not n and "No match" or n==0 and "Even" or (n<0 and "-" or "+")..S.format(math.abs(n))
end
local function liveRun(c)
    local session=c==J.player() and J.sessions[c]
    return session and session.run or nil
end
local function inVisits(c,v)
    if v then
        for _,t in ipairs(c.visits or {}) do if t==v then return t end end
    end
end
local function duration(t,live)
    if not t then return end
    if live and t.start then return math.max(0,J.clock()-t.start) end
    return t.elapsed or (t.finish and t.start and math.max(0,t.finish-t.start)) or nil
end
local function snapshot(t,live)
    if not t then return end
    if not live and saved[t] then return saved[t] end
    local d=ns.Hunts.resolve(t)
    local a={title=d and d.name or t.name or "Unknown instance",d=d,events={}}
    local elapsed=duration(t,live)
    local first={}
    for _,e in ipairs(t.encounters or {}) do
        if e.result=="Kill" and e.name and not first[e.name] then first[e.name]=e end
    end
    for name,at in pairs(t.bosses or {}) do
        if type(at)=="number" and at>=0 and (not elapsed or at<=elapsed) then
            local e=first[name]
            a.events[#a.events+1]={name=name,at=at,difficulty=e and e.difficulty,id=e and e.id}
        else a.invalid=true end
    end
    table.sort(a.events,function(x,y)
        if x.at~=y.at then return x.at<y.at end
        return x.name<y.name
    end)
    local n=#a.events
    if not d then a.problem="Unresolved atlas location"
    elseif not t.start or not elapsed or t.encountersLimited or a.invalid or t.kills and n~=t.kills then
        a.problem="Incomplete timing data"
    end
    -- Multiple events can share a server second. Alphabetical order is only
    -- for display. Never compare the tied entries or the order after a tie.
    a.usable=a.problem and 0 or n
    for i=2,n do
        if a.events[i].at==a.events[i-1].at then
            a.usable=math.min(a.usable,i-2)
            a.problem=a.problem or "Same-second kills"
            break
        end
    end
    if not live then saved[t]=a end
    return a
end
local function prefix(a,b)
    if not a.d or a.d~=b.d then return 0 end
    local n=math.min(a.usable,b.usable)
    for i=1,n do
        local x,y=a.events[i],b.events[i]
        if x.name~=y.name or (x.id and y.id and x.id~=y.id) or
            (x.difficulty and y.difficulty and x.difficulty~=y.difficulty) then return i-1 end
    end
    return n
end
local function group(t)
    if t and t.smallest then return t.smallest.."–"..(t.largest or t.smallest) end
end
-- Every visible delta comes from the same older visit. Prefer the longest
-- shared boss order before breaking ties on time or recency.
local function reference(c,t,a)
    local manual=inVisits(c,prior[c])
    local chosen,run,matched=nil,nil,0
    local size=group(t)
    if a and a.usable>0 then
        for _,v in ipairs(c.visits or {}) do
            if v~=t and (not manual or v==manual) and (not c.splitGroup or size and size==group(v)) and
               v.start and v.start<t.start and
               (v.finish or v.elapsed and v.start+v.elapsed or math.huge)<=t.start then
                local b=snapshot(v)
                local k=prefix(a,b)
                if k>0 and (k>matched or k==matched and
                    (c.splitLatest and v.start>run.start or not c.splitLatest and b.events[k].at<chosen.events[k].at)) then
                    chosen,run,matched=b,v,k
                end
            end
        end
    end
    return chosen,run,matched,manual
end
local function model(c,hud)
    local active=liveRun(c)
    local t=not hud and inVisits(c,selected[c]) or active or (c.visits or {})[1]
    local live=t~=nil and t==active
    local a=snapshot(t,live)
    local b,ref,k,manual=reference(c,t,a)
    local n=a and #a.events or 0
    local goal=c.splitGoal
    local s={title=a and a.title or "No visit",live=live,running=active~=nil,elapsed=duration(t,live),
        kills=n,visits=#(c.visits or {}),enabled=c.splitHUD==true,reference=ref and stamp(ref.start) or nil,
        matched=k,referenceVisit=ref,pinned=manual,visit=t,actual=a,benchmark=b}
    if k>0 and k==n then s.delta=a.events[k].at-b.events[k].at end
    if a and goal and a.d and goal.dungeon==a.d.name then
        s.goal=goal.seconds;s.goalName=goal.name
        for _,e in ipairs(a.events) do
            if e.name==goal.name then s.goalDelta=e.at-goal.seconds;break end
        end
    end
    return s
end
function S.summary(c) return model(c) end
function S.follow(c)
    selected[c]=nil
    ns.Navigate(102,1)
end
function S.toggle(c)
    c.splitHUD=not c.splitHUD
    if S.refresh then S.refresh() end
    if ns.Changed then ns.Changed() end
end
local function visitLabel(t)
    return stamp(t.start).."   •   "..(t.level and "Lv "..t.level or "Level unknown")..
        (t.smallest and "   •   Group "..t.smallest..(t.largest and t.largest~=t.smallest and "–"..t.largest or "") or "")
end
local function choose(c,t)
    if t==liveRun(c) then selected[c]=nil else selected[c]=t end
    ns.Navigate(102,1)
end
local function pace(c)
    local s=model(c)
    local t,a,b=s.visit,s.actual,s.benchmark
    local out={}
    if not a then return out,"Visit a dungeon or raid to begin.","No recorded visits yet. Enter an instance to start timing." end
    for i,e in ipairs(a.events) do
        local v=i<=s.matched and b.events[i] or nil
        local ahead=v and e.at-v.at or nil
        local tied=i>1 and e.at==a.events[i-1].at or a.events[i+1] and e.at==a.events[i+1].at
        local segment=not tied and not a.invalid and (e.at-(i>1 and a.events[i-1].at or 0)) or nil
        local name=e.name
        local function open(mouse)
            if mouse=="RightButton" then
                if not a.d or i>a.usable then ns.Planner.message="Choose a timed boss in an identified wing.";return end
                c.splitGoal={name=name,dungeon=a.d.name,seconds=math.max(1,e.at)}
                ns.Planner.message="Goal saved   •   Adjust in Options."
                if S.refresh then S.refresh() end
            else ns.Encounters.open(c,name,a.title) end
        end
        local r=row(name,"Split "..S.format(segment).."   •   "..(v and "Reference "..S.format(v.at) or "No matching split"),
            S.format(e.at),diff(ahead),open,133739)
        r.atSeconds=e.at;r.delta=ahead;r.segment=segment;r.referenceSeconds=v and v.at
        r.index=i;r.goal=s.goalName==e.name and s.goal or nil
        r.extra=a.title.."\n"..visitLabel(t).."\nElapsed  "..r.kind.."   •   "..r.note
        if v then r.extra=r.extra.."\nCompared with "..s.reference..". Negative time is faster." end
        if r.goal then r.extra=r.extra.."\nGoal  "..S.format(r.goal).."   •   "..diff(e.at-r.goal) end
        if a.problem then r.extra=r.extra.."\n"..a.problem..". Some comparisons are withheld." end
        r.extra=r.extra.."\nClick for boss details."..(i<=a.usable and " Right-click to set this time as a goal." or "")
        r.keywords=a.title
        out[#out+1]=r
    end
    local hint=a.problem or (c.splitGroup and not group(t) and "Group size unavailable") or
        (s.pinned and not b and "Pinned visit does not match") or
        (s.matched>0 and "Compared to "..s.reference or "No earlier matching order")
    return out,hint.."   •   Right-click a split to set a goal.",
        s.live and "Timing this visit. Waiting for a recorded boss kill." or "This visit has no timed kills. Select another in Visits."
end
local function visits(c)
    local out={}
    local state=model(c)
    local function add(t,live)
        local a=snapshot(t,live)
        local function go(mouse)
            if mouse=="RightButton" and not live then
                if prior[c]==t then prior[c]=nil
                elseif a.usable>0 then prior[c]=t
                else ns.Planner.message="Choose a visit with an identified wing and ordered splits." end
            else choose(c,t) end
        end
        local label=t==state.pinned and "Pinned" or live and "Live" or t==state.visit and "Viewing" or "Inspect"
        local r=row(a.title,visitLabel(t).."   •   "..#a.events.." timed",label,S.format(duration(t,live)),go,133739)
        r.extra=(a.problem and a.problem.."\n" or "").."Click to view the observed splits."
        if not live then r.extra=r.extra.."\nRight-click to pin or release this reference. It must predate the visit being viewed." end
        out[#out+1]=r
    end
    local active=liveRun(c)
    if active then add(active,true) end
    for _,t in ipairs(c.visits or {}) do add(t,false) end
    return out,"Click to inspect. Right-click an older visit to pin its pace for comparison.","No visits recorded."
end
local function records(c)
    local out,groups={},{}
    -- Trie nodes preserve distinct boss orders without joining long signatures.
    for _,t in ipairs(c.visits or {}) do
        local a=snapshot(t)
        if a.usable>0 and (not c.splitGroup or group(t)) then
            local title=c.splitGroup and (a.title.."   •   Group "..group(t)) or a.title
            local branch=groups[title] or {};groups[title]=branch
            for i=1,a.usable do
                local e=a.events[i]
                local key=e.name.."\n"..(e.id or "").."\n"..(e.difficulty or "")
                local v=branch[key]
                if not v then
                    v={count=0,next={},index=i,title=title,name=e.name}
                    branch[key]=v;out[#out+1]=v
                end
                v.count=v.count+1
                if not v.best or v.best>e.at then v.best=e.at;v.run=t end
                branch=v.next
            end
        end
    end
    table.sort(out,function(x,y)
        if x.title~=y.title then return x.title<y.title end
        if x.index~=y.index then return x.index<y.index end
        if x.name~=y.name then return x.name<y.name end
        return x.best<y.best
    end)
    local rows={}
    for _,v in ipairs(out) do
        local function open(mouse)
            if mouse=="RightButton" then ns.Expeditions.review(c,v.run) else choose(c,v.run) end
        end
        local samples=v.count==1 and "1 sample" or v.count.." samples"
        local r=row(v.index..".  "..v.name,v.title.."   •   "..stamp(v.run.start),samples,S.format(v.best),open,133739)
        local order={}
        for i,e in ipairs(snapshot(v.run).events) do
            order[i]=e.name
            if i==v.index then break end
        end
        r.extra=table.concat(order,"  >  ").."\nFastest recorded arrival in this order. Right-click for the run report."
        rows[#rows+1]=r
    end
    return rows,"Fastest time to each boss in a recorded order. Click for the visit.","No recorded boss order with usable timestamps."
end
local function options(c)
    local out={}
    local function add(name,desc,value,fn)
        out[#out+1]=row(name,desc,"Run splits",value,function(mouse)
            fn(mouse)
            if S.refresh then S.refresh() end
        end)
    end
    local s=model(c)
    add("Follow current visit","Stop inspecting an older visit. Follow live or latest.",s.live and "Live" or "Follow",function() S.follow(c) end)
    add("Reference","Longest shared order first. Click to change the tiebreaker.",c.splitLatest and "Most recent" or "Fastest",
        function() c.splitLatest=not c.splitLatest;prior[c]=nil end)
    add("Match group size","Require the same recorded minimum and maximum. Skip unknown sizes.",
        c.splitGroup and "On" or "Off",function() c.splitGroup=not c.splitGroup end)
    if s.pinned then add("Pinned visit",visitLabel(s.pinned),"Release",function() prior[c]=nil end) end
    add("Live split timer","Show outside combat during your own instance visits.",c.splitHUD and "On" or "Off",function() c.splitHUD=not c.splitHUD end)
    add("Center timer","Restore its original screen position.","Reset",function() c.splitX=nil;c.splitY=nil end)
    local goal=c.splitGoal
    if goal then
        add(goal.name,goal.dungeon.."   •   Click for +30s. Right-click for -30s.",S.format(goal.seconds),function(mouse)
            local by=G.read(IsShiftKeyDown) and 300 or 30
            goal.seconds=math.max(1,goal.seconds+(mouse=="RightButton" and -by or by))
        end)
        add("Clear goal","Remove this character's boss-time target.","Clear",function() c.splitGoal=nil end)
    else
        add("Set a boss goal","Right-click a recorded split to use its time.","Pace",function() ns.Navigate(102,1) end)
    end
    if s.visit then add("Run report",s.title,"Open",function() ns.Expeditions.review(c,s.visit) end) end
    return out,"Times start on observed entry. Hold Shift to adjust a goal by five minutes."
end
function S.rows(c,m)
    if not c then return {},"","Choose a character." end
    if m==2 then return visits(c) elseif m==3 then return records(c) elseif m==4 then return options(c) end
    return pace(c)
end

-- The HUD follows only the active visit even while an older run is selected.
-- The timer polls once per second while enabled and inside an instance.
function S.install(u)
    local hud
    local driver=CreateFrame("Frame")
    local sky,ink,dim,mint,gold="91cafe","ecf4f7","adbfcb","6ee0c6","f0c989"
    local function hide()
        if hud then
            if hud.dragging then hud:StopMovingOrSizing();hud.dragging=nil end
            hud:Hide()
        end
    end
    local function make()
        local f=CreateFrame("Frame","ForeverAccountBookSplits",UIParent)
        f:SetSize(306,112);f:SetMovable(true);f:SetClampedToScreen(true)
        f:SetFrameStrata("MEDIUM");f:EnableMouse(true);f:RegisterForDrag("LeftButton")
        f:SetScript("OnDragStart",function(self)
            if not J.opts().lock and not G.read(InCombatLockdown) then self.dragging=true;self:StartMoving() end
        end)
        f:SetScript("OnDragStop",function(self)
            if not self.dragging then return end
            self:StopMovingOrSizing();self.dragging=nil
            local c=J.player()
            local x,y=self:GetCenter();local a,b=UIParent:GetCenter()
            if c and x and a then c.splitX=x-a;c.splitY=y-b end
        end)
        u.box(f,0,0,306,112,"091521")
        u.box(f,0,0,306,3,sky)
        f.title=u.label(f,10,5,252,24,13,sky)
        u.button(f,266,6,32,22,"×",function()
            local c=J.player()
            if c and not G.read(InCombatLockdown) then S.toggle(c) end
        end)
        local b=u.button(f,6,32,294,73,"",function()
            local c=J.player()
            if c and not G.read(InCombatLockdown) then selected[c]=nil;ns.VisitCharacter(ns.key,102,1) end
        end)
        f.clock=u.label(b,7,3,125,26,20,ink)
        f.delta=u.label(b,133,3,152,26,15,mint,nil,"RIGHT")
        f.last=u.label(b,8,29,277,18,12,ink)
        f.goal=u.label(b,8,48,277,17,11,dim)
        f.meter=u.bar(b,8,67,278,3)
        f.open=b
        return f
    end
    local tick
    local function repaint()
        local c=J.player()
        local inside,kind=G.read(IsInInstance)
        if not c or not c.splitHUD or not inside or (kind~="party" and kind~="raid") or G.read(InCombatLockdown) then
            driver:SetScript("OnUpdate",nil);hide();return
        end
        driver:SetScript("OnUpdate",tick)
        local t=liveRun(c)
        local name=G.read(GetInstanceInfo) or c.zone
        if not t or t.name~=name then hide();return end
        local s=model(c,true)
        local last=s.actual.events[s.kills]
        hud=hud or make()
        if not hud.dragging and (hud.owner~=c or hud.px~=c.splitX or hud.py~=c.splitY) then
            hud:ClearAllPoints()
            hud:SetPoint("CENTER",UIParent,"CENTER",c.splitX or 0,c.splitY or 196)
            hud.owner=c;hud.px=c.splitX;hud.py=c.splitY
        end
        hud.title:SetText(s.title);hud.clock:SetText(S.format(s.elapsed))
        hud.delta:SetText(last and diff(s.delta) or "Timing")
        u.paint(hud.delta,s.delta and (s.delta<=0 and mint or gold) or dim)
        hud.last:SetText(last and (s.kills..".  "..last.name.."   •   "..S.format(last.at)) or "Waiting for first recorded boss")
        if s.goal then
            local result=s.goalDelta and diff(s.goalDelta) or S.format(s.goal)
            hud.goal:SetText("Goal   •   "..s.goalName.."   "..result)
            local at=s.goalDelta and s.goal+s.goalDelta or s.elapsed
            hud.meter(at/s.goal,at<=s.goal and mint or gold)
        else
            hud.goal:SetText(s.reference and "Reference   •   "..s.reference or "Click to inspect your splits")
            hud.meter(nil)
        end
        hud:Show()
    end
    function S.refresh()
        if not ns.Trap("Live splits",repaint) then driver:SetScript("OnUpdate",nil);hide() end
    end
    tick=function(self,dt)
        self.dt=(self.dt or 0)+dt
        if self.dt>=1 then self.dt=0;S.refresh() end
    end
    for _,event in ipairs({"PLAYER_LOGIN","PLAYER_ENTERING_WORLD","PLAYER_LEAVING_WORLD","ZONE_CHANGED_NEW_AREA",
            "PLAYER_REGEN_DISABLED","PLAYER_REGEN_ENABLED","PLAYER_LOGOUT"}) do
        pcall(driver.RegisterEvent,driver,event)
    end
    driver:SetScript("OnEvent",function(_,event)
        if event=="PLAYER_REGEN_DISABLED" or event=="PLAYER_LEAVING_WORLD" or event=="PLAYER_LOGOUT" then
            driver:SetScript("OnUpdate",nil);hide()
        else S.refresh() end
    end)
end

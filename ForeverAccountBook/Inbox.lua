-- Per-character history for notices already emitted by the journal.
-- Account delivery Off and category mutes are handled before capture.
local _,ns=...
local J,P=ns.Journey,ns.Planner
local A={};ns.Inbox=A
local pages={Level=109,Talent=25,Gear=96,Goal=11,Dungeon=115,Bags=100,Repair=14,Mail=22,
    Currency=33,Reputation=7,Quest=5,Craft=64,Lockout=10,Timer=99}
local function go(n,m) return function() ns.Navigate(n,m or 1) end end
local function prefs(c) return c.noticePrefs or {} end
local function options(c)
    if not c.noticePrefs then c.noticePrefs={} end
    return c.noticePrefs
end
local function hour(at) return tonumber(date("%H",at)) or 0 end
local function clock(h) return string.format("%02d:00",h) end
local function bounds(p) return p.startHour or 22,p.endHour or 8 end
function A.quiet(c,at)
    if not c then return false end
    local p=prefs(c)
    if p.untilTime and p.untilTime>at then return true end
    if not p.schedule then return false end
    local a,b=bounds(p)
    local h=hour(at)
    if a==b then return false end
    return a<b and h>=a and h<b or a>b and (h>=a or h<b)
end
function A.silent(c,kind,now)
    if not c then return false end
    local muted=prefs(c).silent
    return A.quiet(c,now) or muted and muted[kind]==true or false
end
function A.capture(c,kind,note,now)
    if not c or not pages[kind] or type(note)~="string" or type(now)~="number" then return end
    local p=prefs(c)
    if p.disabled then return end
    local list=c.noticeInbox or {}
    local x
    for i,r in ipairs(list) do
        local t=now-r.time
        if t>300 then break end
        if t>=0 and r.kind==kind and r.note==note then x=table.remove(list,i);break end
    end
    x=x or {kind=kind,note=note,count=0}
    x.time=now;x.seen=nil;x.count=x.count+1
    table.insert(list,1,x);list[81]=nil
    c.noticeInbox=list
end
function A.snooze(c,minutes)
    options(c).untilTime=minutes and J.clock()+minutes*60 or nil
end
function A.mark(c)
    for _,r in ipairs(c.noticeInbox or {}) do r.seen=true end
end
function A.summary(c)
    local a={total=0,unread=0}
    local now=J.clock()
    for _,r in ipairs(c.noticeInbox or {}) do
        a.total=a.total+1
        if not r.seen then a.unread=a.unread+1 end
    end
    local p=prefs(c)
    local x,y=bounds(p)
    a.disabled=p.disabled;a.quiet=A.quiet(c,now)
    a.paused=p.untilTime and p.untilTime>now and p.untilTime or nil
    a.label=a.paused and "Until "..date("%H:%M",a.paused) or p.schedule and (clock(x).." - "..clock(y)) or "Off"
    a.delivery=J.opts().notices or "Toast"
    return a
end
local function row(name,note,kind,value,fn,id)
    return {name=name,note=note,kind=kind,value=value,action=fn,icon=id or 134376}
end
local function purge(c)
    ns.Explore.menu("Clear this character's notice history?",{
        {name="Keep history",fn=function() end},{name="Clear up to 80 notices",fn=function() c.noticeInbox=nil end}})
end
local function settings(c)
    local p=prefs(c)
    local start,finish=bounds(p)
    local function adjust(key,n)
        return function(mouse)
            local h=(n+(mouse=="RightButton" and -1 or 1))%24
            if key=="startHour" and h==finish or key=="endHour" and h==start then
                h=(h+(mouse=="RightButton" and -1 or 1))%24
            end
            options(c)[key]=h
        end
    end
    local a=A.summary(c)
    return {
        row("Keep recent notices","Store at most 80 delivered or quiet events on this character.","History",p.disabled and "Off" or "On",function() options(c).disabled=not p.disabled end),
        row("Quiet hours","Pause popups, sound and local chat. Keep enabled history.","Daily",p.schedule and "On" or "Off",function() options(c).schedule=not p.schedule end),
        row("Start quiet hours","Click to advance one hour. Right-click to go back.","Local time",clock(start),adjust("startHour",start)),
        row("Resume notices","Overnight schedules continue through midnight.","Local time",clock(finish),adjust("endHour",finish)),
        row("Temporary pause","Quiet delivery for an hour or cancel a temporary pause.","Delivery",a.paused and "Resume" or "Pause 1 hr",function() A.snooze(c,not a.paused and 60 or nil) end),
        row("Account preferences","Delivery Off and account category mutes also stop recording.","Account",a.delivery,go(34,2)),
        row("Clear saved history","Removes this character's inbox after confirmation.","History","Review",function() purge(c) end)
    },"Clock  "..date("%H:%M",J.clock()).."   •   Quiet hours affect journal notices only."
end
local function categories(c)
    local rows={}
    for _,key in ipairs(J.types) do
        local silent=(prefs(c).silent or {})[key]
        local disabled=J.opts().notices=="Off" or J.opts()["mute"..key]
        local n=0
        for _,x in ipairs(c.noticeInbox or {}) do if x.kind==key and not x.seen then n=n+1 end end
        rows[#rows+1]=row(key,disabled and "Enable delivery under account preferences." or "Click to toggle quiet delivery. Right-click to open the tool.",
            n.." unread",disabled and "Account off" or silent and "Quiet" or "Normal",function(mouse)
                if mouse=="RightButton" then ns.Navigate(pages[key] or 32,1)
                elseif disabled then ns.Navigate(34,2)
                else
                    local p=options(c);p.silent=p.silent or {};p.silent[key]=not silent or nil
                end
            end,ns.PageIcon(pages[key] or 32))
    end
    return rows,"Quiet categories remain in enabled history without popups or sounds."
end
function A.rows(c,m)
    if m==4 then return settings(c) end
    if m==3 then return categories(c) end
    local rows={}
    for _,v in ipairs(c.noticeInbox or {}) do
        if not v.seen or m==2 then
            local target=pages[v.kind] or 32
            if v.kind=="Timer" and v.note:find("/fabook timer",1,true) then target=90 end
            local r=row(v.note,date("%d %b  %H:%M",v.time).."   •   "..v.kind..(v.count>1 and "   •   ×"..v.count or ""),
                v.kind,v.seen and "Read" or "New",function(mouse)
                    if mouse=="RightButton" then v.seen=not v.seen or nil
                    else v.seen=true;ns.Navigate(target,1) end
                end,ns.PageIcon(target))
            r.unread=not v.seen;r.time=v.time;r.target=ns.PageName(target)
            r.extra=r.note.."\nOpen "..r.target..". Right-click to toggle read status."
            rows[#rows+1]=r
        end
    end
    local a=A.summary(c)
    return rows,"Click for details. Right-click to mark read or unread.",
        a.disabled and "Recording is disabled for this character." or a.delivery=="Off" and "Account delivery is off. Check Options." or m==2 and "No saved notices yet." or "All caught up."
end

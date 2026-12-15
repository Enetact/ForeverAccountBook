-- User-directed actions for the active character. No automatic group actions.
local _,ns=...
local R,J,G=ns.RaidNight,ns.Journey,ns.Gear
local row=R.row
local tabs={"Tonight","Catch up","Loot","Wishlist","Compare","Supplies","Costs","Outfits","Alts",
    "Postcard","Museum","Bingo","Recap","Friends","Leaving","Field notes","Calendar"}
R.tabs=tabs
local shortcuts={home=1,catchup=2,loot=3,wishes=4,compare=5,supplies=6,costs=7,outfits=8,alts=9,
    postcard=10,museum=11,card=12,recap=13,friends=14,leave=15,map=16,calendar=17}
local commandModes={task=15,town=15,next=15,loan=15,group=2,duty=2,meet=16,item=3,quote=10,
    bingo=12,story=11,thanks=14,plan=17,supply=6,start=1}
R.commands=commandModes
local function done(ok,msg)
    R.message=msg or (ok and "Saved." or "Check the value and try again.")
    R.changed()
end
local function nav(m) return function() ns.Navigate(m,1) end end
local function go(c,m) return function() R.go(c,m) end end
local function timeText(t) return date("%d %b %H:%M",t) end
local function privateTask(n,cmd,text)
    local phase=cmd=="town" and "Town" or cmd=="next" and "Next" or "Raid"
    local title=cmd=="loan" and "Loan  •  "..text or text
    n.serial=(n.serial or 0)+1
    local t=R.task(n,"note"..n.serial,title,"Personal note",phase)
    if not t then return false,"Errands full. Remove a completed personal note first." end
    t.personal=true;t.edited=true
    return true,"Added to "..phase.."."
end
local function plan(c,text)
    local hours,label=text:match("^(%d+)%s+(.+)$")
    local h=tonumber(hours)
    if not h or h<1 or h>2160 then return false,"Use hours from now, then a title. Example: 48 Hyjal." end
    local cal=R.book(c).calendar
    if #cal>=20 then return false,"Remove an old event to add another." end
    table.insert(cal,{at=J.clock()+3600*h,title=label})
    table.sort(cal,function(a,b) return a.at<b.at end)
    return true,"Added to the private calendar."
end
function R.input(c,cmd,raw)
    if R.paused() or c~=J.player() then return false,"Use the logged-in character outside combat." end
    local text=R.clean(raw,160)
    local n=R.active(c)
    if cmd=="start" then return R.start(c,text~="" and text or nil) end
    if text=="" then return false,"Enter a value first." end
    if cmd=="plan" then return plan(c,text) end
    if cmd=="quote" or cmd=="story" or cmd=="bingo" or cmd=="thanks" then
        return R.storyInput(c,n,cmd,text)
    end
    if not n then return false,"Start a night first." end
    if cmd=="item" then return R.lootInput(c,n,raw) end
    if cmd=="supply" then return R.packInput(c,n,raw) end
    if cmd=="group" then
        if not text:match("^[1-8]$") then return false,"Choose group 1 to 8." end
        if R.seats(c) then return false,"Live group information is available." end
        n.previous=n.group;n.group=tonumber(text);n.manual=true
    elseif cmd=="meet" or cmd=="duty" then
        n[cmd=="meet" and "meeting" or "duty"]=text
    elseif cmd=="task" or cmd=="town" or cmd=="next" or cmd=="loan" then
        return privateTask(n,cmd,text)
    else return false,"Unknown raid command." end
    return true,"Saved."
end
function R.command(c,line,party)
    if R.paused() then return end
    if c~=J.player() then c=J.player() end
    if not c then return end
    R.prefer(c,party)
    local cmd,text=(line or ""):match("^ *([^ ]*) *(.-) *$")
    cmd=cmd:lower()
    if cmd=="" then R.go(c,not R.active(c) and 1 or nil);return end
    if shortcuts[cmd] then R.go(c,shortcuts[cmd]);return end
    if not commandModes[cmd] then R.go(c,1);done(false,"Choose a section or enter a note in the bottom bar.");return end
    local ok,msg,mode=R.input(c,cmd,text)
    R.go(c,mode or commandModes[cmd])
    done(ok,msg)
end
local function overview(c,n)
    local a={}
    local function add(...) table.insert(a,row(...)) end
    local t=R.live(c)
    local party=R.party(c)
    local kind,count=R.group()
    if not n then
        if t then
            add(t.name,"Start now. Right-click if you joined late.","Live","Join",function(mouse)
                done(R.start(c,t.name,mouse=="RightButton"))
            end)
        elseif kind then
            add("Start with current group","Private notebook • link an instance later on Tonight.",
                kind=="party" and "Party" or "Raid",count and count.." players" or "Start",function()
                    if not R.group() or R.live(c) then return done(false,"Group or location changed. Refresh to start.") end
                    done(R.start(c))
                end,134414)
        end
        if party then
            add("Another dungeon","Type a name below for a private notebook.","Custom","Name",function() R.edit("start") end)
            add("Past nights","Your seven-day recap and archived nights.","History","Review",go(c,13),134939)
        end
        for _,d in ipairs(ns.LootData) do
            if party and not d.raid or not party and d.raid then
                add(d.name,d.players.." players  •  "..(d.min and "Lv "..d.min.."–"..d.max.."  •  " or "").."Right-click for readiness.","Atlas","Start",function(mouse)
                    if mouse=="RightButton" then ns.Readiness.open(c,d) else done(R.start(c,d.name)) end
                end,134269)
            end
        end
        if not party then
            add("Another raid","Type a raid name below for a private notebook.","Custom","Name",function() R.edit("start") end)
            add("Past nights","Your seven-day recap and archived nights.","History","Review",go(c,13),134939)
        end
    else
        local live=R.linked(c,n)
        if t and not live and R.matches(c,n) then
            local desc=n.liveStart and party and "Revisit • marks this night partial." or "Confirm it belongs to this night."
            add("Link current visit",t.name.."  •  "..desc,"Visit","Confirm",function()
                if t~=R.live(c) then return done(false,"Visit changed. Refresh before linking.") end
                done(R.attach(c,n))
            end)
        elseif t and not live then
            add("Different instance",t.name.."  •  Your current notebook stays separate.","Unlinked","Review",go(c,15))
        elseif n.openGroup then
            add("Current group",kind and "In the open world. Link a visit after entering an instance." or "Waiting for a group. Notes stay available.",
                "Private",count and count.." players" or "Notebook",go(c,2),134414)
        end
        add("Catch me up",n.duty or "Review your group, observed kills and duties.","Group",n.group or "Open",go(c,2),134414)
        local left=R.allowance(n)
        add("Consider a drop","Compare a wish and keep or spend a personal win.","Loot",left and left.." left" or "No limit",go(c,3),133741)
        add("Before the portal","Review handoffs, quests and errands in town.","Leaving",R.openTasks(n).." open",go(c,15),134344)
        add("Record a memory","Keep a highlight with your personal receipts.","Postcard","Add quote",function() R.edit("quote") end,134939)
        add("Supply check","Review net bag changes, costs and next week's targets.","Packing","Review",go(c,6),133785)
        add("Partial night","Exclude late joins and incomplete visits from packing trends.","Sample",n.partial and "Partial" or "Complete",
            function() n.partial=not n.partial;R.changed() end)
        add("Archive this night","Save the recap. Open errands stay accessible under Leaving.","Finish","Review",go(c,15),134376)
    end
    add("Run companion HUD","Optional live display. Hide it at any time in Run companion.","Display",
        c.companionHUD and "On" or "Off",function() ns.RunCompanion.toggle(c);R.changed() end,134269)
    add("AccountBook","Return to the main dashboard.","Home","Open",nav(1))
    return a,n and "Your night stays open until you archive it." or "Choose a group, instance or custom name. Only you need the addon."
end
local function catch(c,n)
    local a={}
    local g=n.group
    local last=n.away and n.away.group or n.previous
    local seats=R.seats(c)
    local subtitle=seats and (seats.party and "Party size including you" or "Observed subgroup") or n.manual and "Entered by you" or "Last observation. Enter a number below if needed."
    local count=0
    if n.away then for k in pairs(n.kills) do if not n.away.seen[k] then count=count+1 end end end
    a[1]=row(seats and seats.party and ("Party  •  "..seats[1].." / 5") or last and g and last~=g and ("Group "..last.." to "..g) or g and "Group "..g or "Group unknown",
        subtitle,"Group",seats and "Live" or "Manual",function() R.edit("group") end)
    a[2]=row(n.away and "Back from break" or "Step away",
        n.away and (count.." new recorded kills since "..timeText(n.away.at)) or "Bookmark your current group and recorded kills.",
        "Break",n.away and "Dismiss" or "Away",function()
            if n.away then n.away=nil;n.previous=nil
            else
                n.away={group=g,at=J.clock(),seen={}}
                for k in pairs(n.kills) do n.away.seen[k]=true end
            end
            R.changed()
        end,134376)
    a[3]=row(n.duty or "My assignment","Enter a private duty. Right-click to clear.","Personal","Edit",function(mouse)
        if mouse=="RightButton" then n.duty=nil;R.changed() else R.edit("duty") end
    end,134344)
    a[4]=row(n.meeting or "Meeting point","Open instance maps and your private landmarks.","Location","Map",go(c,16),134269)
    local d=R.wing(n)
    if d then
        for _,b in ipairs(d.bosses) do
            if not b.extra then
                local status=R.status(c,n,b.name)
                local new=n.away and n.kills[b.name] and not n.away.seen[b.name]
                table.insert(a,row(b.name,n.kills[b.name] and timeText(n.kills[b.name]) or "Toggle a reported clear. Right-click for loot.",
                    new and "Since break" or "Source",status,function(mouse)
                        if mouse=="RightButton" or n.kills[b.name] then ns.Navigate(16,3,d,b)
                        else n.reported[b.name]=not n.reported[b.name] or nil;R.changed() end
                    end,133739))
            end
        end
    else
        for name,at in pairs(n.kills) do table.insert(a,row(name,timeText(at),"Observed","Seen")) end
    end
    return a,n.gap and "Rejoined. Events during a gap are unknown." or "Reported clears are personal notes only. Unknown bosses may already be cleared."
end
local function leaving(c,n)
    local a={}
    local function tasks(night,archive)
        for _,phase in ipairs({"Raid","Town","Next"}) do
            for i,t in ipairs(night.tasks) do
                if t.phase==phase then
                    local note=(archive and night.zone.."  •  " or "")..(t.detail or "")
                    local v=row(t.title,note,phase,t.done and "Done" or t.later and "Later" or "Open",function(mouse)
                        if mouse=="RightButton" then
                            if t.done and t.personal then table.remove(night.tasks,i)
                            else t.later=not t.later;t.edited=true end
                        else t.done=not t.done;t.edited=true end
                        R.changed()
                    end,t.done and 132272 or 134344,note.."\nClick to check or undo. Right-click to defer or remove a completed personal note.")
                    v.accent=t.done and "6ee0c6" or t.later and "adbfcb" or "f0c989"
                    table.insert(a,v)
                end
            end
        end
    end
    if n then
        tasks(n)
        local d=R.wing(n)
        if d then
            for _,v in ipairs(ns.Expeditions.prep.quests(c,d)) do
                if v.order<=4 then table.insert(a,v) end
            end
        end
        table.insert(a,row("Add an errand","Record a loan, a town stop or next week's task.","Notes","Add",function() R.edit("task") end,134939))
        table.insert(a,row("Archive "..n.zone,"Right-click to confirm. Errands stay available here.","Close","Archive",function(mouse)
            if mouse=="RightButton" then done(R.finish(c)) else done(false,"Right-click Archive to finish the night.") end
        end,134376))
    end
    for _,h in ipairs(R.book(c).history) do tasks(h,true) end
    return a,"Click to check or undo. Right-click to defer. Quest status comes from your current log."
end
function R.mark(c,d,floor,x,y)
    local n=R.active(c)
    if R.paused() or c~=J.player() or not n or d~=R.wing(n) or not floor or not x or not y or
        not (x>=0 and x<=100 and y>=0 and y<=100) then return false end
    if #n.marks>=8 then return false end
    if ns.RaidSocial then ns.RaidSocial.milestone("landmark") end
    table.insert(n.marks,{x=x,y=y,floor=floor,label=n.meeting or "Landmark "..(#n.marks+1),at=J.clock()})
    return true
end
local function field(c,n)
    local d=R.wing(n)
    local rows={row(n.meeting or "New meeting place","Set a label below, then Alt-click the map. Right-click clears the label.","Note","Edit",
        function(mouse) if mouse=="RightButton" then n.meeting=nil;R.changed() else R.edit("meet") end end,134269)}
    if d then
        table.insert(rows,row("Open "..d.name,"Alt-click a location on an available map to pin it.","Map",#n.marks.." / 8",
            function() ns.DungeonMap.open(c,d) end,134269))
        for i,v in ipairs(n.marks) do
            table.insert(rows,row(v.label,string.format("%.1f, %.1f   •   %s   •   %s",v.x,v.y,v.floor,timeText(v.at)),
                "Landmark","Show",function(mouse)
                    if mouse=="RightButton" then table.remove(n.marks,i);R.changed()
                    else ns.DungeonMap.raidMark(c,d,v.floor) end
                end,134269,"Click to open this floor. Right-click to remove this pin."))
        end
        table.insert(rows,row("Readiness and access","Check lockouts, supplies, attunements and targets.","Guide","Review",
            function() ns.Readiness.open(c,d) end,134344))
        for _,v in ipairs(ns.Expeditions.prep.quests(c,d)) do table.insert(rows,v) end
    end
    return rows,"Private landmarks only. Floor availability varies. A text note works anywhere."
end
local function calendar(c)
    local b=R.book(c)
    local a={row(R.party(c) and "Plan a dungeon" or "Plan a raid","Enter hours from now and a title, such as 48 Gnomeregan.","Calendar","Add",
        function() R.edit("plan") end,134376)}
    for i,v in ipairs(b.calendar) do
        local left=v.at-J.clock()
        table.insert(a,row(v.title,timeText(v.at).."  •  Right-click to remove.",left>0 and "Upcoming" or "Past",
            left>0 and J.duration(left) or "Review",function(mouse)
                if mouse=="RightButton" then table.remove(b.calendar,i);R.changed() else R.go(c,1) end
            end,134376))
    end
    for _,v in ipairs(c.lockouts or {}) do
        if v.reset and v.reset>J.clock() then table.insert(a,row(v.name,"Reset  •  "..timeText(v.reset),"Saved","Lockout",nav(99),134376)) end
    end
    table.insert(a,row("Account calendar","Check deadlines and existing reminders.","Kit","Open",nav(99),134376))
    return a,"Personal times only. Refresh saved instances in game to check resets."
end
function R.rows(c,m)
    local n=R.active(c)
    if m==1 then return overview(c,n) end
    if m==17 then return calendar(c) end
    if m==15 then return leaving(c,n) end
    if m==10 or m==13 or m==11 or m==14 then return R.storyRows(c,n,m) end
    if not n and m==7 and R.book(c).history[1] then return R.packingRows(c,R.book(c).history[1],7) end
    if not n then
        return {row("Start on Tonight","Start a night to use "..tabs[m]..".","Setup","Choose",go(c,1))},
            "No night in progress."
    end
    if m==2 then return catch(c,n) end
    if m<=5 then return R.lootRows(c,n,m) end
    if m<=9 then return R.packingRows(c,n,m) end
    if m==16 then return field(c,n) end
    return R.storyRows(c,n,m)
end

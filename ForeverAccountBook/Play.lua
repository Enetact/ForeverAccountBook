-- Play hub and session views. Agenda entries save page shortcuts or plain text
-- on the selected character. The session baseline never enters SavedVariables.
local _,ns=...
local J,P,Q,G,I,K=ns.Journey,ns.Planner,ns.Guide,ns.Gear,ns.Insights,ns.Pack
local A={snapshots={},scope={},undo={}}
ns.Play=A
A.sections={
    {"Upgrade trips",134269,{"Best trips","Quests","Dungeons","Other"}},
    {"Trip details",132620,{"Overview","Upgrades","Before going","Route"}},
    {"Supply plan",133633,{"Materials","On alts","Shortages","Crafters"}},
    {"Craft routes",134708,{"Products","Ingredients","Steps","Shopping"}},
    {"Faction goals",132486,{"Overview","Pinned","Next rank","Rewards"}},
    {"Faction guide",133693,{"Standing","Quests","Gear","History"}},
    {"Game plan",134939,{"Priorities","Gear","Adventure","Account"}},
    {"Bag browser",133633,{"All","Wearable","Materials","Review"}},
    {"Packing lists",132625,{"Checklist","Restock","Edit list","Options"}},
    {"Run rankings",133739,{"XP","Gold","Reals","Time"}},
    {"Session report",133743,{"Summary","Bag changes","Gear swaps","Progress"}},
    {"My agenda",133741,{"Open","Done","Add task","Manage"}}
}
for i,d in ipairs(A.sections) do P.groups[61+i]=d[3] end
local row=Q.row
local function go(t,m) return function() ns.Navigate(t,m) end end
local function plural(n,s) return n.." "..s..(n==1 and "" or "s") end
local function count(a) local n=0;for _ in pairs(a or {}) do n=n+1 end;return n end
local function stamp(t) return date("%d %b %H:%M",t) end
local function ratio(a,b) if a and b and b>0 then return math.min(1,a/b) end end
local function openTasks(c)
    local n,first=0,nil
    for _,v in ipairs(c.playAgenda or {}) do
        if not v.done then n=n+1;first=first or v end
    end
    return n,first
end
local function duplicate(c,s,page,mode)
    for _,v in ipairs(c.playAgenda or {}) do
        if v.name==s and v.page==page and v.mode==mode and not v.done then
            P.message="Already on My agenda";return true
        end
    end
end
function A.add(c,text,page,mode)
    local s=(text or ""):gsub("[%c|]"," "):gsub("%s+"," "):match("^%s*(.-)%s*$")
    if s=="" or #s>160 then P.message="Use a short task of up to 160 bytes.";return false end
    if page and not ns.PageName(page) then return false end
    if duplicate(c,s,page,mode) then return false end
    c.playAgenda=c.playAgenda or {}
    if #c.playAgenda>=60 then P.message="Agenda full. Remove entries in Manage.";return false end
    table.insert(c.playAgenda,1,{name=s,page=page,mode=mode,at=J.clock()})
    P.message="Added to My agenda  •  "..s
    return true
end
local function agenda(c,m)
    local list={}
    if m==3 then
        list[1]=row("Write a task","Enter a short reminder above and press Enter.","Character","Type here",function() ns.FillInput("") end,132620)
        list[2]=row("Save a page","Right-click the + button in the window header to save a page.","Shortcut","Search",go(60),134939)
        list[3]=row("Save a suggestion","Right-click a Game plan card to add its destination page.","Shortcut","Game plan",go(68),134269)
        return list,"Shortcuts open the page. Specific gear, filters and selected quests can change."
    end
    if m==4 and A.undo[c] then
        list[1]=row("Undo removal",A.undo[c].name,"Last task","Restore",function()
            local old=A.undo[c]
            if not old.done and duplicate(c,old.name,old.page,old.mode) then return end
            if #c.playAgenda<60 then table.insert(c.playAgenda,1,old);A.undo[c]=nil
            else P.message="Agenda full" end
        end,132620)
    end
    for _,v in ipairs(c.playAgenda or {}) do
        if m==4 or (m==2 and v.done) or (m==1 and not v.done) then
            local link=v.page and ns.PageName(v.page)
            local note=(link and ns.T(link).."  •  " or "")..(v.done and "Finished "..stamp(v.done) or "Added "..stamp(v.at))
            local r=row(v.name,note,m==4 and "Right to remove" or link and "Shortcut" or "Task",
                m==4 and "Move first" or v.done and "Reopen" or link and "Open" or "Mark done",function(mouse)
                if m==4 then
                    for j,x in ipairs(c.playAgenda) do
                        if x==v then
                            table.remove(c.playAgenda,j)
                            if mouse=="RightButton" then A.undo[c]=v else table.insert(c.playAgenda,1,v) end
                            break
                        end
                    end
                elseif link and mouse~="RightButton" and not v.done then ns.Navigate(v.page,v.mode)
                elseif v.done then
                    if not duplicate(c,v.name,v.page,v.mode) then v.done=nil end
                else v.done=J.clock() end
            end,v.done and 132272 or link and 134269 or 133741)
            if v.done then r.progress=1 end
            list[#list+1]=r
        end
    end
    return list,m==4 and "Click to move a task to the top. Right-click to remove. Undo is available here."
        or "Click to open a shortcut or check off a task. Right-click a shortcut to finish it.",
        m==2 and "No completed tasks." or "Add a task or right-click a Game plan card."
end
function A.input(c,t,s)
    if t==70 then return K.input(c,s) end
    return A.add(c,s)
end
function A.capture(c,now,flags)
    local j=J.sessions[c]
    if not j or c~=J.player() then return end
    local s=A.snapshots[c]
    if not s or s.j~=j then
        s={j=j,from=now,level=c.level,base=j.gained,deaths=j.deaths}
        A.snapshots[c]=s
    end
    -- Collector commits replacement arrays. Keep the first successful scan
    -- for each source, avoiding stale pre-login records on a partial scan.
    for key,at in pairs({bags="bagAt",gear="gearAt",skills="skillAt",reps="repAt"}) do
        if not s[key] and c[at]==now then s[key]=c[key] end
    end
end
local function bySlot(a)
    local t={};for _,v in ipairs(a or {}) do t[v.slot]=v end;return t
end
local function delta(a,b) if a~=nil and b~=nil then return a-b end end
local function signed(n) return n and string.format("%+d",n) or "Unknown" end
local function session(c,m)
    local s=A.snapshots[c]
    if not s or c~=J.player() then return {},"Session comparisons stay on the current character.","Choose Current to see the session." end
    local list,j={},s.j
    if m==1 then
        local rate,eta=ns.Activity.pace(c)
        list[1]=row("Since "..stamp(s.from),"Session time includes travel and breaks.","Elapsed",J.duration(J.clock()-s.from),go(51),133743)
        list[2]=row("Experience",signed(delta(j.gained,s.base)).." XP   •   Level "..(s.level or "?").." to "..(c.level or "?"),
            rate and rate.." XP/h" or "Measuring",eta and J.duration(eta) or "No ETA",go(51),134939)
        list[3]=row("Wallet","Includes spending, transfers and purchases.","Net gold",J.money(j.net),go(12),133785)
        list[4]=row("Reals","Net change in observed currency.","Change",signed(j.reals),go(33),133784)
        list[5]=row("Personal deaths","Recorded events since login or UI reload.","Total",delta(j.deaths,s.deaths) or "?",go(30),133739)
        list[6]=row("Bag movements","See items gained or removed, including storage moves.","Compare","Bags",go(72,2),133633)
        list[7]=row("Equipment changes","See slot and item link changes against the first scan.","Compare","Gear",go(72,3),132637)
        list[8]=row("Standing and skills","Compare observed progress by faction or profession.","Compare","Progress",go(72,4),132486)
    elseif m==2 then
        if not s.bags or not c.bags then return {},"Bag scan unavailable.","Scan your bags to start measuring." end
        local data={}
        local function add(items,sign)
            for _,v in ipairs(items) do
                local a=data[v.id] or {v=v,n=0}
                data[v.id]=a;a.n=a.n+sign*(v.count or 1)
            end
        end
        add(s.bags,-1);add(c.bags,1)
        for id,d in pairs(data) do
            if d.n~=0 then
                local a=d.v
                local r=row(a.name or ("Item #"..id),"Net bag count since first scan. Includes bank and gear moves.",
                    d.n>0 and "Added" or "Removed",signed(d.n),function() ns.Navigate(31);ns.FillInput(tostring(id)) end,a.icon or G.icon(id))
                r.id=id;r.link=a.link;r.quality=a.quality;r.rank=math.abs(d.n)
                r.verdict=d.n>0 and "Upgrade" or "Compare";list[#list+1]=r
            end
        end
        table.sort(list,function(a,b) return a.rank>b.rank or a.rank==b.rank and a.id<b.id end)
    elseif m==3 then
        if not c.gear or not s.gear then return {},"No gear baseline.","Scan your equipment first." end
        local a,b=bySlot(s.gear),bySlot(c.gear)
        for i=1,19 do
            local x,y=a[i],b[i]
            if (x and x.id)~=(y and y.id) or (x and y and x.link and y.link and x.link~=y.link) then
                local v=y or x
                local r=row(G.labels[i] or ("Slot "..i),G.title(x).."   to   "..G.title(y),"Equipment",not y and "Removed" or not x and "Added" or "Changed",go(14),v.icon or G.icon(v.id))
                r.link=v.link;list[#list+1]=r
            end
        end
    else
        local function compare(key,field,dest)
            local old={}
            for _,v in ipairs(s[key] or {}) do old[v.id or v.name]=v end
            for _,v in ipairs(c[key] or {}) do
                local x=old[v.id or v.name]
                local a,b=v[field],x and x[field]
                if key=="reps" and x and x.reaction==v.reaction and (not a or not b) then a,b=v.value,x.value end
                local n=delta(a,b)
                if n and n~=0 then
                    local fn=key=="reps" and function() ns.Renown.open(c,v.id or v.name) end or go(dest)
                    list[#list+1]=row(v.name,b.."   to   "..a,key=="skills" and "Skill" or "Standing",signed(n),fn,key=="skills" and 134708 or 132486)
                end
            end
        end
        compare("skills","rank",58);compare("reps","absolute",66)
    end
    return list,"Compared with this session's first scan. A reload starts over.","No comparable changes since the first scan."
end
A.scopes={"All visits","Within 3 levels","Solo","2 to 5 players","6+ players","Boss recorded"}
local function qualifies(c,v,i)
    if i==1 then return true end
    if i==2 then return v.level and c.level and math.abs(v.level-c.level)<=3 end
    if i==6 then return (v.kills or 0)>0 end
    if not v.smallest or not v.largest then return false end
    if i==3 then return v.largest==1 end
    if i==4 then return v.smallest>=2 and v.largest<=5 end
    return v.smallest>=6
end
function A.ranking(c,m)
    local groups,list={},{}
    local scope=A.scope[c] or 1
    local field=({"xp","net","reals","elapsed"})[m]
    for _,v in ipairs(c.visits or {}) do
        -- Visits may be partial. Rates use total elapsed seconds for a source,
        -- so a short observation never counts as much as a long one.
        if v.name and v.elapsed and v.elapsed>=60 and v[field]~=nil and qualifies(c,v,scope) then
            local g=groups[v.name] or {name=v.name,n=0,total=0,sec=0,visits={},boss=0}
            groups[v.name]=g
            g.sec=g.sec+v.elapsed;g.total=g.total+v[field];g.n=g.n+1
            g.visits[#g.visits+1]=v
            if (v.kills or 0)>0 then g.boss=g.boss+1 end
        end
    end
    for _,g in pairs(groups) do
        local rate=m==4 and g.sec/g.n or g.total*3600/g.sec
        local value=m==1 and math.floor(rate).." XP/h" or m==2 and J.money(math.floor(rate)).."/h" or
            m==3 and string.format("%.1f Reals/h",rate) or J.duration(rate)
        local note=plural(g.n,"visit").."   •   "..J.duration(g.sec).." observed   •   "..g.boss.." with bosses"
        local r=row(g.name,note,m==4 and "Mean visit" or "Observed",value,
            function(mouse)
                if mouse=="RightButton" then ns.Expeditions.open(c,g.name)
                else ns.Expeditions.review(c,g.visits[1]) end
            end,133739)
        r.rank=m==4 and -rate or rate
        r.extra="Click for the newest included visit. Right-click for prep.\nPartial visits count. Time is average observed duration, including incomplete attempts."
        list[#list+1]=r
    end
    table.sort(list,function(a,b) return a.rank>b.rank or a.rank==b.rank and a.name<b.name end)
    for _,r in ipairs(list) do
        if m~=4 and r.rank>0 then r.progress=r.rank/list[1].rank end
        if m==2 and r.rank<0 then r.verdict="Downgrade" end
    end
    return list,A.scopes[scope].."   •   60s minimum. Partial visits included. Click for the latest visit.",
        "No comparable visits. Try All visits, or record a visit lasting at least a minute."
end
local colors={"6ee0c6","f0c989","91cafe","d8b2ff","9ce49b","f2aa94"}
local function deck(c,mode)
    local out={}
    local function card(kind,name,note,value,icon,t,m,action,progress)
        local v=row(name,note,kind,value,action or go(t,m),icon)
        local detail=action and ({[62]=63,[36]=40,[52]=40,[26]=35,[66]=67})[t]
        v.caption=ns.T(ns.PageName(detail or t));v.page=t;v.mode=m;v.progress=progress
        v.tint=colors[(#out%#colors)+1];out[#out+1]=v
    end
    local function trip()
        local b=ns.Itinerary.best(c)
        if b then card("Upgrade trip",b.name,b.note,plural(b.count,"pick"),134269,62,1,function() ns.Itinerary.open(c,b) end)
        else card("Upgrade trip","Check available gear","No ranked trip for this character yet.","Review",132637,26,1) end
    end
    local function faction()
        local a=ns.Renown.summary(c)
        card("Reputation",a.nearest or "Choose a faction",a.remaining and a.remaining.." points to the next rank" or "Pick a standing and track its rewards.",
            a.pinned.." pinned",132486,66,1,a.id and function() ns.Renown.open(c,a.id) end or nil)
    end
    local function quests()
        local ready,one=0,nil
        for _,v in ipairs(c.active or {}) do if v.done then ready=ready+1;one=one or v end end
        if one then
            card("Ready to turn in",one.title,"Check objectives and find the hand-in.",ready.." ready",132272,36,4,function() Q.open(c,one.id) end,1)
        elseif c.guideWatch then
            local q=Q.quest(Q.context(c),c.guideWatch)
            card("Followed quest",q.name,q.zone or "Inspect the current step.","Guiding",134400,52,1,function() Q.open(c,q.id) end)
        else card("Local quests",c.zone or "Choose a zone","Build a short route around known stops.",#(c.active or {}).." active",134400,49,1) end
    end
    local function prep()
        local j=J.sessions[c]
        local run=j and j.run
        if run then
            card("Current visit",run.name,plural(run.kills or 0,"encounter").." observed  •  "..(run.xp or 0).." XP","Live",133739,29,1)
        else
            local k=K.summary(c)
            if k.total>0 and k.ready<k.total then
                card("Pack before leaving",K.names[K.index(c)].." list",k.unknown and "Scan your bags." or k.missing.." units left to pack.",
                    k.ready.." / "..k.total,133633,70,2,nil,k.ready/k.total)
            else card("Dungeon prep","Choose a run","Check gear drops, access and your party.","Lv "..(c.level or "?"),133739,55,1) end
        end
    end
    local function agendaCard()
        local n,first=openTasks(c)
        card("My agenda",first and first.name or "Plan the next stop",first and "Open your list to mark tasks complete." or "Right-click any card to save a shortcut.",
            n.." open",133741,73,first and 1 or 3)
    end
    local function bags()
        local free=J.free(c)
        card("Inventory",free and free.." free bag slots" or "Scan your bags",c.bankAt and "Bank last seen "..stamp(c.bankAt) or "Visit a bank for a complete scan.",
            "Inspect",133633,69,free and free<5 and 4 or 1,nil,free and ratio((c.bagTotal or 0)-(c.keySlots or 0)-free,(c.bagTotal or 0)-(c.keySlots or 0)))
    end
    local function pace()
        local rate,eta=ns.Activity.pace(c)
        if (c.level or 0)>=60 then
            card("At level cap","Review your runs","Compare Reals, gold and observed duration.","Level 60",133784,71,3)
        else card("Leveling",rate and rate.." XP per hour" or "Level "..(c.level or "?"),eta and J.duration(eta).." until your next level" or "Review your recorded sessions and zones.",
            "XP",133743,51,1,nil,ratio(c.xp,c.xpMax)) end
    end
    if mode==1 then
        if J.sessions[c] and J.sessions[c].run then prep();trip();quests()
        else trip();quests();prep() end
        local free=J.free(c)
        if free and free<5 then bags() else pace() end
        faction();agendaCard()
    elseif mode==2 then
        trip()
        local a=G.plan(c)
        local b=G.compare(c,a)
        card("Gear plan",a.name,a.phase.."  •  "..b.owned.." already recorded",b.equipped.." / "..b.total,132637,15,2,nil,ratio(b.equipped,b.total))
        local best
        for _,v in pairs(I.best(c)) do
            if not best or v.gain>best.gain or v.gain==best.gain and v.id<best.id then best=v end
        end
        card("Estimated gain",best and best.name or "Compare equipment",best and ((G.labels[best.slot] or "Gear").."  •  "..(best.source or "Check availability")) or "Choose a slot to compare your options.",
            best and string.format("%+.1f pts",best.gain) or "Review",best and best.icon or 132620,26,1,best and function() I.open(c,best) end)
        local active=G.upgradeProfile(c)
        card("Scoring",active and active.name or "Review talents",G.talentLabel(c,c==J.player()),"Profile",132341,28,3)
        card("Enchantments","Choose a slot","Compare level-appropriate enchants.","Lv "..(c.level or "?"),136244,26,3)
        card("Drop targets","Focus on dungeons","Review instances with estimated gains.","Browse",133739,62,3)
    elseif mode==3 then
        quests();prep();pace();faction()
        card("Quest rewards","Look for useful gear","Check quest chains before traveling.","Guide",134400,38,3)
        card("Run history","Compare recorded visits","View your own XP and currency rates.",#(c.visits or {}).." visits",133739,71,1)
    else
        local a=ns.Supplies.summary(c)
        bags()
        card("Crafting",plural(a.casts,"planned cast"),a.shortages.." material gaps across active plans.",a.plans.." plans",134708,64,1)
        card("Craft routes",a.products.." known products","Inspect intermediate crafts and resources.",a.crafters.." makers",133785,65,1)
        card("Characters","Review daily activity","Check lockouts, turn-ins and mail.",count(ForeverAccountBookDB.characters).." seen",133741,50,1)
        card("Session report","What changed?","Compare inventory, gear and standings.",c==J.player() and "Live" or "Offline",133743,72,1)
        agendaCard()
    end
    return out,"Click to explore. Right-click a card to add its page to this character's agenda."
end
function A.rows(c,t,m)
    if t==62 or t==63 then return ns.ItineraryRows(c,t,m)
    elseif t==64 or t==65 then return ns.SupplyRows(c,t,m)
    elseif t==66 or t==67 then return ns.RenownRows(c,t,m)
    elseif t==68 then return deck(c,m)
    elseif t==69 then return K.browse(c,m)
    elseif t==70 then return K.rows(c,m)
    elseif t==71 then return A.ranking(c,m)
    elseif t==72 then return session(c,m)
    elseif t==73 then return agenda(c,m) end
end

local shortcuts={
    [62]={63,26,38,55},[63]={62,55,47,26},[64]={65,21,69,54},[65]={64,21,58,53},
    [66]={67,20,7,38},[67]={66,20,38,26},[68]={62,69,64,73},[69]={70,64,53,31},
    [70]={69,64,55,23},[71]={56,55,51,72},[72]={51,69,66,71},[73]={68,62,70,50}
}
local text={
    [7]={"Standings","Observed faction ranks"},[20]={"Browse items","Reputation vendors"},
    [21]={"Plan a recipe","Adjust craft quantities"},[23]={"Review supplies","Raid checklist"},
    [26]={"Compare gear","Current slot options"},[31]={"All characters","Storage and equipment"},
    [38]={"Quest leads","Review quest chains"},[47]={"Your next stop","View queued quests"},
    [50]={"Turn-ins and mail","Daily activity"},[51]={"Leveling pace","Compare your sessions"},
    [53]={"Observed quotes","Asking prices over time"},[54]={"Review costs","Check price coverage"},
    [55]={"Prepare a run","Quests and access"},[56]={"Recorded visits","Compare prior runs"},
    [58]={"Profession paths","Ranks and materials"},[62]={"Find gear","Rank by destination"},
    [63]={"Selected trip","Gear and prerequisites"},[64]={"Resource needs","Stock across characters"},
    [65]={"Crafting order","Intermediates and costs"},[66]={"Choose a faction","Set a target rank"},
    [67]={"Faction details","Quests and item unlocks"},[68]={"Next priorities","Personal suggestions"},
    [69]={"Inspect storage","Bags and bank"},[70]={"Prepare supplies","Personal checklist"},
    [71]={"Compare runs","XP, gold and Reals"},[72]={"Session changes","Items and progress"},
    [73]={"Tasks and pages","Plan your next steps"}
}
function A.toolbar(c,t,m,tile,action)
    for i,target in ipairs(shortcuts[t]) do
        local def=A.sections[target-61] or ns.Toolkit.sections[target-49] or Q.sections[target-37] or I.sections[target-25]
        local title,note=text[target][1],text[target][2]
        if target==73 then
            local n=openTasks(c);title=plural(n,"open task")
        elseif target==69 then
            local free=J.free(c);title=free and free.." free bag slots" or "Inspect bags"
            note=c.bankAt and "Bank  •  "..stamp(c.bankAt) or "Bank unscanned"
        elseif target==70 then
            local v=K.summary(c)
            title=K.names[K.index(c)].." list"
            note=v.unknown and "Bags unscanned" or v.ready.." / "..v.total.." packed"
        elseif (target==64 and t==68) or target==65 then
            local v=ns.Supplies.summary(c)
            title=target==65 and plural(v.products,"product") or plural(v.casts,"planned craft")
            note=plural(v.shortages,"direct shortage")
        elseif target==62 then
            local profile=G.upgradeProfile(c)
            note=profile and profile.name or "Check talents"
        elseif target==66 or target==67 then
            local v=ns.Renown.summary(c)
            title=plural(v.pinned,"pinned goal");note=plural(v.known,"observed standing")
        elseif target==51 then
            local pace,eta=ns.Activity.pace(c)
            title=pace and pace.." XP/h" or "Review XP"
            if eta then note=J.duration(eta).." to level" end
        elseif target==56 or target==71 then title=plural(#(c.visits or {}),"visit")
        elseif target==47 then title=plural(#(c.routeQuests or {}),"stop")
        elseif target==55 then title="Level "..(c.level or "?").." options" end
        tile(i,ns.T(ns.PageName(target)):upper(),title,note,def and def[2] or 133741,go(target),colors[i])
    end
    if t==70 then
        action("Lists",go(70,4))
    elseif t==71 then
        action("Filter",function() ns.RunFilterMenu(c,m) end)
    elseif t==73 then action("Add",function() ns.Navigate(73,3);ns.FillInput("") end)
    elseif t==69 then action(ns.T("Tools"),go(100,1))
    elseif t==68 then action("Search",go(60))
    elseif t==66 or t==67 then action("Goals",go(66,2))
    elseif t==64 or t==65 then action("Plan",go(21,1))
    else action("Play",go(68)) end
end
